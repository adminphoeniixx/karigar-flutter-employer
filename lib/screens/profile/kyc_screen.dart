import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:employer_kariger_app/core/app_strings.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as material;
import '../../widgets/localized_text.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../../core/api/api_exception.dart';
import '../../core/app_scope.dart';
import '../../core/gstin.dart';
import '../../core/theme.dart';

/// The server wants the business verified first (to post a job, or to open a
/// karigar's number): says why, and leads to the documents.
Future<void> showVerificationNeeded(
  BuildContext context,
  String message,
) async {
  final verify = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Business verification required'),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: const Text('Later'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: const Text('Verify business'),
        ),
      ],
    ),
  );
  if (verify == true && context.mounted) {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const KycScreen()),
    );
  }
}

class KycScreen extends StatefulWidget {
  const KycScreen({
    super.key,
    this.businessType,
    this.initialName,
    this.initialAddress,
    this.initialNumbers = const {},
  });

  /// The type to start on when nothing is saved yet (sign-up opens this
  /// before the profile is saved).
  final String? businessType;

  /// What sign-up just took, to start the form with: the name and address
  /// were empty right after the employer typed them (3 Dec QA).
  final String? initialName, initialAddress;

  /// The GST and PAN typed at sign-up, by document key.
  final Map<String, String> initialNumbers;
  @override
  State<KycScreen> createState() => _KycScreenState();
}

class _KycScreenState extends State<KycScreen> {
  final legalName = TextEditingController(), address = TextEditingController();
  final forms = <String, _DocumentForm>{};
  List<Map<String, dynamic>> types = const [];
  Map<String, Map<String, dynamic>> docs = const {};
  Map<String, dynamic> kyc = const {};
  Map<String, dynamic> fieldErrors = const {};
  Map<String, dynamic> digilocker = const {};

