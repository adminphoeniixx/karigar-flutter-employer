import 'dart:async';

import '../../models/api_models.dart';
import '../../core/api/api_exception.dart';
import '../../core/app_strings.dart';
import '../dashboard/main_shell.dart' show shellTabRequest;
import '../profile/plans_screen.dart';
import '../profile/kyc_screen.dart';
import 'ai_credits_screen.dart';
import 'package:flutter/material.dart' hide Text;
import '../../widgets/localized_text.dart';
import '../../widgets/mobile_number_formatter.dart';
import 'package:latlong2/latlong.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/services.dart';
import 'package:geocoding/geocoding.dart';

import 'package:employer_kariger_app/core/app_scope.dart';
import 'package:employer_kariger_app/core/area_pin.dart';
import 'package:employer_kariger_app/core/theme.dart';
import 'package:employer_kariger_app/widgets/location_map.dart';
import 'package:employer_kariger_app/widgets/searchable_option_sheet.dart';
import 'package:employer_kariger_app/widgets/shift_editors.dart';
import 'package:employer_kariger_app/widgets/contact_email_field.dart';
import 'package:employer_kariger_app/widgets/common.dart';
import 'package:employer_kariger_app/widgets/format_toolbar.dart';
import 'package:employer_kariger_app/widgets/formatted_text.dart';

class PostJobScreen extends StatefulWidget {
  const PostJobScreen({super.key, this.job});
  final EmployerJob? job;
  @override
  State<PostJobScreen> createState() => _PostJobScreenState();
}

/// Tells the jobs list to open Drafts while the server safety check is queued.
/// Tells the jobs list which tab to open: Drafts while the server safety
/// check is queued, Active once the job is live.
enum JobPostResult { checking, live }

/// Keys the server knows, with the labels the form shows.
const _feePurposes = {
  'uniform': 'Uniform / T-shirt / bag',
  'tools': 'Tools / kit',
  'security_deposit': 'Security deposit',
  'training': 'Training fee',
  'exam': 'Exam fee',
  'documentation': 'Documentation',
  'other': 'Other',
};
const _feeReceivers = {
  'employer': 'Employer / Company',
  'contractor': 'Contractor / Agent',
  'consultancy': 'Consultancy',
  'other': 'Other',
};
const _joinChoices = {
  'asap': 'As soon as possible',
  'soon': 'Within 1–2 weeks',
  'can_wait': 'No hurry, can wait',
};
const _assetKeys = {
  'Aadhaar card': 'aadhaar',
  'PAN card': 'pan',
  'Bank account': 'bank_account',
  'Smartphone': 'smartphone',
  'Bike': 'bike',
  'Driving licence': 'driving_licence',
  'Own tools': 'own_tools',
  'ITI / training certificate': 'certificate',
};
const _weekDays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

/// "mon" from the server as the form's "Mon".
String _dayLabel(String value) => _weekDays.firstWhere(
  (day) => day.toLowerCase() == value.toLowerCase(),
  orElse: () => value,
);

String _assetLabel(String value) => _assetKeys.entries
    .firstWhere(
      (entry) => entry.value == value,
      orElse: () => MapEntry(value, value),
    )
    .key;

