import 'package:flutter/material.dart' hide Text;
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/app_scope.dart';
import '../../core/app_strings.dart';
import '../../models/api_models.dart';
import '../../core/theme.dart';
import '../../widgets/localized_text.dart';
import '../../widgets/searchable_option_sheet.dart';

/// The Karigar Database sorts (QA 7 Dec 2026), behind their own icon.
const karigarSorts = <String, String>{
  'best_match': 'Most relevant',
  'recent': 'Recently active',
  'experience': 'Experience: High to low',
  'wage_low': 'Salary: Low to high',
  'nearest': 'Nearest first',
};

/// Picks a sort; null when dismissed.
Future<String?> showKarigarSortSheet(BuildContext context, String current) =>
    showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(
                'Sort by',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
            ),
            for (final entry in karigarSorts.entries)
              ListTile(
                dense: true,
                title: Text(entry.value),
                trailing: entry.key == current
                    ? const Icon(Icons.check, color: AppColors.primary)
                    : null,
                onTap: () => Navigator.pop(sheet, entry.key),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );

/// Keys the filter sheet owns; the rest of the search (q, sort, rejected…)
/// is left as it is.
const karigarFilterKeys = {
  'skills',
  'match_job',
  'state',
  'city',
  'radius_km',
  'experience_min',
  'experience_max',
  'wage_type',
  'wage_min',
  'wage_max',
  'languages',
  'english_level',
  'gender',
  'age_min',
  'age_max',
  'education',
  'certificate',
  'resources',
  'shifts',
  'verified',
  'available',
};

/// The Karigar Database filters (QA 7 Dec 2026): skills, matching skills,
/// state, city, distance, experience, salary with its pay mode, languages,
/// English comfort, gender, age, education, skill certificate, documents &
/// resources, shift preference. Returns the filters, with `_category` for
/// the craft chips row.
class KarigarFiltersSheet extends StatefulWidget {
  const KarigarFiltersSheet({
    super.key,
    required this.initial,
    required this.categories,
    required this.initialCategory,
    required this.matchJobs,
    required this.workerVerificationEnabled,
  });

  final Map<String, dynamic> initial;
  final List<String> categories;
  final String initialCategory;
  final List<Json> matchJobs;
  final bool workerVerificationEnabled;

  @override
  State<KarigarFiltersSheet> createState() => _KarigarFiltersSheetState();
}

class _KarigarFiltersSheetState extends State<KarigarFiltersSheet> {
  // Bundled lists, replaced by the server's when the reference loads.
  Map<String, String> wageTypes = const {
    'monthly': 'Monthly salary',
    'daily': 'Daily wage (Dihadi)',
    'piece': 'Per-piece rate',
  };
  Map<String, String> englishLevels = const {
    'none': 'No English',
    'basic': 'Basic reading & billing',
    'conversational': 'Conversational',
    'fluent': 'Fluent',
  };
  Map<String, String> resourceOptions = const {
    'aadhaar': 'Aadhaar card',
    'pan': 'PAN card',
    'bank_account': 'Bank account',
    'driving_licence': 'Driving licence',
    'smartphone': 'Smartphone',
    'bike': 'Bike',
    'bicycle': 'Cycle',
    'laptop': 'Laptop',
    'own_tools': 'Own tools',
  };
  Map<String, String> shiftOptions = const {
    'day': 'Day shift',
    'night': 'Night shift',
    'part_time': 'Part-time',
    'overtime': 'Overtime ready',
    'rotational': 'Rotational',
    'flexible': 'Flexible',
  };
  List<String> languages = const [
    'Hindi',
    'English',
    'Tamil',
    'Telugu',
    'Kannada',
    'Malayalam',
    'Marathi',
    'Bengali',
    'Gujarati',
    'Punjabi',
    'Odia',
    'Urdu',
  ];
  List<String> educationLevels = const [
    'Below 10th',
    '10th Pass',
    '12th Pass',
    'ITI / Diploma',
    'Graduate',
    'Post Graduate',
  ];
  List<String> states = const [];

