import 'onboarding_screen.dart';
import 'dart:async';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:employer_kariger_app/core/business_name.dart';
import 'package:employer_kariger_app/core/gstin.dart';
import 'dart:ui' as ui;
import 'package:employer_kariger_app/core/analytics/meta_analytics.dart';
import 'package:employer_kariger_app/core/app_strings.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';
import '../../widgets/localized_text.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:employer_kariger_app/core/api/api_exception.dart';
import 'package:employer_kariger_app/core/app_scope.dart';
import 'package:employer_kariger_app/core/area_pin.dart';
import 'package:employer_kariger_app/widgets/searchable_option_sheet.dart';
import 'package:employer_kariger_app/core/theme.dart';
import 'package:employer_kariger_app/screens/dashboard/main_shell.dart';
import 'package:employer_kariger_app/screens/profile/kyc_screen.dart';
import 'package:employer_kariger_app/widgets/location_map.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

class RegistrationScreen extends StatefulWidget {
  const RegistrationScreen({super.key});

  @override
  State<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> {
  int step = 0;
  String hiringAs = 'business';
  String companySize = '11\u201350';
  final selectedTrades = <String>{};
  final nameController = TextEditingController();
  final companyController = TextEditingController();
  final legalNameController = TextEditingController();
  final addressController = TextEditingController();
  final areaController = TextEditingController();
  final gstinController = TextEditingController();
  final panController = TextEditingController();
  final gstinFocusNode = FocusNode();
  final panFocusNode = FocusNode();
  final industryOtherController = TextEditingController();
  final otherSkillController = TextEditingController();
  String? industry;
  String? hiringFrequency;
  String? state;
  String? city;
  LatLng? selectedLocation;
  bool loading = false;
  bool finishingVerification = false;
  bool locating = false;
  bool referenceLoading = false;
  bool _loadedReference = false;
  List<String> setupErrors = const [];
  Timer? _setupErrorTimer;
  String? gstinError;

  /// A PAN problem shows under the PAN box, not the GST one.
  String? panError;
  List<String> industries = const [];
  List<String> states = const [];
  List<String> cities = const [];

  /// The areas of [_areasFor] ("state/city").
  List<Map<String, dynamic>> _areas = const [];
  String? _areasFor;
  bool _areasLoading = false;
  List<String> availableTrades = trades;
  Map<String, List<String>> hiringSkills = const {};
  List<Map<String, dynamic>> individualWorkTypes = const [];
  // This remains dynamic so hot reload can retain the previous List<String>
  // state while newer API responses provide key/label objects.
  List<dynamic> hiringFrequencies = const [
    {'value': 'one_time', 'label': 'One-time work'},
    {'value': 'occasional', 'label': 'Occasional'},
    {'value': 'regular', 'label': 'Regular / Monthly'},
  ];
  List<String> hiringAsOptions = const ['business', 'contractor', 'individual'];
  List<String> companySizes = const [
    '1\u201310',
    '11\u201350',
    '51\u2013200',
    '200+',
  ];

  String _hiringAsLabel(String value) => switch (value) {
    'business' => 'Business / Company',
    'contractor' => 'Contractor',
    'individual' => 'Individual / Household',
    _ => value,
  };

  /// Until the reference list arrives: the platform's crafts, not
  /// plumbing and driving (3 Dec QA).
  static const trades = [
    'Tailoring',
    'Kadhai / Embroidery',
    'Bunai / Knitting',
    'Weaving',
    'Crochet',
    'Pottery / Handmade Pots',
    'Wood Carving',
    'Handmade Jewellery',
    'Electrician',
  ];

  /// Nothing is saved before the earlier answers are back on the form (they
  /// would be overwritten with blanks), nor after sign-up is done.
  bool _draftReady = false;
  bool _signupDone = false;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Leaving the app keeps what is typed on the step in hand too, not only
    // the steps already passed with Continue.
    _lifecycle = AppLifecycleListener(
      onInactive: () => unawaited(_saveDraft()),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loadedReference) {
      _loadedReference = true;
      _loadReference();
      unawaited(_restoreDraft().whenComplete(() => _draftReady = true));
    }
  }

  // Sign-up is sent to the server only at the end. A half-done sign-up,
  // reopened, started again from an empty step 1; the answers are now kept
  // on the phone (per number) until sign-up finishes.
  String get _draftKey =>
      'signup_draft_${AppScope.of(context).auth.user?['phone'] ?? ''}';

  Future<void> _saveDraft() async {
    if (!mounted || !_draftReady || _signupDone) return;
    // Read before the first await: the screen may be gone after it.
    final key = _draftKey;
    final answers = jsonEncode({
      'step': step,
      'name': nameController.text,
      'hiring_as': hiringAs,
      'company': companyController.text,
      'legal_name': legalNameController.text,
      'company_size': companySize,
      'industry': industry,
      'industry_other': industryOtherController.text,
      'hiring_frequency': hiringFrequency,
      'state': state,
      'city': city,
      'area': areaController.text,
      'address': addressController.text,
      'lat': selectedLocation?.latitude,
      'lng': selectedLocation?.longitude,
      'trades': selectedTrades.toList(),
      'gstin': gstinController.text,
      'pan': panController.text,
    });
    final prefs = await SharedPreferences.getInstance();
    if (!_signupDone) await prefs.setString(key, answers);
  }