class _PostJobScreenState extends State<PostJobScreen> {
  /// Numbered steps joined by a line, then "Step 2 of 4 · Karigar profile".
  /// It replaced four separate bars whose labels broke over two lines and
  /// whose finished steps looked switched off.
  Widget _wizardStepper() {
    const labels = [
      'Work & pay',
      'Karigar profile',
      'Shift & interview',
      'Preview & publish',
    ];
    const subtitles = [
      'Job title, place and monthly pay',
      'Who you want to hire',
      'Timings, interview and perks',
      'Check everything, then publish',
    ];

    Widget dot(int index) {
      final done = index < _step;
      final current = index == _step;
      final canOpen = widget.job != null || index <= _step;
      return Semantics(
        button: canOpen,
        label: 'Step ${index + 1}: ${context.tr(labels[index])}',
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: canOpen ? () => setState(() => _step = index) : null,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            width: current ? 34 : 28,
            height: current ? 34 : 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: done || current ? Colors.white : const Color(0x1FFFFFFF),
              border: Border.all(
                color: done || current ? Colors.white : const Color(0x80FFFFFF),
                width: 1.5,
              ),
              boxShadow: current
                  ? const [BoxShadow(color: Color(0x40FFFFFF), spreadRadius: 4)]
                  : null,
            ),
            child: done
                ? const Icon(
                    LucideIcons.check,
                    size: 15,
                    color: AppColors.brandDark,
                  )
                : Text(
                    '${index + 1}',
                    style: TextStyle(
                      fontSize: current ? 15 : 13,
                      fontWeight: FontWeight.w700,
                      color: current
                          ? AppColors.brandDark
                          : const Color(0xE6FFFFFF),
                    ),
                  ),
          ),
        ),
      );
    }

    Widget joint(int index) => Expanded(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        height: 3,
        margin: const EdgeInsets.symmetric(horizontal: 6),
        decoration: BoxDecoration(
          color: index < _step ? Colors.white : const Color(0x40FFFFFF),
          borderRadius: BorderRadius.circular(3),
        ),
      ),
    );

    const gradient = BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [AppColors.brandDark, AppColors.gradientEnd],
      ),
    );
    // Typing, or scrolled down: one slim line. The full header took ~28% of
    // the screen and left little room for the form over the keyboard.
    if (MediaQuery.viewInsetsOf(context).bottom > 0 || _headerCollapsed) {
      return Container(
        width: double.infinity,
        decoration: gradient,
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 8),
        child: Row(
          children: [
            Expanded(
              child: Text(
                '${context.trArgs('Step {current} of {total}', {'current': '${_step + 1}', 'total': '4'})} · ${context.tr(labels[_step])}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            for (var i = 0; i < 4; i++)
              Container(
                width: i == _step ? 18 : 7,
                height: 7,
                margin: const EdgeInsets.only(left: 4),
                decoration: BoxDecoration(
                  color: i <= _step ? Colors.white : const Color(0x55FFFFFF),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      decoration: gradient,
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.trArgs('Step {current} of {total}', {
                        'current': '${_step + 1}',
                        'total': '4',
                      }).toUpperCase(),
                      style: const TextStyle(
                        color: Color(0xFFFBECE5),
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      context.tr(labels[_step]),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      context.tr(subtitles[_step]),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFFFBECE5),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (var i = 0; i < 4; i++) ...[dot(i), if (i < 3) joint(i)],
            ],
          ),
        ],
      ),
    );
  }

  bool get _emailVerified =>
      _verifiedEmail != null &&
      contactEmailController.text.trim().toLowerCase() == _verifiedEmail;

  Widget _wizardCard({Key? key, required Widget child}) => SizedBox(
    key: key,
    width: double.infinity,
    child: Card(
      child: Padding(padding: const EdgeInsets.all(16), child: child),
    ),
  );

  Widget _stepOneContent() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _wizardCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _Label('Job title', required: true),
            _JobTitlePicker(
              key: _keyFor('title'),
              controller: titleController,
              profiles: jobProfiles,
              onProfileSelected: _selectJobProfile,
              onAddOwnTitle: _addOwnTitle,
              hasError: _fieldErrors.containsKey('title'),
            ),
            if (_fieldErrors['title'] != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  _fieldErrors['title']!,
                  style: const TextStyle(color: AppColors.rose, fontSize: 12),
                ),
              ),
            const SizedBox(height: 8),
            const _Hint('Pick from the list, or add your own title.'),
            const SizedBox(height: 16),
            const _Label('Craft / category', required: true),
            _Select(
              key: _keyFor('category'),
              _otherCategorySelected
                  ? 'Other (not in the list)'
                  : category ?? 'Select a craft',
              onTap: _chooseCategory,
              errorText: _fieldErrors['category'],
            ),
            const SizedBox(height: 16),
            const _Label('How many karigars do you need?', required: true),
            SizedBox(
              key: _keyFor('openings'),
              width: 204,
              height: 52,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border.all(
                    color: _fieldErrors.containsKey('openings')
                        ? AppColors.rose
                        : AppColors.line,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    _stepperButton('−', () {
                      final n = int.tryParse(openingsController.text) ?? 1;
                      setState(
                        () => openingsController.text = '${n > 1 ? n - 1 : 1}',
                      );
                    }),
                    Expanded(
                      child: TextField(
                        controller: openingsController,
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.center,
                        decoration: InputDecoration(
                          hintText: context.tr('1'),
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                    ),
                    _stepperButton('+', () {
                      final n = int.tryParse(openingsController.text) ?? 0;
                      setState(() => openingsController.text = '${n + 1}');
                    }),
                  ],
                ),
              ),
            ),
            if (_fieldErrors['openings'] != null)
              _InlineFieldError(_fieldErrors['openings']!),
          ],
        ),
      ),
      const SizedBox(height: 14),
      _wizardCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                _HeadingIcon(LucideIcons.mapPin),
                SizedBox(width: 10),
                Text(
                  'Where is the work?',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              key: _keyFor('place'),
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _Label('State', required: true),
                      _Select(
                        state ?? 'Select state',
                        onTap: () =>
                            _choose('Select state', states, _loadCities),
                        errorText: _fieldErrors['state'],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _Label('City', required: true),
                      _Select(
                        city ??
                            (state == null
                                ? 'Pick state first'
                                : 'Select city'),
                        onTap: state == null
                            ? null
                            : () => _choose('Select city', cities, (v) {
                                if (v != city) _clearArea();
                                setState(() {
                                  city = v;
                                  selectedLocation = null;
                                  _fieldErrors.remove('city');
                                });
                                unawaited(_pinFromEnteredLocation());
                              }, citySearch: true),
                        errorText: _fieldErrors['city'],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            const _Label('Area / locality', required: true),
            _Select(
              key: _keyFor('area'),
              areaController.text.isNotEmpty
                  ? areaController.text
                  : city == null
                  ? 'Pick city first'
                  : _areasLoading
                  ? 'Loading areas…'
                  : 'Select area',
              onTap: city == null || _areasLoading ? null : _chooseArea,
              errorText: _fieldErrors['area'],
            ),
            const SizedBox(height: 14),
            const _Label('Address'),
            _Input(
              hint: 'Shop / building, street, landmark',
              controller: addressController,
              onChanged: _schedulePinFromAddress,
              onSubmitted: (_) {
                _pinFromEnteredLocation();
              },
            ),
            const SizedBox(height: 8),
            const _Hint(
              'Where the karigar comes to work. The map pin follows it.',
            ),
            const SizedBox(height: 16),
            const _Label('Pin on the map'),
            SizedBox(
              height: 220,
              child: LocationMap(
                initialLocation: selectedLocation ?? LocationMap.india,
                initialZoom: selectedLocation == null ? 4 : 14,
                hasSelection: selectedLocation != null,
                showHint: false,
                onLocationChanged: (point) =>
                    unawaited(_syncLocationFromMap(point)),
              ),
            ),
            Text(
              selectedLocation == null
                  ? (city == null
                        ? 'Pick the state and city, then tap the map on the exact spot.'
                        : 'Tap the map on the exact spot in $city.')
                  : areaController.text.trim().isEmpty
                  ? 'Pin set. Tap the map to move it.'
                  : 'Pin set at ${areaController.text.trim()}. Tap the map to move it.',
              style: TextStyle(color: context.mutedText),
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      _wizardCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                _HeadingIcon(LucideIcons.indianRupee),
                SizedBox(width: 10),
                Text(
                  'Pay',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const _Label('Monthly pay (₹)'),
            Row(
              children: [
                Expanded(
                  child: _Input(
                    key: _keyFor('wage'),
                    hint: 'From',
                    prefix: '₹ ',
                    controller: wageMinController,
                    number: true,
                    maxLength: 7,
                    errorText: _fieldErrors['wage'],
                    onChanged: (_) => _clearError('wage'),
                  ),
                ),
                // Filled in, the two boxes lost their hints and read as two
                // unrelated numbers.
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 10),
                  child: Text('to', style: TextStyle(color: context.mutedText)),
                ),
                Expanded(
                  child: _Input(
                    hint: 'To',
                    prefix: '₹ ',
                    controller: wageMaxController,
                    number: true,
                    maxLength: 7,
                    errorText: _fieldErrors['wage'],
                    onChanged: (_) => _clearError('wage'),
                  ),
                ),
              ],
            ),
            // The typed amount read back with commas: 1500 vs 15000 was
            // easy to miss in the box.
            _AmountEcho(
              low: wageMinController,
              high: wageMaxController,
              suffix: ' a month',
            ),
            const SizedBox(height: 12),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Bonus / incentive on top',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: const Text(
                'Per-piece rate, performance or festival bonus…',
              ),
              value: givesIncentive,
              onChanged: (v) => setState(() => givesIncentive = v),
            ),
            if (givesIncentive)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Divider(height: 24),
                  const _Label('Bonus amount a month (₹)', required: true),
                  Row(
                    key: _keyFor('incentive'),
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _Input(
                          hint: 'Minimum',
                          prefix: '₹ ',
                          controller: incentiveMinController,
                          number: true,
                          errorText: _fieldErrors['incentiveMin'],
                          onChanged: (_) => _clearError('incentiveMin'),
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.fromLTRB(10, 16, 10, 0),
                        child: Text(
                          'to',
                          style: TextStyle(color: context.mutedText),
                        ),
                      ),
                      Expanded(
                        child: _Input(
                          hint: 'Maximum',
                          prefix: '₹ ',
                          controller: incentiveMaxController,
                          number: true,
                          errorText: _fieldErrors['incentive'],
                          onChanged: (_) => _clearError('incentive'),
                        ),
                      ),
                    ],
                  ),
                  _AmountEcho(
                    low: incentiveMinController,
                    high: incentiveMaxController,
                    suffix: ' bonus a month',
                  ),
                  const SizedBox(height: 12),
                  const _Label('What is the bonus for?'),
                  _Input(
                    hint: 'e.g. Per-piece rate',
                    controller: incentiveTypeController,
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 8),
                  _singleChips(
                    const [
                      'Per-piece rate',
                      'Performance bonus',
                      'Festival bonus',
                      'Commission',
                    ],
                    incentiveTypeController.text,
                    // A second tap takes the tag off again.
                    (value) => setState(
                      () => incentiveTypeController.text =
                          incentiveTypeController.text == value ? '' : value,
                    ),
                  ),
                ],
              ),
            const SizedBox(height: 14),
            const Text(
              'What else do you give?',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 2),
            Text(
              'Tick each one the karigar gets besides the pay.',
              style: TextStyle(color: context.mutedText, fontSize: 12),
            ),
            for (final extra in _payExtras)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                visualDensity: VisualDensity.compact,
                value: _hasPerk(extra),
                onChanged: (_) => _togglePayExtra(extra),
                title: Text(extra, style: const TextStyle(fontSize: 14)),
              ),
          ],
        ),
      ),
      if (_showNote) const SizedBox(height: 14),
      if (_showNote)
        _wizardCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    'Note for karigars',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  SizedBox(width: 7),
                  Text(
                    '(optional)',
                    style: TextStyle(color: context.mutedText),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              FormatToolbar(
                controller: otherRequirementsController,
                maxLength: 500,
              ),
              _Input(
                hint:
                    'e.g. Must know silk embroidery. Bring your own scissors.',
                controller: otherRequirementsController,
                lines: 4,
                maxLength: 500,
                formatters: [BulletListFormatter()],
              ),
              Align(
                alignment: Alignment.centerRight,
                child: ValueListenableBuilder<TextEditingValue>(
                  valueListenable: otherRequirementsController,
                  builder: (_, value, _) => Text(
                    '${value.text.length}/500',
                    style: TextStyle(color: context.mutedText),
                  ),
                ),
              ),
            ],
          ),
        ),
    ],
  );

  Widget _stepperButton(String label, VoidCallback onTap) => Padding(
    padding: const EdgeInsets.all(4),
    child: SizedBox(
      width: 48,
      child: Material(
        color: context.brandTint,
        borderRadius: BorderRadius.circular(9),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(9),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: context.accentText(AppColors.primary),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  /// One chip style across the form (step 1's solid red); this used to be
  /// a pale pink chip with a USUAL badge, hard to tell from unselected.
  Widget _profileChoice({
    required String text,
    required bool selected,
    required VoidCallback onTap,
    bool usual = false,
  }) => _Choice(text: text, selected: selected, onTap: onTap);

  Widget _stepTwoContent() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      // An edited job shows its own saved choices, not the usual defaults.
      if (widget.job == null)
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.greenBg,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(
            '✨ Filled in with what most $_jobNoun ask. Change anything that doesn’t fit.',
            style: const TextStyle(color: AppColors.green),
          ),
        ),
      const SizedBox(height: 14),
      _wizardCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _Label('Experience'),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _profileChoice(
                  text: 'Anyone',
                  selected: experienceLevel == 'any',
                  usual: true,
                  onTap: () => setState(() => experienceLevel = 'any'),
                ),
                _profileChoice(
                  text: 'Freshers',
                  selected: experienceLevel == 'freshers',
                  onTap: () => setState(() => experienceLevel = 'freshers'),
                ),
                _profileChoice(
                  text: 'Experienced',
                  selected: experienceLevel == 'experienced',
                  onTap: () => setState(() => experienceLevel = 'experienced'),
                ),
              ],
            ),
            if (experienceLevel == 'experienced') ...[
              const SizedBox(height: 14),
              const _Label('Years of experience'),
              Row(
                key: _keyFor('experienceMin'),
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _Input(
                      hint: 'Minimum',
                      controller: experienceController,
                      number: true,
                      errorText: _fieldErrors['experienceMin'],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _Input(
                      hint: 'Maximum',
                      controller: experienceMaxController,
                      number: true,
                      errorText: _fieldErrors['experienceMax'],
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 14),
            const _Label('Who can apply'),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _profileChoice(
                  text: 'Men & women',
                  selected: (gender ?? 'both') == 'both',
                  usual: true,
                  onTap: () => setState(() => gender = 'both'),
                ),
                _profileChoice(
                  text: 'Men',
                  selected: gender == 'male',
                  onTap: () => setState(() => gender = 'male'),
                ),
                _profileChoice(
                  text: 'Women',
                  selected: gender == 'female',
                  onTap: () => setState(() => gender = 'female'),
                ),
              ],
            ),
            const SizedBox(height: 14),
            const _Label('English'),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _profileChoice(
                  text: 'Basic',
                  selected: english == 'basic',
                  usual: true,
                  onTap: () => setState(() => english = 'basic'),
                ),
                _profileChoice(
                  text: 'Good',
                  selected: english == 'good',
                  onTap: () => setState(() => english = 'good'),
                ),
                _profileChoice(
                  text: 'Fluent',
                  selected: english == 'fluent',
                  onTap: () => setState(() => english = 'fluent'),
                ),
              ],
            ),
            _Hint('Most $_jobNoun need only Basic.'),
          ],
        ),
      ),
      const SizedBox(height: 14),
      _wizardCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                _HeadingIcon(LucideIcons.locateFixed),
                SizedBox(width: 10),
                Text(
                  'Get karigars from',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _feeChoice(
              selected: reach == 'nearby',
              title: 'Nearby',
              detail: areaController.text.isEmpty
                  ? 'Karigars living close to the work. You set the range.'
                  : 'Karigars living close to ${areaController.text}. You set the range.',
              onTap: () => setState(() => reach = 'nearby'),
            ),
            const SizedBox(height: 10),
            _feeChoice(
              selected: reach == 'city',
              title: 'From a city',
              detail: 'Karigars living in the city you pick.',
              onTap: () => setState(() => reach = 'city'),
            ),
            if (reach == 'nearby') ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  const Text('Range'),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      areaController.text.isEmpty
                          ? 'within $reachKm km'
                          : 'within $reachKm km of ${areaController.text}',
                      textAlign: TextAlign.end,
                    ),
                  ),
                ],
              ),
              Slider(
                value: reachKm.toDouble(),
                min: 1,
                max: 50,
                divisions: 49,
                label: '$reachKm km',
                // TalkBack read "18%".
                semanticFormatterCallback: (v) => '${v.round()} km',
                onChanged: (v) => setState(() => reachKm = v.round()),
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '1 km',
                      style: TextStyle(color: context.mutedText, fontSize: 12),
                    ),
                    Text(
                      '50 km',
                      style: TextStyle(color: context.mutedText, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ] else ...[
              const Divider(height: 30),
              const _Label('Which city?', required: true),
              _Input(
                key: _keyFor('reachCity'),
                hint: 'Type a city name',
                controller: reachCityController,
                onChanged: _searchReachCity,
                onTap: _showReachCitySuggestions,
                errorText: _fieldErrors['reachCity'],
              ),
              if (_reachCitySearching)
                Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text(
                    'Searching…',
                    style: TextStyle(color: context.mutedText),
                  ),
                )
              else if (_reachCityMatches.isNotEmpty)
                Container(
                  margin: const EdgeInsets.only(top: 8),
                  constraints: const BoxConstraints(maxHeight: 250),
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.line),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: _reachCityMatches.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (_, index) {
                      final match = _reachCityMatches[index];
                      return ListTile(
                        dense: true,
                        title: Text('${match['city']}'),
                        trailing: Text(
                          '${match['state']}',
                          style: TextStyle(color: context.mutedText),
                        ),
                        onTap: () => _pickReachCity(match),
                      );
                    },
                  ),
                ),
              if (city != null)
                TextButton(
                  style: TextButton.styleFrom(
                    backgroundColor: context.brandTint,
                    foregroundColor: AppColors.primary,
                    shape: const StadiumBorder(),
                  ),
                  onPressed: () => setState(() {
                    reachCity = city;
                    reachState = state;
                    reachCityController.text = city!;
                  }),
                  child: Text('Same as the job: $city'),
                ),
              const _Hint(
                'Karigars living anywhere in this city see the job and get its alert.',
              ),
            ],
            const SizedBox(height: 12),
            const Text(
              'Can candidates from other cities or states also apply if they are willing to relocate to the job location?',
              style: TextStyle(fontWeight: FontWeight.w700, height: 1.35),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _profileChoice(
                  text: 'Yes, allow',
                  selected: relocationAllowed,
                  onTap: () => setState(() => relocationAllowed = true),
                ),
                _profileChoice(
                  text: 'No, local only',
                  selected: !relocationAllowed,
                  onTap: () => setState(() => relocationAllowed = false),
                ),
              ],
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      _wizardCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                _HeadingIcon(LucideIcons.sparkles),
                SizedBox(width: 10),
                Text(
                  'Skills',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _chips(skills, selectedSkills, multi: true),
            _addSkillField(),
            const _Hint(
              'Tap the skills the karigar must know, or add your own.',
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      _wizardCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _HeadingIcon(LucideIcons.graduationCap),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Qualification',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                ),
                Text('(optional)', style: TextStyle(color: context.mutedText)),
              ],
            ),
            const SizedBox(height: 4),
            _Hint(
              'Most $_jobNoun need none: leave it empty if it doesn’t matter.',
            ),
            const SizedBox(height: 10),
            _chipsWithCustom(qualificationOptions, selectedQualifications),
            const SizedBox(height: 10),
            _addOwnFilter(
              hint: 'Add another qualification',
              controller: customQualificationController,
              selected: selectedQualifications,
            ),
            const Divider(height: 30),
            Row(
              children: [
                _HeadingIcon(LucideIcons.badgeCheck),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Certification',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                ),
                Text('(optional)', style: TextStyle(color: context.mutedText)),
              ],
            ),
            const SizedBox(height: 12),
            _chipsWithCustom(_certificationChoices, selectedCertifications),
            const SizedBox(height: 10),
            _addOwnFilter(
              hint: 'Add a certificate or licence',
              controller: customCertificationController,
              selected: selectedCertifications,
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      _wizardCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _HeadingIcon(LucideIcons.listFilter),
                SizedBox(width: 10),
                Text(
                  'More filters',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                SizedBox(width: 8),
                Text('(optional)', style: TextStyle(color: context.mutedText)),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Add these only if they really matter — each one leaves some karigars out.',
              style: TextStyle(color: context.mutedText),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _filterToggle(
                  _showAgeFilter ? 'Age' : '+ Age',
                  _showAgeFilter,
                  _toggleAgeFilter,
                ),
                _filterToggle(
                  _showLanguagesFilter ? 'Languages' : '+ Languages',
                  _showLanguagesFilter,
                  _toggleLanguageFilter,
                ),
                _filterToggle(
                  _showAssetsFilter ? 'Must have' : '+ Must have',
                  _showAssetsFilter,
                  _toggleAssetsFilter,
                ),
              ],
            ),
            if (_showAgeFilter) ...[
              const SizedBox(height: 16),
              const _Label('Age'),
              Row(
                key: _keyFor('ageMin'),
                children: [
                  Expanded(
                    child: _Input(
                      hint: 'Min age (18)',
                      controller: ageMinController,
                      number: true,
                      errorText: _fieldErrors['ageMin'],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _Input(
                      hint: 'Max age (70)',
                      controller: ageMaxController,
                      number: true,
                      errorText: _fieldErrors['ageMax'],
                    ),
                  ),
                ],
              ),
            ],
            if (_showLanguagesFilter) ...[
              const Divider(height: 30),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Languages they speak',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: context.tr('Remove language filter'),
                    onPressed: _toggleLanguageFilter,
                    icon: const Icon(LucideIcons.x, size: 20),
                  ),
                ],
              ),
              _chipsWithCustom(const [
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
              ], selectedLanguages),
              const SizedBox(height: 10),
              _addOwnFilter(
                hint: 'Add another language',
                controller: customLanguageController,
                selected: selectedLanguages,
              ),
            ],
            if (_showAssetsFilter) ...[
              const Divider(height: 30),
              const Text(
                'They must have',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              _chipsWithCustom(const [
                'Aadhaar card',
                'PAN card',
                'Bank account',
                'Smartphone',
                'Bike',
                'Driving licence',
                'Own tools',
              ], selectedAssets),
              const SizedBox(height: 10),
              _addOwnFilter(
                hint: 'Add another requirement',
                controller: customAssetController,
                selected: selectedAssets,
              ),
            ],
          ],
        ),
      ),
    ],
  );

  /// The certificates that fit the craft: a Tailor job was offered a
  /// wireman licence. A driving licence is under "Must have" already.
  List<String> get _certificationChoices => certificationOptions.where((c) {
    if (selectedCertifications.contains(c)) return true;
    final name = c.toLowerCase();
    if (name.contains('driving')) return false;
    if (name.contains('wireman') || name.contains('electric')) {
      return (category ?? '').toLowerCase().contains('electric');
    }
    return true;
  }).toList();

  Widget _filterToggle(String label, bool selected, VoidCallback onTap) =>
      _Choice(text: label, selected: selected, onTap: onTap);

  void _toggleAgeFilter() => setState(() {
    _showAgeFilter = !_showAgeFilter;
    if (!_showAgeFilter) {
      ageMinController.clear();
      ageMaxController.clear();
    }
  });

  void _toggleLanguageFilter() => setState(() {
    _showLanguagesFilter = !_showLanguagesFilter;
    if (!_showLanguagesFilter) selectedLanguages.clear();
  });

  void _toggleAssetsFilter() => setState(() {
    _showAssetsFilter = !_showAssetsFilter;
    if (!_showAssetsFilter) selectedAssets.clear();
  });

  Widget _addOwnFilter({
    required String hint,
    required TextEditingController controller,
    required Set<String> selected,
  }) => Row(
    children: [
      Expanded(
        child: _Input(
          hint: hint,
          controller: controller,
          onSubmitted: (value) => _saveOwnFilter(value, controller, selected),
        ),
      ),
      const SizedBox(width: 8),
      TextButton(
        onPressed: () => _saveOwnFilter(controller.text, controller, selected),
        child: const Text('Add'),
      ),
    ],
  );

  void _saveOwnFilter(
    String value,
    TextEditingController controller,
    Set<String> selected,
  ) {
    final entered = value.trim();
    if (entered.isEmpty) return;
    final List<String> defaults;
    final int maxLength, maxItems;
    final String what;
    if (identical(controller, customLanguageController)) {
      (maxLength, maxItems, what) = (30, 15, 'languages');
      defaults = const [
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
    } else if (identical(controller, customQualificationController)) {
      (maxLength, maxItems, what) = (60, 10, 'qualifications');
      defaults = qualificationOptions;
    } else if (identical(controller, customCertificationController)) {
      (maxLength, maxItems, what) = (60, 10, 'certificates');
      defaults = certificationOptions;
    } else {
      (maxLength, maxItems, what) = (40, 15, 'requirements');
      defaults = _assetKeys.keys.toList();
    }
    final normalized = defaults.firstWhere(
      (item) => item.toLowerCase() == entered.toLowerCase(),
      orElse: () => entered,
    );
    if (normalized.length > maxLength || selected.length >= maxItems) {
      _message('Add up to $maxItems $what, with $maxLength characters each.');
      return;
    }
    setState(() {
      selected.add(normalized);
      controller.clear();
    });
  }

  Widget _addSkillField() => Padding(
    padding: const EdgeInsets.only(top: 16),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: _Input(
            hint: 'Add a skill',
            controller: customSkillController,
            onSubmitted: _saveSkill,
          ),
        ),
        const SizedBox(width: 12),
        SizedBox(
          height: 52,
          child: TextButton(
            style: TextButton.styleFrom(
              backgroundColor: context.brandTint,
              foregroundColor: AppColors.primary,
              padding: const EdgeInsets.symmetric(horizontal: 18),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () => _saveSkill(customSkillController.text),
            child: const Text(
              'Add',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ],
    ),
  );

  void _saveSkill(String value) {
    final skill = value.trim();
    if (skill.isEmpty || skill.length > 50 || selectedSkills.length >= 30) {
      return;
    }
    setState(() {
      skills = {...skills, skill}.toList();
      selectedSkills.add(skill);
      customSkillController.clear();
    });
  }

  Widget _addPerkField() => Row(
    children: [
      Expanded(
        child: _Input(
          hint: 'Add your own, e.g. ESI',
          controller: perkController,
          onSubmitted: _savePerk,
        ),
      ),
      const SizedBox(width: 8),
      TextButton(
        onPressed: () => _savePerk(perkController.text),
        child: const Text('Add'),
      ),
    ],
  );

  /// What comes with the pay, each asked on its own under Pay (29 Dec 2026)
  /// and saved with the perks. As on the website.
  static const _payExtras = [
    'Overtime pay',
    'PF',
    'ESI',
    'Travel allowance',
    'Accommodation',
  ];

  bool _isPayExtra(String perk) =>
      _payExtras.any((extra) => extra.toLowerCase() == perk.toLowerCase());

  bool _hasPerk(String perk) =>
      selectedPerks.any((item) => item.toLowerCase() == perk.toLowerCase());

  void _togglePayExtra(String extra) => setState(() {
    if (_hasPerk(extra)) {
      selectedPerks.removeWhere(
        (item) => item.toLowerCase() == extra.toLowerCase(),
      );
    } else {
      selectedPerks.add(extra);
    }
  });

  void _savePerk(String value) {
    final perk = value.trim();
    if (perk.isEmpty || perk.length > 40 || selectedPerks.length >= 15) return;
    setState(() {
      perks = {...perks, perk}.toList();
      selectedPerks.add(perk);
      perkController.clear();
    });
  }

  String get _expiryDateLabel {
    final value = expiresAt;
    if (value == null) return 'Pick a date';
    return '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}';
  }

  Future<void> _pickExpiryDate() async {
    final today = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: expiresAt == null || expiresAt!.isBefore(today)
          ? today.add(const Duration(days: 1))
          : expiresAt!,
      firstDate: DateTime(today.year, today.month, today.day + 1),
      lastDate: DateTime(today.year + 2),
    );
    if (date != null && mounted) setState(() => expiresAt = date);
  }

  String _assetBodyValue(String asset) => _assetKeys[asset] ?? asset;

  Future<void> _pickInterviewTime({required bool start}) async {
    final current = _parseTime(
      start ? interviewStartController.text : interviewEndController.text,
    );
    final selected = await _chooseTime(
      current ??
          (start
              ? const TimeOfDay(hour: 11, minute: 0)
              : const TimeOfDay(hour: 16, minute: 0)),
    );
    if (selected == null || !mounted) return;
    setState(() {
      final value = _formatTime(selected);
      if (start) {
        interviewStartController.text = value;
      } else {
        interviewEndController.text = value;
      }
    });
  }

  Widget _wizardTimeField({
    required String label,
    required TextEditingController controller,
    required VoidCallback onTap,
    String? errorText,
  }) {
    final time = _parseTime(controller.text);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Label(label),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: InputDecorator(
            decoration: InputDecoration(
              suffixIcon: const Icon(LucideIcons.clock3, size: 19),
              errorText: errorText,
              errorMaxLines: 5,
            ),
            child: Text(
              time == null ? 'Select time' : time.format(context),
              style: TextStyle(
                color: time == null
                    ? Theme.of(context).colorScheme.onSurfaceVariant
                    : Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _feeChoice({
    required bool selected,
    required String title,
    String detail = '',
    required VoidCallback onTap,
  }) => Padding(
    padding: const EdgeInsets.only(top: 10),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: selected ? context.brandTint : context.cardSurface,
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.line,
          ),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              selected ? LucideIcons.circleDot : LucideIcons.circle,
              color: selected ? AppColors.primary : AppColors.line,
              size: 25,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (detail.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      detail,
                      style: TextStyle(color: context.mutedText, height: 1.35),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _stepThreeContent() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _wizardCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                _HeadingIcon(LucideIcons.clock3),
                SizedBox(width: 10),
                Text(
                  'Working hours',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const _Label('Shifts'),
            // Several may be picked; the hours below follow the main one
            // (QA 7 Dec 2026).
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final entry in _shiftLabels.entries)
                  _Choice(
                    text: entry.value,
                    selected: shifts.contains(entry.key),
                    onTap: () => _toggleShift(entry.key),
                  ),
              ],
            ),
            if (shift == 'Day' || shift == 'Night') ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _wizardTimeField(
                      label: 'From',
                      controller: shiftStartController,
                      onTap: () => _pickTime(start: true),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _wizardTimeField(
                      label: 'To',
                      controller: shiftEndController,
                      onTap: () => _pickTime(start: false),
                    ),
                  ),
                ],
              ),
            ],
            if (shift == 'Rotational')
              RotationalShiftEditor(
                key: _keyFor('rotation'),
                times: [
                  for (final timing in rotationalTimings)
                    (_parseTime(timing.start), _parseTime(timing.end)),
                ],
                maxShifts: maxShiftTimings,
                onPick: (index, start) =>
                    _pickRotationalTime(index, start: start),
                onAdd: () =>
                    setState(() => rotationalTimings.add(_ShiftTiming('', ''))),
                onRemove: (index) =>
                    setState(() => rotationalTimings.removeAt(index)),
                errorText: _fieldErrors['rotation'],
              ),
            if (shift == 'Flexible') ...[
              const SizedBox(height: 14),
              FlexibleShiftEditor(
                key: _keyFor('workHours'),
                hoursController: workHoursController,
                period: workHoursPeriod,
                onPeriodChanged: (value) => setState(() {
                  workHoursPeriod = value;
                  _fieldErrors.remove('workHours');
                }),
                addCoreHours: addCoreHours,
                onCoreChanged: (value) => setState(() {
                  addCoreHours = value;
                  _fieldErrors.remove('coreHours');
                }),
                coreStart: coreStartTime,
                coreEnd: coreEndTime,
                onPickCore: (start) => _pickCoreTime(start: start),
                hoursError: _fieldErrors['workHours'],
                // Shown as soon as the core window outgrows the hours.
                coreError: _coreHoursError ?? _fieldErrors['coreHours'],
              ),
            ],
            const SizedBox(height: 14),
            const _Label('Working days'),
            _dayChips(workDays),
            const _Hint(
              'Give the real timings and days, or karigars may not join.',
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      _wizardCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                _HeadingIcon(LucideIcons.house),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Where will the karigar work?',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _WorkInterviewCard(
              workMode: workMode,
              workModes: workModes,
              onWorkModeChanged: (v) => setState(() => workMode = v),
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      _wizardCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                _HeadingIcon(LucideIcons.calendarDays),
                SizedBox(width: 10),
                Text(
                  'Interview',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const _Label('Interview days'),
            _dayChips(interviewDays),
            const SizedBox(height: 14),
            Row(
              key: _keyFor('interviewTime'),
              children: [
                Expanded(
                  child: _wizardTimeField(
                    label: 'From',
                    controller: interviewStartController,
                    onTap: () => _pickInterviewTime(start: true),
                    errorText: _fieldErrors['interviewTime'],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _wizardTimeField(
                    label: 'To',
                    controller: interviewEndController,
                    onTap: () => _pickInterviewTime(start: false),
                    errorText: _fieldErrors['interviewTime'],
                  ),
                ),
              ],
            ),
            if (workMode != 'remote') ...[
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: const Text('The interview is at the work address'),
                value: _interviewAtWork,
                onChanged: (value) =>
                    setState(() => _interviewAtWork = value ?? true),
              ),
              if (!_interviewAtWork)
                _Input(
                  hint: 'Office / shop address, with a landmark',
                  controller: interviewAddressController,
                ),
            ] else
              const _Hint('The interview is on a phone or video call.'),
          ],
        ),
      ),
      const SizedBox(height: 14),
      _wizardCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                _HeadingIcon(LucideIcons.gift),
                SizedBox(width: 10),
                Text(
                  'Perks',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Bonus, overtime pay, PF, ESI, travel and accommodation are asked
            // under Pay on step 1; offering them again let the two disagree.
            _chipsWithCustom(
              perks
                  .where(
                    (perk) =>
                        !_isPayExtra(perk) &&
                        (selectedPerks.contains(perk) ||
                            !const {
                              'bonus',
                              'overtime',
                            }.contains(perk.toLowerCase())),
                  )
                  .toList(),
              selectedPerks,
              hidden: _isPayExtra,
            ),
            const SizedBox(height: 10),
            _addPerkField(),
            const SizedBox(height: 18),
            const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _HeadingIcon(LucideIcons.walletCards),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Does the Karigar need to pay any fee or deposit to join?',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      height: 1.3,
                    ),
                  ),
                ),
              ],
            ),
            _feeChoice(
              selected: !requiresWorkerFee,
              title: 'No — free to join',
              detail:
                  'The job shows a “No fee” badge. Karigars trust these more.',
              onTap: () => setState(() => requiresWorkerFee = false),
            ),
            _feeChoice(
              selected: requiresWorkerFee,
              title: 'Yes — the karigar pays a fee',
              detail:
                  'For a security deposit or uniform charge. The amount shows on the job.',
              onTap: () => setState(() => requiresWorkerFee = true),
            ),
            if (requiresWorkerFee)
              Column(
                key: _keyFor('fee'),
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 10),
                  // Said before posting, not after: the employer only
                  // learned it from the "under review" dialog.
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.amberBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'Jobs that ask karigars for a fee or deposit are checked by our team before they go live, usually within a working day.',
                      style: TextStyle(color: AppColors.amber, height: 1.35),
                    ),
                  ),
                  const Divider(height: 24),
                  const _Label('Fee or deposit amount', required: true),
                  _Input(
                    hint: 'Fee amount',
                    prefix: '₹ ',
                    controller: workerFeeAmountController,
                    number: true,
                    errorText: _fieldErrors['fee'],
                    onChanged: (_) => _clearError('fee'),
                  ),
                  const SizedBox(height: 14),
                  const _Label('Why is this fee or deposit required?'),
                  _singleChips(
                    _feePurposes.values.toList(),
                    _feePurposes[workerFeePurposeController.text] ?? '',
                    (label) {
                      final key = _feePurposes.entries
                          .firstWhere((entry) => entry.value == label)
                          .key;
                      setState(() {
                        workerFeePurposeController.text =
                            workerFeePurposeController.text == key ? '' : key;
                        _fieldErrors.remove('feeNote');
                      });
                    },
                  ),
                  if (workerFeePurposeController.text == 'other') ...[
                    const SizedBox(height: 12),
                    const _Label('Explain the reason', required: true),
                    _Input(
                      hint: 'Why does the karigar have to pay this?',
                      controller: feeNoteController,
                      lines: 3,
                      maxLength: 255,
                      errorText: _fieldErrors['feeNote'],
                      onChanged: (_) => _clearError('feeNote'),
                    ),
                  ],
                  const SizedBox(height: 14),
                  const _Label(
                    'Who will receive the fee or deposit?',
                    required: true,
                  ),
                  _singleChips(
                    _feeReceivers.values.toList(),
                    _feeReceivers[feeReceiver] ?? '',
                    (label) => setState(() {
                      feeReceiver = _feeReceivers.entries
                          .firstWhere((entry) => entry.value == label)
                          .key;
                      _fieldErrors.remove('feeReceiver');
                    }),
                  ),
                  if (_fieldErrors['feeReceiver'] != null)
                    _InlineFieldError(_fieldErrors['feeReceiver']!),
                ],
              ),
          ],
        ),
      ),
    ],
  );

  String _daysText(Set<String> days) {
    const all = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
    if (all.every(days.contains)) return 'Mon–Sat';
    return days.isEmpty ? 'Not selected' : days.join(', ');
  }

  String _experienceText() {
    if (experienceLevel == 'freshers') return 'Freshers welcome';
    if (experienceLevel != 'experienced') return 'Anyone';
    final min = experienceController.text.trim();
    final max = experienceMaxController.text.trim();
    if (max.isEmpty) return '${min.isEmpty ? 1 : min}+ years';
    if ((min.isEmpty ? '0' : min) == max) {
      return yearsText(int.tryParse(max) ?? 0);
    }
    return '${min.isEmpty ? 0 : min}–$max years';
  }

  String _timeText(String value) =>
      _parseTime(value)?.format(context) ?? 'Not set';

  /// The hours of whichever shift is picked.
  String _shiftText() {
    switch (shift) {
      case 'Rotational':
        return [
          _shiftSummary,
          for (var i = 0; i < rotationalTimings.length; i++)
            if (rotationalTimings[i].start.isNotEmpty ||
                rotationalTimings[i].end.isNotEmpty)
              '${i + 1}. ${_timeText(rotationalTimings[i].start)} – ${_timeText(rotationalTimings[i].end)}',
        ].join('\n');
      case 'Flexible':
        final hours = workHoursController.text.trim();
        return [
          _shiftSummary,
          if (hours.isNotEmpty) '$hours hrs a $workHoursPeriod',
          if (addCoreHours && coreStartTime != null && coreEndTime != null)
            'Core time ${coreStartTime!.format(context)} – ${coreEndTime!.format(context)}',
        ].join('\n');
      default:
        return shiftStartController.text.isEmpty ||
                (shift != 'Day' && shift != 'Night')
            ? _shiftSummary
            : '$_shiftSummary\n${_timeText(shiftStartController.text)} – ${_timeText(shiftEndController.text)}';
    }
  }

  /// The pay as the preview shows it. A "To" below "From" is left out until
  /// the step check flags it: the preview read "₹20,000 – ₹10,000" while
  /// typing (QA 4 Dec 2026).
  String _payPreview() {
    final min = num.tryParse(wageMinController.text.trim());
    final max = num.tryParse(wageMaxController.text.trim());
    final from = _rupees(wageMinController.text);
    return max == null || min == null || max <= min
        ? '$from a month'
        : '$from – ${_rupees(wageMaxController.text)} a month';
  }

  String _bonusText() {
    final min = incentiveMinController.text.trim();
    final max = incentiveMaxController.text.trim();
    final amount = max.isEmpty
        ? 'Amount not set'
        : min.isEmpty
        ? 'Up to ${_rupees(max)} a month'
        : '${_rupees(min)} – ${_rupees(max)} a month';
    final type = incentiveTypeController.text.trim();
    return type.isEmpty ? amount : '$amount\n$type';
  }

  String _ageText() {
    final min = ageMinController.text.trim();
    final max = ageMaxController.text.trim();
    if (min.isNotEmpty && max.isNotEmpty) {
      return min == max ? yearsText(int.tryParse(max) ?? 0) : '$min–$max years';
    }
    return min.isNotEmpty
        ? '$min+ years'
        : max == '1'
        ? 'Up to 1 year'
        : 'Up to $max years';
  }

  void _editStep(int step) => setState(() => _step = step);

  Widget _previewRow(String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 9),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 116,
          child: Text(label, style: TextStyle(color: context.mutedText)),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    ),
  );

  Widget _previewSection({
    required String title,
    required int step,
    required List<Widget> rows,
  }) => _wizardCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            TextButton.icon(
              onPressed: () => _editStep(step),
              icon: const Icon(LucideIcons.pencilLine, size: 17),
              label: const Text('Edit'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ...rows,
      ],
    ),
  );

  Widget _contactChoice({
    required String value,
    required String title,
    required String detail,
    bool? selected,
    ValueChanged<String>? onChanged,
  }) {
    final isSelected = selected ?? contact == value;
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: InkWell(
        onTap: () => setState(() {
          if (onChanged != null) {
            onChanged(value);
          } else {
            contact = value;
          }
        }),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isSelected ? context.brandTint : context.cardSurface,
            border: Border.all(
              color: isSelected ? AppColors.primary : AppColors.line,
            ),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                isSelected ? LucideIcons.circleDot : LucideIcons.circle,
                color: isSelected ? AppColors.primary : AppColors.line,
                size: 25,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      detail,
                      style: TextStyle(color: context.mutedText, height: 1.35),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _matchPreview() => _wizardCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            _HeadingIcon(LucideIcons.userRoundCheck),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Karigars ready for this job',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (_matchesLoading)
          const LinearProgressIndicator()
        else ...[
          ..._matches.map(_matchRow),
          const SizedBox(height: 8),
          Text(
            _matches.isEmpty
                ? 'Once posted, matching Karigars will see this job in their feed and get an alert.'
                : 'These karigars get your job in their feed and alerts once it is live.',
            style: TextStyle(color: context.mutedText, height: 1.35),
          ),
        ],
      ],
    ),
  );

  Widget _matchRow(Json karigar) {
    final name = '${karigar['name'] ?? 'Karigar'}';
    final years = karigar['experience_years'];
    final skills = (karigar['skills'] as List? ?? const []).take(2).join(', ');
    final detail = [
      if (years is num) years == 0 ? 'Fresher' : '${yrs(years.toInt())} exp',
      if (skills.isNotEmpty) skills,
    ].join(' · ');
    final place = [
      '${karigar['distance_label'] ?? ''}',
      '${karigar['location_label'] ?? ''}',
    ].where((part) => part.isNotEmpty).join(' · ');
    final initials = name
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part[0].toUpperCase())
        .join();
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
        ),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: context.brandTint,
            child: Text(
              initials,
              style: TextStyle(
                color: context.accentText(AppColors.primary),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (detail.isNotEmpty)
                  Text(detail, style: TextStyle(color: context.mutedText)),
                if (place.isNotEmpty)
                  Text(
                    place,
                    style: TextStyle(color: context.mutedText, fontSize: 12),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Asked each time the preview opens; a job that says too little, or a
  /// failed request, shows the card without names.
  Future<void> _loadMatches() async {
    final query = <String, dynamic>{
      'category': ?category,
      'skills': selectedSkills.toList(),
      'latitude': ?selectedLocation?.latitude,
      'longitude': ?selectedLocation?.longitude,
      'city': ?city,
      'reach': reach,
      if (reach == 'nearby') 'reach_km': reachKm,
      if (reach == 'city') 'reach_city': ?reachCity,
      if (reach == 'city') 'reach_state': ?reachState,
      'gender': ?gender,
      'experience_level': switch (experienceLevel) {
        'freshers' => 'fresher',
        'experienced' => 'experienced',
        _ => 'any',
      },
      if (experienceLevel == 'experienced')
        'experience_min': ?int.tryParse(experienceController.text.trim()),
    };
    setState(() => _matchesLoading = true);
    try {
      final response = await AppScope.of(context).api.matchingKarigars(query);
      if (!mounted) return;
      setState(
        () => _matches = (response['karigars'] as List? ?? const [])
            .whereType<Map>()
            .map((item) => Json.from(item))
            .toList(),
      );
    } catch (_) {
      if (mounted) setState(() => _matches = const []);
    } finally {
      if (mounted) setState(() => _matchesLoading = false);
    }
  }

  Widget _stepFourContent() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: EdgeInsets.only(bottom: 12),
        child: Text(
          'This is how karigars will see your job. Tap Edit to change a part.',
          style: TextStyle(color: context.mutedText, height: 1.35),
        ),
      ),
      _wizardCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              titleController.text.trim().isEmpty
                  ? 'Your job title'
                  : titleController.text.trim(),
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 3),
            if (AppScope.maybeOf(
                  context,
                )?.profile.profile?.companyName.trim().isNotEmpty ==
                true)
              Text(
                AppScope.of(context).profile.profile!.companyName,
                style: TextStyle(color: context.mutedText),
              ),
            Text(
              [
                if (areaController.text.isNotEmpty) areaController.text,
                ?city,
                ?state,
              ].join(', '),
              style: TextStyle(color: context.mutedText),
            ),
            const SizedBox(height: 12),
            BrandChip(category ?? 'Other'),
            const SizedBox(height: 14),
            Text(
              wageMinController.text.isEmpty ? 'Pay not shown' : _payPreview(),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 7),
            Text(
              '${openingsController.text.isEmpty ? 1 : openingsController.text} opening${openingsController.text == '1' ? '' : 's'} · $_shiftSummary',
              style: TextStyle(color: context.mutedText),
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      // The description sits here, after every other detail: it was at the
      // bottom of "Shift & interview", away from the work, and "Write with
      // AI" now drafts from all of it (timings, pay, fee).
      _wizardCard(
        key: _keyFor('description'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: _Label('Job description', required: true),
                ),
                SegmentedButton<String>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: 'en', label: Text('English')),
                    ButtonSegment(value: 'hi', label: Text('हिंदी')),
                  ],
                  selected: {aiLanguage},
                  onSelectionChanged: (value) =>
                      setState(() => aiLanguage = value.first),
                ),
              ],
            ),
            const SizedBox(height: 8),
            FormatToolbar(controller: descriptionController),
            _Input(
              hint:
                  'What the work is, what the karigar must know, anything they should bring…',
              controller: descriptionController,
              formatters: [BulletListFormatter()],
              lines: 5,
              errorText: _fieldErrors['description'],
              onChanged: (_) => _clearError('description'),
            ),
            TextButton.icon(
              onPressed: suggesting ? null : _suggestDescription,
              icon: suggesting
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(LucideIcons.sparkles, size: 16),
              label: Text(
                suggesting
                    ? 'Writing from your details… (about 10 s)'
                    : descriptionController.text.trim().isEmpty
                    ? 'Write with AI'
                    : 'Write again with AI',
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      _previewSection(
        title: 'Work & pay',
        step: 0,
        rows: [
          _previewRow(
            'Job title',
            titleController.text.trim().isEmpty
                ? 'Not set'
                : titleController.text.trim(),
          ),
          // "Other (not in the list)" sends no category; the preview card
          // above already says "Other", so did this row.
          _previewRow(
            'Craft',
            category ?? (_otherCategorySelected ? 'Other' : 'Not selected'),
          ),
          _previewRow(
            'Openings',
            openingsController.text.isEmpty ? '1' : openingsController.text,
          ),
          _previewRow('State', state ?? 'Not selected'),
          _previewRow('City', city ?? 'Not selected'),
          _previewRow(
            'Area',
            areaController.text.isEmpty ? 'Not selected' : areaController.text,
          ),
          if (addressController.text.trim().isNotEmpty)
            _previewRow('Address', addressController.text.trim()),
          _previewRow('Map pin', selectedLocation == null ? 'Not set' : 'Set'),
          _previewRow(
            'Pay',
            wageMinController.text.isEmpty ? 'Not shown' : _payPreview(),
          ),
          _previewRow('Bonus', givesIncentive ? _bonusText() : 'No'),
          if (otherRequirementsController.text.trim().isNotEmpty)
            _previewRow(
              'Note',
              FormattedTextParser.plain(otherRequirementsController.text),
            ),
        ],
      ),
      const SizedBox(height: 14),
      _previewSection(
        title: 'Karigar profile',
        step: 1,
        rows: [
          _previewRow('Experience', _experienceText()),
          _previewRow(
            'Who can apply',
            gender == 'male'
                ? 'Men'
                : gender == 'female'
                ? 'Women'
                : 'Men & women',
          ),
          _previewRow(
            'English',
            english[0].toUpperCase() + english.substring(1),
          ),
          _previewRow(
            'Karigars from',
            reach == 'nearby'
                ? 'Within $reachKm km${areaController.text.isEmpty ? '' : ' of ${areaController.text}'}'
                : 'Anywhere in ${reachCity ?? city ?? 'your city'}',
          ),
          _previewRow(
            'Relocating',
            relocationAllowed ? 'Can apply' : 'Local only',
          ),
          if (selectedSkills.isNotEmpty)
            _previewRow('Skills', selectedSkills.join(', ')),
          if (selectedQualifications.isNotEmpty)
            _previewRow('Qualification', selectedQualifications.join(', ')),
          if (selectedCertifications.isNotEmpty)
            _previewRow('Certification', selectedCertifications.join(', ')),
          if (ageMinController.text.trim().isNotEmpty ||
              ageMaxController.text.trim().isNotEmpty)
            _previewRow('Age', _ageText()),
          if (selectedLanguages.isNotEmpty)
            _previewRow('Languages', selectedLanguages.join(', ')),
          if (selectedAssets.isNotEmpty)
            _previewRow('Must have', selectedAssets.join(', ')),
        ],
      ),
      const SizedBox(height: 14),
      _previewSection(
        title: 'Shift & interview',
        step: 2,
        rows: [
          _previewRow('Shift', _shiftText()),
          _previewRow('Working days', _daysText(workDays)),
          _previewRow(
            'Work place',
            workMode == 'remote'
                ? 'Work from home'
                : workMode == 'both'
                ? 'Site & home'
                : 'At workplace / Site',
          ),
          _previewRow(
            'Interview',
            '${_daysText(interviewDays)}${interviewStartController.text.isEmpty ? '' : '\n${_timeText(interviewStartController.text)} – ${_timeText(interviewEndController.text)}'}',
          ),
          if (workMode != 'remote')
            _previewRow(
              'Interview at',
              _interviewAtWork || interviewAddressController.text.trim().isEmpty
                  ? 'The work address'
                  : interviewAddressController.text.trim(),
            ),
          if (selectedPerks.isNotEmpty)
            _previewRow('Perks', selectedPerks.join(', ')),
          _previewRow(
            'Fee from karigar',
            !requiresWorkerFee
                ? 'No fee — free to join'
                : workerFeeAmountController.text.trim().isEmpty
                ? 'Amount not set'
                : _rupees(workerFeeAmountController.text),
          ),
          if (requiresWorkerFee &&
              _feePurposes[workerFeePurposeController.text] != null)
            _previewRow(
              'Fee reason',
              workerFeePurposeController.text == 'other'
                  ? feeNoteController.text.trim()
                  : _feePurposes[workerFeePurposeController.text]!,
            ),
          if (requiresWorkerFee && _feeReceivers[feeReceiver] != null)
            _previewRow('Fee paid to', _feeReceivers[feeReceiver]!),
        ],
      ),
      const SizedBox(height: 14),
      _wizardCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                _HeadingIcon(LucideIcons.phone),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'How should karigars reach you?',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            _contactChoice(
              value: 'Apply in the app',
              title: 'Apply in the app',
              detail: 'Karigars apply here; you check them in Applicants.',
            ),
            _contactChoice(
              value: 'Call me directly',
              title: 'Call me directly',
              detail: 'Your number shows on the job. Karigars call you.',
            ),
            _contactChoice(
              value: 'Both',
              title: 'Both',
              detail: 'Karigars can apply in the app or call you.',
            ),
          ],
        ),
      ),
      // Apply in the app shows no contact: the sign-up details stand, so
      // the employer is not asked for them (tester, 2 Dec).
      if (contact != 'Apply in the app') ...[
        const SizedBox(height: 14),
        _wizardCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  _HeadingIcon(LucideIcons.userRound),
                  SizedBox(width: 10),
                  Text(
                    'Contact person',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const _Label('Name', required: true),
              _Input(
                key: _keyFor('contactName'),
                hint: 'e.g. Ramesh Kumar',
                controller: contactNameController,
                errorText: _fieldErrors['contactName'],
                onChanged: (_) => _clearError('contactName'),
              ),
              const SizedBox(height: 12),
              const _Label('Designation', required: true),
              _Input(
                key: _keyFor('designation'),
                hint: 'e.g. Supervisor',
                controller: contactDesignationController,
                errorText: _fieldErrors['designation'],
                onChanged: (_) =>
                    setState(() => _fieldErrors.remove('designation')),
              ),
              const SizedBox(height: 8),
              _singleChips(
                const ['Owner', 'Manager', 'Supervisor', 'HR'],
                contactDesignationController.text,
                (value) => setState(() {
                  contactDesignationController.text = value;
                  _fieldErrors.remove('designation');
                }),
              ),
              const SizedBox(height: 12),
              _Label(
                contact == 'Apply in the app'
                    ? 'Contact number'
                    : 'Number karigars will call',
                required: true,
              ),
              _Input(
                key: _keyFor('phone'),
                hint: '98765 43210',
                controller: contactPhoneController,
                number: true,
                formatters: const [MobileNumberFormatter()],
                errorText: _fieldErrors['phone'],
                onChanged: (_) => _clearError('phone'),
              ),
              const SizedBox(height: 12),
              const _Label('Company name', required: true),
              _Input(
                key: _keyFor('company'),
                hint: 'e.g. Sri Sai Textiles',
                controller: contactCompanyController,
                errorText: _fieldErrors['company'],
                onChanged: (_) => _clearError('company'),
              ),
              const SizedBox(height: 12),
              const _Label('Email', required: true),
              ContactEmailField(
                key: _keyFor('email'),
                controller: contactEmailController,
                verifiedEmail: _verifiedEmail,
                errorText: _fieldErrors['email'],
                onVerified: (email) => setState(() {
                  _verifiedEmail = email;
                  _fieldErrors.remove('email');
                }),
              ),
              const SizedBox(height: 12),
              const _Label('Company’s complete address', required: true),
              _Input(
                key: _keyFor('companyAddress'),
                hint: 'Building, street, area, city and PIN code',
                controller: contactAddressController,
                lines: 3,
                errorText: _fieldErrors['companyAddress'],
                onChanged: (_) => _clearError('companyAddress'),
              ),
              if (_savedCompany != null)
                TextButton.icon(
                  onPressed: _useBusinessProfile,
                  icon: const Icon(LucideIcons.building2, size: 16),
                  label: const Text('Fill from my business profile'),
                ),
              const _Hint(
                'The company or office address: it can be different from where the work is. These contact details show on the job post.',
              ),
            ],
          ),
        ),
      ],
      const SizedBox(height: 14),
      _wizardCard(
        key: _keyFor('joining'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _HeadingIcon(LucideIcons.calendarClock),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'When do you need the candidate to join?',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      height: 1.3,
                    ),
                  ),
                ),
              ],
            ),
            for (final choice in _joinChoices.entries)
              _feeChoice(
                selected: hiringUrgency == choice.key,
                title: choice.value,
                onTap: () => setState(() {
                  hiringUrgency = choice.key;
                  _fieldErrors.remove('joining');
                }),
              ),
            if (_fieldErrors['joining'] != null)
              _InlineFieldError(_fieldErrors['joining']!),
          ],
        ),
      ),
      const SizedBox(height: 14),
      _wizardCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _Label('Job stays live till'),
            InkWell(
              onTap: _pickExpiryDate,
              borderRadius: BorderRadius.circular(12),
              child: InputDecorator(
                decoration: const InputDecoration(
                  suffixIcon: Icon(LucideIcons.calendarDays, size: 19),
                ),
                child: Text(_expiryDateLabel),
              ),
            ),
            const _Hint('You can close it earlier from My Jobs.'),
          ],
        ),
      ),
      const SizedBox(height: 14),
      _AiHelpCard(
        shortlistEnabled: aiShortlistEnabled,
        callEnabled: aiCallEnabled,
        shortlistAvailable: aiShortlistAvailable,
        callAvailable: aiCallAvailable,
        creditsEnabled: aiCreditsEnabled,
        creditsCanEnable: aiCreditsCanEnable,
        creditsBalance: aiCreditsBalance,
        creditsMinForJob: aiCreditsMinForJob,
        onRecharge: _rechargeAndRefresh,
        onShortlistChanged: aiShortlistAvailable
            ? (v) => setState(() => aiShortlistEnabled = v)
            : null,
        onCallChanged: aiCallAvailable && aiShortlistEnabled
            ? (v) => setState(() => aiCallEnabled = v)
            : null,
      ),
      const SizedBox(height: 14),
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.amberBg,
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Text(
          '⚠ Never ask a karigar for money that is not written on this job. Jobs that do are taken down.',
          style: TextStyle(color: AppColors.amber),
        ),
      ),
      const SizedBox(height: 14),
      _matchPreview(),
    ],
  );

  int _step = 0;
  int _shownStep = 0;
  bool _headerCollapsed = false;

  /// A new job follows the plan's live days (form options); 30 until they
  /// arrive. An edited job keeps its own date.
  DateTime? expiresAt = DateTime.now().add(const Duration(days: 30));

  /// Only for a job saved with a note before it moved into the description.
  bool _showNote = false;
  String experienceLevel = 'any';
  String english = 'basic';
  String reach = 'city';
  int reachKm = 10;
  String? reachCity;
  String? reachState;
  bool relocationAllowed = false;
  bool _showAgeFilter = false;
  bool _showLanguagesFilter = false;
  bool _showAssetsFilter = false;
  bool _interviewAtWork = true;
  bool givesIncentive = false;

  /// Asked, not assumed: it used to save "No hurry" without a choice.
  String? hiringUrgency;
  final selectedLanguages = <String>{};
  final selectedAssets = <String>{};
  final workDays = <String>{'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'};
  final interviewDays = <String>{'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'};
  final selectedSkills = <String>{};
  final _suggestedSkills = <String>{};
  String liveStatus = 'active';
  bool get editingDraft =>
      widget.job?.isDraft == true || widget.job?.status == 'draft';
  bool get canDraft => widget.job == null || editingDraft;
  final selectedPerks = <String>{};
  final selectedQualifications = <String>{};
  final selectedCertifications = <String>{};
  List<String> qualificationOptions = const [
    'Not required',
    '5th pass',
    '8th pass',
    '10th pass',
    '12th pass',
    'ITI',
    'Diploma',
    'Graduate',
  ];
  List<String> certificationOptions = const [
    'ITI trade certificate',
    'Skill India (PMKVY) certificate',
    'NSQF certificate',
    'Apprenticeship certificate',
    'Wireman / electrician licence',
    'Safety training certificate',
    'Driving licence',
    'Police verification',
  ];

  /// The areas of [_areasFor] ("state/city").
  List<Json> _areas = const [];
  String? _areasFor;
  bool _areasLoading = false;

  /// The picked area's own point, when the list has one.
  LatLng? _areaPoint;
  String? feeReceiver;
  String? _verifiedEmail;
  List<Json> _matches = const [];
  bool _matchesLoading = false;
  final incentiveMinController = TextEditingController();
  final feeNoteController = TextEditingController();
  final contactCompanyController = TextEditingController();
  final contactEmailController = TextEditingController();
  final contactAddressController = TextEditingController();
  final customQualificationController = TextEditingController();
  final customCertificationController = TextEditingController();
  String shift = 'Day';

  /// Every shift the job offers (QA 7 Dec 2026), as the server's codes.
  /// `shift` above is the one the hours belong to, picked from these by
  /// [_shiftPriority].
  final Set<String> shifts = {'day'};
  static const _shiftLabels = {
    'day': 'Day shift',
    'night': 'Night shift',
    'part_time': 'Part-time',
    'overtime': 'Overtime ready',
    'rotational': 'Rotational',
    'flexible': 'Flexible',
  };
  static const _shiftPriority = [
    'rotational',
    'day',
    'night',
    'flexible',
    'part_time',
    'overtime',
  ];
  static const _shiftNames = {
    'day': 'Day',
    'night': 'Night',
    'rotational': 'Rotational',
    'flexible': 'Flexible',
    'part_time': 'Part-time',
    'overtime': 'Overtime',
  };

  /// The server code of [shift].
  String get _shiftCode => _shiftNames.entries
      .firstWhere(
        (entry) => entry.value == shift,
        orElse: () => const MapEntry('day', 'Day'),
      )
      .key;

  /// Turn one shift on or off; at least one stays picked.
  void _toggleShift(String code) {
    if (shifts.contains(code) && shifts.length == 1) return;
    setState(() {
      shifts.contains(code) ? shifts.remove(code) : shifts.add(code);
    });
    final primary = _shiftPriority.firstWhere(shifts.contains);
    final name = _shiftNames[primary]!;
    if (name != shift) _changeShift(name);
  }

  /// "Day shift · Overtime ready".
  String get _shiftSummary => [
    for (final code in _shiftLabels.keys)
      if (shifts.contains(code)) context.tr(_shiftLabels[code]!),
  ].join(' · ');
  String? gender;
  List<Map<String, String>> genderOptions = const [
    {'value': 'male', 'label': 'Male'},
    {'value': 'female', 'label': 'Female'},
    {'value': 'both', 'label': 'Male & female'},
  ];
  Map<String, _ShiftDefault> shiftDefaults = const {
    'day': _ShiftDefault('09:00', '18:00'),
    'night': _ShiftDefault('21:00', '06:00'),
  };
  final rotationalTimings = <_ShiftTiming>[];
  int maxShiftTimings = 6;
  bool _shiftTimesTouched = false;
  final workHoursController = TextEditingController();
  String workHoursPeriod = 'day';
  bool addCoreHours = false;
  TimeOfDay? coreStartTime;
  TimeOfDay? coreEndTime;
  String contact = 'Both';
  String wageType = 'monthly';
  String workMode = 'on_site';
  String aiLanguage = 'en';
  String? category;
  String? state;
  String? city;
  String? contactPhoneError;
  List<String> formErrors = const [];

  /// Set when the summary came from the step check: it then lists the field
  /// errors still open, so a fixed field drops out of it too.
  bool _summaryFollowsFields = false;

  List<String> get _summaryErrors =>
      _summaryFollowsFields ? _fieldErrors.values.toSet().toList() : formErrors;
  final Map<String, String> _fieldErrors = {};
  Timer? _errorBannerTimer;
  bool loading = false;
  bool referenceLoading = true;
  bool suggesting = false;
  bool aiShortlistEnabled = true;
  bool aiCallEnabled = true;
  bool aiShortlistAvailable = true;
  bool aiCallAvailable = true;
  bool aiCreditsEnabled = true;
  bool aiCreditsCanEnable = true;
  int aiCreditsBalance = 0;
  int aiCreditsMinForJob = 10;
  bool _referenceLoaded = false;
  bool _categoryWasSuggested = false;
  bool _otherCategorySelected = false;
  bool _applyingTitleProfile = false;
  bool _skillsCameFromSuggestion = false;
  List<_JobProfile> jobProfiles = const [];
  List<String> categories = const [];
  List<String> skills = const [
    'Pipe Fitting',
    'Waterproofing',
    'Drainage',
    'Testing',
  ];
  Map<String, List<String>> categorySkills = const {};
  List<String> perks = const [
    'Food',
    'Accommodation',
    'Travel allowance',
    'Bonus',
    'Overtime pay',
    'Weekly off',
  ];
  LatLng? selectedLocation;
  List<String> states = const [];
  List<String> cities = const [];
  List<Map<String, String>> workModes = const [
    {'value': 'on_site', 'label': 'At workplace / Site'},
    {'value': 'remote', 'label': 'Work from home'},
    {'value': 'both', 'label': 'Both (Site & Home)'},
  ];
  final titleController = TextEditingController();
  final openingsController = TextEditingController(text: '1');
  final experienceController = TextEditingController();
  final experienceMaxController = TextEditingController();
  final wageMinController = TextEditingController();
  final wageMaxController = TextEditingController();
  final descriptionController = TextEditingController();
  final contactPhoneController = TextEditingController();
  final addressController = TextEditingController();
  final areaController = TextEditingController();
  final shiftStartController = TextEditingController();
  final shiftEndController = TextEditingController();
  TimeOfDay? shiftStartTime;
  TimeOfDay? shiftEndTime;
  final contactNameController = TextEditingController();
  final contactDesignationController = TextEditingController();
  final perkController = TextEditingController();
  final incentiveMaxController = TextEditingController();
  final incentiveTypeController = TextEditingController();
  final otherRequirementsController = TextEditingController();
  final ageMinController = TextEditingController();
  final ageMaxController = TextEditingController();
  final interviewStartController = TextEditingController(text: '11:00');
  final interviewEndController = TextEditingController(text: '16:00');
  final interviewAddressController = TextEditingController();
  final workerFeePurposeController = TextEditingController();
  final reachCityController = TextEditingController();
  final customSkillController = TextEditingController();
  final customLanguageController = TextEditingController();
  final customAssetController = TextEditingController();
  bool requiresWorkerFee = false;
  final workerFeeAmountController = TextEditingController();
  final _formScrollController = ScrollController();
  Timer? _titleDebounce;
  Timer? _reachCityDebounce;
  Timer? _locationDebounce;
  bool _reachCitySearching = false;
  List<Json> _reachCityMatches = const [];

  @override
  void initState() {
    super.initState();
    workHoursController.addListener(_refreshCoreHoursValidation);
    titleController.addListener(_titleChanged);
    _formScrollController.addListener(_onFormScroll);

    final job = widget.job;
    if (job == null) return;
    if (job.latitude != null && job.longitude != null) {
      selectedLocation = LatLng(job.latitude!, job.longitude!);
    }
    titleController.text = job.title;
    descriptionController.text = job.description;
    openingsController.text = job.vacancies > 0 ? '${job.vacancies}' : '';
    // The level is read from the saved years; the form used to open every
    // job as "Anyone".
    experienceLevel = job.experienceMin > 0
        ? 'experienced'
        : job.experienceMax == 0
        ? 'freshers'
        : 'any';
    if (experienceLevel == 'experienced') {
      experienceController.text = '${job.experienceMin}';
      experienceMaxController.text = job.experienceMax?.toString() ?? '';
    }
    // Saved pay arrives as 15000.0; the boxes showed that ".0".
    wageMinController.text = job.wageMin > 0 ? _plainAmount(job.wageMin) : '';
    wageMaxController.text = job.wageMax > 0 ? _plainAmount(job.wageMax) : '';
    contactPhoneController.text = job.contactPhone ?? '';
    // Before 2026-12-01 the area, when there was one, led the address as
    // "Area: …".
    final legacy = RegExp(
      r'^Area:\s*([^,]+)(?:,\s*(.*))?$',
    ).firstMatch(job.address ?? '');
    areaController.text = job.area ?? legacy?.group(1)?.trim() ?? '';
    addressController.text = legacy != null
        ? (legacy.group(2) ?? '')
        : job.address ?? '';
    selectedQualifications.addAll(job.qualifications);
    selectedCertifications.addAll(job.certifications);
    feeReceiver = job.workerFeeReceiver;
    feeNoteController.text = job.workerFeeNote ?? '';
    contactCompanyController.text = job.contactCompany ?? '';
    contactEmailController.text = job.contactEmail ?? '';
    contactAddressController.text = job.contactAddress ?? '';
    // A job that went live had its email proved then; the server says so for
    // a draft.
    if (job.contactEmailVerified || job.publishedAt != null) {
      _verifiedEmail = job.contactEmail?.toLowerCase();
    }
    shiftStartController.text = job.shiftStart ?? '';
    shiftEndController.text = job.shiftEnd ?? '';
    shiftStartTime = _parseTime(job.shiftStart);
    shiftEndTime = _parseTime(job.shiftEnd);
    gender = job.gender;
    rotationalTimings.addAll(
      job.shiftTimings.map(
        (timing) => _ShiftTiming(timing['start'] ?? '', timing['end'] ?? ''),
      ),
    );
    workHoursController.text = job.workHours == null
        ? ''
        : job.workHours!.toString().replaceFirst(RegExp(r'\.0$'), '');
    workHoursPeriod = job.workHoursPeriod ?? 'day';
    coreStartTime = _parseTime(job.coreStart);
    coreEndTime = _parseTime(job.coreEnd);
    addCoreHours = coreStartTime != null || coreEndTime != null;
    contactNameController.text = job.contactName ?? '';
    contactDesignationController.text = job.contactDesignation ?? '';
    category = job.category.isEmpty ? null : job.category;
    _otherCategorySelected = job.category.isEmpty;
    state = job.state.isEmpty ? null : job.state;
    city = job.city.isEmpty ? null : job.city;
    selectedSkills.addAll(job.skills);
    selectedPerks.addAll(job.perks);
    wageType = 'monthly';
    final saved = job.shifts.isNotEmpty
        ? job.shifts
        : (job.shift.isNotEmpty ? [job.shift] : const <String>[]);
    final known = saved.where(_shiftLabels.containsKey).toList();
    if (known.isNotEmpty) {
      shifts
        ..clear()
        ..addAll(known);
      shift = _shiftNames[_shiftPriority.firstWhere(shifts.contains)]!;
    }
    contact =
        {
          'both': 'Both',
          'call': 'Call me directly',
          'apply': 'Apply in the app',
        }[job.contactMode] ??
        'Apply in the app';
    workMode = job.workMode;
    liveStatus = job.status == 'closed' ? 'closed' : 'active';
    aiShortlistEnabled = job.aiShortlistEnabled;
    aiCallEnabled = job.aiCallEnabled;
    english = job.english == 'good' || job.english == 'fluent'
        ? job.english!
        : 'basic';
    reach = job.reach;
    reachKm = job.reachKm ?? 10;
    reachCity = job.reachCity;
    reachState = job.reachState;
    // Jobs saved before "Get karigars from" had no reach city. The server
    // reads those as the job's own city; do the same, or editing such a job
    // stops on step 2 with "Pick the city the karigars should come from".
    if (reach == 'city' && (reachCity == null || reachState == null)) {
      reachCity = city;
      reachState = state;
    }
    reachCityController.text = reachCity ?? '';
    relocationAllowed = job.relocationAllowed;
    selectedLanguages.addAll(job.languages);
    selectedAssets.addAll(job.assets.map(_assetLabel));
    workDays
      ..clear()
      ..addAll(
        job.workDays.isEmpty
            ? const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat']
            : job.workDays.map(_dayLabel),
      );
    interviewDays
      ..clear()
      ..addAll(
        job.interviewDays.isEmpty
            ? const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat']
            : job.interviewDays.map(_dayLabel),
      );
    ageMinController.text = job.ageMin?.toString() ?? '';
    ageMaxController.text = job.ageMax?.toString() ?? '';
    givesIncentive = job.incentiveMax != null;
    incentiveMinController.text = job.incentiveMin == null
        ? ''
        : _plainAmount(job.incentiveMin!);
    incentiveMaxController.text = job.incentiveMax == null
        ? ''
        : _plainAmount(job.incentiveMax!);
    incentiveTypeController.text = job.incentiveType ?? '';
    otherRequirementsController.text = job.otherRequirements ?? '';
    _showNote = otherRequirementsController.text.trim().isNotEmpty;
    if (job.expiresAt != null) expiresAt = job.expiresAt;
    interviewStartController.text = job.interviewStart ?? '11:00';
    interviewEndController.text = job.interviewEnd ?? '16:00';
    interviewAddressController.text = job.interviewAddress ?? '';
    workerFeePurposeController.text = job.workerFeePurpose ?? '';
    requiresWorkerFee = job.requiresWorkerFee;
    workerFeeAmountController.text = job.workerFeeAmount == null
        ? ''
        : _plainAmount(job.workerFeeAmount!);
    // "Urgent" is no longer a choice.
    hiringUrgency = job.hiringUrgency == 'immediate'
        ? 'soon'
        : job.hiringUrgency;
    // A job saved without a map pin opened the map on the middle of India,
    // while the text claimed the pin was on the city. Put it on the city.
    if (selectedLocation == null && city != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && selectedLocation == null) {
          unawaited(_pinFromEnteredLocation());
        }
      });
    }
  }

  /// Collapses the step header once the form is scrolled, with a gap so it
  /// doesn't flicker at the edge.
  void _onFormScroll() {
    final offset = _formScrollController.offset;
    if (!_headerCollapsed && offset > 80) {
      setState(() => _headerCollapsed = true);
    } else if (_headerCollapsed && offset < 8) {
      setState(() => _headerCollapsed = false);
    }
  }

  void _titleChanged() {
    if (_fieldErrors.containsKey('title') &&
        titleController.text.trim().isNotEmpty) {
      setState(() => _fieldErrors.remove('title'));
    }
    if (_applyingTitleProfile) {
      _applyingTitleProfile = false;
      return;
    }
    _titleDebounce?.cancel();
    final title = titleController.text.trim();
    if (title.length < 2) return;
    _titleDebounce = Timer(
      const Duration(milliseconds: 500),
      () => _suggestFromTitle(title),
    );
  }

  TimeOfDay? _parseTime(String? value) {
    final parts = (value ?? '').split(':');
    if (parts.length < 2) return null;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null || hour > 23 || minute > 59) return null;
    return TimeOfDay(hour: hour, minute: minute);
  }

  Future<void> _pickTime({required bool start}) async {
    final initial = start ? shiftStartTime : shiftEndTime;
    FocusManager.instance.primaryFocus?.unfocus();
    final selected = await showTimePicker(
      context: context,
      initialTime:
          initial ??
          (start
              ? const TimeOfDay(hour: 9, minute: 0)
              : const TimeOfDay(hour: 17, minute: 0)),
    );
    if (selected == null || !mounted) return;
    final value =
        '${selected.hour.toString().padLeft(2, '0')}:${selected.minute.toString().padLeft(2, '0')}';
    setState(() {
      if (start) {
        shiftStartTime = selected;
        shiftStartController.text = value;
      } else {
        shiftEndTime = selected;
        shiftEndController.text = value;
      }
      _shiftTimesTouched = true;
    });
  }

  Future<void> _pickRotationalTime(int index, {required bool start}) async {
    final timing = rotationalTimings[index];
    final selected = await _chooseTime(
      _parseTime(start ? timing.start : timing.end),
    );
    if (selected == null || !mounted) return;
    setState(() {
      if (start) {
        timing.start = _formatTime(selected);
      } else {
        timing.end = _formatTime(selected);
      }
      _fieldErrors.remove('rotation');
    });
  }

  Future<void> _pickCoreTime({required bool start}) async {
    final selected = await _chooseTime(start ? coreStartTime : coreEndTime);
    if (selected == null || !mounted) return;
    setState(() {
      if (start) {
        coreStartTime = selected;
      } else {
        coreEndTime = selected;
      }
      _fieldErrors.remove('coreHours');
    });
  }

  void _clearError(String field) {
    if (_fieldErrors.containsKey(field)) {
      setState(() => _fieldErrors.remove(field));
    }
  }

  /// "Ladies Tailor jobs", for lines about what jobs like this one ask.
  String get _jobNoun {
    final title = titleController.text.trim();
    return title.isEmpty ? 'jobs like this' : '$title jobs';
  }

  /// The business name and address from the profile, when it has any.
  (String, String)? get _savedCompany {
    final profile = AppScope.maybeOf(context)?.profile.profile;
    if (profile == null) return null;
    final name = profile.companyName.trim();
    final address = [profile.address, profile.area, profile.city, profile.state]
        .whereType<String>()
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .join(', ');
    return name.isEmpty && address.isEmpty ? null : (name, address);
  }

  void _useBusinessProfile() {
    final saved = _savedCompany;
    if (saved == null) return;
    setState(() {
      if (saved.$1.isNotEmpty) {
        contactCompanyController.text = saved.$1;
        _fieldErrors.remove('company');
      }
      if (saved.$2.isNotEmpty) {
        contactAddressController.text = saved.$2;
        _fieldErrors.remove('companyAddress');
      }
    });
  }

  void _clearArea() {
    areaController.clear();
    _areaPoint = null;
  }

  LatLng? _pointOf(Json area) {
    final lat = area['latitude'], lng = area['longitude'];
    return lat is num && lng is num
        ? LatLng(lat.toDouble(), lng.toDouble())
        : null;
  }

  /// The picked city's areas, fetched once. An area not listed is typed.
  Future<void> _chooseArea() async {
    final key = '$state/$city';
    if (_areasFor != key) {
      setState(() => _areasLoading = true);
      try {
        final areas = await AppScope.of(context).api.areas(state!, city!);
        if (!mounted || key != '$state/$city') return;
        _areas = areas;
        _areasFor = key;
      } catch (_) {
        // The area can still be typed.
        _areas = const [];
      } finally {
        if (mounted) setState(() => _areasLoading = false);
      }
    }
    if (!mounted) return;
    final picked = await showSearchableOptionSheet(
      context,
      title: 'Select area in $city',
      values: [for (final area in _areas) '${area['name']}'],
      allowCustom: true,
    );
    if (picked == null || picked.trim().isEmpty || !mounted) return;
    final listed = _areas.where(
      (area) => '${area['name']}'.toLowerCase() == picked.toLowerCase(),
    );
    final area = picked.trim();
    final postal = listed.isEmpty ? null : _pointOf(listed.first);
    setState(() {
      areaController.text = area;
      _areaPoint = postal;
      _fieldErrors.remove('area');
      // The job's point is the area's: "Nearby" karigars are counted from it.
      if (postal != null) selectedLocation = postal;
    });
    final point = await findAreaPoint(
      area: area,
      city: city!,
      state: state!,
      listed: postal,
    );
    if (!mounted || areaController.text != area) return;
    if (point != null) {
      setState(() {
        _areaPoint = point;
        selectedLocation = point;
      });
    }
    if (_areaPoint == null || addressController.text.trim().isNotEmpty) {
      await _pinFromEnteredLocation();
    }
  }

  Future<TimeOfDay?> _chooseTime(TimeOfDay? initial) {
    // Closing the picker gave the focus back to the last text box, and its
    // keyboard came up over the form.
    FocusManager.instance.primaryFocus?.unfocus();
    return showTimePicker(
      context: context,
      initialTime: initial ?? const TimeOfDay(hour: 9, minute: 0),
    );
  }

  String _formatTime(TimeOfDay value) =>
      '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';

  void _changeShift(String value) {
    final previous = shift.toLowerCase();
    final next = value.toLowerCase();
    setState(() {
      shift = value;
      // The other shift's errors no longer apply.
      for (final field in ['rotation', 'workHours', 'coreHours']) {
        _fieldErrors.remove(field);
      }
      if (next == 'rotational' && rotationalTimings.isEmpty) {
        rotationalTimings.add(_ShiftTiming('', ''));
      }
      if ((next == 'day' || next == 'night') &&
          (!_shiftTimesTouched || (previous != 'day' && previous != 'night'))) {
        final defaults = shiftDefaults[next];
        if (defaults != null) {
          shiftStartController.text = defaults.start;
          shiftEndController.text = defaults.end;
          shiftStartTime = _parseTime(defaults.start);
          shiftEndTime = _parseTime(defaults.end);
        }
      }
    });
  }

  void _refreshCoreHoursValidation() {
    if (mounted) setState(() {});
  }

  String? get _coreHoursError {
    if (!addCoreHours || coreStartTime == null || coreEndTime == null) {
      return null;
    }
    final hours = num.tryParse(workHoursController.text);
    if (hours == null || hours <= 0) {
      return 'Enter the total working hours first.';
    }
    final start = coreStartTime!.hour * 60 + coreStartTime!.minute;
    final end = coreEndTime!.hour * 60 + coreEndTime!.minute;
    final core = ((end - start + 1440) % 1440) / 60;
    final daily = workHoursPeriod == 'week' ? hours / 6 : hours;
    if (core == 0 || core > daily) {
      return 'Core hours (${core.toStringAsFixed(core % 1 == 0 ? 0 : 1)} hrs) can’t be more than the working hours in a day (${daily.toStringAsFixed(daily % 1 == 0 ? 0 : 1)} hrs).';
    }
    return null;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_referenceLoaded) {
      _referenceLoaded = true;
      _loadReference();
    }
  }

  Future<void> _loadReference() async {
    try {
      final response = await AppScope.of(context).api.reference();
      if (!mounted) return;
      setState(() {
        categories = _names(response['job_categories']);
        final apiSkills = _names(response['skills']);
        final rawCategorySkills =
            response['category_skills'] as Map? ?? const {};
        categorySkills = rawCategorySkills.map(
          (key, value) => MapEntry('$key', _names(value)),
        );
        final referenceDefaults = _shiftDefaults(response['shift_defaults']);
        if (referenceDefaults.isNotEmpty) shiftDefaults = referenceDefaults;
        if (widget.job == null &&
            shiftStartTime == null &&
            shiftEndTime == null) {
          final defaults = shiftDefaults['day'];
          if (defaults != null) {
            shiftStartController.text = defaults.start;
            shiftEndController.text = defaults.end;
            shiftStartTime = _parseTime(defaults.start);
            shiftEndTime = _parseTime(defaults.end);
          }
        }
        final apiQualifications = _names(response['qualifications']);
        final apiCertifications = _names(response['certifications']);
        if (apiQualifications.isNotEmpty) {
          qualificationOptions = apiQualifications;
        }
        if (apiCertifications.isNotEmpty) {
          certificationOptions = apiCertifications;
        }
        final apiPerks = _names(response['perks']);
        states = _names(response['states']);
        if (city != null) cities = [city!];
        // Skills only make sense after the employer chooses a category. Do not
        // show the global API list (for example knitting for a logistics job).
        skills = category == null
            ? <String>[]
            : {
                ...(categorySkills[category] ?? apiSkills),
                ...selectedSkills,
              }.toList();
        perks = {...apiPerks, ...selectedPerks}.toList();
      });
      if (state != null) unawaited(_loadCities(state!, keepSelectedCity: true));
      try {
        final options = await AppScope.of(context).api.jobFormOptions();
        final profiles = (options['job_profiles'] as List? ?? const [])
            .whereType<Map>()
            .map(
              (item) => _JobProfile(
                title: '${item['title'] ?? ''}',
                category: '${item['category'] ?? ''}',
              ),
            )
            .where((profile) => profile.title.isNotEmpty)
            .toList();
        final ai = options['ai'];
        if (mounted) {
          final parsedWorkModes = _modeOptions(options['work_modes']);
          if (parsedWorkModes.isNotEmpty) workModes = parsedWorkModes;
          final parsedGenders = _modeOptions(options['genders']);
          final optionDefaults = _shiftDefaults(options['shift_defaults']);
          final maxTimings = (options['max_shift_timings'] as num?)?.toInt();
          setState(() {
            if (parsedGenders.isNotEmpty) genderOptions = parsedGenders;
            if (optionDefaults.isNotEmpty) shiftDefaults = optionDefaults;
            if (maxTimings != null && maxTimings > 0) {
              maxShiftTimings = maxTimings;
            }
            jobProfiles = profiles;
            if (widget.job == null) _applyNewJobDefaults(options);
          });
          if (ai is! Map) return;
          final credits = ai['credits'];
          setState(() {
            aiShortlistAvailable = ai['shortlist_available'] != false;
            aiCallAvailable = ai['call_available'] != false;
            if (credits is Map) {
              aiCreditsEnabled = credits['enabled'] != false;
              aiCreditsCanEnable = credits['can_enable'] != false;
              aiCreditsBalance = (credits['balance'] as num?)?.toInt() ?? 0;
              aiCreditsMinForJob =
                  (credits['min_for_job'] as num?)?.toInt() ?? 10;
              if (widget.job == null &&
                  aiCreditsEnabled &&
                  !aiCreditsCanEnable) {
                aiCallEnabled = false;
              } else if (widget.job == null && aiCreditsCanEnable) {
                aiCallEnabled = true;
              }
            }
          });
        }
      } catch (_) {
        // Keep the switches available when older servers do not expose options.
      }
    } catch (_) {
      // Bundled options keep this form usable while reference data is offline.
    } finally {
      if (mounted) setState(() => referenceLoading = false);
      // A new job's contact starts empty, the phone too: the employer fills
      // every contact detail on each post (QA 7 Dec 2026).
      // What the form looked like before the employer touched it, once the
      // app has filled in what it fills in by itself.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _baseline ??= _snapshot();
      });
    }
  }

  String? _baseline;

  /// The draft this new job was kept as when it could not go live yet: the
  /// next save updates it instead of making a second job.
  int? _keptDraftId;

  /// Not verified, no plan or no AI credits yet: the job is kept in Drafts
  /// before the employer leaves for the documents or the payment, where all
  /// they typed used to be lost (29 Dec 2026). False when it could not be saved.
  Future<bool> _keepAsDraft(Json values) async {
    final scope = AppScope.of(context);
    try {
      final response = await scope.api.saveJob({
        ...values,
        'status': 'draft',
      }, id: widget.job?.id ?? _keptDraftId);
      final job = response['job'];
      _keptDraftId ??= int.tryParse('${job is Map ? job['id'] : ''}');
      _baseline = _snapshot();
      unawaited(scope.jobs.load());
      return true;
    } catch (_) {
      return false;
    }
  }

  /// A new job starts with the plan's live days. The contact box stays
  /// empty: the employer fills it in on every post (QA 7 Dec 2026), so
  /// `contact_defaults` is no longer read.
  void _applyNewJobDefaults(Json options) {
    final until = DateTime.tryParse('${options['default_expires_at'] ?? ''}');
    if (until != null) expiresAt = until;
  }

  /// Every value the employer can change, to tell whether leaving would
  /// lose anything.
  String _snapshot() => [
    for (final controller in [
      titleController,
      openingsController,
      experienceController,
      experienceMaxController,
      wageMinController,
      wageMaxController,
      descriptionController,
      contactPhoneController,
      addressController,
      areaController,
      shiftStartController,
      shiftEndController,
      contactNameController,
      contactDesignationController,
      incentiveMaxController,
      incentiveTypeController,
      otherRequirementsController,
      ageMinController,
      ageMaxController,
      interviewStartController,
      interviewEndController,
      interviewAddressController,
      workerFeePurposeController,
      workerFeeAmountController,
      workHoursController,
      incentiveMinController,
      feeNoteController,
      contactCompanyController,
      contactEmailController,
      contactAddressController,
    ])
      controller.text,
    feeReceiver,
    category,
    _otherCategorySelected,
    state,
    city,
    selectedLocation?.latitude,
    selectedLocation?.longitude,
    gender,
    english,
    experienceLevel,
    reach,
    reachKm,
    reachCity,
    reachState,
    relocationAllowed,
    givesIncentive,
    hiringUrgency,
    shift,
    shifts.join(','),
    workHoursPeriod,
    addCoreHours,
    coreStartTime,
    coreEndTime,
    contact,
    wageType,
    workMode,
    requiresWorkerFee,
    aiShortlistEnabled,
    aiCallEnabled,
    _interviewAtWork,
    for (final set in [
      selectedSkills,
      selectedPerks,
      selectedLanguages,
      selectedAssets,
      workDays,
      interviewDays,
      selectedQualifications,
      selectedCertifications,
    ])
      (set.toList()..sort()).join(','),
    rotationalTimings.map((t) => '${t.start}-${t.end}').join(','),
  ].join('\u0001');

  bool get _changed => _baseline != null && _snapshot() != _baseline;

  /// Opens the recharge page and, back from it, reads the balance again. The
  /// form read it once when it opened: an employer who recharged from here
  /// kept a stale "not enough credits", the AI call switch stayed off and the
  /// job went out without AI calls (job 170 on 24 Nov 2026).
  Future<void> _rechargeAndRefresh() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AiCreditsScreen()),
    );
    if (!mounted) return;
    try {
      final response = await AppScope.of(context).api.aiCredits();
      final credits = response['credits'];
      if (!mounted || credits is! Map) return;
      final couldEnable = aiCreditsCanEnable;
      setState(() {
        aiCreditsEnabled = credits['enabled'] != false;
        aiCreditsCanEnable = credits['can_enable_on_job'] != false;
        aiCreditsBalance =
            (credits['balance'] as num?)?.toInt() ?? aiCreditsBalance;
        aiCreditsMinForJob =
            (credits['min_for_job'] as num?)?.toInt() ?? aiCreditsMinForJob;
        // Turned off only for lack of credits: on again now there are enough.
        if (!couldEnable && aiCreditsCanEnable && aiCallAvailable) {
          aiShortlistEnabled = true;
          aiCallEnabled = true;
        }
      });
    } catch (_) {
      // The switch can still be turned on by hand.
    }
  }

  /// Back (the app bar arrow or the phone's back gesture) goes one step back
  /// first. On the first step it leaves, asking first when anything changed.
  Future<void> _handleBack() async {
    if (_step > 0) {
      setState(() => _step--);
      return;
    }
    if (!_changed) {
      Navigator.pop(context, _keptDraftId == null ? null : true);
      return;
    }
    final choice = await showDialog<String>(
      context: context,
      builder: (dialogContext) => _LeaveFormDialog(canDraft: canDraft),
    );
    if (!mounted) return;
    if (choice == 'leave') {
      Navigator.pop(context, _keptDraftId == null ? null : true);
    }
    if (choice == 'draft') await _submit('draft');
  }

  Future<void> _suggestFromTitle(String title) async {
    try {
      final suggestion = await AppScope.of(
        context,
      ).api.suggestJobCategory(title);
      if (!mounted || title != titleController.text.trim()) return;
      if (suggestion == null) {
        if (_categoryWasSuggested) {
          setState(() {
            category = null;
            _categoryWasSuggested = false;
            _otherCategorySelected = false;
            if (_skillsCameFromSuggestion) {
              selectedSkills.removeAll(_suggestedSkills);
              _suggestedSkills.clear();
              _skillsCameFromSuggestion = false;
            }
          });
          unawaited(_chooseCategory());
        }
        return;
      }
      final suggestedCategory = '${suggestion['category'] ?? ''}'.trim();
      final suggestedSkills = _names(suggestion['skills']).take(3).toSet();
      setState(() {
        if (suggestedCategory.isNotEmpty &&
            (category == null || _categoryWasSuggested)) {
          category = suggestedCategory;
          _fieldErrors.remove('category');
          _categoryWasSuggested = true;
          _otherCategorySelected = false;
          skills = {
            ...(categorySkills[suggestedCategory] ?? skills),
            ...selectedSkills,
          }.toList();
        }
        if (suggestedSkills.isNotEmpty &&
            (selectedSkills.isEmpty || _skillsCameFromSuggestion)) {
          selectedSkills
            ..clear()
            ..addAll(suggestedSkills);
          _suggestedSkills
            ..clear()
            ..addAll(suggestedSkills);
          _skillsCameFromSuggestion = true;
        }
      });
    } catch (_) {
      // Suggestions are optional; posting stays available when the endpoint is offline.
    }
  }

  void _selectJobProfile(_JobProfile picked) {
    _titleDebounce?.cancel();
    setState(() {
      _applyingTitleProfile = true;
      titleController.text = picked.title;
      category = picked.category;
      _fieldErrors.remove('category');
      _categoryWasSuggested = false;
      _otherCategorySelected = false;
      skills = {
        ...(categorySkills[picked.category] ?? skills),
        ...selectedSkills,
      }.toList();
    });
  }

  void _addOwnTitle() {
    final title = titleController.text.trim();
    if (title.isEmpty) return;
    _titleDebounce?.cancel();
    unawaited(_suggestFromTitle(title));
  }

  void _searchReachCity(String text) {
    _reachCityDebounce?.cancel();
    if (text.trim().isEmpty) {
      setState(() {
        _reachCitySearching = false;
        _reachCityMatches = const [];
      });
      return;
    }
    _reachCityDebounce = Timer(const Duration(milliseconds: 200), () async {
      if (!mounted) return;
      setState(() => _reachCitySearching = true);
      try {
        final matches = await AppScope.of(context).api.searchCities(text);
        if (!mounted || text != reachCityController.text) return;
        setState(() => _reachCityMatches = matches.take(8).toList());
      } catch (_) {
        if (mounted) setState(() => _reachCityMatches = const []);
      } finally {
        if (mounted && text == reachCityController.text) {
          setState(() => _reachCitySearching = false);
        }
      }
    });
  }

  void _showReachCitySuggestions() {
    if (_reachCitySearching || _reachCityMatches.isNotEmpty) return;
    final query = reachCityController.text.trim();
    if (query.isNotEmpty) {
      _searchReachCity(query);
      return;
    }
    setState(() {
      _reachCityMatches = cities
          .take(8)
          .map<Json>((name) => {'city': name, 'state': state ?? ''})
          .toList();
    });
  }

  void _pickReachCity(Json match) {
    setState(() {
      reachCity = '${match['city']}';
      reachState = '${match['state']}';
      reachCityController.text = reachCity!;
      _reachCityMatches = const [];
    });
  }

  Future<void> _chooseCategory() async {
    final result = await showSearchableOptionSheet(
      context,
      title: 'Select category',
      values: [...categories, 'Other (not in the list)'],
    );
    if (result == null || !mounted) return;
    setState(() {
      _otherCategorySelected = result == 'Other (not in the list)';
      _fieldErrors.remove('category');
      category = _otherCategorySelected ? null : result;
      _categoryWasSuggested = false;
      if (!_otherCategorySelected) {
        skills = {
          ...(categorySkills[result] ?? skills),
          ...selectedSkills,
        }.toList();
      }
    });
  }

  List<String> _names(dynamic value) => (value as List? ?? const [])
      .map((item) {
        if (item is Map) return '${item['name'] ?? item['label'] ?? ''}';
        return '$item';
      })
      .where((item) => item.isNotEmpty)
      .toList();

  List<Map<String, String>> _modeOptions(dynamic value) =>
      (value as List? ?? const [])
          .whereType<Map>()
          .map(
            (item) => {
              'value': '${item['value'] ?? ''}',
              'label': '${item['label'] ?? item['value'] ?? ''}',
            },
          )
          .where((item) => item['value']!.isNotEmpty)
          .toList();

  Map<String, _ShiftDefault> _shiftDefaults(dynamic value) {
    if (value is! Map) return const {};
    final defaults = <String, _ShiftDefault>{};
    for (final entry in value.entries) {
      if (entry.value is! Map) continue;
      final item = entry.value as Map;
      final start = '${item['start'] ?? ''}';
      final end = '${item['end'] ?? ''}';
      if (start.isNotEmpty && end.isNotEmpty) {
        defaults['${entry.key}'.toLowerCase()] = _ShiftDefault(start, end);
      }
    }
    return defaults;
  }

  Future<void> _loadCities(
    String value, {
    bool keepSelectedCity = false,
    bool keepSelectedLocation = false,
  }) async {
    setState(() {
      state = value;
      _fieldErrors.remove('state');
      if (!keepSelectedCity) {
        city = null;
        _clearArea();
      }
      if (!keepSelectedLocation) selectedLocation = null;
      cities = const [];
    });
    try {
      final result = await AppScope.of(context).api.cities(value);
      if (mounted && state == value) {
        setState(() => cities = {...result, ?city}.toList());
      }
    } catch (_) {
      _message('Could not load cities.');
    }
  }

  /// Puts the pin on what is typed. With an area picked, an address the
  /// geocoder places far from it is ignored: the area's point stays.
  Future<void> _pinFromEnteredLocation() async {
    final areaPoint = _areaPoint;
    if (areaPoint != null && addressController.text.trim().isEmpty) {
      setState(() => selectedLocation = areaPoint);
      return;
    }
    final query = [
      addressController.text.trim(),
      areaController.text.trim(),
      ?city,
      ?state,
      'India',
    ].where((part) => part.isNotEmpty).join(', ');
    try {
      final places = await locationFromAddress(query);
      if (!mounted || places.isEmpty) return;
      final found = LatLng(places.first.latitude, places.first.longitude);
      final tooFar =
          areaPoint != null &&
          const Distance().as(LengthUnit.Kilometer, areaPoint, found) > 8;
      setState(() => selectedLocation = tooFar ? areaPoint : found);
    } catch (_) {
      // Leave manual entry usable when device geocoding is unavailable.
      if (mounted && areaPoint != null) {
        setState(() => selectedLocation = areaPoint);
      }
    }
  }

  void _schedulePinFromAddress(String _) {
    _locationDebounce?.cancel();
    if (addressController.text.trim().isEmpty && city == null) return;
    _locationDebounce = Timer(
      const Duration(milliseconds: 650),
      () => unawaited(_pinFromEnteredLocation()),
    );
  }

  Future<void> _syncLocationFromMap(LatLng point) async {
    setState(() => selectedLocation = point);
    try {
      final places = await placemarkFromCoordinates(
        point.latitude,
        point.longitude,
      );
      if (!mounted || places.isEmpty) return;
      final place = places.first;
      final detectedState = place.administrativeArea?.trim();
      final detectedCity =
          (place.locality?.trim().isNotEmpty == true
                  ? place.locality
                  : place.subAdministrativeArea)
              ?.trim();
      // The map only fills what is still empty: moving the pin used to
      // rewrite the chosen city and the typed address.
      if (state == null &&
          detectedState != null &&
          states.contains(detectedState)) {
        await _loadCities(detectedState, keepSelectedLocation: true);
      }
      if (!mounted) return;
      setState(() {
        if (city == null &&
            detectedCity != null &&
            cities.contains(detectedCity)) {
          city = detectedCity;
        }
        final area = (place.subLocality ?? '').trim();
        if (city != null && areaController.text.isEmpty && area.isNotEmpty) {
          areaController.text = area;
          _fieldErrors.remove('area');
        }
      });
    } catch (_) {
      // Keep the selected coordinates when reverse geocoding is unavailable.
    }
  }

  Future<void> _submit(String status) async {
    if (loading) return;
    final title = titleController.text.trim();
    final description = descriptionController.text.trim();
    final vacancies = int.tryParse(openingsController.text);
    final experience = int.tryParse(experienceController.text);
    final experienceMax = int.tryParse(experienceMaxController.text);
    final experienced = experienceLevel == 'experienced';
    final wageMin = num.tryParse(wageMinController.text);
    final wageMax = num.tryParse(wageMaxController.text);
    final phone = contactPhoneController.text.trim();
    final phoneValid = RegExp(r'^[6-9]\d{9}$').hasMatch(phone);
    final email = contactEmailController.text.trim().toLowerCase();
    final workHours = num.tryParse(workHoursController.text);
    final shiftValue = _shiftCode;
    final contactMode = {
      'Both': 'both',
      'Call me directly': 'call',
      'Apply in the app': 'apply',
    }[contact]!;
    final draft = status == 'draft';
    if (!draft) {
      for (var step = 0; step < 4; step++) {
        final errors = _stepValidationErrors(step);
        if (errors.isNotEmpty) {
          setState(() => _step = step);
          _showValidationErrors(errors);
          return;
        }
      }
    }
    if (title.isEmpty) {
      _message('Enter a job title.');
      return;
    }
    if (!draft && category == null && !_otherCategorySelected) {
      _message('Pick a category, or Other if none fits.');
      return;
    }
    if (!draft &&
        (description.isEmpty ||
            state == null ||
            city == null ||
            vacancies == null ||
            vacancies < 1)) {
      _message('Complete all required job details.');
      return;
    }
    if (!draft && wageMax != null && wageMin != null && wageMax < wageMin) {
      _message('Maximum wage cannot be lower than minimum wage.');
      return;
    }
    if (!draft && reach == 'nearby' && (reachKm < 1 || reachKm > 50)) {
      _message('Choose a range between 1 and 50 km.');
      return;
    }
    if (!draft &&
        reach == 'city' &&
        (reachCity == null || reachState == null)) {
      _message('Pick the city the karigars should come from.');
      return;
    }
    if (!draft &&
        requiresWorkerFee &&
        (num.tryParse(workerFeeAmountController.text.trim()) ?? 0) <= 0) {
      _message('Enter the fee amount.');
      return;
    }
    final ageMin = int.tryParse(ageMinController.text.trim());
    final ageMax = int.tryParse(ageMaxController.text.trim());
    if (!draft &&
        ((ageMin != null && ageMin < 18) ||
            (ageMax != null && ageMax < 18) ||
            (ageMin != null && ageMax != null && ageMax < ageMin))) {
      _message(
        'Age must be 18–70 and the maximum cannot be lower than minimum.',
      );
      return;
    }
    if (!draft &&
        experienced &&
        experience != null &&
        experienceMax != null &&
        experienceMax < experience) {
      _message('Maximum experience cannot be lower than minimum experience.');
      return;
    }
    if (!draft &&
        (shiftValue == 'day' || shiftValue == 'night') &&
        ((shiftStartController.text.trim().isEmpty) !=
            (shiftEndController.text.trim().isEmpty))) {
      _message('Enter both shift start and end times, or leave both blank.');
      return;
    }
    if (!draft && shiftValue == 'rotational') {
      for (var index = 0; index < rotationalTimings.length; index++) {
        final timing = rotationalTimings[index];
        if (timing.start.isEmpty ||
            timing.end.isEmpty ||
            timing.start == timing.end) {
          _message('Shift ${index + 1} needs different start and end times.');
          return;
        }
      }
    }
    if (!draft && shiftValue == 'flexible') {
      final maximum = workHoursPeriod == 'week' ? 168 : 24;
      if (workHours == null || workHours <= 0 || workHours > maximum) {
        _message(
          'Enter working hours between 1 and $maximum per $workHoursPeriod.',
        );
        return;
      }
      if (addCoreHours && (coreStartTime == null || coreEndTime == null)) {
        _message('Enter both core working hours.');
        return;
      }
      if (addCoreHours) {
        if (_coreHoursError != null) {
          _message(_coreHoursError!);
          return;
        }
      }
    }
    final values = <String, dynamic>{
      'title': title,
      if (description.isNotEmpty) 'description': description,
      'category': ?category,
      'gender': ?gender,
      'english': english,
      'reach': reach,
      if (reach == 'nearby') 'reach_km': reachKm,
      if (reach == 'city') 'reach_city': reachCity,
      if (reach == 'city') 'reach_state': reachState,
      'relocation_allowed': relocationAllowed,
      'languages': selectedLanguages.toList(),
      'assets': selectedAssets.map(_assetBodyValue).toList(),
      // The server names days "mon"…"sun"; they were never sent before.
      'work_days': [for (final day in workDays) day.toLowerCase()],
      'interview_days': [for (final day in interviewDays) day.toLowerCase()],
      'hiring_urgency': ?hiringUrgency,
      if (expiresAt != null)
        'expires_at':
            '${expiresAt!.year.toString().padLeft(4, '0')}-${expiresAt!.month.toString().padLeft(2, '0')}-${expiresAt!.day.toString().padLeft(2, '0')}',
      if (ageMinController.text.trim().isNotEmpty)
        'age_min': int.tryParse(ageMinController.text.trim()),
      if (ageMaxController.text.trim().isNotEmpty)
        'age_max': int.tryParse(ageMaxController.text.trim()),
      // Sent as null when the bonus is off, so an edit removes it.
      'incentive_min': givesIncentive
          ? num.tryParse(incentiveMinController.text.trim())
          : null,
      'incentive_max': givesIncentive
          ? num.tryParse(incentiveMaxController.text.trim())
          : null,
      'incentive_type':
          givesIncentive && incentiveTypeController.text.trim().isNotEmpty
          ? incentiveTypeController.text.trim()
          : null,
      'qualifications': selectedQualifications.toList(),
      'certifications': selectedCertifications.toList(),
      if (otherRequirementsController.text.trim().isNotEmpty)
        'other_requirements': otherRequirementsController.text.trim(),
      if (!draft || selectedSkills.isNotEmpty)
        'skills': selectedSkills.toList(),
      if (wageMin != null && wageMin >= 0) 'wage_min': wageMin,
      if (wageMax != null && wageMax >= (wageMin ?? 0)) 'wage_max': wageMax,
      if (!draft || wageMin != null || wageMax != null) 'wage_type': wageType,
      'city': ?city,
      'state': ?state,
      'area': areaController.text.trim(),
      'address': addressController.text.trim(),
      if (selectedLocation != null) 'latitude': selectedLocation!.latitude,
      if (selectedLocation != null) 'longitude': selectedLocation!.longitude,
      if (!draft && vacancies != null && vacancies > 0) 'vacancies': vacancies,
      if (!draft || experienceLevel != 'any')
        'experience_min': experienced ? experience ?? 0 : 0,
      if (!draft || experienceLevel != 'any')
        'experience_max': switch (experienceLevel) {
          'freshers' => 0,
          'experienced' => experienceMax,
          _ => null,
        },
      'shift': shiftValue,
      'shifts': [
        for (final code in _shiftLabels.keys)
          if (shifts.contains(code)) code,
      ],
      if ((shiftValue == 'day' || shiftValue == 'night') &&
          shiftStartController.text.trim().isNotEmpty)
        'shift_start': shiftStartController.text.trim(),
      if ((shiftValue == 'day' || shiftValue == 'night') &&
          shiftEndController.text.trim().isNotEmpty)
        'shift_end': shiftEndController.text.trim(),
      if (shiftValue == 'rotational')
        'shift_timings': rotationalTimings
            .where((timing) => timing.start.isNotEmpty || timing.end.isNotEmpty)
            .map((timing) => {'start': timing.start, 'end': timing.end})
            .toList(),
      if (shiftValue == 'flexible' && workHours != null)
        'work_hours': workHours,
      if (shiftValue == 'flexible' && workHours != null)
        'work_hours_period': workHoursPeriod,
      if (shiftValue == 'flexible' && addCoreHours && coreStartTime != null)
        'core_start': _formatTime(coreStartTime!),
      if (shiftValue == 'flexible' && addCoreHours && coreEndTime != null)
        'core_end': _formatTime(coreEndTime!),
      if (!draft || selectedPerks.isNotEmpty) 'perks': selectedPerks.toList(),
      'contact_mode': draft && !phoneValid ? 'apply' : contactMode,
      'work_mode': workMode,
      if (interviewStartController.text.trim().isNotEmpty)
        'interview_start': interviewStartController.text.trim(),
      if (interviewEndController.text.trim().isNotEmpty)
        'interview_end': interviewEndController.text.trim(),
      if (workMode != 'remote')
        'interview_address': _interviewAtWork
            ? null
            : interviewAddressController.text.trim().isEmpty
            ? null
            : interviewAddressController.text.trim(),
      'worker_fee_purpose':
          requiresWorkerFee && workerFeePurposeController.text.isNotEmpty
          ? workerFeePurposeController.text
          : null,
      'worker_fee_receiver': requiresWorkerFee ? feeReceiver : null,
      'worker_fee_note':
          requiresWorkerFee && workerFeePurposeController.text == 'other'
          ? feeNoteController.text.trim()
          : null,
      if (phoneValid) 'contact_phone': phone,
      // Sending the company even when empty asks the server to check the
      // whole contact on a job going live.
      if (!draft || contactNameController.text.trim().isNotEmpty)
        'contact_name': contactNameController.text.trim(),
      if (!draft || contactDesignationController.text.trim().isNotEmpty)
        'contact_designation': contactDesignationController.text.trim(),
      if (!draft || contactCompanyController.text.trim().isNotEmpty)
        'contact_company': contactCompanyController.text.trim(),
      if (!draft || looksLikeEmail(email)) 'contact_email': email,
      if (!draft || contactAddressController.text.trim().isNotEmpty)
        'contact_address': contactAddressController.text.trim(),
      'requires_worker_fee': requiresWorkerFee,
      'worker_fee_amount': requiresWorkerFee
          ? num.tryParse(workerFeeAmountController.text.trim())
          : null,
      'ai_shortlist_enabled': aiShortlistEnabled,
      'ai_call_enabled': aiCallEnabled,
      'status': status,
    };
    setState(() => loading = true);
    try {
      final response = await AppScope.of(
        context,
      ).api.saveJob(values, id: widget.job?.id ?? _keptDraftId);
      if (!mounted) return;
      if (response['code'] == 'job_checking') {
        await _showJobCheckingDialog();
        // "View my jobs" means it: open the My Jobs tab, wherever the form
        // was opened from (Home used to stay on Home), with the list loaded
        // again: from Home the tab still held the jobs from before the post.
        // The check often passes in seconds, before the employer taps the
        // button: then the job is already in Active, not in Drafts.
        if (!mounted) return;
        final jobs = AppScope.of(context).jobs;
        final postedId = int.tryParse(
          '${response['job'] is Map ? (response['job'] as Map)['id'] : ''}',
        );
        unawaited(() async {
          await jobs.load(nextStatus: 'draft');
          if (postedId != null && !jobs.items.any((j) => j.id == postedId)) {
            await jobs.load(nextStatus: 'active');
          }
        }());
        shellTabRequest.value = 1;
        Navigator.pop(context, JobPostResult.checking);
        return;
      }
      if (response['code'] == 'job_under_review') {
        final rawJob = response['job'];
        final moderation = rawJob is Map && rawJob['moderation'] is Map
            ? Map<String, dynamic>.from(rawJob['moderation'] as Map)
            : const <String, dynamic>{};
        final reasons = (moderation['reasons'] as List? ?? const [])
            .map((item) => '$item')
            .where((item) => item.isNotEmpty)
            .join('\n• ');
        await showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            icon: const Icon(LucideIcons.shieldAlert, color: AppColors.amber),
            title: const Text('Job under review'),
            content: Text(
              '${response['message'] ?? 'Your job needs a quick review before it goes live.'}'
              '${reasons.isEmpty ? '' : '\n\nReason:\n• $reasons'}',
            ),
            actions: [
              FilledButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Okay'),
              ),
            ],
          ),
        );
        if (mounted) Navigator.pop(context, true);
        return;
      }
      final wentLive =
          !draft && (status == 'active') && response['code'] == null;
      if (wentLive) {
        // Publishing used to drop back to My Jobs on the Drafts tab with no
        // word that the job was live.
        await showDialog<void>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            icon: const Icon(
              LucideIcons.circleCheck,
              color: AppColors.green,
              size: 40,
            ),
            title: Text(
              widget.job == null || editingDraft
                  ? 'Your job is live'
                  : 'Changes saved',
            ),
            content: Text(
              widget.job == null || editingDraft
                  ? 'Matching karigars near the job get an alert now. Applicants show up in My Jobs.'
                  : 'Karigars see the updated job.',
            ),
            actions: [
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('View my jobs'),
              ),
            ],
          ),
        );
        if (!mounted) return;
        unawaited(AppScope.of(context).jobs.load(nextStatus: 'active'));
        shellTabRequest.value = 1;
        Navigator.pop(context, JobPostResult.live);
        return;
      }
      _message(
        '${response['message'] ?? (draft ? 'Draft saved.' : 'Job posted.')}',
      );
      Navigator.pop(context, true);
    } on ApiException catch (exception) {
      if (!mounted) return;
      if (!draft &&
          canDraft &&
          exception.statusCode == 422 &&
          (exception.code == 'no_plan' ||
              exception.code == 'subscription_required' ||
              exception.code == 'job_limit_reached' ||
              exception.message.contains('job posts') ||
              exception.message.contains('Subscribe to a plan'))) {
        final action = await showModalBottomSheet<String>(
          context: context,
          showDragHandle: true,
          isScrollControlled: true,
          useSafeArea: true,
          constraints: const BoxConstraints(maxWidth: 640),
          builder: (context) => SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    exception.code == 'subscription_required'
                        ? 'Renew your plan'
                        : 'Choose a plan to continue',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(exception.message),
                  const SizedBox(height: 16),
                  OutlinedButton(
                    onPressed: () => Navigator.pop(context, 'draft'),
                    child: const Text('Save as draft'),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () => Navigator.pop(context, 'plans'),
                    child: Text(
                      exception.code == 'subscription_required'
                          ? 'Renew plan'
                          : 'See plans',
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        if (!mounted) return;
        setState(() => loading = false);
        if (action == 'draft') await _submit('draft');
        if (action == 'plans' && mounted) {
          // Paying leaves the app; Android may close this form meanwhile.
          await _keepAsDraft(values);
          if (!mounted) return;
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const PlansScreen()),
          );
        }
      } else if (exception.code == 'ai_credits_required') {
        final recharge = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('AI call credits needed'),
            content: Text(exception.message),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Keep editing'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Recharge credits'),
              ),
            ],
          ),
        );
        if (recharge == true && mounted) {
          if (canDraft) await _keepAsDraft(values);
          if (mounted) await _rechargeAndRefresh();
        }
      } else if (exception.code == 'verification_required') {
        final kept = canDraft && await _keepAsDraft(values);
        if (!mounted) return;
        await showVerificationNeeded(
          context,
          kept
              ? 'Your job is saved in My Jobs, under Drafts. You can post it once your business is verified.'
              : exception.message,
        );
      } else {
        final errors = exception.errors?.values
            .expand((value) => value is List ? value : [value])
            .map((value) => '$value')
            .where((value) => value.isNotEmpty)
            .toSet()
            .toList();
        setState(() {
          _summaryFollowsFields = false;
          formErrors = errors?.isNotEmpty == true
              ? errors!
              : [exception.message];
        });
        if (_formScrollController.hasClients) {
          await _formScrollController.animateTo(
            0,
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
          );
        }
      }
    } catch (exception) {
      if (mounted) _message(errorText(exception));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _showJobCheckingDialog() => showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 28),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(28, 30, 28, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // A still icon, not a spinner: the spinner never stopped,
              // so the popup looked stuck on loading (3 Dec).
              Center(
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: const BoxDecoration(
                    color: AppColors.brand50,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    LucideIcons.clipboardCheck,
                    color: AppColors.primary,
                    size: 32,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Job under review',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              // An edit of a posted job charges nothing: no "Payment received".
              Text(
                widget.job != null && !editingDraft
                    ? 'Changes saved. We’ll notify you once the updated job goes live.'
                    : 'Payment received. We’ll notify you once it goes live.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              Align(
                alignment: Alignment.center,
                child: FilledButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('View my jobs'),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Future<void> _suggestDescription() async {
    final title = titleController.text.trim();
    if (title.length < 3) {
      _message('Enter a job title first.');
      return;
    }
    setState(() => suggesting = true);
    try {
      final suggestions = await AppScope.of(context).api.suggestJobDescription(
        title: title,
        category: category,
        city: city,
        state: state,
        skills: selectedSkills.toList(),
        language: aiLanguage,
        details: _aiDetails(),
      );
      if (!mounted) return;
      // The drafts are in: stop the "Writing…" spinner before the choice
      // sheet opens, not after (it kept spinning behind the sheet).
      setState(() => suggesting = false);
      if (suggestions.isEmpty) {
        _message('No description suggestion is available right now.');
        return;
      }
      final selected = suggestions.length == 1
          ? suggestions.first
          : await showModalBottomSheet<String>(
              context: context,
              showDragHandle: true,
              builder: (context) => SafeArea(
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                  children: [
                    const Text(
                      'Choose a description',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ...suggestions.map(
                      (suggestion) => Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          title: Text(suggestion),
                          trailing: const Icon(LucideIcons.chevronRight),
                          onTap: () => Navigator.pop(context, suggestion),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
      if (selected != null) {
        setState(() {
          descriptionController.text = selected;
          // The red "Write a short description" stayed under the filled box.
          _fieldErrors.remove('description');
        });
      }
    } catch (exception) {
      if (mounted) _message(errorText(exception));
    } finally {
      if (mounted) setState(() => suggesting = false);
    }
  }

  /// Everything filled in so far, for the AI draft: it wrote "timings can be
  /// discussed after contact" about a job that said 9 AM – 6 PM, Mon–Sat.
  List<String> _aiDetails() => [
    if (areaController.text.trim().isNotEmpty)
      'Area: ${areaController.text.trim()}',
    'Openings: ${openingsController.text.isEmpty ? 1 : openingsController.text}',
    if (wageMinController.text.trim().isNotEmpty)
      'Monthly pay: ${_rupees(wageMinController.text)}${wageMaxController.text.trim().isEmpty ? '' : ' – ${_rupees(wageMaxController.text)}'}',
    if (givesIncentive) 'Bonus: ${_bonusText().replaceAll('\n', ', ')}',
    'Experience: ${_experienceText()}',
    'Who can apply: ${gender == 'male'
        ? 'Men'
        : gender == 'female'
        ? 'Women'
        : 'Men & women'}',
    'Shift: ${_shiftText().replaceAll('\n', ', ')}',
    'Working days: ${_daysText(workDays)}',
    'Work place: ${workMode == 'remote'
        ? 'Work from home'
        : workMode == 'both'
        ? 'Site or home'
        : 'At the workplace'}',
    if (selectedPerks.isNotEmpty) 'Perks: ${selectedPerks.join(', ')}',
    if (selectedQualifications.isNotEmpty)
      'Qualification: ${selectedQualifications.join(', ')}',
    requiresWorkerFee
        ? 'Fee or deposit from the karigar: ${_rupees(workerFeeAmountController.text)}${_feePurposes[workerFeePurposeController.text] == null ? '' : ' (${workerFeePurposeController.text == 'other' ? feeNoteController.text.trim() : _feePurposes[workerFeePurposeController.text]})'}'
        : 'Fee: none, free to join',
    if (otherRequirementsController.text.trim().isNotEmpty)
      'Note: ${otherRequirementsController.text.trim()}',
  ].map((line) => line.length > 200 ? line.substring(0, 200) : line).toList();

  void _message(String text, {String? field}) {
    if (!mounted) return;
    _errorBannerTimer?.cancel();
    setState(() {
      formErrors = [text];
      _summaryFollowsFields = false;
      if (field != null) _fieldErrors[field] = text;
    });
    _errorBannerTimer = Timer(const Duration(seconds: 5), () {
      if (mounted) setState(() => formErrors = const []);
    });
    if (_formScrollController.hasClients) {
      unawaited(
        _formScrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        ),
      );
    }
  }

  void _goNext() {
    final errors = _stepValidationErrors(_step);
    if (errors.isNotEmpty) {
      _showValidationErrors(errors);
      return;
    }
    _errorBannerTimer?.cancel();
    setState(() {
      formErrors = const [];
      _summaryFollowsFields = false;
      _fieldErrors.clear();
      // "From a city" is the default, so start it on the job's own city
      // instead of an empty box that fails the step.
      if (_step == 0 &&
          reach == 'city' &&
          (reachCity == null || reachCity!.isEmpty) &&
          city != null) {
        reachCity = city;
        reachState = state;
        reachCityController.text = city!;
      }
      _step++;
    });
  }

  final _fieldKeys = <String, GlobalKey>{};

  GlobalKey _keyFor(String field) =>
      _fieldKeys.putIfAbsent(field, GlobalKey.new);

  /// The widget a field error belongs to, where two errors share a row.
  static const _errorAnchor = {
    'incentiveMin': 'incentive',
    'experienceMax': 'experienceMin',
    'ageMax': 'ageMin',
    'coreHours': 'workHours',
    'feeNote': 'fee',
    'feeReceiver': 'fee',
    'state': 'place',
    'city': 'place',
  };

  /// Scrolls to the first wrong field; the form used to jump to the top,
  /// away from a bonus error half-way down.
  void _scrollToFirstError(Iterable<String> fields) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      for (final field in fields) {
        final target = _fieldKeys[_errorAnchor[field] ?? field]?.currentContext;
        if (target != null) {
          unawaited(
            Scrollable.ensureVisible(
              target,
              alignment: 0.15,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOut,
            ),
          );
          return;
        }
      }
      if (_formScrollController.hasClients) {
        unawaited(
          _formScrollController.animateTo(
            0,
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
          ),
        );
      }
    });
  }

  void _showValidationErrors(Map<String, String> errors) {
    if (!mounted) return;
    _errorBannerTimer?.cancel();
    setState(() {
      _fieldErrors
        ..clear()
        ..addAll(errors);
      // Name what is missing: a field at the bottom of the step (e.g. the
      // description) was easy to miss behind a general "fix the red fields".
      formErrors = errors.values.toSet().toList();
      _summaryFollowsFields = true;
    });
    _scrollToFirstError(errors.keys);
  }

  Map<String, String> _stepValidationErrors(int step) {
    final errors = <String, String>{};
    final wageMin = num.tryParse(wageMinController.text.trim());
    final wageMax = num.tryParse(wageMaxController.text.trim());
    if (step == 0) {
      if (titleController.text.trim().isEmpty) {
        errors['title'] = 'Enter the job title.';
      }
      if (category == null && !_otherCategorySelected) {
        errors['category'] = 'Pick the craft, or “Other”.';
      }
      if ((int.tryParse(openingsController.text) ?? 0) < 1) {
        errors['openings'] = 'Enter how many karigars you need.';
      }
      if (state == null) errors['state'] = 'Pick the state.';
      if (city == null) errors['city'] = 'Pick the city.';
      if (areaController.text.trim().isEmpty) {
        errors['area'] = 'Pick the area.';
      }
      if (wageMin != null && wageMax != null && wageMax < wageMin) {
        errors['wage'] = 'Pay: “To” is less than “From”.';
      }
      // A slip like 1500020000 used to reach the preview and fail only at
      // Post. No karigar job pays over ₹5 lakh a month (the server's cap
      // too; ₹20,00,091 went through on 4 Dec 2026).
      if ((wageMin ?? 0) > 500000 || (wageMax ?? 0) > 500000) {
        errors['wage'] = 'Monthly pay can be at most ₹5,00,000.';
      }
      if (givesIncentive) {
        final low = num.tryParse(incentiveMinController.text.trim()) ?? 0;
        final high = num.tryParse(incentiveMaxController.text.trim()) ?? 0;
        if (low <= 0) {
          errors['incentiveMin'] = 'Enter the minimum bonus amount.';
        }
        if (high <= 0) {
          errors['incentive'] = 'Enter the maximum bonus amount.';
        } else if (high < low) {
          errors['incentive'] = 'Bonus: “To” is less than “From”.';
        }
      }
    }
    if (step == 1) {
      final min = int.tryParse(experienceController.text.trim());
      final max = int.tryParse(experienceMaxController.text.trim());
      if (experienceLevel == 'experienced' && (min == null || min < 1)) {
        errors['experienceMin'] = 'Enter at least 1 year.';
      }
      if (experienceLevel == 'experienced' &&
          min != null &&
          max != null &&
          max < min) {
        errors['experienceMax'] = 'Experience: “To” is less than “From”.';
      }
      if (reach == 'nearby' && (reachKm < 1 || reachKm > 50)) {
        errors['reachCity'] = 'Choose a range between 1 and 50 km.';
      }
      if (reach == 'city' && (reachCity == null || reachState == null)) {
        errors['reachCity'] = 'Pick the city the karigars should come from.';
      }
      final ageMin = int.tryParse(ageMinController.text.trim());
      final ageMax = int.tryParse(ageMaxController.text.trim());
      if (ageMin != null && ageMin < 18) {
        errors['ageMin'] = 'Min age can’t be under 18.';
      }
      if (ageMax != null && ageMax < 18) {
        errors['ageMax'] = 'Max age can’t be under 18.';
      }
      if (ageMin != null && ageMax != null && ageMax < ageMin) {
        errors['ageMax'] = 'Max age can’t be less than min age.';
      }
    }
    if (step == 2) {
      if (shift == 'Rotational' &&
          (rotationalTimings.isEmpty ||
              rotationalTimings.any(
                (t) => t.start.isEmpty || t.end.isEmpty || t.start == t.end,
              ))) {
        errors['rotation'] = 'Give every shift a different From and To time.';
      }
      if (shift == 'Flexible') {
        final hours = num.tryParse(workHoursController.text.trim()) ?? 0;
        final most = workHoursPeriod == 'week' ? 168 : 24;
        if (hours <= 0 || hours > most) {
          errors['workHours'] = 'Enter 1 to $most hours a $workHoursPeriod.';
        }
        if (addCoreHours && (coreStartTime == null || coreEndTime == null)) {
          errors['coreHours'] = 'Pick both core working times.';
        } else if (_coreHoursError != null) {
          errors['coreHours'] = _coreHoursError!;
        }
      }
      final hasStart = interviewStartController.text.trim().isNotEmpty;
      final hasEnd = interviewEndController.text.trim().isNotEmpty;
      if (hasStart != hasEnd) {
        errors['interviewTime'] = 'Give both interview times, or neither.';
      }
      if (requiresWorkerFee) {
        if ((num.tryParse(workerFeeAmountController.text.trim()) ?? 0) <= 0) {
          errors['fee'] = 'Enter the fee amount.';
        }
        if (workerFeePurposeController.text == 'other' &&
            feeNoteController.text.trim().isEmpty) {
          errors['feeNote'] = 'Explain why this fee or deposit is required.';
        }
        if (feeReceiver == null) {
          errors['feeReceiver'] = 'Say who receives the fee or deposit.';
        }
      }
    }
    if (step == 3) {
      if (descriptionController.text.trim().isEmpty) {
        errors['description'] =
            'Write a short description, or tap “Write with AI”.';
      }
      if (hiringUrgency == null) {
        errors['joining'] = 'Pick when the karigar should join.';
      }
    }
    if (step == 3 && contact != 'Apply in the app') {
      if (contactNameController.text.trim().isEmpty) {
        errors['contactName'] = 'Enter the contact person’s name.';
      }
      if (contactDesignationController.text.trim().isEmpty) {
        errors['designation'] = 'Enter the contact person’s designation.';
      }
      if (!RegExp(
        r'^[6-9]\d{9}$',
      ).hasMatch(contactPhoneController.text.trim())) {
        errors['phone'] = 'Enter a valid 10-digit mobile number.';
      }
      if (contactCompanyController.text.trim().isEmpty) {
        errors['company'] = 'Enter the company name.';
      }
      if (!looksLikeEmail(contactEmailController.text)) {
        errors['email'] = 'Enter a valid contact email.';
      } else if (!_emailVerified) {
        errors['email'] = 'Verify your email using the code we sent.';
      }
      if (contactAddressController.text.trim().isEmpty) {
        errors['companyAddress'] = 'Enter the company’s complete address.';
      }
    }
    return errors;
  }

  Widget _dayChips(Set<String> selected) => Wrap(
    spacing: 6,
    runSpacing: 6,
    children: ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun']
        .map(
          (day) => _Choice(
            text: day,
            selected: selected.contains(day),
            onTap: () => setState(
              () => selected.contains(day)
                  ? selected.remove(day)
                  : selected.add(day),
            ),
          ),
        )
        .toList(),
  );

  @override
  void dispose() {
    _titleDebounce?.cancel();
    _reachCityDebounce?.cancel();
    _locationDebounce?.cancel();
    _errorBannerTimer?.cancel();
    workHoursController.removeListener(_refreshCoreHoursValidation);
    titleController.removeListener(_titleChanged);
    titleController.dispose();
    openingsController.dispose();
    experienceController.dispose();
    experienceMaxController.dispose();
    wageMinController.dispose();
    wageMaxController.dispose();
    descriptionController.dispose();
    contactPhoneController.dispose();
    addressController.dispose();
    areaController.dispose();
    shiftStartController.dispose();
    shiftEndController.dispose();
    workHoursController.dispose();
    contactNameController.dispose();
    contactDesignationController.dispose();
    perkController.dispose();
    incentiveMaxController.dispose();
    incentiveTypeController.dispose();
    otherRequirementsController.dispose();
    ageMinController.dispose();
    ageMaxController.dispose();
    interviewStartController.dispose();
    interviewEndController.dispose();
    interviewAddressController.dispose();
    workerFeePurposeController.dispose();
    reachCityController.dispose();
    customSkillController.dispose();
    customLanguageController.dispose();
    customAssetController.dispose();
    incentiveMinController.dispose();
    feeNoteController.dispose();
    contactCompanyController.dispose();
    contactEmailController.dispose();
    contactAddressController.dispose();
    customQualificationController.dispose();
    customCertificationController.dispose();
    workerFeeAmountController.dispose();
    _formScrollController.removeListener(_onFormScroll);
    _formScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Each step opens at its top. The scroll offset used to carry over, so
    // the next step opened half-way down.
    if (_shownStep != _step) {
      _shownStep = _step;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _step == 3) _loadMatches();
        if (mounted && _formScrollController.hasClients) {
          _formScrollController.jumpTo(0);
        }
      });
    }
    return _buildStepWizard(context);
  }

  Widget _buildStepWizard(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBack();
      },
      child: _wizardScaffold(context, colors),
    );
  }

  Widget _wizardScaffold(BuildContext context, ColorScheme colors) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft),
          onPressed: _handleBack,
        ),
        title: Text(
          widget.job == null ? 'Post a Job' : 'Edit Job',
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
      ),
      body: referenceLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                _wizardStepper(),
                Expanded(
                  child: ListView(
                    controller: _formScrollController,
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                    children: [
                      // Always one slot, empty or not. A box that came and
                      // went moved the form down the list: the field being
                      // typed in lost its focus on the first letter.
                      if (_summaryErrors.isEmpty)
                        const SizedBox.shrink()
                      else
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _JobErrorSummary(
                            errors: _summaryErrors,
                            onDismiss: () => setState(() {
                              formErrors = const [];
                              _summaryFollowsFields = false;
                            }),
                          ),
                        ),
                      if (_step == 0) _stepOneContent(),
                      if (_step == 1) _stepTwoContent(),
                      if (_step == 2) _stepThreeContent(),
                      if (_step == 3) _stepFourContent(),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 11, 16, 20),
                  decoration: BoxDecoration(
                    color: colors.surface,
                    border: Border(
                      top: BorderSide(color: colors.outlineVariant),
                    ),
                  ),
                  child: Row(
                    children: [
                      if (canDraft)
                        Expanded(
                          child: OutlinedButton(
                            onPressed: loading ? null : () => _submit('draft'),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size.fromHeight(48),
                              foregroundColor: colors.onSurface,
                              side: BorderSide(color: colors.outlineVariant),
                            ),
                            child: Text(
                              widget.job == null ? 'Save draft' : 'Save draft',
                            ),
                          ),
                        ),
                      if (canDraft) const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton(
                          onPressed: loading
                              ? null
                              : _step < 3
                              ? _goNext
                              : () => _submit(canDraft ? 'active' : liveStatus),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(48),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: Text(
                                  loading
                                      ? 'Saving...'
                                      : _step < 3
                                      ? 'Next'
                                      : widget.job == null
                                      ? 'Post job'
                                      : editingDraft
                                      ? 'Publish'
                                      : 'Save changes',
                                ),
                              ),
                              if (!loading) ...[
                                const SizedBox(width: 6),
                                Icon(
                                  _step < 3
                                      ? LucideIcons.arrowRight
                                      : LucideIcons.send,
                                  size: 17,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Widget _chips(
    List<String> values,
    Set<String> selected, {
    required bool multi,
  }) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: values
        .map(
          (value) => _Choice(
            text: _chipLabel(value),
            selected: selected.contains(value),
            onTap: () => setState(() {
              selected.contains(value)
                  ? selected.remove(value)
                  : selected.add(value);
            }),
          ),
        )
        .toList(),
  );

  Widget _chipsWithCustom(
    List<String> defaults,
    Set<String> selected, {
    bool Function(String value)? hidden,
  }) {
    final values = [
      ...defaults,
      ...selected.where(
        (value) =>
            !defaults.contains(value) && !(hidden?.call(value) ?? false),
      ),
    ];
    return _chips(values, selected, multi: true);
  }

  String _chipLabel(String value) =>
      {
        'any': 'Anyone',
        'freshers': 'Freshers',
        'experienced': 'Experienced',
        'both': 'Men & women',
        'male': 'Men',
        'female': 'Women',
        'basic': 'Basic',
        'good': 'Good',
        'fluent': 'Fluent',
        'nearby': 'Nearby',
        'city': 'From a city',
      }[value] ??
      value;

  Widget _singleChips(
    List<String> values,
    String selected,
    ValueChanged<String> onChanged,
  ) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: values
        .map(
          (value) => _Choice(
            text: _chipLabel(value),
            selected: value == selected,
            onTap: () => onChanged(value),
          ),
        )
        .toList(),
  );

  Future<void> _choose(
    String title,
    List<String> values,
    ValueChanged<String> onSelected, {
    bool citySearch = false,
  }) async {
    if (values.isEmpty) {
      _message('Options are not available yet. Please try again.');
      return;
    }
    final result = await showSearchableOptionSheet(
      context,
      title: title,
      values: values,
      citySearch: citySearch,
      stateName: state,
    );
    if (result != null) onSelected(result);
  }
}

class _ShiftDefault {
  const _ShiftDefault(this.start, this.end);
  final String start, end;
}

class _ShiftTiming {
  _ShiftTiming(this.start, this.end);
  String start, end;
}

class _JobProfile {
  const _JobProfile({required this.title, required this.category});

  final String title;
  final String category;
}

class _JobTitlePicker extends StatefulWidget {
  const _JobTitlePicker({
    super.key,
    required this.controller,
    required this.profiles,
    required this.onProfileSelected,
    required this.onAddOwnTitle,
    this.hasError = false,
  });

  final TextEditingController controller;
  final List<_JobProfile> profiles;
  final ValueChanged<_JobProfile> onProfileSelected;
  final VoidCallback onAddOwnTitle;
  final bool hasError;

  @override
  State<_JobTitlePicker> createState() => _JobTitlePickerState();
}

class _JobTitlePickerState extends State<_JobTitlePicker> {
  final _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_changed);
    _focusNode.addListener(_changed);
  }

  @override
  void didUpdateWidget(covariant _JobTitlePicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_changed);
      widget.controller.addListener(_changed);
    }
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    widget.controller.removeListener(_changed);
    _focusNode
      ..removeListener(_changed)
      ..dispose();
    super.dispose();
  }

  int _rank(_JobProfile profile, String query) {
    final title = profile.title.toLowerCase();
    if (title.startsWith(query)) return 0;
    if (title
        .split(RegExp(r'[^a-z0-9]+'))
        .any((word) => word.startsWith(query))) {
      return 1;
    }
    return 2;
  }

  @override
  Widget build(BuildContext context) {
    final query = widget.controller.text.trim();
    final normalized = query.toLowerCase();
    final matches = normalized.isEmpty
        ? <_JobProfile>[]
        : widget.profiles
              .where(
                (profile) => profile.title.toLowerCase().contains(normalized),
              )
              .toList();
    matches.sort((a, b) {
      final rank = _rank(a, normalized).compareTo(_rank(b, normalized));
      return rank != 0 ? rank : a.title.compareTo(b.title);
    });
    final exactMatch = widget.profiles.any(
      (profile) => profile.title.toLowerCase() == normalized,
    );
    final showChoices = _focusNode.hasFocus && query.isNotEmpty;
    final colors = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: widget.controller,
          focusNode: _focusNode,
          maxLength: 255,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(
            hintText: context.tr('Type job title'),
            counterText: '',
            prefixIcon: Icon(LucideIcons.search, size: 18),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: widget.hasError ? AppColors.rose : AppColors.line,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: widget.hasError ? AppColors.rose : AppColors.primary,
                width: 1.5,
              ),
            ),
          ),
        ),
        if (showChoices)
          // A Material, not a coloured Container: the ListTiles paint their
          // tap ink on it, which a Container's colour would hide.
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Material(
              color: colors.surfaceContainerLow,
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: colors.outlineVariant),
              ),
              child: Column(
                children: [
                  ...matches
                      .take(8)
                      .map(
                        (profile) => _JobTitleOption(
                          profile: profile,
                          query: query,
                          onTap: () {
                            widget.onProfileSelected(profile);
                            _focusNode.unfocus();
                          },
                        ),
                      ),
                  if (!exactMatch)
                    ListTile(
                      dense: true,
                      leading: Icon(
                        LucideIcons.plus,
                        color: colors.primary,
                        size: 18,
                      ),
                      title: Text('Add "$query"'),
                      onTap: () {
                        widget.onAddOwnTitle();
                        _focusNode.unfocus();
                      },
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _JobTitleOption extends StatelessWidget {
  const _JobTitleOption({
    required this.profile,
    required this.query,
    required this.onTap,
  });

  final _JobProfile profile;
  final String query;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final title = profile.title;
    final index = title.toLowerCase().indexOf(query.toLowerCase());
    final style = DefaultTextStyle.of(context).style;
    final highlighted = index < 0
        ? TextSpan(text: title)
        : TextSpan(
            children: [
              TextSpan(text: title.substring(0, index)),
              TextSpan(
                text: title.substring(index, index + query.length),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              TextSpan(text: title.substring(index + query.length)),
            ],
          );
    return ListTile(
      dense: true,
      title: Text.rich(highlighted, style: style),
      trailing: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 105),
        child: Text(
          profile.category,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.end,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            fontSize: 11,
          ),
        ),
      ),
      onTap: onTap,
    );
  }
}

