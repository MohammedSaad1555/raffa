import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../data/remote/auth_repositories.dart';
import '../../providers.dart';
import '../../widgets/common.dart';
import '../../widgets/brand.dart';

String? _emailV(String? v) => (v == null || !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim())) ? 'أدخل بريدًا صحيحًا' : null;
String? _passV(String? v) => (v == null || v.length < 8) ? 'كلمة المرور 8 أحرف على الأقل' : null;

/// Shared auth layout: logo, greeting and a login/register tab switch.
class _AuthScaffold extends StatelessWidget {
  final bool register;
  final String subtitle;
  final List<Widget> children;
  const _AuthScaffold({required this.register, required this.subtitle, required this.children});
  @override
  Widget build(BuildContext context) => Scaffold(
    body: GlowBackdrop(
      center: const Alignment(0, -1.1),
      radius: .8,
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
          children: [
            const Center(child: RaffaWordmark(logo: 48, title: 26)),
            const SizedBox(height: 8),
            Center(child: Dim(subtitle, size: 15)),
            const SizedBox(height: 22),
            Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(color: RC.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: RC.line)),
              child: Row(
                children: [
                  _tab(context, 'تسجيل الدخول', !register, '/login'),
                  const SizedBox(width: 5),
                  _tab(context, 'إنشاء حساب', register, '/register'),
                ],
              ),
            ),
            const SizedBox(height: 20),
            ...children,
          ],
        ),
      ),
    ),
  );

  Widget _tab(BuildContext context, String label, bool on, String route) => Expanded(
    child: GestureDetector(
      onTap: on ? null : () => context.go(route),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: on ? RC.green : Colors.transparent, borderRadius: BorderRadius.circular(12)),
        child: Text(label, style: TextStyle(fontWeight: FontWeight.w700, color: on ? RC.onGreen : RC.soft)),
      ),
    ),
  );
}

InputDecoration _field(String hint, IconData icon, {Widget? suffix}) =>
    InputDecoration(hintText: hint, prefixIcon: Icon(icon, size: 20), suffixIcon: suffix);

/// After sign-in: bring back the user's saved profile, plan and history before routing,
/// so someone who already has an account goes straight home instead of to setup.
/// If the cloud can't be reached, sign out again rather than show an empty setup.
Future<void> _afterAuth(WidgetRef ref, String uid) async {
  ref.read(restoringProvider.notifier).state = true;
  try {
    await ref.read(subscriptionProvider).identify(uid);
    await ref.read(analyticsProvider).setUser(uid);
    await ref.read(actionsProvider).restoreIfNeeded();
  } catch (_) {
    await ref.read(authRepoProvider).signOut();
    throw const AuthFailure('سجّلنا دخولك بس ما قدرنا نجيب بياناتك المحفوظة. تأكد من الإنترنت وجرّب مرة ثانية.');
  } finally {
    ref.read(restoringProvider.notifier).state = false;
  }
}

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});
  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  bool _busy = false;
  bool _hide = true;

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      final u = await ref.read(authRepoProvider).signIn(_email.text, _pass.text);
      await _afterAuth(ref, u.uid);
      ref.read(analyticsProvider).log('login');
    } on AuthFailure catch (e) {
      if (mounted) toast(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _reset() async {
    if (_emailV(_email.text) != null) return toast(context, 'اكتب بريدك أولًا ثم اضغط «نسيت كلمة المرور».');
    try {
      await ref.read(authRepoProvider).resetPassword(_email.text);
      if (mounted) toast(context, 'أرسلنا رابط استعادة كلمة المرور إلى بريدك.');
    } on AuthFailure catch (e) {
      if (mounted) toast(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _AuthScaffold(
      register: false,
      subtitle: 'مرحبًا بك مجددًا',
      children: [
        if (ref.read(authRepoProvider) is LocalAuthRepository)
          const Padding(
            padding: EdgeInsets.only(bottom: 16),
            child: RCard(child: Dim('وضع التطوير: Firebase غير مهيأ، والبيانات تحفظ على هذا الجهاز فقط.', size: 13)),
          ),
        Form(
          key: _form,
          child: Column(
            children: [
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                textDirection: TextDirection.ltr,
                decoration: _field('البريد الإلكتروني', Icons.mail_outline),
                validator: _emailV,
                autofillHints: const [AutofillHints.email],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _pass,
                obscureText: _hide,
                textDirection: TextDirection.ltr,
                validator: _passV,
                autofillHints: const [AutofillHints.password],
                decoration: _field(
                  'كلمة المرور',
                  Icons.lock_outline,
                  suffix: IconButton(
                    icon: Icon(_hide ? Icons.visibility_off : Icons.visibility, color: RC.dim),
                    onPressed: () => setState(() => _hide = !_hide),
                  ),
                ),
                onFieldSubmitted: (_) => _submit(),
              ),
            ],
          ),
        ),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: TextButton(onPressed: _reset, child: const Text('نسيت كلمة المرور؟')),
        ),
        const SizedBox(height: 12),
        FilledButton(onPressed: _busy ? null : _submit, child: _busy ? const _Spinner() : const Text('تسجيل الدخول')),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Dim('ما عندك حساب؟'),
            TextButton(onPressed: () => context.go('/register'), child: const Text('إنشاء حساب')),
          ],
        ),
      ],
    );
  }
}

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});
  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  bool _busy = false;
  bool _agree = false;

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    if (!_agree) return toast(context, 'وافق على الشروط وسياسة الخصوصية للمتابعة.');
    setState(() => _busy = true);
    try {
      final u = await ref.read(authRepoProvider).signUp(_name.text, _email.text, _pass.text);
      await _afterAuth(ref, u.uid);
      ref.read(analyticsProvider).log('sign_up');
    } on AuthFailure catch (e) {
      if (mounted) toast(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _AuthScaffold(
      register: true,
      subtitle: 'حياك! دقيقتان وبعدها رفّاع يجهز جدولك',
      children: [
        Form(
          key: _form,
          child: Column(
            children: [
              TextFormField(
                controller: _name,
                decoration: _field('الاسم', Icons.person_outline),
                validator: (v) => (v == null || v.trim().length < 2) ? 'أدخل اسمك' : null,
                autofillHints: const [AutofillHints.name],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                textDirection: TextDirection.ltr,
                decoration: _field('البريد الإلكتروني', Icons.mail_outline),
                validator: _emailV,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _pass,
                obscureText: true,
                textDirection: TextDirection.ltr,
                decoration: _field('كلمة المرور (8 أحرف على الأقل)', Icons.lock_outline),
                validator: _passV,
                autofillHints: const [AutofillHints.newPassword],
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        CheckboxListTile(
          value: _agree,
          onChanged: (v) => setState(() => _agree = v ?? false),
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: EdgeInsets.zero,
          activeColor: RC.green,
          checkColor: RC.onGreen,
          title: const Text('أوافق على الشروط وسياسة الخصوصية', style: TextStyle(fontSize: 14)),
        ),
        const SizedBox(height: 8),
        FilledButton(onPressed: _busy ? null : _submit, child: _busy ? const _Spinner() : const Text('إنشاء الحساب')),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Dim('عندك حساب؟'),
            TextButton(onPressed: () => context.go('/login'), child: const Text('تسجيل الدخول')),
          ],
        ),
      ],
    );
  }
}

class _Spinner extends StatelessWidget {
  const _Spinner();
  @override
  Widget build(BuildContext context) =>
      const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: RC.onGreen));
}
