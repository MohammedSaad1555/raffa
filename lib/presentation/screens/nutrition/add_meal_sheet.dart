import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';

import '../../../app/theme.dart';
import '../../../core/services/remote_coach_service.dart';
import '../../../data/content/food_data.dart';
import '../../../domain/entities/enums.dart';
import '../../../domain/entities/nutrition.dart';
import '../../../domain/services/achievement_engine.dart';
import '../../providers.dart';
import '../../widgets/brand.dart';
import '../../widgets/common.dart';
import '../../../core/utils/digits.dart';

/// Logs a meal either from the built-in food list (fast, for beginners) or manually.
Future<void> showAddMealSheet(BuildContext context, DateTime day, {MealSlot? slot}) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: RC.bg,
      builder: (_) => _AddMealSheet(day: day, slot: slot),
    );

MealSlot defaultMealSlot() {
  final h = DateTime.now().hour;
  if (h < 11) return MealSlot.breakfast;
  if (h < 16) return MealSlot.lunch;
  if (h < 22) return MealSlot.dinner;
  return MealSlot.snack;
}

class _AddMealSheet extends ConsumerStatefulWidget {
  final DateTime day;
  final MealSlot? slot;
  const _AddMealSheet({required this.day, this.slot});
  @override
  ConsumerState<_AddMealSheet> createState() => _AddMealSheetState();
}

class _AddMealSheetState extends ConsumerState<_AddMealSheet> {
  late var _slot = widget.slot ?? defaultMealSlot();
  /// 0 = from the list, 1 = manual entry, 2 = AI estimate (Pro).
  var _tab = 0;
  bool get _manual => _tab == 1;
  var _aiBusy = false;
  MealEstimate? _ai;
  final _aiText = TextEditingController();
  var _query = '';
  FoodItem? _food;
  final _grams = TextEditingController();
  final _name = TextEditingController();
  final _kcal = TextEditingController();
  final _p = TextEditingController();
  final _c = TextEditingController();
  final _f = TextEditingController();
  String? _error;

  @override
  void dispose() {
    for (final c in [_grams, _name, _kcal, _p, _c, _f, _aiText]) {
      c.dispose();
    }
    super.dispose();
  }

  DateTime get _time {
    final now = DateTime.now();
    return dayKey(widget.day) == dayKey(now) ? now : DateTime(widget.day.year, widget.day.month, widget.day.day, 12);
  }

  double _num(TextEditingController c) => double.tryParse(c.text.replaceAll(',', '.')) ?? 0;

  void _save(MealEntry m) {
    ref.read(mealsProvider.notifier).add(m);
    ref.read(analyticsProvider).log('meal_logged', {'source': ['catalog', 'manual', 'ai'][_tab]});
    HapticFeedback.mediumImpact();
    Navigator.pop(context);
  }

  void _saveFood() {
    final food = _food!;
    final g = _num(_grams);
    if (g <= 0 || g > 2000) return setState(() => _error = 'أدخل كمية بين 1 و2000 غ');
    final v = food.forGrams(g);
    _save(MealEntry(
      id: const Uuid().v4(),
      name: '${food.name} (${g.round()} غ)',
      slot: _slot,
      time: _time,
      kcal: v.kcal,
      protein: v.protein,
      carbs: v.carbs,
      fat: v.fat,
    ));
  }

