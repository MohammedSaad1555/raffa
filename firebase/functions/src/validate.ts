// Pure validation of the LLM output. Kept separate so it can be unit-tested without Firebase.

export interface CoachSwap { exerciseId: string; replacementId: string; reason: string; }
export interface CoachReview { headline: string; insights: string[]; swaps: CoachSwap[]; }

const clip = (s: unknown, n: number): string => (typeof s === "string" ? s.trim().slice(0, n) : "");

/** Extracts the first JSON object from model text and enforces the schema + allowed ids. */
export function parseReview(text: string, allowed: Map<string, Set<string>>): CoachReview {
  const start = text.indexOf("{");
  const end = text.lastIndexOf("}");
  if (start < 0 || end <= start) throw new Error("no json");
  const raw = JSON.parse(text.slice(start, end + 1)) as Record<string, unknown>;
  const insights = Array.isArray(raw.insights) ? raw.insights.map((i) => clip(i, 220)).filter(Boolean).slice(0, 5) : [];
  const swaps: CoachSwap[] = [];
  if (Array.isArray(raw.swaps)) {
    for (const s of raw.swaps.slice(0, 3) as Record<string, unknown>[]) {
      const from = clip(s?.exerciseId, 60);
      const to = clip(s?.replacementId, 60);
      if (allowed.get(from)?.has(to)) swaps.push({ exerciseId: from, replacementId: to, reason: clip(s?.reason, 200) });
    }
  }
  return { headline: clip(raw.headline, 120) || "مراجعتك الأسبوعية", insights, swaps };
}
