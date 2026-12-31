import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../data/content/sport_data.dart';
import '../../../domain/entities/enums.dart';
import '../../../domain/entities/user_profile.dart';
import '../../providers.dart';
import '../../widgets/brand.dart';
import '../../widgets/common.dart';
import '../../widgets/time_picker.dart';
import '../../../core/utils/digits.dart';

enum _Step { basics, goal, level, place, equipment, days, time, sports, limits }

class _Draft {
  String? name;
  int? age;
  Sex? sex;
  double? height;
  double? weight;
  Goal? goal;
  Level? level;
  Place? place;
  Set<Equipment> equipment = {};
  int days = 3;
  Set<int> busy = {};
  int minutes = 45;
  TimeOfDay time = const TimeOfDay(hour: 18, minute: 0);
  List<SportActivity> sports = [];
  Set<Injury> injuries = {};
  Set<Muscle> focus = {};

  _Draft();
  _Draft.from(UserProfile p) {
    name = p.displayName;
    age = p.age;
    sex = p.sex;
    height = p.heightCm;
    weight = p.weightKg;
    goal = p.goal;
    level = p.level;
    place = p.place;
    equipment = {...p.equipment};
    days = p.daysPerWeek;
    busy = {...p.busyDays};
    minutes = p.sessionMinutes;
    time = TimeOfDay(hour: p.trainingHour, minute: p.trainingMinute);
    sports = [...p.sports];
    injuries = {...p.injuries};
    focus = {...p.focus};
  }
}

/// One wizard, shown once. The equipment step exists only for non-gym places.
class SetupScreen extends ConsumerStatefulWidget {
  final bool editing;
  const SetupScreen({super.key, this.editing = false});
  @override
  ConsumerState<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends ConsumerState<SetupScreen> {
  late final _Draft d;
  int _i = 0;
  final _basicsKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    final existing = ref.read(profileProvider);
    d = existing != null ? _Draft.from(existing) : _Draft();
    d.name ??= ref.read(authRepoProvider).current?.name;
    _ageC.text = d.age?.toString() ?? '';
    _heightC.text = d.height?.toStringAsFixed(0) ?? '';
    _weightC.text = d.weight == null ? '' : _fmt(d.weight!);
  }

  // The number fields are read from their controllers (not only from onChanged), so a value
  // typed with Arabic digits, autofilled or pasted is never lost.
  final _ageC = TextEditingController();
  final _heightC = TextEditingController();
  final _weightC = TextEditingController();

