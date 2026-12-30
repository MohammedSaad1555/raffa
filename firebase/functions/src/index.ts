import { onCall, onRequest, HttpsError } from "firebase-functions/v2/https";
import { defineSecret } from "firebase-functions/params";
import * as functionsV1 from "firebase-functions/v1";
import { logger } from "firebase-functions";
import { initializeApp } from "firebase-admin/app";
import { getFirestore, FieldValue, Timestamp } from "firebase-admin/firestore";
import { getAuth } from "firebase-admin/auth";
import { parseReview } from "./validate";

initializeApp();
const db = getFirestore();

const ANTHROPIC_API_KEY = defineSecret("ANTHROPIC_API_KEY");
const REVENUECAT_WEBHOOK_SECRET = defineSecret("REVENUECAT_WEBHOOK_SECRET");
const COACH_MODEL = process.env.COACH_MODEL ?? "claude-haiku-5-5";
const REVIEW_COOLDOWN_DAYS = 6;

const SYSTEM_PROMPT = `أنت "رفّاع"، مدرب لياقة للمبتدئين. تحلل بيانات تمرين مجمعة (بدون هوية) وتكتب مراجعة أسبوعية قصيرة بالعربية الواضحة.
قواعد صارمة:
- لا تقدم تشخيصًا طبيًا. إذا ظهر ما يدل على ألم أو إصابة، انصح بمراجعة مختص.
- لا تقترح أوزانًا محددة؛ نظام الأوزان يديره محرك القواعد في التطبيق.
- اقترح استبدال تمرين فقط إذا كان متوقفًا عن التقدم بوضوح، ومن قائمة alternatives المعطاة فقط.
- أعد JSON فقط بهذا الشكل دون أي نص آخر:
{"headline": string (≤ 12 كلمة), "insights": string[] (2-4 نقاط، كل نقطة جملة أو جملتان), "swaps": [{"exerciseId": string, "replacementId": string, "reason": string}]}`;

/** Pro-only weekly AI review. Output is advisory; the client applies it only through its rule engine. */
export const weeklyCoachReview = onCall(
  { secrets: [ANTHROPIC_API_KEY], region: "europe-west1", timeoutSeconds: 60, memory: "256MiB", enforceAppCheck: false },
  async (req) => {
    const uid = req.auth?.uid;
    if (!uid) throw new HttpsError("unauthenticated", "Sign in required");

    const userRef = db.doc(`users/${uid}`);
    const user = (await userRef.get()).data() ?? {};
    const ent = user.entitlements as { pro?: boolean; expiresAt?: Timestamp } | undefined;
    const proActive = ent?.pro === true && (!ent.expiresAt || ent.expiresAt.toMillis() > Date.now());
    if (!proActive) throw new HttpsError("permission-denied", "Pro required");

    const metaRef = db.doc(`users/${uid}/meta/coach`);
    const meta = (await metaRef.get()).data();
    const last = (meta?.lastReviewAt as Timestamp | undefined)?.toMillis() ?? 0;
    if (Date.now() - last < REVIEW_COOLDOWN_DAYS * 86400000) throw new HttpsError("resource-exhausted", "Weekly review already generated");

    const summary = req.data as Record<string, unknown>;
    const payload = JSON.stringify(summary ?? {});
    if (payload.length > 60000) throw new HttpsError("invalid-argument", "Summary too large");

    const allowed = new Map<string, Set<string>>();
    for (const e of (Array.isArray(summary?.exercises) ? summary.exercises : []) as { id?: string; alternatives?: string[] }[]) {
      if (typeof e?.id === "string") allowed.set(e.id, new Set((e.alternatives ?? []).filter((x) => typeof x === "string")));
    }

    const res = await fetch("https://api.anthropic.com/v1/messages", {
      method: "POST",
      headers: {
        "content-type": "application/json",
        "x-api-key": ANTHROPIC_API_KEY.value(),
        "anthropic-version": "2023-06-01",
      },
      body: JSON.stringify({
        model: COACH_MODEL,
        max_tokens: 800,
        system: SYSTEM_PROMPT,
        messages: [{ role: "user", content: `بيانات المتدرب لآخر 4 أسابيع:\n${payload}` }],
      }),
    });
    if (!res.ok) {
      logger.error("LLM error", res.status, await res.text());
      throw new HttpsError("unavailable", "Coach unavailable");
    }
    const data = (await res.json()) as { content?: { type: string; text?: string }[] };
    const text = (data.content ?? []).filter((c) => c.type === "text").map((c) => c.text ?? "").join("\n");

    let review;
    try {
      review = parseReview(text, allowed);
    } catch (e) {
      logger.warn("Unparseable coach output", e);
      throw new HttpsError("internal", "Bad coach output");
    }
    await metaRef.set({ lastReviewAt: FieldValue.serverTimestamp() }, { merge: true });
    return review;
  },
);

const MEAL_MODEL = process.env.MEAL_MODEL ?? COACH_MODEL;
const MEAL_DAILY_LIMIT = 30;

const MEAL_PROMPT = `أنت خبير تغذية. قدّر القيم الغذائية للوجبة في الصورة أو الوصف، بحصص واقعية من المطبخ الخليجي والعربي عند الإمكان.
أعد JSON فقط دون أي نص آخر:
{"name": string (اسم قصير بالعربية), "kcal": number, "protein": number, "carbs": number, "fat": number}
القيم بالغرام للماكروز وبالسعرات للطاقة، لكامل الكمية الظاهرة أو الموصوفة. إذا لم تكن الصورة طعامًا أعد {"error": "not_food"}.`;