  Future<void> _clearDraft() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_draftKey);
  }

  Future<void> _restoreDraft() async {
    final key = _draftKey;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(key);
    if (raw == null || !mounted) return;
    final Map<String, dynamic> draft;
    try {
      draft = Map<String, dynamic>.from(jsonDecode(raw) as Map);
    } catch (_) {
      await prefs.remove(key);
      return;
    }
    String? text(String k) {
      final v = draft[k];
      return v is String && v.isNotEmpty ? v : null;
    }

    setState(() {
      nameController.text = text('name') ?? nameController.text;
      hiringAs = text('hiring_as') ?? hiringAs;
      companyController.text = text('company') ?? '';
      legalNameController.text = text('legal_name') ?? '';
      companySize = text('company_size') ?? companySize;
      industry = text('industry');
      industryOtherController.text = text('industry_other') ?? '';
      hiringFrequency = text('hiring_frequency');
      areaController.text = text('area') ?? '';
      addressController.text = text('address') ?? '';
      gstinController.text = text('gstin') ?? '';
      panController.text = text('pan') ?? '';
      final lat = draft['lat'], lng = draft['lng'];
      if (lat is num && lng is num) {
        selectedLocation = LatLng(lat.toDouble(), lng.toDouble());
      }
      selectedTrades
        ..clear()
        ..addAll((draft['trades'] as List? ?? const []).map((e) => '$e'));
      final saved = draft['step'];
      if (saved is int) step = saved.clamp(0, 4);
      _applyIndustrySkills();
    });
    final savedState = text('state');
    final savedCity = text('city');
    if (savedState != null) {
      final savedArea = areaController.text;
      await _loadCities(savedState);
      if (mounted) areaController.text = savedArea;
      if (mounted && savedCity != null) {
        setState(() {
          city = savedCity;
          if (!cities.contains(savedCity)) cities = [...cities, savedCity];
        });
      }
    }
  }

  Future<void> _loadReference() async {
    setState(() => referenceLoading = true);
    try {
      final response = await AppScope.of(context).api.reference();
      if (!mounted) return;
      setState(() {
        industries = List<String>.from(
          (response['industries'] as List? ?? const []).map((e) => '$e'),
        );
        states = List<String>.from(
          (response['states'] as List? ?? const [])
              .map((e) {
                if (e is Map) return '${e['name'] ?? e['label'] ?? ''}';
                return '$e';
              })
              .where((e) => e.isNotEmpty),
        );
        final categories = List<String>.from(
          (response['job_categories'] as List? ?? const [])
              .map((e) {
                if (e is Map) return '${e['name'] ?? e['label'] ?? ''}';
                return '$e';
              })
              .where((e) => e.isNotEmpty),
        );
        if (categories.isNotEmpty) availableTrades = categories;
        individualWorkTypes =
            (response['individual_work_types'] as List? ?? const [])
                .whereType<Map>()
                .map((item) => Map<String, dynamic>.from(item))
                .toList();
        final rawSkills = response['hiring_skills'] as Map? ?? const {};
        hiringSkills = rawSkills.map(
          (key, value) => MapEntry(
            '$key',
            List<String>.from(
              (value as List? ?? const []).map((item) => '$item'),
            ),
          ),
        );
        final frequencies =
            (response['hiring_frequencies'] as List? ?? const [])
                .map((item) {
                  if (item is Map) {
                    final value =
                        '${item['key'] ?? item['value'] ?? item['id'] ?? ''}';
                    final label = '${item['label'] ?? item['name'] ?? value}';
                    return value.isEmpty
                        ? null
                        : {'value': value, 'label': label};
                  }
                  final value = '$item';
                  return value.isEmpty
                      ? null
                      : {'value': value, 'label': _frequencyLabel(value)};
                })
                .whereType<Map<String, String>>()
                .toList();
        _applyIndustrySkills();
        if (frequencies.isNotEmpty) hiringFrequencies = frequencies;
        final remoteHiringAs = List<String>.from(
          (response['hiring_as'] as List? ?? const []).map((e) => '$e'),
        );
        final remoteCompanySizes = List<String>.from(
          (response['company_sizes'] as List? ?? const []).map((e) => '$e'),
        );
        if (remoteHiringAs.isNotEmpty) {
          hiringAsOptions = remoteHiringAs;
          if (!hiringAsOptions.contains(hiringAs)) {
            hiringAs = hiringAsOptions.first;
          }
        }
        if (remoteCompanySizes.isNotEmpty) {
          companySizes = remoteCompanySizes;
          if (!companySizes.contains(companySize)) {
            companySize = companySizes.first;
          }
        }
      });
    } catch (_) {
      // The form remains usable with its bundled fallback choices.
    } finally {
      if (mounted) setState(() => referenceLoading = false);
    }
  }

  /// Step 4's skills are those of the picked industry. After a restart the
  /// saved industry and the reference list arrive in either order, and every
  /// craft was offered instead.
  void _applyIndustrySkills() {
    final picked = industry;
    if (picked == null) return;
    final skills = _skillsForIndustry(picked);
    // Without the reference list yet, nothing is known about this industry.
    if (skills.isEmpty && hiringSkills.isEmpty) return;
    availableTrades = [
      ...skills,
      ...selectedTrades.where((trade) => !skills.contains(trade)),
    ];
  }

  void _selectIndustry(String value) {
    setState(() {
      industry = value;
      if (value != 'Other') industryOtherController.clear();
      availableTrades = _skillsForIndustry(value);
      selectedTrades.clear();
    });
    _refreshSetupErrors();
  }

  List<String> _skillsForIndustry(String value) {
    final mapped = hiringSkills[value];
    if (mapped != null) return mapped;
    final workType = individualWorkTypes
        .cast<Map<String, dynamic>?>()
        .firstWhere(
          (item) => '${item?['name'] ?? item?['label'] ?? ''}' == value,
          orElse: () => null,
        );
    return workType == null
        ? const []
        : (workType['skills'] as List? ?? const [])
              .map((skill) => '$skill')
              .where((skill) => skill.isNotEmpty)
              .toList();
  }

  String _frequencyLabel(String value) => switch (value) {
    'one_time' => 'One-time work',
    'occasional' => 'Occasional',
    'regular' => 'Regular / Monthly',
    _ => value,
  };

  Map<String, String>? _frequencyOption(dynamic item) {
    if (item is Map) {
      final value = '${item['value'] ?? item['key'] ?? item['id'] ?? ''}';
      if (value.isEmpty) return null;
      return {
        'value': value,
        'label': '${item['label'] ?? item['name'] ?? value}',
      };
    }
    final value = '$item';
    // A running hot-reloaded screen may still hold values that the previous
    // implementation converted from an API object into this Dart map string.
    final legacy = RegExp(
      r'^\{\s*(?:key|value)\s*:\s*([^,}]+),\s*label\s*:\s*([^}]+)\s*\}$',
    ).firstMatch(value);
    if (legacy != null) {
      return {
        'value': legacy.group(1)!.trim(),
        'label': legacy.group(2)!.trim(),
      };
    }
    return value.isEmpty
        ? null
        : {'value': value, 'label': _frequencyLabel(value)};
  }

  Future<void> _loadCities(String selectedState) async {
    setState(() {
      if (selectedState != state) areaController.clear();
      state = selectedState;
      city = null;
      cities = const [];
      referenceLoading = true;
    });
    try {
      final result = await AppScope.of(context).api.cities(selectedState);
      if (mounted) {
        setState(() => cities = result);
        _refreshSetupErrors();
      }
    } catch (_) {
      _message('Could not load cities. Please try again.');
    } finally {
      if (mounted) setState(() => referenceLoading = false);
    }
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
    await _choose(
      title: 'Select area in $city',
      values: [for (final area in _areas) '${area['name']}'],
      allowCustom: true,
      onSelected: (picked) {
        final listed = _areas.where(
          (area) => '${area['name']}'.toLowerCase() == picked.toLowerCase(),
        );
        final lat = listed.isEmpty ? null : listed.first['latitude'];
        final lng = listed.isEmpty ? null : listed.first['longitude'];
        final postal = lat is num && lng is num
            ? LatLng(lat.toDouble(), lng.toDouble())
            : null;
        setState(() {
          areaController.text = picked.trim();
          if (postal != null) selectedLocation = postal;
        });
        _refreshSetupErrors();
        unawaited(_pinArea(picked.trim(), postal));
      },
    );
  }

  Future<void> _pinArea(String area, LatLng? postal) async {
    final point = await findAreaPoint(
      area: area,
      city: city!,
      state: state!,
      listed: postal,
    );
    if (!mounted || areaController.text != area) return;
    if (point != null) {
      setState(() => selectedLocation = point);
    } else if (postal == null) {
      await _pinFromEnteredLocation();
    }
  }

  Future<void> _useCurrentLocation() async {
    if (locating) return;
    setState(() => locating = true);
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        _message('Turn on device location to use your current location.');
        return;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        _message('Location permission is needed to use your current location.');
        return;
      }
      final position = await Geolocator.getCurrentPosition();
      final places = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );
      if (!mounted) return;
      final place = places.isEmpty ? null : places.first;
      final detectedState = place?.administrativeArea?.trim();
      final detectedCity =
          (place?.locality?.trim().isNotEmpty == true
                  ? place!.locality
                  : place?.subAdministrativeArea)
              ?.trim();
      if (detectedState == null || detectedState.isEmpty) {
        _message('We could not detect your state. Select it manually.');
        return;
      }
      await _loadCities(detectedState);
      if (!mounted) return;
      setState(() {
        selectedLocation = LatLng(position.latitude, position.longitude);
        if (detectedCity != null && detectedCity.isNotEmpty) {
          city = detectedCity;
        }
        final area = place?.subLocality?.trim() ?? place?.thoroughfare?.trim();
        if (area != null && area.isNotEmpty) areaController.text = area;
      });
      _refreshSetupErrors();
    } catch (_) {
      if (mounted) {
        _message('Unable to detect your location. Please try again.');
      }
    } finally {
      if (mounted) setState(() => locating = false);
    }
  }

  Future<void> _pinFromEnteredLocation() async {
    final query = [
      areaController.text.trim(),
      ?city,
      ?state,
      'India',
    ].whereType<String>().where((part) => part.isNotEmpty).join(', ');
    if (query.isEmpty) return;
    try {
      final places = await locationFromAddress(query);
      if (!mounted || places.isEmpty) return;
      setState(
        () => selectedLocation = LatLng(
          places.first.latitude,
          places.first.longitude,
        ),
      );
    } catch (_) {
      // Typing a location must remain possible when device geocoding is offline.
    }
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
      // The map only fills what is still empty: moving the pin does not
      // rewrite what was picked.
      if (state == null &&
          detectedState != null &&
          states.contains(detectedState)) {
        await _loadCities(detectedState);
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
        }
      });
      _refreshSetupErrors();
    } catch (_) {
      // Coordinates remain selected even if reverse geocoding is unavailable.
    }
  }

  void _next() {
    if (!_validateStep()) return;
    if (step < 4) {
      setState(() => step++);
      unawaited(_saveDraft());
    } else {
      _saveAndFinish(finish: true);
    }
  }

  void _back() {
    if (step > 0) {
      setState(() => step--);
      unawaited(_saveDraft());
    } else {
      unawaited(_saveDraft());
      Navigator.maybePop(context);
    }
  }

  bool _validateStep() {
    String? error;
    if (step == 0 && nameController.text.trim().isEmpty) {
      error = 'Enter your full name.';
    } else if (step == 1 &&
        hiringAs != 'individual' &&
        _businessNamesProblem() != null) {
      error = _businessNamesProblem();
    } else if (step == 1 && industry == null) {
      // An individual's step 2 asks for the type of work, not an industry.
      error = hiringAs == 'individual'
          ? 'Select the type of work.'
          : 'Select an industry.';
    } else if (step == 1 &&
        hiringAs == 'individual' &&
        hiringFrequency == null) {
      error = 'Choose how often you hire.';
    } else if (step == 2 && (state == null || city == null)) {
      error = 'Select your state and city.';
    } else if (step == 2 && areaController.text.trim().isEmpty) {
      error = 'Select your area or locality.';
    } else if (step == 3 && selectedTrades.isEmpty) {
      error = 'Select at least one skill you hire for.';
    }
    if (error != null) _message(error);
    return error == null;
  }

  String? _businessNamesProblem() =>
      companyNameProblem(companyController.text) ??
      legalNameProblem(legalNameController.text);

  List<_SetupError> _missingFinishFields() {
    final missing = <_SetupError>[];
    if (nameController.text.trim().isEmpty) {
      missing.add(const _SetupError(0, 'Enter your name.'));
    }
    if (hiringAs.trim().isEmpty) {
      missing.add(const _SetupError(0, 'Choose who you are hiring as.'));
    }
    if (hiringAs != 'individual') {
      for (final problem in {
        companyNameProblem(companyController.text),
        legalNameProblem(legalNameController.text),
      }.nonNulls) {
        missing.add(_SetupError(1, problem));
      }
    }
    if (industry == null || industry!.trim().isEmpty) {
      missing.add(const _SetupError(1, 'Choose your industry.'));
    }
    if (hiringAs == 'individual' && hiringFrequency == null) {
      missing.add(const _SetupError(1, 'Choose how often you hire.'));
    }
    if (selectedTrades.isEmpty) {
      missing.add(
        const _SetupError(3, 'Pick at least one kind of karigar you hire.'),
      );
    }
    if (state == null || state!.trim().isEmpty) {
      missing.add(const _SetupError(2, 'Choose your state.'));
    }
    if (city == null || city!.trim().isEmpty) {
      missing.add(const _SetupError(2, 'Choose your city.'));
    }
    if (areaController.text.trim().isEmpty) {
      missing.add(const _SetupError(2, 'Select your area or locality.'));
    }
    return missing;
  }

  void _showSetupErrors(List<String> errors) {
    _setupErrorTimer?.cancel();
    setState(() => setupErrors = errors);
    if (errors.isNotEmpty) {
      _setupErrorTimer = Timer(const Duration(seconds: 6), () {
        if (mounted) setState(() => setupErrors = const []);
      });
    }
  }

  void _refreshSetupErrors() {
    if (setupErrors.isEmpty) return;
    final missing = _missingFinishFields().map((item) => item.message).toList();
    _showSetupErrors(missing);
  }

  String _normalizedTaxId(String value) =>
      value.toUpperCase().replaceAll(RegExp(r'[\s.\-]'), '');

  static final _panShape = RegExp(r'^[A-Z]{5}[0-9]{4}[A-Z]$');

  /// What stops "Verify & Finish" on the business step: a GST number or the
  /// business PAN is needed (either one, as the server rules), each checked.
  /// Individuals have neither on their step; checking them made "Add proofs
  /// now" and "Verify & Finish" do nothing at all.
  String? _gstinProblem() {
    if (hiringAs == 'individual') return null;
    final gst = _normalizedTaxId(gstinController.text);
    final pan = _normalizedTaxId(panController.text);
    if (gst.isEmpty && pan.isEmpty) {
      return 'Enter a GST number or the business PAN.';
    }
    if (gst.isNotEmpty) {
      final problem = gstinProblem(gst);
      if (problem != null) return problem;
      if (pan.length == 10 && gst.substring(2, 12) != pan) {
        return 'This GSTIN does not belong to the PAN given below.';
      }
    }
    return null;
  }

  String? _panProblem() {
    if (hiringAs == 'individual') return null;
    final pan = _normalizedTaxId(panController.text);
    if (pan.isNotEmpty && !_panShape.hasMatch(pan)) {
      return 'PAN must be in the format ABCDE1234F.';
    }
    return null;
  }

  Future<void> _saveAndFinish({
    required bool finish,
    bool openKyc = false,
  }) async {
    if (loading) return;
    if (finish) {
      final gstError = _gstinProblem();
      final panProblem = _panProblem();
      if (gstError != null || panProblem != null) {
        setState(() {
          gstinError = gstError;
          panError = panProblem;
          step = 4;
        });
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          (gstError != null ? gstinFocusNode : panFocusNode).requestFocus();
        });
        return;
      }
      if (gstinError != null || panError != null) {
        setState(() {
          gstinError = null;
          panError = null;
        });
      }
      final missing = _missingFinishFields();
      if (missing.isNotEmpty) {
        setState(() => step = missing.first.step);
        _showSetupErrors(missing.map((item) => item.message).toList());
        return;
      }
    }
    // Someone hiring for their own home verifies with a personal and a
    // residence proof: "Verify & Finish" used to finish without either.
    // "Skip for now" still finishes without them. Nothing is saved on the
    // server until then, so leaving here brings sign-up back.
    final needsProofs = finish && hiringAs == 'individual';
    setState(() {
      loading = true;
      finishingVerification = finish;
    });
    if (needsProofs) {
      var sent = await _proofsSent();
      if (!mounted) return;
      if (sent == false) {
        await _saveDraft();
        if (!mounted) return;
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => KycScreen(
              businessType: 'individual',
              initialName: nameController.text.trim(),
              initialAddress:
                  [addressController.text, areaController.text, ?city, ?state]
                      .map((part) => part.trim())
                      .where((part) => part.isNotEmpty)
                      .join(', '),
            ),
          ),
        );
        if (!mounted) return;
        sent = await _proofsSent();
        if (!mounted) return;
        if (sent == false) {
          setState(() => step = 4);
          _showSetupErrors(const [
            'Add your personal proof and residence proof to Verify & Finish, or tap Skip for now.',
          ]);
        }
      }
      if (sent != true) {
        setState(() {
          loading = false;
          finishingVerification = false;
        });
        return;
      }
    }
    final success = await AppScope.of(context).profile.save({
      'name': nameController.text.trim(),
      'company_name': hiringAs == 'individual'
          ? null
          : companyController.text.trim(),
      if (hiringAs != 'individual')
        'legal_name': legalNameController.text.trim(),
      'hiring_as': hiringAs,
      'industry': industry,
      if (hiringAs == 'individual' &&
          industry == 'Other' &&
          industryOtherController.text.trim().isNotEmpty)
        'industry_other': industryOtherController.text.trim(),
      if (hiringAs == 'individual') 'hiring_frequency': hiringFrequency,
      'company_size': companySize,
      'hiring_categories': selectedTrades.toList(),
      'state': state,
      'city': city,
      if (selectedLocation != null) 'latitude': selectedLocation!.latitude,
      if (selectedLocation != null) 'longitude': selectedLocation!.longitude,
      if (finish) 'finish': true,
      'area': areaController.text.trim(),
      'address': addressController.text.trim(),
      if (finish && gstinController.text.trim().isNotEmpty)
        'gstin': _normalizedTaxId(gstinController.text),
      // The PAN field was shown but never sent, so a PAN-only business
      // could not finish.
      if (finish &&
          hiringAs != 'individual' &&
          panController.text.trim().isNotEmpty)
        'pan_number': _normalizedTaxId(panController.text),
    });
    if (!mounted) return;
    setState(() {
      loading = false;
      finishingVerification = false;
    });
    if (!success) {
      final profile = AppScope.of(context).profile;
      final gstErrors = profile.validationErrors['gstin'];
      final panErrors = profile.validationErrors['pan_number'];
      final hasGst = gstErrors is List && gstErrors.isNotEmpty;
      final hasPan = panErrors is List && panErrors.isNotEmpty;
      if (hasGst || hasPan) {
        setState(() {
          gstinError = hasGst ? '${gstErrors.first}' : null;
          panError = hasPan ? '${panErrors.first}' : null;
          step = 4;
        });
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          (hasGst ? gstinFocusNode : panFocusNode).requestFocus();
        });
        return;
      }
      final errors = profile.validationErrors.values
          .expand((value) => value is List ? value : [value])
          .map((value) => '$value')
          .where((value) => value.isNotEmpty)
          .toList();
      _showSetupErrors(
        errors.isEmpty
            ? [profile.error ?? 'Could not save the profile.']
            : errors,
      );
      if (errors.isNotEmpty) {
        final missing = _missingFinishFields();
        if (missing.isNotEmpty) setState(() => step = missing.first.step);
      }
      return;
    }
    unawaited(MetaAnalytics.instance.registrationCompleted());
    _signupDone = true;
    await AppScope.of(context).auth.signupFinished(
      hiringAs,
      company: companyController.text.trim(),
      legal: legalNameController.text.trim(),
    );
    if (!mounted) return;
    await _clearDraft();
    if (!mounted) return;
    if (openKyc && !needsProofs) {
      await Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => const KycScreen()));
    }
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const MainShell()),
      (_) => false,
    );
  }

  /// Whether the proofs are with us (under review or approved); also true
  /// while verification is switched off. Null when it could not be checked.
  Future<bool?> _proofsSent() async {
    try {
      final response = await AppScope.of(context).api.kyc();
      final kyc = response['kyc'];
      return kyc is Map &&
          const {'pending', 'verified'}.contains('${kyc['status']}');
    } on ApiException catch (error) {
      if (error.code == 'verification_disabled') return true;
      if (mounted) _message(error.message);
    } catch (error) {
      if (mounted) _message(errorText(error));
    }
    return null;
  }

  Future<void> _useAnotherNumber() async {
    await AppScope.of(context).auth.logout();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const OnboardingScreen()),
      (_) => false,
    );
  }

  void _message(String value) => _showSetupErrors([value]);

  @override
  void dispose() {
    _lifecycle.dispose();
    _setupErrorTimer?.cancel();
    nameController.dispose();
    companyController.dispose();
    legalNameController.dispose();
    addressController.dispose();
    areaController.dispose();
    gstinController.dispose();
    panController.dispose();
    gstinFocusNode.dispose();
    panFocusNode.dispose();
    industryOtherController.dispose();
    otherSkillController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: step == 0,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) _back();
    },
    child: Scaffold(
      appBar: AppBar(
        leading: step == 0
            ? const SizedBox.shrink()
            : IconButton(
                onPressed: _back,
                icon: const Icon(LucideIcons.arrowLeft),
              ),
        leadingWidth: 44,
        title: const Text('Set up your profile'),
        actions: [
          Center(
            child: Text(
              '${step + 1}/5',
              style: TextStyle(fontSize: 12, color: context.mutedText),
            ),
          ),
          const SizedBox(width: 16),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: Align(
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: (step + 1) / 5,
              child: Container(height: 4, color: AppColors.primary),
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          if (setupErrors.isNotEmpty)
            _SetupErrorSummary(
              errors: setupErrors,
              onDismiss: () => _showSetupErrors(const []),
            ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 28),
              children: [_stepContent()],
            ),
          ),
          _bottomBar(),
        ],
      ),
    ),
  );

  Widget _stepContent() {
    switch (step) {
      case 0:
        return _section(
          title: 'Tell us about yourself',
          subtitle: 'Karigars will see this contact name on your job posts.',
          children: [
            const _FieldLabel('Your full name *'),
            _Input(hint: 'e.g. Anil Sharma', controller: nameController),
            const SizedBox(height: 16),
            const _FieldLabel('I am hiring as *'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: hiringAsOptions
                  .map(
                    (item) => _SelectChip(
                      text: _hiringAsLabel(item),
                      selected: hiringAs == item,
                      onTap: () {
                        setState(() => hiringAs = item);
                        _refreshSetupErrors();
                      },
                    ),
                  )
                  .toList(),
            ),
            // What the choice changes, said before it is made.
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                switch (hiringAs) {
                  'individual' =>
                    'For your own home or personal work. No company or GST needed; you verify with your Aadhaar and a proof of address.',
                  'contractor' =>
                    'You hire karigars for your clients\' work. Verify with your business PAN or GST.',
                  _ =>
                    'A shop, workshop, factory or company. Verify with your business PAN or GST.',
                },
                style: TextStyle(
                  color: context.mutedText,
                  fontSize: 12.5,
                  height: 1.35,
                ),
              ),
            ),
            const SizedBox(height: 28),
            // The only way out of sign-up: a wrong number left people stuck.
            Center(
              child: TextButton.icon(
                onPressed: loading ? null : _useAnotherNumber,
                icon: const Icon(LucideIcons.logOut, size: 16),
                label: Text(
                  'Not +91 ${AppScope.of(context).auth.user?['phone'] ?? ''}? Use another number',
                ),
              ),
            ),
          ],
        );
      case 1:
        if (hiringAs == 'individual') {
          return _section(
            title: 'Tell us about your work',
            subtitle: 'This helps us show you the right karigars.',
            children: [
              const _FieldLabel('Type of work *'),
              ...individualWorkTypes.map((item) {
                final name = '${item['name'] ?? item['label'] ?? ''}';
                final skills = (item['skills'] as List? ?? const []).join(', ');
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _SelectChip(
                    text: skills.isEmpty ? name : '$name ($skills)',
                    selected: industry == name,
                    onTap: () => _selectIndustry(name),
                  ),
                );
              }),
              if (individualWorkTypes.isEmpty)
                ...[
                  'Clothes & stitching',
                  'Home decor & handicrafts',
                  'Jewellery, bags & accessories',
                  'Electrical & appliance repair',
                  'Other',
                ].map(
                  (name) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _SelectChip(
                      text: name,
                      selected: industry == name,
                      onTap: () => _selectIndustry(name),
                    ),
                  ),
                ),
              if (industry == 'Other') ...[
                const SizedBox(height: 8),
                const _FieldLabel('Specify work type (optional)'),
                _Input(
                  hint: 'e.g. Pest control',
                  controller: industryOtherController,
                  maxLength: 100,
                ),
              ],
              const SizedBox(height: 16),
              const _FieldLabel('How often do you hire?'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: hiringFrequencies
                    .map(_frequencyOption)
                    .whereType<Map<String, String>>()
                    .map(
                      (item) => _SelectChip(
                        text: item['label']!,
                        selected: hiringFrequency == item['value'],
                        onTap: () {
                          setState(() => hiringFrequency = item['value']);
                          _refreshSetupErrors();
                        },
                      ),
                    )
                    .toList(),
              ),
            ],
          );
        }
        return _section(
          title: 'Tell us about your business',
          subtitle: 'This appears on your public employer profile.',
          children: [
            if (hiringAs != 'individual') ...[
              const _FieldLabel('Business / Company name *'),
              _Input(
                hint: 'e.g. Sri Sai Constructions',
                controller: companyController,
              ),
              const SizedBox(height: 16),
              const _FieldLabel('Legal name *'),
              _Input(
                hint: context.tr(
                  'As printed on your GST certificate or PAN card.',
                ),
                controller: legalNameController,
                maxLength: 150,
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () =>
                      legalNameController.text = companyController.text.trim(),
                  child: const Text('Same as business name'),
                ),
              ),
              const SizedBox(height: 4),
            ],
            // Required on Continue, so marked like the name above.
            const _FieldLabel('Industry *'),
            _SelectBox(
              hint: industry ?? 'Select industry',
              onTap: () => _choose(
                title: 'Select industry',
                values: industries,
                onSelected: _selectIndustry,
              ),
            ),
            const SizedBox(height: 16),
            const _FieldLabel('Company size'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: companySizes
                  .map(
                    (item) => _SelectChip(
                      text: item,
                      selected: companySize == item,
                      onTap: () {
                        setState(() => companySize = item);
                        _refreshSetupErrors();
                      },
                    ),
                  )
                  .toList(),
            ),
          ],
        );
      case 2:
        return _section(
          title: 'Where are you based?',
          subtitle: "We'll show your jobs to karigars near this location.",
          children: [
            InkWell(
              onTap: locating ? null : _useCurrentLocation,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                height: 46,
                decoration: BoxDecoration(
                  color: context.brandTint,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      LucideIcons.locateFixed,
                      size: 19,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 9),
                    Text(
                      locating
                          ? 'Detecting location...'
                          : 'Use my current location',
                      style: TextStyle(
                        color: AppColors.brandDark,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            const _FieldLabel('State *'),
            _SelectBox(
              hint: state ?? 'Select state',
              onTap: () async {
                if (states.isEmpty) await _loadReference();
                if (!mounted) return;
                await _choose(
                  title: 'Select state',
                  values: states,
                  onSelected: _loadCities,
                );
              },
            ),
            const SizedBox(height: 16),
            const _FieldLabel('City / District *'),
            _SelectBox(
              hint: city ?? (referenceLoading ? 'Loading...' : 'Select city'),
              onTap: state == null
                  ? () => _message('Select a state first.')
                  : () => _choose(
                      title: 'Select city',
                      values: cities,
                      onSelected: (value) {
                        setState(() {
                          if (value != city) areaController.clear();
                          city = value;
                        });
                        _refreshSetupErrors();
                        unawaited(_pinFromEnteredLocation());
                      },
                    ),
            ),
            const SizedBox(height: 16),
            const _FieldLabel('Area / locality *'),
            _SelectBox(
              hint: areaController.text.isNotEmpty
                  ? areaController.text
                  : _areasLoading
                  ? 'Loading...'
                  : 'Select area',
              onTap: city == null
                  ? () => _message('Select a city first.')
                  : _areasLoading
                  ? () {}
                  : _chooseArea,
            ),
            const SizedBox(height: 16),
            const _FieldLabel('Address / landmark (optional)'),
            _Input(hint: 'Work address', controller: addressController),
            const SizedBox(height: 16),
            const _FieldLabel('Pin your work location'),
            SizedBox(
              height: 150,
              child: LocationMap(
                initialLocation: selectedLocation ?? LocationMap.india,
                initialZoom: selectedLocation == null ? 4 : 13,
                hasSelection: selectedLocation != null,
                onLocationChanged: (point) =>
                    unawaited(_syncLocationFromMap(point)),
              ),
            ),
          ],
        );
      case 3:
        return _section(
          title: 'What kind of karigars do you hire?',
          subtitle:
              'Select the skills you usually hire for. You can choose multiple.',
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 9,
              children: availableTrades
                  .map(
                    (item) => _SelectChip(
                      text: item,
                      selected: selectedTrades.contains(item),
                      onTap: () {
                        setState(() {
                          selectedTrades.contains(item)
                              ? selectedTrades.remove(item)
                              : selectedTrades.add(item);
                        });
                        _refreshSetupErrors();
                      },
                    ),
                  )
                  .toList(),
            ),
            if (availableTrades.isEmpty) ...[
              const SizedBox(height: 10),
              Text(
                'No suggested skills are available for this work type. Add the skills you need below.',
                style: TextStyle(fontSize: 12, color: context.mutedText),
              ),
            ],
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () async {
                final value = await showDialog<String>(
                  context: context,
                  builder: (context) {
                    final controller = TextEditingController();
                    return AlertDialog(
                      title: const Text('Add a skill'),
                      content: TextField(
                        controller: controller,
                        maxLength: 100,
                        decoration: InputDecoration(
                          hintText: context.tr('e.g. Water tank cleaning'),
                        ),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Cancel'),
                        ),
                        FilledButton(
                          onPressed: () =>
                              Navigator.pop(context, controller.text.trim()),
                          child: const Text('Add'),
                        ),
                      ],
                    );
                  },
                );
                if (value != null && value.isNotEmpty) {
                  setState(() {
                    availableTrades = [...availableTrades, value];
                    selectedTrades.add(value);
                  });
                }
              },
              icon: const Icon(LucideIcons.plus, size: 17),
              label: const Text('Other'),
            ),
          ],
        );
      default:
        if (hiringAs == 'individual') {
          return _section(
            title: 'Verify your identity',
            titleTrailing: const _OptionalPill(),
            subtitle:
                'Add personal and residence proof to build trust with karigars. You can also do this later.',
            children: [
              _VerificationOption(
                icon: LucideIcons.idCard,
                title: 'Personal proof',
                subtitle: 'Aadhaar or another identity document',
              ),
              const SizedBox(height: 10),
              _VerificationOption(
                icon: LucideIcons.house,
                title: 'Residence proof',
                subtitle: 'A document showing your current address',
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: loading
                    ? null
                    : () => _saveAndFinish(finish: true, openKyc: true),
                icon: const Icon(LucideIcons.upload, size: 17),
                label: const Text('Add proofs now'),
              ),
              const SizedBox(height: 8),
              Text(
                'Our team checks your proofs.',
                style: TextStyle(fontSize: 12, color: context.mutedText),
              ),
            ],
          );
        }
        return _section(
          title: 'Verify your business',
          subtitle:
              'Add GST / PAN to get a Verified Employer badge — verified employers get 3x more applications and rank higher. You can skip and do this later.',
          subtitleWidget: Text.rich(
            TextSpan(
              children: [
                TextSpan(text: 'Add GST / PAN to get a '),
                TextSpan(
                  text: 'Verified Employer',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                TextSpan(
                  text:
                      ' badge — verified employers get 3x more applications and rank higher. You can skip and do this later.',
                ),
              ],
            ),
            style: TextStyle(
              color: context.mutedText,
              fontSize: 14,
              height: 1.5,
            ),
          ),
          children: [
            const _FieldLabel('GST number'),
            _Input(
              hint: '22ABCDE1234F1ZA',
              controller: gstinController,
              focusNode: gstinFocusNode,
              inputFormatters: [_TaxIdFormatter(maxLength: 15)],
              capitalLetters: true,
              errorText: gstinError,
              onChanged: (_) {
                // Once an invalid GSTIN is corrected, remove its old error
                // without making the employer submit the form again.
                if (gstinError == null && panError == null) return;
                setState(() {
                  gstinError = _gstinProblem();
                  panError = _panProblem();
                });
              },
            ),
            const SizedBox(height: 16),
            const _FieldLabel('Business PAN'),
            _Input(
              hint: 'ABCDE1234F',
              controller: panController,
              focusNode: panFocusNode,
              inputFormatters: [_TaxIdFormatter(maxLength: 10)],
              capitalLetters: true,
              errorText: panError,
              onChanged: (_) {
                if (gstinError == null && panError == null) return;
                setState(() {
                  gstinError = _gstinProblem();
                  panError = _panProblem();
                });
              },
            ),
            const SizedBox(height: 6),
            Text(
              'A GST number or the business PAN is enough.',
              style: TextStyle(fontSize: 12, color: context.mutedText),
            ),
            const SizedBox(height: 16),
            // It looked like an upload area but did nothing: it now saves the
            // profile and opens Verification, where the documents go.
            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: loading
                  ? null
                  : () => _saveAndFinish(finish: true, openKyc: true),
              child: CustomPaint(
                painter: _DashedBorderPainter(),
                child: Container(
                  height: 96,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: context.cardSurface,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        LucideIcons.upload,
                        color: AppColors.primary,
                        size: 22,
                      ),
                      SizedBox(height: 7),
                      Text(
                        'Upload GST / registration proof',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        'JPG / PNG / PDF · max 5MB',
                        style: TextStyle(
                          fontSize: 10.5,
                          color: context.mutedText,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(LucideIcons.shield, color: AppColors.green, size: 16),
                SizedBox(width: 5),
                Expanded(
                  child: Text(
                    'Documents are encrypted and used only for verification.',
                    style: TextStyle(fontSize: 10.5, color: context.mutedText),
                  ),
                ),
              ],
            ),
          ],
        );
    }
  }

  Widget _section({
    required String title,
    required String subtitle,
    required List<Widget> children,
    Widget? titleTrailing,
    Widget? subtitleWidget,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 22,
                height: 1.15,
                fontWeight: FontWeight.w700,
                letterSpacing: -.4,
              ),
            ),
          ),
          ?titleTrailing,
        ],
      ),
      const SizedBox(height: 7),
      subtitleWidget ??
          Text(
            subtitle,
            style: TextStyle(
              color: context.mutedText,
              fontSize: 14,
              height: 1.5,
            ),
          ),
      const SizedBox(height: 20),
      ...children,
    ],
  );

  Widget _bottomBar() => Container(
    padding: const EdgeInsets.fromLTRB(16, 11, 16, 20),
    decoration: BoxDecoration(
      color: context.cardSurface,
      border: Border(top: BorderSide(color: AppColors.line)),
    ),
    child: step == 4
        ? Row(
            children: [
              // Same height for both, one line each: "Skip for now" broke
              // over two lines and sat taller than Verify & Finish.
              Expanded(
                flex: 2,
                child: SizedBox(
                  height: 52,
                  child: OutlinedButton(
                    onPressed: loading
                        ? null
                        : () => _saveAndFinish(finish: false),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      foregroundColor: AppColors.foreground,
                      side: const BorderSide(color: AppColors.line),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text('Skip for now', maxLines: 1),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 3,
                child: SizedBox(
                  height: 52,
                  child: FilledButton(
                    onPressed: loading
                        ? null
                        : () => _saveAndFinish(finish: true),
                    style: FilledButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        finishingVerification
                            ? 'Verifying...'
                            : 'Verify & Finish',
                        maxLines: 1,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          )
        : SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: loading ? null : _next,
              child: const Text('Continue'),
            ),
          ),
  );

  Future<void> _choose({
    required String title,
    required List<String> values,
    required ValueChanged<String> onSelected,
    bool allowCustom = false,
  }) async {
    if (values.isEmpty && !allowCustom) {
      _message(
        referenceLoading ? 'Options are loading.' : 'No options were found.',
      );
      return;
    }
    final value = await showSearchableOptionSheet(
      context,
      title: title,
      values: values,
      allowCustom: allowCustom,
    );
    if (value != null) onSelected(value);
  }
}

class _SetupError {
  const _SetupError(this.step, this.message);
  final int step;
  final String message;
}

class _SetupErrorSummary extends StatelessWidget {
  const _SetupErrorSummary({required this.errors, required this.onDismiss});
  final List<String> errors;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
    padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
    decoration: BoxDecoration(
      color: AppColors.amber.withValues(alpha: .12),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: AppColors.amber.withValues(alpha: .45)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 2),
          child: Icon(
            LucideIcons.circleAlert,
            color: AppColors.amber,
            size: 18,
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Complete your profile',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 3),
              ...errors.map(
                (error) => Text(
                  '• $error',
                  style: const TextStyle(fontSize: 12, height: 1.35),
                ),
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

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 7),
    child: Text(
      text,
      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
    ),
  );
}

class _Input extends StatelessWidget {
  const _Input({
    required this.hint,
    this.controller,
    this.maxLength,
    this.capitalLetters = false,
    this.onChanged,
    this.focusNode,
    this.inputFormatters,
    this.errorText,
  });
  final String hint;
  final TextEditingController? controller;
  final int? maxLength;
  final bool capitalLetters;
  final ValueChanged<String>? onChanged;
  final FocusNode? focusNode;
  final List<TextInputFormatter>? inputFormatters;
  final String? errorText;

  @override
  // At least the old height, growing with the error: a fixed 70 px cut a
  // two-line error to "…to verify …".
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: 46),
    child: TextField(
      controller: controller,
      focusNode: focusNode,
      maxLength: maxLength,
      inputFormatters: inputFormatters,
      textCapitalization: capitalLetters
          ? TextCapitalization.characters
          : TextCapitalization.none,
      onChanged: onChanged,
      decoration: InputDecoration(
        hintText: hint,
        counterText: '',
        errorText: errorText,
        errorMaxLines: 3,
      ),
    ),
  );
}

class _TaxIdFormatter extends TextInputFormatter {
  const _TaxIdFormatter({required this.maxLength});
  final int maxLength;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text.toUpperCase().replaceAll(
      RegExp(r'[^A-Z0-9]'),
      '',
    );
    final limited = text.length > maxLength
        ? text.substring(0, maxLength)
        : text;
    return TextEditingValue(
      text: limited,
      selection: TextSelection.collapsed(offset: limited.length),
    );
  }
}