  static String _fmt(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toString();

  static double? _parse(String t) => double.tryParse(normalizeDigits(t.trim()));

  void _readBasics() {
    d.age = _parse(_ageC.text)?.round();
    d.height = _parse(_heightC.text);
    d.weight = _parse(_weightC.text);
  }

  @override
  void dispose() {
    _ageC.dispose();
    _heightC.dispose();
    _weightC.dispose();
    super.dispose();
  }

  List<_Step> get _steps => [
    _Step.basics,
    _Step.goal,
    _Step.level,
    _Step.place,
    if (d.place != null && d.place != Place.gym) _Step.equipment,
    _Step.days,
    _Step.time,
    _Step.sports,
    _Step.limits,
  ];

  _Step get _step => _steps[_i];

  bool get _canNext => switch (_step) {
    _Step.basics => d.sex != null,
    _Step.goal => d.goal != null,
    _Step.level => d.level != null,
    _Step.place => d.place != null,
    _Step.equipment => true, // bodyweight-only is valid
    _Step.days => 7 - d.busy.length >= 1,
    _ => true,
  };

  Future<void> _next() async {
    if (_step == _Step.basics) {
      if (!_basicsKey.currentState!.validate()) return;
      _readBasics();
    }
    FocusScope.of(context).unfocus();
    if (_i < _steps.length - 1) {
      setState(() => _i++);
      return;
    }
    await _finish();
  }

  Future<void> _finish() async {
    try {
      await _save();
    } catch (e) {
      // Never fail silently: tell the user (and give a detail Claude can fix from a screenshot).
      if (mounted) toast(context, 'ما قدرنا نحفظ إعدادك. صوّر هذي الرسالة: $e');
    }
  }

  Future<void> _save() async {
    _readBasics();
    if (d.age == null || d.height == null || d.weight == null || d.sex == null) {
      setState(() => _i = 0);
      toast(context, 'تأكد من العمر والطول والوزن والجنس في أول خطوة.');
      return;
    }
    final p = UserProfile(
      displayName: d.name,
      age: d.age!,
      sex: d.sex!,
      heightCm: d.height!,
      weightKg: d.weight!,
      goal: d.goal!,
      level: d.level!,
      place: d.place!,
      equipment: d.place == Place.gym ? {} : d.equipment,
      daysPerWeek: d.days,
      busyDays: d.busy,
      sessionMinutes: d.minutes,
      sports: d.sports,
      injuries: d.injuries,
      focus: d.focus,
      trainingHour: d.time.hour,
      trainingMinute: d.time.minute,
      createdAt: ref.read(profileProvider)?.createdAt ?? DateTime.now(),
      // A changed goal starts the calorie learning over; otherwise keep what was learned.
      kcalAdjust: ref.read(profileProvider)?.goal == d.goal ? ref.read(profileProvider)?.kcalAdjust ?? 0 : 0,
      kcalReviewedAt: ref.read(profileProvider)?.goal == d.goal ? ref.read(profileProvider)?.kcalReviewedAt : null,
    );
    await ref.read(actionsProvider).saveProfile(p);
    if (widget.editing && mounted) context.go('/plan-review?regen=1');
  }

  @override
  Widget build(BuildContext context) {
    final steps = _steps;
    return PopScope(
      canPop: _i == 0 && widget.editing,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _i > 0) setState(() => _i--);
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                child: Row(
                  children: [
                    if (_i > 0 || widget.editing)
                      SquareButton(
                        Icons.arrow_back_ios_new,
                        label: 'رجوع',
                        onTap: () => _i > 0 ? setState(() => _i--) : (context.canPop() ? context.pop() : context.go('/profile')),
                      )
                    else
                      const SizedBox(width: 44),
                    const Expanded(
                      child: Text('إعداد حسابك', textAlign: TextAlign.center, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                    ),
                    SizedBox(width: 44, child: Dim('${_i + 1}/${steps.length}', size: 12, align: TextAlign.center)),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(48, 18, 48, 0),
                child: PhaseStepper(count: 4, current: _phase),
              ),
              Expanded(child: _content()),
            ],
          ),
        ),
      ),
    );
  }

  int get _phase => switch (_step) {
    _Step.basics => 0,
    _Step.goal || _Step.level => 1,
    _Step.place || _Step.equipment => 2,
    _ => 3,
  };

  Widget _content() {
    final steps = _steps;
    return SafeArea(
          top: false,
          child: Column(            children: [
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  transitionBuilder: (c, a) => FadeTransition(opacity: a, child: c),
                  child: ListView(key: ValueKey(_step), padding: const EdgeInsets.fromLTRB(20, 20, 20, 20), children: _body()),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                child: FilledButton(
                  onPressed: _canNext ? _next : null,
                  child: Text(_i == steps.length - 1 ? (widget.editing ? 'حفظ وإعادة بناء الجدول' : 'ابنِ جدولي') : 'التالي'),
                ),
              ),
            ],
          ),
    );
  }

  Widget _title(String t, [String? sub]) => Padding(
    padding: const EdgeInsets.only(bottom: 20),
    child: Column(
      children: [
        Text(t, textAlign: TextAlign.center, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
        if (sub != null) ...[const SizedBox(height: 6), Dim(sub, size: 14, align: TextAlign.center)],
      ],
    ),
  );

  List<Widget> _body() => switch (_step) {
    _Step.basics => _basics(),
    _Step.goal => [
      _title('ما هدفك؟', 'اختر الهدف الرئيسي لرحلتك.'),
      for (final g in const [Goal.recomp, Goal.fatLoss, Goal.muscle, Goal.strength, Goal.fitness])
        OptionTile(
          icon: switch (g) {
            Goal.muscle => Icons.fitness_center,
            Goal.fatLoss => Icons.local_fire_department_outlined,
            Goal.strength => Icons.bolt,
            Goal.fitness => Icons.favorite_border,
            Goal.recomp => Icons.auto_awesome_outlined,
          },
          title: g.label,
          subtitle: g.hint,
          selected: d.goal == g,
          onTap: () => setState(() => d.goal = g),
        ),
    ],
    _Step.level => [
      _title('ما خبرتك في التمرين؟', 'نستخدمها لاختيار التمارين والأوزان المناسبة.'),
      for (final l in Level.values)
        OptionTile(
          icon: switch (l) {
            Level.beginner => Icons.signal_cellular_alt_1_bar,
            Level.novice => Icons.signal_cellular_alt_2_bar,
            Level.intermediate => Icons.signal_cellular_alt,
            Level.advanced => Icons.military_tech_outlined,
          },
          title: l.label,
          subtitle: l.hint,
          selected: d.level == l,
          onTap: () => setState(() => d.level = l),
        ),
    ],
    _Step.place => [
      _title('أين تتمرن؟', 'اختر مكان تمرينك الأساسي.'),
      Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: RC.greenTint, borderRadius: BorderRadius.circular(16), border: Border.all(color: RC.greenEdge)),
        child: const Row(
          children: [
            Icon(Icons.fitness_center, color: RC.green),
            SizedBox(width: 12),
            Expanded(
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: 'إذا كنت تتمرن في الجيم\n', style: TextStyle(color: RC.green, fontWeight: FontWeight.w600)),
                    TextSpan(text: 'نفترض أن كل المعدات متوفرة، فما نسألك عنها.', style: TextStyle(color: RC.soft)),
                  ],
                ),
                style: TextStyle(fontSize: 13, height: 1.6),
              ),
            ),
          ],
        ),
      ),
      // «الحديقة» removed from the choices: it duplicated «مكان آخر». Old profiles that saved it still load.
      for (final p in Place.values.where((p) => p != Place.outdoor || d.place == Place.outdoor))
        OptionTile(
          icon: switch (p) {
            Place.gym => Icons.fitness_center,
            Place.home => Icons.home_outlined,
            Place.outdoor => Icons.park_outlined,
            Place.other => Icons.place_outlined,
          },
          title: p.label,
          subtitle: switch (p) {
            Place.gym => 'كل المعدات متوفرة',
            Place.home => 'أتمرن في البيت',
            Place.outdoor => 'أتمرن في الهواء الطلق',
            Place.other => 'أي مكان ثاني، وتحدد المعدات المتوفرة فيه',
          },
          selected: d.place == p,
          onTap: () => setState(() => d.place = p),
        ),
    ],
    _Step.equipment => [
      _title('المعدات المتوفرة لديك', 'اختر كل ما يتوفر لديك. بدون معدات؟ وزن الجسم يكفي للبداية.'),
      GridView.count(
        crossAxisCount: 3,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: .95,
        children: [
          for (final e in Equipment.values.where((e) => d.place == Place.other || (e != Equipment.machines && e != Equipment.cableMachine)))
            GridOption(
              icon: switch (e) {
                Equipment.dumbbells => Icons.fitness_center,
                Equipment.barbell => Icons.linear_scale,
                Equipment.bench => Icons.airline_seat_flat_outlined,
                Equipment.kettlebell => Icons.shopping_bag_outlined,
                Equipment.bands => Icons.all_inclusive,
                Equipment.pullupBar => Icons.align_vertical_top,
                Equipment.trx => Icons.sports_gymnastics,
                Equipment.cableMachine => Icons.cable,
                Equipment.machines => Icons.precision_manufacturing_outlined,
              },
              label: e.label,
              selected: d.equipment.contains(e),
              onTap: () => setState(() => d.equipment.contains(e) ? d.equipment.remove(e) : d.equipment.add(e)),
            ),
        ],
      ),
      const SizedBox(height: 12),
      const Dim('يمكنك اختيار أكثر من خيار', size: 12, align: TextAlign.center),
    ],
    _Step.days => _daysStep(),
    _Step.time => _timeStep(),
    _Step.sports => _sportsStep(),
    _Step.limits => [
      _title('هل عندك إصابة أو ألم؟', 'سنتجنب التمارين التي قد تضغط عليها. هذا لا يغني عن استشارة طبيب.'),
      Wrap(
        spacing: 8,
        runSpacing: 10,
        children: [
          Pill('لا يوجد', selected: d.injuries.isEmpty, onTap: () => setState(() => d.injuries.clear())),
          for (final i in Injury.values)
            Pill(
              i.label,
              selected: d.injuries.contains(i),
              onTap: () => setState(() => d.injuries.contains(i) ? d.injuries.remove(i) : d.injuries.add(i)),
            ),
        ],
      ),
      const SizedBox(height: 32),
      _title('عضلات تريد التركيز عليها؟', 'اختياري. سنضيف لها تمرينًا إضافيًا عند الإمكان.'),
      Wrap(
        spacing: 8,
        runSpacing: 10,
        children: [
          for (final m in Muscle.values)
            Pill(
              m.label,
              selected: d.focus.contains(m),
              onTap: () => setState(() => d.focus.contains(m) ? d.focus.remove(m) : (d.focus.length < 3 ? d.focus.add(m) : null)),
            ),
        ],
      ),
      if (d.focus.length >= 3)
        const Padding(padding: EdgeInsets.only(top: 10), child: Dim('ثلاث عضلات كحد أقصى ليبقى الجدول متوازنًا.', size: 13)),
    ],
  };

  List<Widget> _basics() => [
    _title('لنبدأ بمعلوماتك الأساسية', 'نحسب منها أوزانك المبدئية وسعراتك. ما تظهر لأحد.'),
    Form(
      key: _basicsKey,
      child: Column(
        children: [
          TextFormField(
            initialValue: d.name,
            decoration: const InputDecoration(hintText: 'الاسم (اختياري)', prefixIcon: Icon(Icons.person_outline, size: 20)),
            onChanged: (v) => d.name = v.trim().isEmpty ? null : v.trim(),
          ),
          const SizedBox(height: 12),
          _num(
            'العمر',
            'سنة',
            _ageC,
            (v) => ProfileValidator.age(_parse(v ?? '')?.round()),
            decimal: false,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _num('الطول', 'سم', _heightC, (v) => ProfileValidator.height(_parse(v ?? ''))),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _num('الوزن', 'كجم', _weightC, (v) => ProfileValidator.weight(_parse(v ?? ''))),
              ),
            ],
          ),
        ],
      ),
    ),
    const SizedBox(height: 16),
    RCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Dim('الجنس'),
          const SizedBox(height: 8),
          Row(
            children: [
              for (final s in Sex.values) ...[
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => d.sex = s),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      height: 46,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: d.sex == s ? RC.greenTint : RC.surface2,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: d.sex == s ? RC.green : RC.line, width: d.sex == s ? 1.5 : 1),
                      ),
                      child: Text(s.label, style: TextStyle(fontWeight: FontWeight.w700, color: d.sex == s ? RC.green : RC.soft)),
                    ),
                  ),
                ),
                if (s != Sex.values.last) const SizedBox(width: 10),
              ],
            ],
          ),
        ],
      ),
    ),
  ];

  Widget _num(
    String label,
    String unit,
    TextEditingController controller,
    String? Function(String?) v, {
    bool decimal = true,
  }) => TextFormField(
    controller: controller,
    keyboardType: TextInputType.numberWithOptions(decimal: decimal),
    inputFormatters: [const ArabicDigitsFormatter(), FilteringTextInputFormatter.allow(RegExp(decimal ? r'[0-9.٠-٩۰-۹٫]' : r'[0-9٠-٩۰-۹]'))],
    decoration: InputDecoration(
      hintText: label,
      suffixText: unit,
      prefixIcon: Icon(
        switch (label) {
          'العمر' => Icons.cake_outlined,
          'الطول' => Icons.straighten,
          _ => Icons.monitor_weight_outlined,
        },
        size: 20,
      ),
    ),
    validator: v,
    autovalidateMode: AutovalidateMode.onUserInteraction,
  );

  List<Widget> _daysStep() {
    final available = 7 - d.busy.length;
    return [
      _title('كم يومًا تريد أن تتمرن أسبوعيًا؟', 'للمبتدئ: 3 أيام بداية ممتازة.'),
      Wrap(
        spacing: 8,
        children: [for (var n = 2; n <= 6; n++) Pill('$n أيام', selected: d.days == n, onTap: () => setState(() => d.days = n))],
      ),
      const SizedBox(height: 32),
      _title('أيام لا تستطيع التمرين فيها', 'عمل، دراسة، التزامات عائلية...'),
      Wrap(
        spacing: 8,
        runSpacing: 10,
        children: [
          for (final day in Weekdays.order)
            Pill(
              Weekdays.name(day),
              selected: d.busy.contains(day),
              onTap: () => setState(() => d.busy.contains(day) ? d.busy.remove(day) : d.busy.add(day)),
            ),
        ],
      ),
      const SizedBox(height: 14),
      if (available < d.days) Dim('عندك $available أيام متاحة فقط، سنبني الجدول عليها.', size: 13),
    ];
  }

  List<Widget> _timeStep() => [
    _title('كم دقيقة لكل حصة؟'),
    Wrap(
      spacing: 8,
      children: [
        for (final m in [30, 45, 60, 75, 90]) Pill('$m د', selected: d.minutes == m, onTap: () => setState(() => d.minutes = m)),
      ],
    ),
    const SizedBox(height: 32),
    _title('متى تتمرن عادة؟', 'سنذكرك في هذا الوقت في أيام تمرينك.'),
    RCard(
      onTap: () async {
        final t = await pickTrainingTime(context, d.time);
        if (t != null) setState(() => d.time = t);
      },
      child: Row(
        children: [
          const Icon(Icons.schedule, color: RC.green),
          const SizedBox(width: 12),
          Text(d.time.format(context), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
          const Spacer(),
          const Dim('تغيير'),
        ],
      ),
    ),
  ];

  /// Sports grouped by name (a sport on 2 days = 2 entries with the same name).
  Map<String, List<SportActivity>> get _sportGroups {
    final m = <String, List<SportActivity>>{};
    for (final s in d.sports) {
      (m[s.name] ??= []).add(s);
    }
    return m;
  }

  List<Widget> _sportsStep() => [
    _title('تمارس رياضات ثانية؟', 'اختر الرياضة وأيامها والعضلات اللي تتعبها، ورفّاع يبعد تمارين هذي العضلات عن يومها واليوم اللي قبله.'),
    for (final g in _sportGroups.entries)
      Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: RCard(
          onTap: () => _editSport(g.key),
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
          child: Row(
            children: [
              const Icon(Icons.sports, color: RC.green),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(g.key, style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Dim(g.value.map((s) => Weekdays.name(s.weekday)).join('، '), size: 13),
                    const SizedBox(height: 2),
                    Dim(
                      g.value.first.light ? 'نشاط خفيف، ما يغيّر جدولك' : 'يتعب: ${BodyAreaL.join(g.value.first.areas)}',
                      size: 12,
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close, color: RC.dim),
                onPressed: () => setState(() => d.sports.removeWhere((s) => s.name == g.key)),
              ),
            ],
          ),
        ),
      ),
    OutlinedButton.icon(onPressed: () => _editSport(null), icon: const Icon(Icons.add), label: const Text('إضافة رياضة')),
    const SizedBox(height: 12),
    if (d.sports.isEmpty) const Dim('ما تمارس رياضة ثانية؟ اضغط «التالي».', size: 13),
  ];

  /// Add a sport, or edit the one called [existing]. Presets come with their muscles;
  /// «رياضة أخرى» lets the user type a name and pick the muscles.
  Future<void> _editSport(String? existing) async {
    final old = existing == null ? const <SportActivity>[] : d.sports.where((s) => s.name == existing).toList();
    final preset = existing == null ? null : presetNamed(existing);
    String? name = existing;
    var custom = existing != null && preset == null;
    var areas = <BodyArea>{...?old.firstOrNull?.areas};
    var met = old.firstOrNull?.met ?? kCustomSportMet;
    var light = old.firstOrNull?.light ?? false;
    final days = <int>{for (final s in old) s.weekday};
    final nameCtl = TextEditingController(text: custom ? existing : '');
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) {
          final title = Theme.of(ctx).textTheme.titleMedium;
          final ok = (name?.trim().isNotEmpty ?? false) && days.isNotEmpty && (light || areas.isNotEmpty);
          return Padding(
            padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.of(ctx).viewInsets.bottom),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('الرياضة', style: title),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final p in kSports)
                        if (p.name == existing || !d.sports.any((s) => s.name == p.name))
                          Pill(
                            p.name,
                            selected: !custom && name == p.name,
                            onTap: () => set(() {
                              custom = false;
                              name = p.name;
                              areas = {...p.areas};
                              met = p.met;
                              light = p.light;
                            }),
                          ),
                      Pill(
                        'رياضة أخرى +',
                        selected: custom,
                        onTap: () => set(() {
                          custom = true;
                          name = nameCtl.text.trim().isEmpty ? null : nameCtl.text.trim();
                          areas = {};
                          met = kCustomSportMet;
                          light = false;
                        }),
                      ),
                    ],
                  ),
                  if (custom) ...[
                    const SizedBox(height: 12),
                    TextField(
                      controller: nameCtl,
                      autofocus: existing == null,
                      decoration: const InputDecoration(labelText: 'اسم الرياضة'),
                      onChanged: (v) => set(() => name = v.trim().isEmpty ? null : v.trim()),
                    ),
                  ],
                  if (name != null) ...[
                    const SizedBox(height: 18),
                    Text('العضلات اللي تتعبها', style: title),
                    const SizedBox(height: 4),
                    Dim(
                      light ? 'نشاط خفيف، ما راح يغيّر جدولك.' : 'رفّاع يخفف تمارين هذي العضلات في يومها واليوم اللي قبله.',
                      size: 12,
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final a in BodyArea.values)
                          Pill(
                            a.label,
                            selected: areas.contains(a),
                            onTap: () => set(() {
                              areas.contains(a) ? areas.remove(a) : areas.add(a);
                              light = false;
                            }),
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 18),
                  Text('الأيام', style: title),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final w in Weekdays.order)
                        Pill(
                          Weekdays.short(w),
                          selected: days.contains(w),
                          onTap: () => set(() => days.contains(w) ? days.remove(w) : days.add(w)),
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: !ok
                          ? null
                          : () {
                              final n = name!.trim();
                              setState(() {
                                d.sports.removeWhere((s) => s.name == existing || s.name == n);
                                for (final w in Weekdays.order.where(days.contains)) {
                                  d.sports.add(SportActivity(name: n, weekday: w, areas: {...areas}, met: met, light: light));
                                }
                              });
                              Navigator.pop(ctx);
                            },
                      child: Text(existing == null ? 'إضافة' : 'حفظ'),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
