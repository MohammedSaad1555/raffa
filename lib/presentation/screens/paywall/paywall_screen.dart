import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import '../../../app/theme.dart';
import '../../providers.dart';
import '../../widgets/common.dart';

class PaywallScreen extends ConsumerStatefulWidget {
  const PaywallScreen({super.key});
  @override
  ConsumerState<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends ConsumerState<PaywallScreen> {
  List<Package> _packages = [];
  Package? _selected;
  bool _loading = true;
  bool _buying = false;

  static const _features = [
    ('تعديل تلقائي حسب جاهزيتك', 'نمت قليلًا أو متعب؟ رفّاع يخفف حصتك تلقائيًا.'),
    ('أسبوع تخفيف ذكي', 'يكتشف الإرهاق وتوقف التقدم ويجدول لك Deload.'),
    ('استبدال تلقائي للتمارين المتوقفة', 'عندما يتوقف تمرين عن التقدم يقترح بديلًا ويطبقه.'),
    ('مراجعة أسبوعية بالذكاء الاصطناعي', 'تحليل لأوزانك والتزامك ونومك ومائك مع توصيات واضحة.'),
    ('السجل والرسوم الكاملة', 'كل تاريخك بدل آخر 4 أسابيع.'),
  ];

  @override
  void initState() {
    super.initState();
    ref.read(analyticsProvider).log('paywall_view');
    ref
        .read(subscriptionProvider)
        .packages()
        .then((p) {
          if (!mounted) return;
          setState(() {
            _packages = p;
            _selected = p.where((x) => x.packageType == PackageType.annual).firstOrNull ?? p.firstOrNull;
            _loading = false;
          });
        })
        .catchError((_) {
          if (mounted) setState(() => _loading = false);
        });
  }

  Future<void> _buy() async {
    final pkg = _selected;
    if (pkg == null) return;
    setState(() => _buying = true);
    final err = await ref.read(subscriptionProvider).buy(pkg);
    if (!mounted) return;
    setState(() => _buying = false);
    if (err == null) {
      ref.read(analyticsProvider).log('purchase', {'package': pkg.identifier});
      toast(context, 'أهلًا بك في رفّاع Pro!');
      context.pop();
    } else if (err.isNotEmpty) {
      toast(context, err);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isPro = ref.watch(isProProvider);
    return Scaffold(
      appBar: AppBar(leading: const CloseButton()),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          children: [
            const Row(
              children: [
                Text('رفّاع', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w700)),
                SizedBox(width: 8),
                ProBadge(),
              ],
            ),
            const SizedBox(height: 6),
            const Dim(
              'النسخة المجانية فيها كل ما تحتاجه لتبدأ: الجدول الذكي، التمرين، تطوير الأوزان، التغذية والماء. Pro يجعل المدرب أذكى.',
            ),
            const SizedBox(height: 20),
            for (final (t, d) in _features)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.check_circle, color: RC.green, size: 22),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(t, style: const TextStyle(fontWeight: FontWeight.w600)),
                          Dim(d, size: 13),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 12),
            if (isPro)
              const RCard(highlight: true, child: Text('اشتراك Pro مفعل لديك. شكرًا لدعمك 💚'))
            else if (_loading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(color: RC.green),
                ),
              )
            else if (_packages.isEmpty)
              const RCard(child: Dim('الاشتراكات غير متاحة حاليًا. حاول لاحقًا.'))
            else ...[
              for (final p in _packages)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: RCard(
                    highlight: _selected == p,
                    onTap: () => setState(() => _selected = p),
                    child: Row(
                      children: [
                        Icon(
                          _selected == p ? Icons.radio_button_checked : Icons.radio_button_off,
                          color: _selected == p ? RC.green : RC.dim,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(switch (p.packageType) {
                                PackageType.annual => 'سنوي',
                                PackageType.monthly => 'شهري',
                                _ => p.storeProduct.title,
                              }, style: const TextStyle(fontWeight: FontWeight.w700)),
                              if (p.packageType == PackageType.annual) const Dim('الأوفر', size: 12),
                            ],
                          ),
                        ),
                        Text(p.storeProduct.priceString, style: const TextStyle(fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              FilledButton(onPressed: _buying ? null : _buy, child: Text(_buying ? 'جارِ المعالجة...' : 'اشترك الآن')),
              const SizedBox(height: 8),
              const Dim('يتجدد تلقائيًا ويمكنك الإلغاء في أي وقت من إعدادات المتجر.', size: 12, align: TextAlign.center),
            ],
            TextButton(
              onPressed: () async {
                final ok = await ref.read(subscriptionProvider).restore();
                if (context.mounted) toast(context, ok ? 'تمت الاستعادة.' : 'لا توجد مشتريات سابقة.');
              },
              child: const Text('استعادة المشتريات'),
            ),
          ],
        ),
      ),
    );
  }
}