  final skills = <String>{};
  final selectedLanguages = <String>{};
  final resources = <String>{};
  final shifts = <String>{};
  final minWage = TextEditingController();
  final maxWage = TextEditingController();
  String? matchJob, state, city, wageType, englishLevel, gender, education;
  String? experience, age;
  int? radiusKm;
  bool certificate = false, verifiedOnly = false, availableNow = false;

  static const experienceRanges = <String, (int?, int?)>{
    '0-1': (0, 1),
    '1-3': (1, 3),
    '3-5': (3, 5),
    '5-10': (5, 10),
    '10-': (10, null),
  };
  static const experienceLabels = {
    '0-1': 'Fresher – 1 year',
    '1-3': '1 – 3 years',
    '3-5': '3 – 5 years',
    '5-10': '5 – 10 years',
    '10-': '10+ years',
  };
  static const ageRanges = <String, (int?, int?)>{
    '18-25': (18, 25),
    '25-35': (25, 35),
    '35-45': (35, 45),
    '45-': (45, null),
  };
  static const ageLabels = {
    '18-25': '18 – 25 years',
    '25-35': '25 – 35 years',
    '35-45': '35 – 45 years',
    '45-': '45+ years',
  };

  Map<String, String> get _matchOptions => {
    '': 'Any',
    if (widget.matchJobs.isNotEmpty) 'all': 'Skills of all my live jobs',
    for (final job in widget.matchJobs)
      '${job['id']}': '${job['title']} · ${job['category']}',
  };

  List<String> get _crafts =>
      widget.categories.where((value) => value != 'All').toList();

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    Iterable<String> list(String key) => initial[key] is Iterable
        ? (initial[key] as Iterable).map((v) => '$v')
        : const [];
    skills.addAll(list('skills'));
    if (widget.initialCategory != 'All') skills.add(widget.initialCategory);
    selectedLanguages.addAll(list('languages'));
    resources.addAll(list('resources'));
    shifts.addAll(list('shifts'));
    String? text(String key) {
      final value = initial[key]?.toString();
      return value == null || value.isEmpty ? null : value;
    }