  /// The GST record fetched through DigiLocker (`digilocker_gst`).
  Map<String, dynamic> digilockerGst = const {};
  bool gstConsent = false, digilockerBusy = false;
  String? gstin;
  String? type, error, digilockerMessage, gstMessage;
  bool loading = true, submitting = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _draftKey = 'kyc_draft_v1_${AppScope.of(context).auth.user?['id'] ?? ''}';
    if (loading) _load();
  }

  Map<String, dynamic>? _first(
    Iterable<Map<String, dynamic>> rows,
    bool Function(Map<String, dynamic>) check,
  ) {
    for (final row in rows) {
      if (check(row)) return row;
    }
    return null;
  }

  Future<void> _load() async {
    try {
      final api = AppScope.of(context).api;
      final data = await Future.wait([api.reference(), api.kyc()]);
      if (!mounted) return;
      final ref = data[0], response = data[1];
      final verification = ref['verification'] is Map
          ? Map<String, dynamic>.from(ref['verification'] as Map)
          : <String, dynamic>{};
      types = (verification['business_types'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      docs = {
        for (final e
            in (verification['documents'] as List? ?? const [])
                .whereType<Map>())
          '${e['key']}': Map<String, dynamic>.from(e),
      };
      kyc = response['kyc'] is Map
          ? Map<String, dynamic>.from(response['kyc'] as Map)
          : const {};
      digilocker = response['digilocker'] is Map
          ? Map<String, dynamic>.from(response['digilocker'] as Map)
          : const {};
      digilockerGst = response['digilocker_gst'] is Map
          ? Map<String, dynamic>.from(response['digilocker_gst'] as Map)
          : const {};
      final business = response['business'] is Map
          ? Map<String, dynamic>.from(response['business'] as Map)
          : const {};
      gstin = response['gstin']?.toString();
      // A verified account may have no business row of its own; its type
      // then lives on the KYC record.
      type =
          business['business_type']?.toString() ??
          kyc['business_type']?.toString() ??
          widget.businessType ??
          (AppScope.of(context).profile.profile?.hiringAs == 'individual'
              ? 'individual'
              : null);
      legalName.text = '${business['legal_name'] ?? ''}';
      address.text = '${business['registered_address'] ?? ''}';
      _syncDocuments();
      await _restoreDraft();
      if (!mounted) return;
      _prefill();
    } on ApiException catch (e) {
      if (e.code == 'verification_disabled') {
        _closeWhenVerificationDisabled();
        return;
      }
      error = e.statusCode == 404
          ? 'Business verification is currently unavailable.'
          : e.message;
    } catch (e) {
      error = errorText(e);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  /// Per account: another login on the phone must not get this draft.
  /// Read once in didChangeDependencies: dispose (which saves the draft)
  /// can't look up the app scope.
  String _draftKey = 'kyc_draft_v1_';

  /// Empty boxes start with the sign-up / profile name and address.
  void _prefill() {
    final profile = AppScope.of(context).profile.profile;
    if (legalName.text.trim().isEmpty) {
      // A business's legal name is never the contact person's name.
      final name = _individual
          ? widget.initialName ??
                '${AppScope.of(context).auth.user?['name'] ?? ''}'
          : '${digilockerGst['legal_name'] ?? widget.initialName ?? profile?.legalName ?? profile?.companyName ?? ''}';
      legalName.text = name.trim();
    }
    if (address.text.trim().isEmpty) {
      address.text =
          (widget.initialAddress ??
                  [
                        profile?.address,
                        profile?.area,
                        profile?.city,
                        profile?.state,
                      ]
                      .whereType<String>()
                      .map((part) => part.trim())
                      .where((part) => part.isNotEmpty)
                      .join(', '))
              .trim();
    }
  }

  /// Leaving the screen threw away the name, address and numbers typed;
  /// they are kept on the phone until the proofs are sent.
  Future<void> _saveDraft() async {
    if (_submitted || loading) return;
    final draft = {
      'type': type,
      'legal_name': legalName.text,
      'address': address.text,
      'documents': {
        for (final entry in forms.entries)
          entry.key: {
            'number': entry.value.number.text,
            'proof_type': entry.value.proofType,
            'file': entry.value.document?.path,
            'missing': entry.value.missing,
            'alternate': entry.value.alternate,
            'alternate_number': entry.value.alternateNumber.text,
            'alternate_file': entry.value.alternateFile?.path,
          },
      },
    };
    await (await SharedPreferences.getInstance()).setString(
      _draftKey,
      jsonEncode(draft),
    );
  }

  Future<void> _restoreDraft() async {
    if (_submitted) return;
    final raw = (await SharedPreferences.getInstance()).getString(_draftKey);
    if (raw == null) return;
    try {
      final draft = jsonDecode(raw) as Map<String, dynamic>;
      if (legalName.text.trim().isEmpty) {
        legalName.text = '${draft['legal_name'] ?? ''}';
      }
      if (address.text.trim().isEmpty) {
        address.text = '${draft['address'] ?? ''}';
      }
      final savedType = draft['type']?.toString();
      if (savedType != null &&
          _first(types, (t) => '${t['key']}' == savedType) != null) {
        type = savedType;
        _syncDocuments();
      }
      final documents = draft['documents'];
      if (documents is Map) {
        for (final entry in forms.entries) {
          final saved = documents[entry.key];
          if (saved is! Map) continue;
          if (entry.value.number.text.trim().isEmpty) {
            entry.value.number.text = '${saved['number'] ?? ''}';
          }
          entry.value.proofType ??= saved['proof_type']?.toString();
          File? kept(String key) {
            final path = saved[key]?.toString();
            return path != null && File(path).existsSync() ? File(path) : null;
          }

          final form = entry.value;
          form.document ??= kept('file');
          form.alternateFile ??= kept('alternate_file');
          if (saved['missing'] is bool) form.missing = saved['missing'] as bool;
          form.alternate = saved['alternate']?.toString() ?? form.alternate;
          if (form.alternateNumber.text.isEmpty) {
            form.alternateNumber.text = '${saved['alternate_number'] ?? ''}';
          }
        }
      }
    } catch (_) {
      // A broken draft is dropped.
    }
  }

  Future<void> _clearDraft() async =>
      (await SharedPreferences.getInstance()).remove(_draftKey);

  bool get _individual => type == 'individual';

  bool get _aadhaarVerified => digilocker['verified'] == true;

  /// The GST number in the box is the one DigiLocker fetched, so its
  /// certificate is not needed.
  bool get _gstVerified {
    final fetched = '${digilockerGst['gstin'] ?? ''}';
    return digilockerGst['verified'] == true &&
        fetched.isNotEmpty &&
        normalizeGstin(forms['gst']?.number.text ?? '') == fetched;
  }

  /// What DigiLocker already vouches for needs no photo.
  bool _verifiedByDigiLocker(String key) =>
      (key == 'aadhaar' && _aadhaarVerified) || (key == 'gst' && _gstVerified);

  void _closeWhenVerificationDisabled() {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Business verification is currently unavailable.'),
      ),
    );
    Navigator.of(context).pop(true);
  }

  void _syncDocuments() {
    final selected = _first(types, (e) => '${e['key']}' == type);
    final keys = (selected?['documents'] as List? ?? const [])
        // Document keys ("aadhaar", "address_proof"), not errors: running
        // them through errorText turned each into "Something went wrong".
        .map((e) => '$e')
        .toSet();
    final saved = (kyc['documents'] as List? ?? const []).whereType<Map>().map(
      (e) => Map<String, dynamic>.from(e),
    );
    for (final key in keys) {
      forms.putIfAbsent(key, () {
        final old = _first(saved, (e) => '${e['type']}' == key);
        final alternate = old?['alternate'];
        return _DocumentForm()
          ..missing = old?['missing'] == true || old?['not_given'] == true
          ..alternate = alternate is Map ? alternate['type']?.toString() : null
          ..number.text =
              '${old?['number'] ?? widget.initialNumbers[key] ?? ''}';
      });
    }
    forms.removeWhere((key, _) => !keys.contains(key));
  }

  /// Camera first: most people photograph their Aadhaar. The Files picker
  /// used to open straight away.
  Future<void> _pick(_DocumentForm form) async {
    final source = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(LucideIcons.camera),
              title: const Text('Take a photo'),
              onTap: () => Navigator.pop(sheetContext, 'camera'),
            ),
            ListTile(
              leading: const Icon(LucideIcons.image),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.pop(sheetContext, 'gallery'),
            ),
            ListTile(
              leading: const Icon(LucideIcons.fileText),
              title: const Text('Choose a PDF or file'),
              onTap: () => Navigator.pop(sheetContext, 'file'),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;
    String? path;
    if (source == 'file') {
      final picked = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['jpg', 'jpeg', 'png', 'pdf'],
      );
      path = picked?.files.single.path;
    } else {
      final image = await ImagePicker().pickImage(
        source: source == 'camera' ? ImageSource.camera : ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 2000,
      );
      path = image?.path;
    }
    if (path == null || !mounted) return;
    final file = File(path);
    if (await file.length() > 5 * 1024 * 1024) {
      _message('File size must not exceed 5 MB.');
      return;
    }
    setState(() => form.file = file);
    await _saveDraft();
  }

  Future<void> _submit() async {
    if (type == null ||
        legalName.text.trim().isEmpty ||
        address.text.trim().isEmpty) {
      _message('Select business type and complete business details.');
      return;
    }
    final fields = <String, String>{
      'business_type': type!,
      'legal_name': legalName.text.trim(),
      'registered_address': address.text.trim(),
    };
    final files = <String, File>{};
    final savedDocuments = (kyc['documents'] as List? ?? const [])
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item));
    for (final entry in forms.entries) {
      final key = entry.key, form = entry.value;
      // Verified through DigiLocker: neither a number nor a photo.
      if (key == 'aadhaar' && _aadhaarVerified) continue;
      final saved = _first(
        savedDocuments,
        (document) => '${document['type']}' == key,
      );
      // GST may be left out (29 Dec 2026): nothing filled in, nothing asked.
      if (_isOptional(key) && form.isEmpty) {
        if (form.missing) fields['${key}_missing'] = '1';
        continue;
      }
      if (form.missing) {
        if (form.alternate == null) {
          _message('Choose the document you are sending instead.');
          return;
        }
        if (form.alternateNumber.text.trim().isEmpty) {
          _message('Enter the number of the document you are sending instead.');
          return;
        }
        if (form.file == null && !_alternateSent(saved)) {
          _message('Upload a photo of the document you are sending instead.');
          return;
        }
        fields['${key}_missing'] = '1';
        fields['${key}_alt_type'] = form.alternate!;
        fields['${key}_alt_number'] = form.alternateNumber.text.trim();
        if (form.file != null) files['${key}_alt_doc'] = form.file!;
        continue;
      }
      if (key == 'address_proof') {
        if (form.proofType == null) {
          _message('Choose the proof you are sending for residence proof.');
          return;
        }
        fields['address_proof_type'] = form.proofType!;
      } else if (form.number.text.trim().isEmpty) {
        _message('Enter ${docs[key]?['label'] ?? key} number.');
        return;
      }
      if (key != 'address_proof') {
        fields['${docs[key]?['number_field'] ?? '${key}_number'}'] = form
            .number
            .text
            .trim()
            .toUpperCase()
            .replaceAll(' ', '');
      }
      if (form.file != null) {
        files['${key}_doc'] = form.file!;
      } else if (_needsPhoto(key, saved)) {
        _message('Upload a photo or PDF of ${docs[key]?['label'] ?? key}.');
        return;
      }
    }
    setState(() => submitting = true);
    try {
      final response = await AppScope.of(
        context,
      ).api.submitKyc(fields: fields, files: files);
      if (!mounted) return;
      await _clearDraft();
      if (!mounted) return;
      final verification = response['verification'] as Map?;
      if (verification?['can_post_jobs'] == true) {
        _message('Your business is verified. You can post jobs now.');
      } else {
        _message(
          '${response['message'] ?? 'Business verification submitted for review.'}',
        );
      }
      Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (e.code == 'verification_disabled') {
        _closeWhenVerificationDisabled();
        return;
      }
      if (mounted && e.errors != null) {
        setState(() => fieldErrors = e.errors!);
      }
      _message(e.message);
    } finally {
      if (mounted) setState(() => submitting = false);
    }
  }

  /// Whether a photo of the document sent instead is already with us.
  bool _alternateSent(Map<String, dynamic>? saved) {
    final sent = saved?['alternate'];
    return sent is Map && sent['has_file'] == true;
  }

  /// Whether the server lets this document be left out.
  bool _isOptional(String key) => docs[key]?['optional'] == true;

  bool _needsPhoto(String key, Map<String, dynamic>? saved) {
    return saved?['has_file'] != true && !_verifiedByDigiLocker(key);
  }

  String? _fieldError(String key) {
    final value = fieldErrors[key];
    if (value is List && value.isNotEmpty) return '${value.first}';
    return value?.toString();
  }

  /// Opens DigiLocker and, once the user is back, asks the server how it
  /// went. Null when they closed it before finishing.
  Future<Map<String, dynamic>?> _runDigiLocker(
    Future<Map<String, dynamic>> starting,
  ) async {
    final api = AppScope.of(context).api;
    final navigator = Navigator.of(context);
    final response = await starting;
    final url = Uri.tryParse('${response['authorization_url'] ?? ''}');
    final reference = '${response['reference'] ?? ''}';
    final returnUrlPrefix = '${response['return_url_prefix'] ?? ''}';
    if (url == null || reference.isEmpty || returnUrlPrefix.isEmpty) {
      throw const ApiException('Unable to start DigiLocker verification.');
    }
    if (!mounted) return null;
    final completed = await navigator.push<bool>(
      MaterialPageRoute(
        builder: (_) => _DigiLockerBrowser(
          authorizationUrl: url,
          returnUrlPrefix: returnUrlPrefix,
        ),
      ),
    );
    return completed == true ? await api.kycDigiLockerStatus(reference) : null;
  }

  Future<void> _verifyDigiLocker() => _digiLockerStep(
    showMessage: (message) => digilockerMessage = message,
    run: () async {
      final status = await _runDigiLocker(
        AppScope.of(context).api.startKycDigiLocker(),
      );
      if (!mounted) return;
      // The server says "passed"; waiting for "verified" showed every
      // finished Aadhaar as not done.
      final passed = status?['status'] == 'passed';
      setState(() {
        if (passed) digilocker = {...digilocker, ...?status, 'verified': true};
        digilockerMessage = passed
            ? null
            : status == null
            ? 'DigiLocker verification was not completed. You can try again or type your Aadhaar number.'
            : '${status['message'] ?? 'Complete verification in DigiLocker, then check again.'}';
      });
      if (passed) _message('Aadhaar verified with DigiLocker.');
      // A waiting KYC may be approved by it: show where it stands now.
      if (passed && _submitted) await _load();
    },
  );

  Future<void> _verifyGst() => _digiLockerStep(
    showMessage: (message) => gstMessage = message,
    run: () async {
      final typed = normalizeGstin(forms['gst']?.number.text ?? '');
      final problem = gstinProblem(typed);
      if (problem != null) {
        setState(() => gstMessage = problem);
        return;
      }
      final status = await _runDigiLocker(
        AppScope.of(
          context,
        ).api.startGstDigiLocker(gstin: typed, businessType: type),
      );
      if (!mounted) return;
      final gst = status?['gst'];
      final passed = status?['status'] == 'passed' && gst is Map;
      setState(() {
        if (passed) {
          final legal = '${status?['name'] ?? ''}'.trim();
          digilockerGst = {
            ...digilockerGst,
            ...Map<String, dynamic>.from(gst),
            'legal_name': legal,
            'verified': true,
          };
          if (legal.isNotEmpty) legalName.text = legal;
          if (address.text.trim().isEmpty) {
            address.text = '${gst['address'] ?? ''}';
          }
        }
        gstMessage = passed
            ? null
            : '${status?['message'] ?? 'DigiLocker verification was not completed. Try again, or upload a photo of your GST certificate.'}';
      });
      if (passed) await _saveDraft();
    },
  );

  Future<void> _digiLockerStep({
    required void Function(String message) showMessage,
    required Future<void> Function() run,
  }) async {
    if (digilockerBusy) return;
    setState(() => digilockerBusy = true);
    try {
      await run();
    } on ApiException catch (e) {
      if (e.code == 'verification_disabled') {
        _closeWhenVerificationDisabled();
      } else if (mounted) {
        setState(() {
          // Switched off on the server: the photo is the only way.
          if (e.statusCode == 404) {
            digilockerGst = {...digilockerGst, 'available': false};
          }
          showMessage(e.message);
        });
      }
    } catch (e) {
      if (mounted) setState(() => showMessage(errorText(e)));
    } finally {
      if (mounted) setState(() => digilockerBusy = false);
    }
  }

  /// Under the GST number: DigiLocker instead of a certificate photo.
  Widget? _gstDigiLocker() {
    if (_gstVerified) {
      return _VerifiedNote(
        'GST verified with DigiLocker. No photo needed.',
        detail: [digilockerGst['legal_name'], digilockerGst['trade_name']]
            .map((part) => '${part ?? ''}'.trim())
            .where((part) => part.isNotEmpty)
            .toSet()
            .join(' · '),
      );
    }
    if (digilockerGst['available'] != true) return null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CheckboxListTile(
          value: gstConsent,
          onChanged: (value) => setState(() => gstConsent = value ?? false),
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: EdgeInsets.zero,
          // Word for word from the server, never translated (DigiLocker rule).
          title: material.Text(
            '${digilockerGst['consent_text'] ?? ''}',
            style: const TextStyle(fontSize: 12),
          ),
        ),
        OutlinedButton.icon(
          onPressed:
              gstConsent &&
                  !digilockerBusy &&
                  (forms['gst']?.number.text.trim().isNotEmpty ?? false)
              ? _verifyGst
              : null,
          icon: const Icon(LucideIcons.shieldCheck, size: 18),
          label: const Text('Verify GST with DigiLocker'),
        ),
        if (gstMessage != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              gstMessage!,
              style: TextStyle(
                color: Theme.of(context).colorScheme.error,
                fontSize: 12,
              ),
            ),
          ),
      ],
    );
  }

  void _typeAadhaarNumber() {
    final form = forms['aadhaar'];
    if (form == null) return;
    FocusScope.of(context).requestFocus(form.numberFocus);
  }

  void _message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  @override
  void dispose() {
    _saveDraft();
    legalName.dispose();
    address.dispose();
    for (final form in forms.values) {
      form.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('KYC Verification')),
    body: loading
        ? const Center(child: CircularProgressIndicator())
        : error != null
        ? Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(error!, textAlign: TextAlign.center),
            ),
          )
        : ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: ListTile(
                  leading: Icon(
                    LucideIcons.shieldCheck,
                    color: kyc['status'] == 'verified'
                        ? AppColors.green
                        : AppColors.primary,
                  ),
                  title: Text(
                    '${kyc['status_label'] ?? (_individual ? 'Verify your identity' : 'Verify your business')}',
                  ),
                  subtitle: Text(_statusLine),
                ),
              ),
              if (_submitted) ...[
                ..._submittedDetails(),
                if (_canSpeedUp) ..._speedUp(),
              ] else ...[
                const SizedBox(height: 16),
                Text(
                  _individual ? 'Your details' : 'Business details',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 12),
                // Labels above the boxes, as on the rest of the app; the
                // floating labels ran into the card titles.
                const _KycLabel('Hiring as'),
                DropdownButtonFormField<String>(
                  initialValue: type,
                  decoration: InputDecoration(
                    hintText: context.tr('Choose one'),
                  ),
                  items: types
                      .map(
                        (e) => DropdownMenuItem(
                          value: '${e['key']}',
                          child: Text('${e['label']}'),
                        ),
                      )
                      .toList(),
                  onChanged: (value) => setState(() {
                    type = value;
                    _syncDocuments();
                  }),
                ),
                const SizedBox(height: 14),
                _KycLabel(
                  _individual ? 'Full name (as on Aadhaar) *' : 'Legal name *',
                ),
                TextField(
                  controller: legalName,
                  textCapitalization: TextCapitalization.words,
                  onChanged: (_) => _saveDraft(),
                  decoration: InputDecoration(
                    hintText: context.tr('e.g. Sunita Sharma'),
                  ),
                ),
                const SizedBox(height: 14),
                _KycLabel(
                  _individual ? 'Home address *' : 'Registered address *',
                ),
                TextField(
                  controller: address,
                  minLines: 2,
                  maxLines: 3,
                  onChanged: (_) => _saveDraft(),
                  decoration: InputDecoration(
                    hintText: context.tr('House, street, area, city'),
                  ),
                ),
                const SizedBox(height: 22),
                const Text(
                  'Documents',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
                ),
                // Business and contractor accounts start with no type, and
                // the list below stayed empty with only Submit under it.
                if (type == null)
                  Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text(
                      'Choose "Hiring as" above to see the documents you need.',
                      style: TextStyle(color: context.mutedText),
                    ),
                  ),
                ...forms.entries.map((e) {
                  final saved = _first(
                    (kyc['documents'] as List? ?? const [])
                        .whereType<Map>()
                        .map((item) => Map<String, dynamic>.from(item)),
                    (item) => '${item['type']}' == e.key,
                  );
                  return _DocumentCard(
                    label: '${docs[e.key]?['label'] ?? e.key}',
                    config: {...?docs[e.key], 'key': e.key},
                    form: e.value,
                    pick: () => _pick(e.value),
                    // Aadhaar is the personal proof already: not offered
                    // again as the residence proof.
                    excludeProofs: forms.containsKey('aadhaar')
                        ? const {'aadhaar'}
                        : const {},
                    onMissing: (value) {
                      setState(() => e.value.missing = value);
                      _saveDraft();
                    },
                    alternateErrors: {
                      for (final part in const ['type', 'number'])
                        part: ?_fieldError('${e.key}_alt_$part'),
                    },
                    onRemove: () {
                      setState(() => e.value.file = null);
                      _saveDraft();
                    },
                    onChanged: () {
                      // The GST button and "verified" follow the number typed.
                      if (e.key == 'gst' || _isOptional(e.key)) {
                        setState(() {});
                      }
                      _saveDraft();
                    },
                    digilocker: switch (e.key) {
                      _ when e.value.missing => null,
                      'gst' => _gstDigiLocker(),
                      'aadhaar' when _aadhaarVerified => _VerifiedNote(
                        'Aadhaar verified with DigiLocker. No number or photo needed.',
                        detail: '${digilocker['masked_aadhaar'] ?? ''}',
                      ),
                      _ => null,
                    },
                    hideNumber: e.key == 'aadhaar' && _aadhaarVerified,
                    hidePhoto: !e.value.missing && _verifiedByDigiLocker(e.key),
                    optional: _isOptional(e.key),
                    photoRequired: e.value.missing
                        ? !_alternateSent(saved)
                        : _needsPhoto(e.key, saved),
                    check: saved?['check'] is Map
                        ? Map<String, dynamic>.from(saved!['check'] as Map)
                        : null,
                    errorText: _fieldError(
                      '${docs[e.key]?['number_field'] ?? '${e.key}_number'}',
                    ),
                    fileError: _fieldError(
                      e.value.missing ? '${e.key}_alt_doc' : '${e.key}_doc',
                    ),
                  );
                }),
                if ((type == 'individual' || type == 'proprietorship') &&
                    forms.containsKey('aadhaar')) ...[
                  const SizedBox(height: 12),
                  if (digilockerMessage != null)
                    Card(
                      color: Theme.of(context).colorScheme.errorContainer,
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(digilockerMessage!),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              children: [
                                TextButton(
                                  onPressed: _verifyDigiLocker,
                                  child: const Text('Try again'),
                                ),
                                TextButton(
                                  onPressed: _typeAadhaarNumber,
                                  child: const Text('Type Aadhaar number'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  OutlinedButton.icon(
                    onPressed: _aadhaarVerified || digilockerBusy
                        ? null
                        : _verifyDigiLocker,
                    icon: const Icon(LucideIcons.shieldCheck),
                    label: Text(
                      _aadhaarVerified
                          ? 'Aadhaar verified with DigiLocker'
                          : 'Verify with DigiLocker',
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: submitting ? null : _submit,
                  icon: const Icon(LucideIcons.shieldCheck),
                  // This label is also spoken verbatim in the verification call.
                  label: material.Text(submitting ? 'Submitting...' : 'Submit'),
                ),
              ],
            ],
          ),
  );

  /// Waiting with a typed Aadhaar: DigiLocker still settles that one at once,
  /// as on the website.
  bool get _canSpeedUp =>
      kyc['status'] == 'pending' &&
      digilocker['available'] == true &&
      !_aadhaarVerified &&
      (kyc['documents'] as List? ?? const []).whereType<Map>().any(
        (item) => item['type'] == 'aadhaar' && item['missing'] != true,
      );

  List<Widget> _speedUp() => [
    const SizedBox(height: 16),
    Text(
      digilockerMessage ??
          'Verify your Aadhaar with DigiLocker and our team has less to check.',
      style: TextStyle(color: context.mutedText),
    ),
    const SizedBox(height: 8),
    FilledButton.icon(
      onPressed: digilockerBusy ? null : _verifyDigiLocker,
      icon: const Icon(LucideIcons.shieldCheck),
      label: const Text('Verify with DigiLocker'),
    ),
  ];

  /// Verified or under review: sending the form again would put a verified
  /// business back into review, so show what was sent instead of a form.
  bool get _submitted => const {'verified', 'pending'}.contains(kyc['status']);

  String get _statusLine => switch (kyc['status']) {
    'verified' => 'Your business is verified. You can post jobs.',
    'pending' =>
      'We are checking your documents. This usually takes a working day.',
    _ =>
      kyc['remarks']?.toString().trim().isNotEmpty == true
          ? '${kyc['remarks']}'
          : 'Submit your details for review.',
  };

  List<Widget> _submittedDetails() {
    final typeLabel =
        _first(types, (t) => '${t['key']}' == type)?['label']?.toString() ??
        (type == null
            ? null
            : '${type![0].toUpperCase()}${type!.substring(1).replaceAll('_', ' ')}');
    final documents = (kyc['documents'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    Widget row(String label, String value) => Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
    return [
      const SizedBox(height: 16),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _individual ? 'Your details' : 'Business details',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
              if (typeLabel != null) row('Hiring as', typeLabel),
              if (legalName.text.trim().isNotEmpty)
                row(_individual ? 'Name' : 'Legal name', legalName.text.trim()),
              if (gstin?.isNotEmpty == true) row('GST number', gstin!),
              if (documents.isNotEmpty) ...[
                const SizedBox(height: 16),
                const Text(
                  'Documents',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                ),
                for (final document in documents.where(
                  (item) => item['not_given'] != true,
                ))
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    leading: const Icon(
                      LucideIcons.fileCheck,
                      color: AppColors.green,
                    ),
                    title: Text(
                      document['alternate'] is Map
                          ? '${document['alternate']['label']}'
                          : '${document['label'] ?? document['type']}',
                    ),
                    subtitle: document['number']?.toString().isNotEmpty == true
                        ? Text('${document['number']}')
                        : document['has_file'] == true
                        ? const Text('Photo sent')
                        : null,
                  ),
              ],
            ],
          ),
        ),
      ),
      const SizedBox(height: 12),
      Text(
        kyc['status'] == 'verified'
            ? 'To change these details, contact support.'
            : 'We will tell you if anything needs fixing.',
        style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
      ),
    ];
  }
}