class _WorkInterviewCard extends StatelessWidget {
  const _WorkInterviewCard({
    required this.workMode,
    required this.workModes,
    required this.onWorkModeChanged,
  });
  final String workMode;
  final List<Map<String, String>> workModes;
  final ValueChanged<String> onWorkModeChanged;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    Widget options(
      List<Map<String, String>> values,
      String selected,
      ValueChanged<String> onChanged,
    ) => Column(
      children: values.map((item) {
        final value = item['value']!;
        final active = selected == value;
        return Padding(
          padding: const EdgeInsets.only(top: 8),
          child: InkWell(
            onTap: () => onChanged(value),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
              decoration: BoxDecoration(
                color: active ? context.brandTint : colors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: active ? AppColors.primary : AppColors.line,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    active ? LucideIcons.circleDot : LucideIcons.circle,
                    size: 18,
                    color: active ? AppColors.primary : AppColors.line,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item['label']!,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: colors.onSurface,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(switch (value) {
                          'on_site' => 'Comes to your workshop or site',
                          'remote' => 'Works from their own home',
                          _ => 'Either: the karigar chooses',
                        }, style: TextStyle(color: colors.onSurfaceVariant)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
    // The card around it has the title; this printed it a second time
    // inside a box of its own.
    return options(workModes, workMode, onWorkModeChanged);
  }
}

class _AiHelpCard extends StatelessWidget {
  const _AiHelpCard({
    required this.shortlistEnabled,
    required this.callEnabled,
    required this.shortlistAvailable,
    required this.callAvailable,
    required this.onShortlistChanged,
    required this.onCallChanged,
    required this.creditsEnabled,
    required this.creditsCanEnable,
    required this.creditsBalance,
    required this.creditsMinForJob,
    required this.onRecharge,
  });

  final bool shortlistEnabled, callEnabled, shortlistAvailable, callAvailable;
  final ValueChanged<bool>? onShortlistChanged, onCallChanged;
  final bool creditsEnabled, creditsCanEnable;
  final int creditsBalance, creditsMinForJob;
  final VoidCallback onRecharge;

  @override
  Widget build(BuildContext context) => Card(
    color: context.brandTint,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'AI help',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          _AiSwitch(
            title: 'AI shortlist',
            description:
                'AI scores every applicant. Strong matches are shortlisted for you and clear mismatches are turned down.',
            value: shortlistEnabled,
            onChanged: onShortlistChanged,
            note: shortlistAvailable
                ? null
                : 'Switched off by the admin right now.',
          ),
          const Divider(height: 22),
          _AiSwitch(
            title: 'AI screening call',
            description:
                'An AI agent calls each auto-shortlisted karigar to check they are still interested and asks a few first questions. You get the answers.',
            value: callEnabled,
            onChanged: !creditsEnabled || creditsCanEnable
                ? onCallChanged
                : null,
            note: !callAvailable
                ? 'Switched off by the admin right now.'
                : !shortlistEnabled
                ? 'Needs AI shortlist on.'
                : creditsEnabled && !creditsCanEnable
                ? 'AI call credits: $creditsBalance · needs at least $creditsMinForJob to switch AI calls on.'
                : null,
          ),
          if (creditsEnabled) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: context.softSurface,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        text: 'AI call credits: ',
                        style: TextStyle(color: context.mutedText),
                        children: [
                          TextSpan(
                            text: '$creditsBalance',
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.onSurface,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: onRecharge,
                    child: const Text('Recharge'),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            'Your AI preferences are applied when you save or publish this job.',
            style: TextStyle(color: context.mutedText, fontSize: 11.5),
          ),
        ],
      ),
    ),
  );
}

class _AiSwitch extends StatelessWidget {
  const _AiSwitch({
    required this.title,
    required this.description,
    required this.value,
    required this.onChanged,
    this.note,
  });

  final String title, description;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? note;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onChanged == null ? null : () => onChanged!(!value),
    borderRadius: BorderRadius.circular(12),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: onChanged == null ? context.mutedText : null,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  description,
                  style: TextStyle(color: context.mutedText, fontSize: 12),
                ),
                if (note != null) ...[
                  const SizedBox(height: 5),
                  Text(
                    note!,
                    style: TextStyle(color: context.mutedText, fontSize: 12),
                  ),
                ],
              ],
            ),
          ),
          Switch(value: value, onChanged: onChanged),
        ],
      ),
    ),
  );
}