  void _saveManual() {
    if (_name.text.trim().isEmpty) return setState(() => _error = 'اكتب اسم الوجبة');
    final auto = (_num(_p) * 4 + _num(_c) * 4 + _num(_f) * 9).round();
    final k = int.tryParse(_kcal.text) ?? auto;
    if (k <= 0 || k > 5000) return setState(() => _error = 'أدخل السعرات أو الماكروز (حتى 5000 سعرة)');
    _save(MealEntry(
      id: const Uuid().v4(),
      name: _name.text.trim(),
      slot: _slot,
      time: _time,
      kcal: k,
      protein: _num(_p),
      carbs: _num(_c),
      fat: _num(_f),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final insets = MediaQuery.of(context).viewInsets.bottom;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 8, 20, 16 + insets),
        child: SizedBox(
          height: MediaQuery.of(context).size.height * .78,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(width: 40, height: 4, decoration: BoxDecoration(color: RC.line, borderRadius: BorderRadius.circular(4))),
              ),
              const SizedBox(height: 14),
              Text('أضف وجبة', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [for (final s in MealSlot.values) Pill(s.label, selected: _slot == s, onTap: () => setState(() => _slot = s))],
              ),
              const SizedBox(height: 12),
              SegmentedButton<int>(
                segments: const [
                  ButtonSegment(value: 0, label: Text('القائمة')),
                  ButtonSegment(value: 1, label: Text('يدوي')),
                  ButtonSegment(value: 2, label: Text('ذكاء اصطناعي'), icon: Icon(Icons.auto_awesome, size: 16)),
                ],
                selected: {_tab},
                showSelectedIcon: false,
                onSelectionChanged: (v) => setState(() {
                  _tab = v.first;
                  _error = null;
                }),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: switch (_tab) {
                  2 => _aiPane(),
                  1 => _manualForm(),
                  _ => _food == null ? _foodList() : _foodAmount(_food!),
                },
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(_error!, style: const TextStyle(color: RC.danger)),
                ),
              if (_manual || (_tab == 0 && _food != null))
                FilledButton(
                  onPressed: _manual ? _saveManual : _saveFood,
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                  child: const Text('حفظ الوجبة'),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _foodList() {
    final code = switch (_slot) {
      MealSlot.breakfast => 'b',
      MealSlot.lunch => 'l',
      MealSlot.dinner => 'd',
      MealSlot.snack => 's',
    };
    // No search: show what people usually eat at this meal. Searching covers everything.
    final foods = _query.trim().isEmpty ? kFoods.where((f) => f.fitsSlot(code)).toList() : searchFoods(_query);
    return Column(
      children: [
        TextField(
          autofocus: false,
          decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'ابحث: أرز، دجاج، تمر...'),
          onChanged: (v) => setState(() => _query = v),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: foods.isEmpty
              ? Center(
                  child: TextButton(
                    onPressed: () => setState(() {
                      _tab = 1;
                      _name.text = _query;
                    }),
                    child: const Text('غير موجود؟ أدخله يدويًا'),
                  ),
                )
              : ListView.separated(
                  itemCount: foods.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final f = foods[i];
                    final v = f.forGrams(f.servingGrams);
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(f.name),
                      subtitle: Text('${f.servingLabel} • ${v.kcal} سعرة • ب ${v.protein.round()} غ', style: const TextStyle(color: RC.dim)),
                      trailing: const Icon(Icons.add_circle_outline, color: RC.green),
                      onTap: () => setState(() {
                        _food = f;
                        _grams.text = f.servingGrams.round().toString();
                        _error = null;
                      }),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _foodAmount(FoodItem f) {
    final g = _num(_grams);
    final v = f.forGrams(g);
    Widget stat(String label, String value) => Expanded(
          child: Column(children: [Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)), Dim(label, size: 12)]),
        );
    void setPortions(double n) => setState(() => _grams.text = (f.servingGrams * n).round().toString());
    return ListView(
      children: [
        Row(
          children: [
            IconButton(onPressed: () => setState(() => _food = null), icon: const Icon(Icons.arrow_forward)),
            Expanded(child: Text(f.name, style: Theme.of(context).textTheme.titleMedium)),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final n in const [0.5, 1.0, 2.0, 3.0])
              Pill(
                n == 1 ? f.servingLabel : '${n == 0.5 ? 'نصف' : n.round()} × ${f.servingLabel}',
                selected: (f.servingGrams * n).round() == g.round(),
                onTap: () => setPortions(n),
              ),
          ],
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _grams,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [const ArabicDigitsFormatter(), FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
          decoration: const InputDecoration(labelText: 'الكمية بالغرام', suffixText: 'غ'),
          onChanged: (_) => setState(() => _error = null),
        ),
        const SizedBox(height: 16),
        RCard(
          child: Row(
            children: [
              stat('سعرة', '${v.kcal}'),
              stat('بروتين', '${v.protein.round()} غ'),
              stat('كربو', '${v.carbs.round()} غ'),
              stat('دهون', '${v.fat.round()} غ'),
            ],
          ),
        ),
        const SizedBox(height: 8),
        const Dim('قيم تقريبية. إن كان المنتج معبأً فاعتمد الملصق عبر الإدخال اليدوي.', size: 12),
      ],
    );
  }

  Widget _manualForm() {
    Widget n(TextEditingController c, String label) => Expanded(
          child: TextField(
            controller: c,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [const ArabicDigitsFormatter(), FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
            decoration: InputDecoration(labelText: label),
            onChanged: (_) => setState(() => _error = null),
          ),
        );
    final auto = (_num(_p) * 4 + _num(_c) * 4 + _num(_f) * 9).round();
    return ListView(
      children: [
        TextField(controller: _name, decoration: const InputDecoration(labelText: 'اسم الوجبة')),
        const SizedBox(height: 10),
        Row(children: [n(_p, 'بروتين غ'), const SizedBox(width: 8), n(_c, 'كربو غ'), const SizedBox(width: 8), n(_f, 'دهون غ')]),
        const SizedBox(height: 10),
        TextField(
          controller: _kcal,
          keyboardType: TextInputType.number,
          inputFormatters: [const ArabicDigitsFormatter(), FilteringTextInputFormatter.digitsOnly],
          decoration: InputDecoration(labelText: 'السعرات', hintText: auto > 0 ? 'محسوبة تلقائيًا: $auto' : null),
        ),
      ],
    );
  }

  Future<void> _estimate({ImageSource? source}) async {
    final remote = ref.read(remoteCoachProvider);
    String? image;
    if (source != null) {
      final file = await ImagePicker().pickImage(source: source, maxWidth: 1024, imageQuality: 70);
      if (file == null) return;
      image = base64Encode(await file.readAsBytes());
    } else if (_aiText.text.trim().isEmpty) {
      setState(() => _error = 'اكتب وش أكلت، مثل: صحن كبسة دجاج ولبن');
      return;
    }
    setState(() {
      _aiBusy = true;
      _ai = null;
      _error = null;
    });
    try {
      final r = await remote.estimateMeal(text: _aiText.text.trim().isEmpty ? null : _aiText.text.trim(), imageBase64: image);
      if (mounted) setState(() => _ai = r);
    } catch (_) {
      if (mounted) setState(() => _error = 'ما قدرنا نقدّر الوجبة الحين. جرّب مرة ثانية أو أدخلها يدويًا.');
    } finally {
      if (mounted) setState(() => _aiBusy = false);
    }
  }

  void _saveAi() => _save(MealEntry(
    id: const Uuid().v4(),
    name: _ai!.name,
    slot: _slot,
    time: _time,
    kcal: _ai!.kcal,
    protein: _ai!.protein,
    carbs: _ai!.carbs,
    fat: _ai!.fat,
  ));

  Widget _aiPane() {
    // No AI server connected (e.g. the personal web version): say so instead of a button that fails.
    if (!ref.watch(remoteCoachProvider).available) {
      return ListView(
        children: [
          RCard(
            child: Column(
              children: [
                const IconBox(Icons.auto_awesome_outlined, active: true, size: 52),
                const SizedBox(height: 10),
                const Text('تقدير الوجبة بالذكاء الاصطناعي', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                const SizedBox(height: 6),
                const Dim('هذي الميزة تحتاج ربط رفّاع بخادم الذكاء الاصطناعي، وما هي مفعّلة في هذي النسخة بعد. سجّل أكلك من «القائمة» أو «يدوي».', align: TextAlign.center),
              ],
            ),
          ),
        ],
      );
    }
    if (!ref.watch(isProProvider)) {
      return ListView(
        children: [
          RCard(
            child: Column(
              children: [
                const IconBox(Icons.lock_outline, active: true, size: 52),
                const SizedBox(height: 10),
                const Text('ميزة رفّاع Pro', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                const SizedBox(height: 6),
                const Dim('صوّر صحنك أو اكتب وش أكلت، ورفّاع يقدّر لك السعرات والبروتين والكربوهيدرات والدهون.', align: TextAlign.center),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () {
                    Navigator.pop(context);
                    context.push('/paywall');
                  },
                  child: const Text('جرّب Pro'),
                ),
              ],
            ),
          ),
        ],
      );
    }
    final r = _ai;
    Widget macro(String label, String v, Color c) => Expanded(
      child: Column(children: [Text(v, style: TextStyle(fontWeight: FontWeight.w700, color: c)), Dim(label, size: 12)]),
    );
    return ListView(
      children: [
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _aiBusy ? null : () => _estimate(source: ImageSource.camera),
                icon: const Icon(Icons.photo_camera_outlined, color: RC.green),
                label: const Text('صوّر وجبتك'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _aiBusy ? null : () => _estimate(source: ImageSource.gallery),
                icon: const Icon(Icons.photo_library_outlined, color: RC.green),
                label: const Text('من الصور'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _aiText,
          minLines: 2,
          maxLines: 3,
          decoration: const InputDecoration(hintText: 'أو اكتبها: صحن كبسة دجاج ولبن وتمرتين'),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: _aiBusy ? null : _estimate,
          icon: const Icon(Icons.auto_awesome, color: RC.green),
          label: const Text('قدّر لي'),
        ),
        if (_aiBusy) const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator())),
        if (r != null) ...[
          const SizedBox(height: 14),
          RCard(
            highlight: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(r.name, style: const TextStyle(fontWeight: FontWeight.w700))),
                    Text('${r.kcal} سعرة', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    macro('بروتين', '${r.protein.round()} غ', RC.green),
                    macro('كربوهيدرات', '${r.carbs.round()} غ', RC.carbs),
                    macro('دهون', '${r.fat.round()} غ', RC.fat),
                  ],
                ),
                const SizedBox(height: 8),
                const Dim('هذا تقدير، تقدر تعدّله قبل الحفظ.', size: 12),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => setState(() {
                          _tab = 1;
                          _name.text = r.name;
                          _p.text = r.protein.round().toString();
                          _c.text = r.carbs.round().toString();
                          _f.text = r.fat.round().toString();
                          _kcal.text = r.kcal.toString();
                        }),
                        child: const Text('عدّل'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: FilledButton(onPressed: _saveAi, child: const Text('حفظ'))),
                  ],
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