/// Green tick for a document DigiLocker has already confirmed.
class _VerifiedNote extends StatelessWidget {
  const _VerifiedNote(this.text, {this.detail = ''});
  final String text, detail;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Icon(LucideIcons.circleCheck, color: AppColors.green, size: 20),
      const SizedBox(width: 8),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(text, style: const TextStyle(fontWeight: FontWeight.w600)),
            if (detail.isNotEmpty)
              material.Text(
                detail,
                style: TextStyle(color: context.mutedText, fontSize: 12),
              ),
          ],
        ),
      ),
    ],
  );
}

class _DocumentForm {
  final number = TextEditingController();
  final numberFocus = FocusNode();
  String? proofType;

  /// "I don't have this": another document, its number and photo instead.
  bool missing = false;
  String? alternate;
  final alternateNumber = TextEditingController();
  File? document, alternateFile;

  /// The photo of whichever of the two is being sent.
  File? get file => missing ? alternateFile : document;
  set file(File? value) => missing ? alternateFile = value : document = value;

  /// Nothing typed, chosen or photographed on the side being sent.
  bool get isEmpty =>
      file == null &&
      (missing
          ? alternate == null && alternateNumber.text.trim().isEmpty
          : number.text.trim().isEmpty);

  void dispose() {
    alternateNumber.dispose();
    number.dispose();
    numberFocus.dispose();
  }
}