class _Label extends StatelessWidget {
  const _Label(this.text, {this.required = false});
  final String text;
  final bool required;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 7),
    child: Text.rich(
      TextSpan(
        children: [
          TextSpan(text: text),
          if (required)
            const TextSpan(
              text: ' *',
              style: TextStyle(color: AppColors.rose),
            ),
        ],
        style: TextStyle(
          color: Theme.of(context).colorScheme.onSurface,
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
  );
}

class _JobErrorSummary extends StatelessWidget {
  const _JobErrorSummary({required this.errors, required this.onDismiss});
  final List<String> errors;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
    decoration: BoxDecoration(
      color: AppColors.rose.withValues(alpha: .10),
      border: Border.all(color: AppColors.rose.withValues(alpha: .4)),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 2),
          child: Icon(LucideIcons.circleAlert, color: AppColors.rose, size: 18),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Please fix these details',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 3),
              ...errors.map(
                (error) =>
                    Text('• $error', style: const TextStyle(fontSize: 12)),
              ),
            ],
          ),
        ),
        IconButton(
          visualDensity: VisualDensity.compact,
          onPressed: onDismiss,
          icon: const Icon(LucideIcons.x, size: 18),
        ),
      ],
    ),
  );
}

class _Input extends StatelessWidget {
  const _Input({
    super.key,
    required this.hint,
    this.prefix,
    this.lines = 1,
    this.controller,
    this.number = false,
    this.maxLength,
    this.errorText,
    this.onChanged,
    this.onSubmitted,
    this.onTap,
    this.formatters,
  });
  final String hint;