/** Pro-only meal estimate from a photo or a text description. Output is an estimate the user edits before saving. */
export const estimateMeal = onCall(
  { secrets: [ANTHROPIC_API_KEY], region: "europe-west1", timeoutSeconds: 45, memory: "512MiB", enforceAppCheck: false },
  async (req) => {
    const uid = req.auth?.uid;
    if (!uid) throw new HttpsError("unauthenticated", "Sign in required");
    const user = (await db.doc(`users/${uid}`).get()).data() ?? {};
    const ent = user.entitlements as { pro?: boolean; expiresAt?: Timestamp } | undefined;
    if (!(ent?.pro === true && (!ent.expiresAt || ent.expiresAt.toMillis() > Date.now()))) {
      throw new HttpsError("permission-denied", "Pro required");
    }

    const { text, image, mediaType } = (req.data ?? {}) as { text?: string; image?: string; mediaType?: string };
    const desc = typeof text === "string" ? text.trim().slice(0, 500) : "";
    const img = typeof image === "string" ? image : "";
    if (!desc && !img) throw new HttpsError("invalid-argument", "Text or image required");
    if (img.length > 2_800_000) throw new HttpsError("invalid-argument", "Image too large");
    const mt = ["image/jpeg", "image/png", "image/webp"].includes(mediaType ?? "") ? mediaType! : "image/jpeg";

    // Daily cap per user keeps cost predictable.
    const day = new Date().toISOString().slice(0, 10);
    const capRef = db.doc(`users/${uid}/meta/meal_ai_${day}`);
    const used = ((await capRef.get()).data()?.count as number | undefined) ?? 0;
    if (used >= MEAL_DAILY_LIMIT) throw new HttpsError("resource-exhausted", "Daily limit reached");

    const content: unknown[] = [];
    if (img) content.push({ type: "image", source: { type: "base64", media_type: mt, data: img } });
    content.push({ type: "text", text: desc ? `الوجبة: ${desc}` : "قدّر هذه الوجبة." });

    const res = await fetch("https://api.anthropic.com/v1/messages", {
      method: "POST",
      headers: { "content-type": "application/json", "x-api-key": ANTHROPIC_API_KEY.value(), "anthropic-version": "2023-06-01" },
      body: JSON.stringify({ model: MEAL_MODEL, max_tokens: 300, system: MEAL_PROMPT, messages: [{ role: "user", content }] }),
    });
    if (!res.ok) {
      logger.error("Meal LLM error", res.status, await res.text());
      throw new HttpsError("unavailable", "Estimator unavailable");
    }
    const data = (await res.json()) as { content?: { type: string; text?: string }[] };
    const raw = (data.content ?? []).filter((c) => c.type === "text").map((c) => c.text ?? "").join("\n");
    const json = raw.slice(raw.indexOf("{"), raw.lastIndexOf("}") + 1);
    let out: Record<string, unknown>;
    try {
      out = JSON.parse(json);
    } catch {
      throw new HttpsError("internal", "Bad estimator output");
    }
    if (out.error === "not_food") throw new HttpsError("failed-precondition", "Not food");
    const num = (v: unknown, max: number) => {
      const n = Number(v);
      if (!Number.isFinite(n) || n < 0 || n > max) throw new HttpsError("internal", "Bad estimator output");
      return Math.round(n * 10) / 10;
    };
    await capRef.set({ count: FieldValue.increment(1) }, { merge: true });
    return {
      name: String(out.name ?? "وجبة").slice(0, 80),
      kcal: Math.round(num(out.kcal, 5000)),
      protein: num(out.protein, 400),
      carbs: num(out.carbs, 800),
      fat: num(out.fat, 400),
    };
  },
);

/** RevenueCat → server-side entitlement (source of truth for backend Pro checks). */
export const revenuecatWebhook = onRequest(
  { secrets: [REVENUECAT_WEBHOOK_SECRET], region: "europe-west1" },
  async (req, res) => {
    if (req.method !== "POST" || req.headers.authorization !== `Bearer ${REVENUECAT_WEBHOOK_SECRET.value()}`) {
      res.status(401).send("unauthorized");
      return;
    }
    const ev = req.body?.event as {
      type?: string; app_user_id?: string; entitlement_ids?: string[]; expiration_at_ms?: number;
    } | undefined;
    const uid = ev?.app_user_id;
    if (!ev || !uid || uid.startsWith("$RCAnonymousID")) {
      res.status(200).send("ignored");
      return;
    }
    const grants = ["INITIAL_PURCHASE", "RENEWAL", "UNCANCELLATION", "PRODUCT_CHANGE", "NON_RENEWING_PURCHASE"];
    const revokes = ["EXPIRATION"];
    const isPro = (ev.entitlement_ids ?? []).includes("pro");
    if (!isPro || (!grants.includes(ev.type ?? "") && !revokes.includes(ev.type ?? ""))) {
      res.status(200).send("noop");
      return;
    }
    const active = grants.includes(ev.type!);
    await db.doc(`users/${uid}`).set(
      {
        entitlements: {
          pro: active,
          expiresAt: ev.expiration_at_ms ? Timestamp.fromMillis(ev.expiration_at_ms) : null,
          updatedAt: FieldValue.serverTimestamp(),
        },
      },
      { merge: true },
    );
    await getAuth().setCustomUserClaims(uid, { pro: active }).catch((e) => logger.warn("claims", e));
    res.status(200).send("ok");
  },
);

/** GDPR / store requirement: deleting the account removes all of the user's data. */
export const onUserDeleted = functionsV1.region("europe-west1").auth.user().onDelete(async (user) => {
  await db.recursiveDelete(db.doc(`users/${user.uid}`));
  logger.info("Deleted data for", user.uid);
});