    final initialMatch = text('match_job');
    matchJob = _matchOptions.containsKey(initialMatch) ? initialMatch : null;
    state = text('state');
    city = text('city');
    wageType = text('wage_type');
    englishLevel = text('english_level');
    gender = text('gender');
    education = text('education');
    radiusKm = int.tryParse('${initial['radius_km'] ?? ''}');
    minWage.text = text('wage_min') ?? '';
    maxWage.text = text('wage_max') ?? '';
    certificate = initial['certificate'] == 1;
    verifiedOnly = initial['verified'] == 1;
    availableNow = initial['available'] == 1;
    experience = _rangeKey(
      experienceRanges,
      initial['experience_min'],
      initial['experience_max'],
    );
    age = _rangeKey(ageRanges, initial['age_min'], initial['age_max']);
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadReference());
  }

  String? _rangeKey(
    Map<String, (int?, int?)> ranges,
    Object? min,
    Object? max,
  ) {
    final low = int.tryParse('${min ?? ''}');
    final high = int.tryParse('${max ?? ''}');
    for (final entry in ranges.entries) {
      if (entry.value.$1 == low && entry.value.$2 == high) return entry.key;
    }
    return null;
  }

  Future<void> _loadReference() async {
    try {
      final reference = await AppScope.of(context).api.reference();
      if (!mounted) return;
      Map<String, String>? options(String key) {
        final raw = reference[key];
        if (raw is! List || raw.isEmpty) return null;
        return {
          for (final item in raw.whereType<Map>())
            '${item['key']}': '${item['label']}',
        };
      }

      List<String>? strings(String key) {
        final raw = reference[key];
        return raw is List && raw.isNotEmpty
            ? raw.map((v) => '$v').toList()
            : null;
      }

      setState(() {
        wageTypes = options('worker_wage_types') ?? wageTypes;
        englishLevels = options('worker_english_levels') ?? englishLevels;
        resourceOptions = options('worker_resources') ?? resourceOptions;
        shiftOptions = options('shift_options') ?? shiftOptions;
        languages = strings('spoken_languages') ?? languages;
        educationLevels = strings('education_levels') ?? educationLevels;
        states = strings('states') ?? states;
      });
    } catch (_) {
      // The bundled lists keep the sheet usable offline.
    }
  }

  @override
  void dispose() {
    minWage.dispose();
    maxWage.dispose();
    super.dispose();
  }

  void _reset() => setState(() {
    skills.clear();
    selectedLanguages.clear();
    resources.clear();
    shifts.clear();
    matchJob = state = city = wageType = englishLevel = gender = null;
    education = experience = age = null;
    radiusKm = null;
    certificate = verifiedOnly = availableNow = false;
    minWage.clear();
    maxWage.clear();
  });

  Map<String, dynamic> _result() {
    final exp = experienceRanges[experience];
    final ages = ageRanges[age];
    final low = num.tryParse(minWage.text.trim());
    final high = num.tryParse(maxWage.text.trim());
    // One craft goes back to the chips row; several are sent as a list.
    final category = skills.length == 1 ? skills.first : 'All';
    return {
      '_category': category,
      if (skills.length > 1) 'skills': skills.toList(),
      'match_job': ?matchJob,
      'state': ?state,
      'city': ?city,
      'radius_km': ?radiusKm,
      if (exp?.$1 != null) 'experience_min': exp!.$1,
      if (exp?.$2 != null) 'experience_max': exp!.$2,
      if ((low != null || high != null) && wageType != null)
        'wage_type': wageType,
      'wage_min': ?low,
      if (high != null && (low == null || high >= low)) 'wage_max': high,
      if (selectedLanguages.isNotEmpty) 'languages': selectedLanguages.toList(),
      'english_level': ?englishLevel,
      'gender': ?gender,
      if (ages?.$1 != null) 'age_min': ages!.$1,
      if (ages?.$2 != null) 'age_max': ages!.$2,
      'education': ?education,
      if (certificate) 'certificate': 1,
      if (resources.isNotEmpty) 'resources': resources.toList(),
      if (shifts.isNotEmpty) 'shifts': shifts.toList(),
      if (widget.workerVerificationEnabled && verifiedOnly) 'verified': 1,
      if (availableNow) 'available': 1,
    };
  }

  @override
  Widget build(BuildContext context) => FractionallySizedBox(
    heightFactor: .92,
    child: Container(
      decoration: BoxDecoration(
        color: context.cardSurface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 12),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.line,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(18, 14, 18, 10),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Filter karigars',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
              ),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
              children: [
                _section('Skills'),
                _chips(
                  {for (final craft in _crafts) craft: craft},
                  skills,
                  translate: false,
                ),
                _section('Matching skills'),
                _select(
                  _matchOptions[matchJob ?? ''] ?? 'Any',
                  () => _pick<String>(
                    'Matching skills',
                    _matchOptions,
                    (v) => setState(() => matchJob = v.isEmpty ? null : v),
                  ),
                ),
                if (widget.matchJobs.isEmpty)
                  _hint('Post a job to see karigars matching its skills.'),
                _section('State'),
                _select(state ?? context.tr('Any state'), _pickState),
                _section('City'),
                _select(
                  city ??
                      (state == null
                          ? context.tr('Pick a state first')
                          : context.tr('Any city')),
                  state == null ? null : _pickCity,
                ),
                _section('Distance from site'),
                _select(
                  radiusKm == null
                      ? context.tr('Any distance')
                      : context.trArgs('Within {km} km', {'km': '$radiusKm'}),
                  () => _pick<int>('Distance from site', const {
                    0: 'Any distance',
                    3: 'Within 3 km',
                    5: 'Within 5 km',
                    10: 'Within 10 km',
                    25: 'Within 25 km',
                    50: 'Within 50 km',
                  }, (v) => setState(() => radiusKm = v == 0 ? null : v)),
                ),
                _section('Experience'),
                _select(
                  context.tr(experienceLabels[experience] ?? 'Any'),
                  () => _pick<String>('Experience', {
                    '': 'Any',
                    ...experienceLabels,
                  }, (v) => setState(() => experience = v.isEmpty ? null : v)),
                ),
                _section('Salary'),
                _singleChips(
                  wageTypes,
                  wageType,
                  (v) => setState(() => wageType = v),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _WageField(
                        controller: minWage,
                        hint: wageType == 'daily'
                            ? 'Min 400'
                            : wageType == 'piece'
                            ? 'Min 5'
                            : 'Min 15000',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _WageField(
                        controller: maxWage,
                        hint: wageType == 'daily'
                            ? 'Max 900'
                            : wageType == 'piece'
                            ? 'Max 50'
                            : 'Max 30000',
                      ),
                    ),
                  ],
                ),
                _hint(
                  wageType == null
                      ? 'No pay mode picked: the range is per month (a daily wage counts × 26).'
                      : wageType == 'daily'
                      ? '₹ per day'
                      : wageType == 'piece'
                      ? '₹ per piece'
                      : '₹ per month',
                ),
                _section('Known languages'),
                _chips({
                  for (final language in languages) language: language,
                }, selectedLanguages),
                _section('English comfort'),
                _singleChips(
                  englishLevels,
                  englishLevel,
                  (v) => setState(() => englishLevel = v),
                ),
                _section('Gender'),
                _singleChips(
                  const {'male': 'Male', 'female': 'Female'},
                  gender,
                  (v) => setState(() => gender = v),
                ),
                _section('Age'),
                _select(
                  context.tr(ageLabels[age] ?? 'Any'),
                  () => _pick<String>('Age', {
                    '': 'Any',
                    ...ageLabels,
                  }, (v) => setState(() => age = v.isEmpty ? null : v)),
                ),
                _section('Education'),
                _select(
                  education == null
                      ? context.tr('Any')
                      : context.trArgs('{level} or above', {
                          'level': context.tr(education!),
                        }),
                  () => _pick<String>('Education', {
                    '': 'Any',
                    for (final level in educationLevels) level: level,
                  }, (v) => setState(() => education = v.isEmpty ? null : v)),
                ),
                const SizedBox(height: 4),
                _FilterSwitch(
                  label: 'Has a skill certificate',
                  value: certificate,
                  onChanged: (v) => setState(() => certificate = v),
                ),
                _section('Documents & resources'),
                _chips(resourceOptions, resources),
                _hint('Shows karigars who have every one you pick.'),
                _section('Shift preference'),
                _chips(shiftOptions, shifts),
                const SizedBox(height: 8),
                if (widget.workerVerificationEnabled)
                  _FilterSwitch(
                    label: 'Only KYC-verified',
                    value: verifiedOnly,
                    onChanged: (v) => setState(() => verifiedOnly = v),
                  ),
                _FilterSwitch(
                  label: 'Available now',
                  value: availableNow,
                  onChanged: (v) => setState(() => availableNow = v),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(18, 11, 18, 20),
            decoration: BoxDecoration(
              color: context.cardSurface,
              border: Border(top: BorderSide(color: AppColors.line)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _reset,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(44),
                    ),
                    child: const Text('Reset'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.pop(context, _result()),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(44),
                    ),
                    child: const Text('Apply'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Future<void> _pickState() async {
    final picked = await showSearchableOptionSheet(
      context,
      title: context.tr('State'),
      values: ['Any state', ...states],
    );
    if (picked == null || !mounted) return;
    setState(() {
      final next = picked == 'Any state' ? null : picked;
      if (next != state) city = null;
      state = next;
    });
  }

  Future<void> _pickCity() async {
    final current = state;
    if (current == null) return;
    List<String> cities;
    try {
      cities = await AppScope.of(context).api.cities(current);
    } catch (_) {
      cities = const [];
    }
    if (!mounted) return;
    final picked = await showSearchableOptionSheet(
      context,
      title: context.tr('City'),
      values: ['Any city', ...cities],
    );
    if (picked == null || !mounted) return;
    setState(() => city = picked == 'Any city' ? null : picked);
  }

  Widget _section(String text) => Padding(
    padding: const EdgeInsets.only(top: 16, bottom: 7),
    child: Text(
      text,
      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
    ),
  );

  Widget _hint(String text) => Padding(
    padding: const EdgeInsets.only(top: 6),
    child: Text(
      text,
      style: TextStyle(fontSize: 11.5, color: context.mutedText),
    ),
  );

  Widget _select(String text, VoidCallback? onTap) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(12),
    child: Container(
      height: 46,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: context.cardSurface,
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 14,
                color: onTap == null ? context.mutedText : null,
              ),
            ),
          ),
          const Icon(LucideIcons.chevronDown, size: 17),
        ],
      ),
    ),
  );

  /// Several may be picked.
  Widget _chips(
    Map<String, String> options,
    Set<String> selected, {
    bool translate = true,
  }) => Wrap(
    spacing: 6,
    runSpacing: 6,
    children: [
      for (final entry in options.entries)
        _Chip(
          label: translate ? context.tr(entry.value) : entry.value,
          selected: selected.contains(entry.key),
          onTap: () => setState(
            () => selected.contains(entry.key)
                ? selected.remove(entry.key)
                : selected.add(entry.key),
          ),
        ),
    ],
  );

  /// One at most; tapping the picked one clears it.
  Widget _singleChips(
    Map<String, String> options,
    String? value,
    ValueChanged<String?> onChanged,
  ) => Wrap(
    spacing: 6,
    runSpacing: 6,
    children: [
      for (final entry in options.entries)
        _Chip(
          label: context.tr(entry.value),
          selected: value == entry.key,
          onTap: () => onChanged(value == entry.key ? null : entry.key),
        ),
    ],
  );

  Future<void> _pick<T>(
    String title,
    Map<T, String> options,
    ValueChanged<T> onSelected,
  ) async {
    final value = await showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      builder: (sheet) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            for (final entry in options.entries)
              ListTile(
                title: Text(entry.value),
                onTap: () => Navigator.pop(sheet, entry.key),
              ),
          ],
        ),
      ),
    );
    if (value != null) onSelected(value);
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(18),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: selected ? AppColors.primary : context.cardSurface,
        border: Border.all(
          color: selected ? AppColors.primary : AppColors.line,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: selected ? Colors.white : context.mutedText,
          fontSize: 12.5,
          fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
        ),
      ),
    ),
  );
}

class _WageField extends StatelessWidget {
  const _WageField({required this.hint, required this.controller});
  final String hint;
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 46,
    child: TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      decoration: InputDecoration(
        prefixIconConstraints: const BoxConstraints(minWidth: 32),
        prefixIcon: Center(
          widthFactor: 1,
          child: Text(
            '₹',
            style: TextStyle(color: context.mutedText, fontSize: 14),
          ),
        ),
        hintText: context.tr(hint),
        contentPadding: const EdgeInsets.only(right: 13),
      ),
    ),
  );
}

class _FilterSwitch extends StatelessWidget {
  const _FilterSwitch({
    required this.label,
    required this.value,
    required this.onChanged,
  });
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 43,
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500),
          ),
        ),
        Transform.scale(
          scale: .82,
          child: Switch(
            value: value,
            onChanged: onChanged,
            activeTrackColor: AppColors.primary,
            activeThumbColor: Colors.white,
          ),
        ),
      ],
    ),
  );
}