  /// For a text box: e.g. Enter continuing a bullet list.
  final List<TextInputFormatter>? formatters;

  /// "₹ " in front of an amount.
  final String? prefix;
  final int lines;
  final TextEditingController? controller;
  final bool number;
  final int? maxLength;
  final String? errorText;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    onSubmitted: onSubmitted,
    onChanged: onChanged,
    onTap: onTap,
    keyboardType: number ? TextInputType.number : TextInputType.text,
    inputFormatters: number
        ? [
            ...?formatters,
            FilteringTextInputFormatter.digitsOnly,
            if (maxLength != null) LengthLimitingTextInputFormatter(maxLength),
          ]
        : formatters,
    maxLines: lines,
    maxLength: maxLength,
    decoration: InputDecoration(
      hintText: hint,
      prefixText: prefix,
      errorText: errorText,
      // Under a half-width box the error was cut to "Maximum can’…".
      errorMaxLines: 5,
      counterText: '',
    ),
  );
}

/// "₹15,000 – ₹20,000 a month" under two amount boxes, as typed.
class _AmountEcho extends StatelessWidget {
  const _AmountEcho({required this.low, required this.high, this.suffix = ''});
  final TextEditingController low, high;
  final String suffix;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([low, high]),
    builder: (context, _) {
      final a = low.text.trim(), b = high.text.trim();
      if (a.isEmpty && b.isEmpty) return const SizedBox.shrink();
      final text = a.isEmpty
          ? 'Up to ${_rupees(b)}'
          : b.isEmpty
          ? _rupees(a)
          : '${_rupees(a)} – ${_rupees(b)}';
      return Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Text(
          '$text$suffix',
          style: TextStyle(
            color: context.mutedText,
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
    },
  );
}

class _Select extends StatelessWidget {
  const _Select(this.text, {super.key, this.onTap, this.errorText});
  final String text;
  final VoidCallback? onTap;
  final String? errorText;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            height: 52,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: colors.surface,
              border: Border.all(
                color: errorText == null ? AppColors.line : AppColors.rose,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(text, style: const TextStyle(fontSize: 14)),
                ),
                const Icon(LucideIcons.chevronDown, size: 16),
              ],
            ),
          ),
        ),
        if (errorText != null) _InlineFieldError(errorText!),
      ],
    );
  }
}