class _SelectBox extends StatelessWidget {
  const _SelectBox({required this.hint, this.onTap});
  final String hint;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(12),
    child: Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: context.cardSurface,
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(child: Text(hint, style: const TextStyle(fontSize: 14))),
          const Icon(LucideIcons.chevronDown, size: 17),
        ],
      ),
    ),
  );
}

class _SelectChip extends StatelessWidget {
  const _SelectChip({
    required this.text,
    required this.selected,
    required this.onTap,
  });
  final String text;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(20),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      // Solid when picked, as in the job form: the pale pink was hard to
      // tell from unpicked.
      decoration: BoxDecoration(
        color: selected
            ? AppColors.primary
            : Theme.of(context).colorScheme.surface,
        border: Border.all(
          color: selected ? AppColors.primary : AppColors.line,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: selected
              ? Colors.white
              : Theme.of(context).colorScheme.onSurface,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
  );
}

class _OptionalPill extends StatelessWidget {
  const _OptionalPill();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
    decoration: BoxDecoration(
      color: AppColors.line2,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      'Optional',
      style: TextStyle(fontSize: 11, color: context.mutedText),
    ),
  );
}

class _VerificationOption extends StatelessWidget {
  const _VerificationOption({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title, subtitle;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(
      color: context.cardSurface,
      border: Border.all(color: AppColors.line),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      children: [
        Icon(icon, color: AppColors.primary, size: 20),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(fontSize: 12, color: context.mutedText),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const radius = Radius.circular(14);
    final path = ui.Path()
      ..addRRect(RRect.fromRectAndRadius(Offset.zero & size, radius));
    final metric = path.computeMetrics().first;
    final paint = Paint()
      ..color = AppColors.line
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    const dash = 4.0;
    const gap = 3.0;
    for (double start = 0; start < metric.length; start += dash + gap) {
      canvas.drawPath(
        metric.extractPath(start, (start + dash).clamp(0, metric.length)),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