class _DocumentCard extends StatelessWidget {
  const _DocumentCard({
    required this.label,
    required this.config,
    required this.form,
    required this.pick,
    required this.photoRequired,
    required this.onRemove,
    required this.onChanged,
    required this.onMissing,
    this.alternateErrors = const {},
    this.excludeProofs = const {},
    this.digilocker,
    this.hideNumber = false,
    this.hidePhoto = false,
    this.optional = false,
    this.check,
    this.errorText,
    this.fileError,
  });
  final String label;
  final Map<String, dynamic> config;
  final _DocumentForm form;
  final VoidCallback pick, onRemove, onChanged;
  final ValueChanged<bool> onMissing;
  final Map<String, String> alternateErrors;
  final Set<String> excludeProofs;
  final Widget? digilocker;
  final bool photoRequired, hideNumber, hidePhoto, optional;
  final Map<String, dynamic>? check;
  final String? errorText, fileError;
  @override
  Widget build(BuildContext context) {
    final alternates = (config['alternates'] as List? ?? const [])
        .whereType<Map>()
        .toList();
    return Card(
      margin: const EdgeInsets.only(top: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Flexible(
                  child: Text(
                    label,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                if (optional) ...[
                  const SizedBox(width: 6),
                  Text(
                    '(optional)',
                    style: TextStyle(color: context.mutedText, fontSize: 12),
                  ),
                ],
              ],
            ),
            if (check != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  check!['verified'] == true
                      ? 'Checked with government records'
                      : 'Our team will check this',
                  style: TextStyle(
                    color: check!['verified'] == true
                        ? AppColors.green
                        : context.mutedText,
                    fontSize: 12,
                  ),
                ),
              ),
            // As on the website. Without it a shop with no GST number could not
            // finish signing up. Not for what DigiLocker already verified.
            if (alternates.isNotEmpty && !hideNumber)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                visualDensity: VisualDensity.compact,
                controlAffinity: ListTileControlAffinity.leading,
                value: form.missing,
                onChanged: (value) => onMissing(value ?? false),
                title: Text(
                  '${config['key']}' == 'gst'
                      ? "I don't have a GST"
                      : "I don't have this",
                ),
              ),
            if (optional)
              Text(
                form.missing
                    ? 'You can submit without it. Another business proof is optional.'
                    : 'No GST? Leave this empty.',
                style: TextStyle(color: context.mutedText, fontSize: 12),
              ),
            const SizedBox(height: 12),
            if (form.missing && !hideNumber) ...[
              _KycLabel(
                optional
                    ? 'Document you have instead'
                    : 'Document you have instead *',
              ),
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue:
                    alternates.any((item) => '${item['key']}' == form.alternate)
                    ? form.alternate
                    : null,
                decoration: InputDecoration(
                  hintText: context.tr('Choose one'),
                  errorText: alternateErrors['type'],
                ),
                items: alternates
                    .map(
                      (item) => DropdownMenuItem(
                        value: '${item['key']}',
                        child: Text(
                          '${item['label'] ?? item['key']}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  form.alternate = value;
                  onChanged();
                },
              ),
              const SizedBox(height: 12),
              _KycLabel(
                optional
                    ? 'Number on that document'
                    : 'Number on that document *',
              ),
              TextField(
                controller: form.alternateNumber,
                onChanged: (_) => onChanged(),
                inputFormatters: [LengthLimitingTextInputFormatter(50)],
                decoration: InputDecoration(
                  errorText: alternateErrors['number'],
                ),
              ),
            ] else if ('${config['key'] ?? ''}' == 'address_proof') ...[
              const _KycLabel('Proof you are sending *'),
              DropdownButtonFormField<String>(
                // Set only by this dropdown, so a starting value is enough.
                initialValue: form.proofType,
                decoration: InputDecoration(hintText: context.tr('Choose one')),
                items: (config['proof_types'] as List? ?? const [])
                    .whereType<Map>()
                    .where((item) => !excludeProofs.contains('${item['key']}'))
                    .map(
                      (item) => DropdownMenuItem(
                        value: '${item['key']}',
                        child: Text('${item['label'] ?? item['key']}'),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  form.proofType = value;
                  onChanged();
                },
              ),
              const SizedBox(height: 8),
            ] else if (!hideNumber) ...[
              _KycLabel(optional ? '$label number' : '$label number *'),
              TextField(
                controller: form.number,
                focusNode: form.numberFocus,
                onChanged: (_) => onChanged(),
                keyboardType: '${config['key']}' == 'aadhaar'
                    ? TextInputType.number
                    : TextInputType.text,
                // 2341 2341 2346, as printed on the card.
                inputFormatters: '${config['key']}' == 'aadhaar'
                    ? [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(12),
                        _GroupOfFour(),
                      ]
                    : null,
                decoration: InputDecoration(
                  hintText: '${config['hint'] ?? ''}',
                  errorText: errorText,
                ),
              ),
            ],
            if (digilocker != null) ...[
              const SizedBox(height: 10),
              digilocker!,
            ],
            const SizedBox(height: 10),
            if (hidePhoto)
              const SizedBox.shrink()
            else if (form.file != null)
              // What was picked, with a way to take it back: only the file
              // name showed in the button before.
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  border: Border.all(color: AppColors.line),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: form.file!.path.toLowerCase().endsWith('.pdf')
                          ? Container(
                              width: 56,
                              height: 56,
                              color: AppColors.roseBg,
                              child: const Icon(
                                LucideIcons.fileText,
                                color: AppColors.rose,
                              ),
                            )
                          : Image.file(
                              form.file!,
                              width: 56,
                              height: 56,
                              fit: BoxFit.cover,
                              cacheWidth: 168,
                            ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            form.file!.path.split(Platform.pathSeparator).last,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          Text(
                            _size(form.file!),
                            style: TextStyle(
                              color: context.mutedText,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    TextButton(onPressed: pick, child: const Text('Replace')),
                    IconButton(
                      tooltip: context.tr('Remove'),
                      onPressed: onRemove,
                      icon: const Icon(LucideIcons.x, size: 18),
                    ),
                  ],
                ),
              )
            else
              OutlinedButton.icon(
                onPressed: pick,
                icon: const Icon(LucideIcons.camera, size: 18),
                label: Text(
                  photoRequired
                      ? (optional && form.isEmpty
                            ? 'Add a photo or PDF'
                            : 'Add a photo or PDF *')
                      : 'Photo or PDF already uploaded · change',
                ),
              ),
            if (fileError != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  fileError!,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.error,
                    fontSize: 12,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

String _size(File file) {
  final bytes = file.existsSync() ? file.lengthSync() : 0;
  return bytes >= 1024 * 1024
      ? '${(bytes / 1024 / 1024).toStringAsFixed(1)} MB'
      : '${(bytes / 1024).ceil()} KB';
}

class _KycLabel extends StatelessWidget {
  const _KycLabel(this.text);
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

/// "234123412346" shown as "2341 2341 2346".
class _GroupOfFour extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && i % 4 == 0) buffer.write(' ');
      buffer.write(digits[i]);
    }
    final text = buffer.toString();
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

/// The callback must load in this view: it lets the server exchange the
/// DigiLocker authorization code. Only the return URL marks the flow complete.
class _DigiLockerBrowser extends StatefulWidget {
  const _DigiLockerBrowser({
    required this.authorizationUrl,
    required this.returnUrlPrefix,
  });

  final Uri authorizationUrl;
  final String returnUrlPrefix;

  @override
  State<_DigiLockerBrowser> createState() => _DigiLockerBrowserState();
}

class _DigiLockerBrowserState extends State<_DigiLockerBrowser> {
  late final WebViewController _controller;
  var _loading = true, _done = false;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: _checkForCompletion,
          onNavigationRequest: (request) {
            _checkForCompletion(request.url);
            return NavigationDecision.navigate;
          },
          onPageFinished: (_) {
            if (mounted) setState(() => _loading = false);
          },
        ),
      )
      ..loadRequest(widget.authorizationUrl);
  }

  void _checkForCompletion(String url) {
    // Reported twice (request, then page start): a second pop closed KYC too.
    if (!_done && url.startsWith(widget.returnUrlPrefix) && mounted) {
      _done = true;
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Verify with DigiLocker'),
      leading: IconButton(
        icon: const Icon(Icons.close),
        onPressed: () => Navigator.of(context).pop(false),
      ),
    ),
    body: Stack(
      children: [
        WebViewWidget(controller: _controller),
        if (_loading) const Center(child: CircularProgressIndicator()),
      ],
    ),
  );
}