class _InlineFieldError extends StatelessWidget {
  const _InlineFieldError(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 6, left: 2),
    child: Text(
      text,
      style: const TextStyle(color: AppColors.rose, fontSize: 12, height: 1.2),
    ),
  );
}

class _Hint extends StatelessWidget {
  const _Hint(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 6),
    child: Text(
      text,
      style: TextStyle(
        color: Theme.of(context).colorScheme.onSurfaceVariant,
        fontSize: 11.5,
      ),
    ),
  );
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.text,
    required this.selected,
    required this.onTap,
  });
  final String text;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        constraints: const BoxConstraints(minHeight: 34),
        // Same size selected or not: a ✓ that widened the chip moved the
        // chips after it, and a quick second tap hit the wrong one.
        padding: const EdgeInsets.fromLTRB(13, 7, 13, 7),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : context.cardSurface,
          border: Border.all(
            color: selected ? AppColors.primary : colors.outlineVariant,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: selected
              ? const [
                  BoxShadow(
                    color: Color(0x33BF3A16),
                    blurRadius: 8,
                    offset: Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                text,
                style: TextStyle(
                  color: selected ? Colors.white : colors.onSurface,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The icon in front of a section title: a tinted rounded square, so each
/// section starts with a clear marker.
class _HeadingIcon extends StatelessWidget {
  const _HeadingIcon(this.icon);
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    width: 34,
    height: 34,
    decoration: BoxDecoration(
      color: context.brandTint,
      border: Border.all(color: context.brandTintBorder),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Icon(icon, size: 18, color: context.accentText(AppColors.primary)),
  );
}

/// 15000.0 as "15000" for an input box.
String _plainAmount(num value) =>
    value == value.roundToDouble() ? value.round().toString() : '$value';

/// A typed amount as rupees with Indian grouping: "15000" is "₹15,000".
String _rupees(String typed) {
  final value = num.tryParse(typed.trim());
  if (value == null) return '₹$typed';
  final whole = value.round().toString();
  if (whole.length <= 3) return '₹$whole';
  final last3 = whole.substring(whole.length - 3);
  var rest = whole.substring(0, whole.length - 3);
  final groups = <String>[];
  while (rest.length > 2) {
    groups.insert(0, rest.substring(rest.length - 2));
    rest = rest.substring(0, rest.length - 2);
  }
  if (rest.isNotEmpty) groups.insert(0, rest);
  return '₹${groups.join(',')},$last3';
}

/// Asked when leaving the job form with unsaved changes. Three stacked
/// full-width choices: the safe one first, leaving last and in red. The old
/// AlertDialog squeezed three buttons into one row and they wrapped unevenly.
class _LeaveFormDialog extends StatelessWidget {
  const _LeaveFormDialog({required this.canDraft});
  final bool canDraft;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    const buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(12)),
    );
    const buttonSize = Size.fromHeight(48);
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 28),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 24, 22, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: context.brandTint,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                LucideIcons.fileWarning,
                color: AppColors.primary,
                size: 24,
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Leave without saving?',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              canDraft
                  ? 'Your changes will be lost. Save a draft to finish it later.'
                  : 'Your changes to this job will be lost.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                height: 1.4,
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 22),
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: buttonSize,
                shape: buttonShape,
              ),
              onPressed: () => Navigator.pop(context, 'stay'),
              child: const Text('Keep editing'),
            ),
            if (canDraft) ...[
              const SizedBox(height: 10),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: buttonSize,
                  shape: buttonShape,
                ),
                onPressed: () => Navigator.pop(context, 'draft'),
                child: const Text('Save draft'),
              ),
            ],
            const SizedBox(height: 4),
            TextButton(
              style: TextButton.styleFrom(
                minimumSize: buttonSize,
                foregroundColor: colors.error,
                shape: buttonShape,
              ),
              onPressed: () => Navigator.pop(context, 'leave'),
              child: const Text('Leave without saving'),
            ),
          ],
        ),
      ),
    );
  }
}
