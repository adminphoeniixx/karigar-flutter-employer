import 'dart:async';

import 'post_job_screen.dart';
import '../../core/push/push_router.dart' show jobCard;
import 'package:employer_kariger_app/core/api/api_exception.dart';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart' hide Text;
import '../../widgets/localized_text.dart';
import '../../widgets/contact_actions.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:employer_kariger_app/core/app_scope.dart';
import 'package:employer_kariger_app/core/app_strings.dart';
import 'package:employer_kariger_app/core/data.dart';
import 'package:employer_kariger_app/core/theme.dart';
import 'package:employer_kariger_app/models/api_models.dart';
import 'package:employer_kariger_app/screens/jobs/applicant_features_screen.dart';
import 'package:employer_kariger_app/screens/workers/worker_profile_screen.dart';
import 'package:employer_kariger_app/screens/messages/chat_screen.dart';
import 'package:employer_kariger_app/widgets/common.dart';
import 'package:employer_kariger_app/core/dialog_controllers.dart';
import 'package:employer_kariger_app/widgets/confirm_action.dart';

class JobManageScreen extends StatefulWidget {
  const JobManageScreen({super.key, required this.job});
  final Job job;

  @override
  State<JobManageScreen> createState() => _JobManageScreenState();
}

enum JobManageResult { closed }

class _OfferSentCard extends StatelessWidget {
  const _OfferSentCard({required this.offer});
  final Map<String, dynamic> offer;

  @override
  Widget build(BuildContext context) {
    final wage = num.tryParse('${offer['wage'] ?? ''}');
    final date = DateTime.tryParse('${offer['start_date'] ?? ''}');
    final message = offer['message']?.toString().trim();
    return Card(
      margin: const EdgeInsets.only(top: 10),
      color: AppColors.greenBg,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Offer sent',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            if (wage != null) Text('Salary · ${monthlyWage(wage)}'),
            if (date != null) Text('Joining · ${dayMonthYear(date)}'),
            if (message?.isNotEmpty == true) ...[
              const SizedBox(height: 4),
              Text(message!),
            ],
          ],
        ),
      ),
    );
  }
}

class _JobSummaryCard extends StatelessWidget {
  const _JobSummaryCard({required this.job});

  final Job job;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // A job without a craft drew an empty chip (a blank circle), and
          // the status now sits beside the title (QA 3 Dec).
          if (job.category.trim().isNotEmpty) ...[
            BrandChip(job.category),
            const SizedBox(height: 11),
          ],
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  job.title,
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              StatusPill(job.status),
            ],
          ),
          const SizedBox(height: 5),
          Row(
            children: [
              Icon(LucideIcons.wallet, size: 15, color: context.mutedText),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  context.trWage(job.wage),
                  style: TextStyle(fontSize: 12.5, color: context.mutedText),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 12),
              Icon(LucideIcons.usersRound, size: 15, color: context.mutedText),
              const SizedBox(width: 4),
              Text(
                context.trOpenings(job.openings),
                style: TextStyle(fontSize: 12.5, color: context.mutedText),
              ),
            ],
          ),
          if (job.workModeLabel?.isNotEmpty == true ||
              job.interviewModeLabel?.isNotEmpty == true) ...[
            const SizedBox(height: 10),
            Text(
              [job.workModeLabel, job.interviewModeLabel]
                  .whereType<String>()
                  .where((value) => value.isNotEmpty)
                  .map(context.tr)
                  .join(' · '),
              style: TextStyle(fontSize: 12, color: context.mutedText),
            ),
          ],
        ],
      ),
    ),
  );
}

/// Who rejected the applicant and why: the AI (low match, or the karigar
/// ruled themselves out on its call) or the employer. Employer-only.
class _RejectionPanel extends StatelessWidget {
  const _RejectionPanel({required this.rejection});

  final Map<String, dynamic> rejection;

  @override
  Widget build(BuildContext context) {
    final byAi = rejection['by'] == 'ai';
    final label = '${rejection['label'] ?? ''}'.trim();
    final note = '${rejection['note'] ?? ''}'.trim();
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.accentBackground(Colors.red, const Color(0xFFFDECEC)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            byAi ? LucideIcons.sparkles : LucideIcons.userX,
            size: 18,
            color: Colors.red.shade700,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  [
                    byAi ? 'Rejected by AI' : 'Rejected by you',
                    if (label.isNotEmpty) label,
                  ].map(context.tr).join(' · '),
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                  ),
                ),
                if (note.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    note,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12.5, color: context.mutedText),
                  ),
                ],
                if (byAi) ...[
                  const SizedBox(height: 3),
                  Text(
                    'Think the AI got it wrong? Shortlist them again.',
                    style: TextStyle(fontSize: 12, color: context.mutedText),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The booked interview: when, how, and the note.
class _InterviewPanel extends StatelessWidget {
  const _InterviewPanel({required this.interview});

  final Map<String, dynamic> interview;

  @override
  Widget build(BuildContext context) {
    final mode = switch ('${interview['mode'] ?? ''}') {
      'site' => 'At workplace / site',
      'phone' => 'Phone call',
      'video' => 'Video call',
      _ => '',
    };
    final note = '${interview['note'] ?? ''}'.trim();
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.accentBackground(AppColors.indigo, AppColors.indigoBg),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(LucideIcons.calendarDays, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${context.tr('Interview')} · ${interview['at_label'] ?? ''}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                  ),
                ),
                if (mode.isNotEmpty)
                  Text(
                    mode,
                    style: TextStyle(fontSize: 12.5, color: context.mutedText),
                  ),
                if (note.isNotEmpty)
                  Text(
                    note,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12.5, color: context.mutedText),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _JobMetrics extends StatelessWidget {
  const _JobMetrics({required this.values});

  final List<(String, int, IconData)> values;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = (constraints.maxWidth - 8) / 2;
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: values
            .map(
              (item) => SizedBox(
                width: width,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Theme.of(
                      context,
                    ).colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Theme.of(context).colorScheme.outlineVariant,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(item.$3, size: 17, color: AppColors.primary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.$1,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                color: context.mutedText,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${item.$2}',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
            .toList(),
      );
    },
  );
}

class _JobManageScreenState extends State<JobManageScreen> {
  bool loading = true;
  String? error;
  List<Applicant> applicants = const [];
  Map<String, dynamic> counts = const {};
  String stage = 'all';

  // The job as last loaded. The tiles (Applied, Shortlisted, Hired) used to
  // show the numbers from when the screen opened, even after a hire.
  Job? _fresh;
  Timer? _callPoll;

  Job get job => _fresh ?? widget.job;

  static const _liveCallStates = {
    'queued',
    'dialing',
    'ringing',
    'in_progress',
    'calling',
  };

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (loading && applicants.isEmpty && error == null) _load();
  }

  @override
  void dispose() {
    _callPoll?.cancel();
    super.dispose();
  }

  /// While an AI call is on, check every 10 s; it used to say "Dialing"
  /// until the screen was opened again.
  void _watchCalls() {
    final live = applicants.any(
      (a) => _liveCallStates.contains(
        '${a.screeningCall?['status'] ?? ''}'.toLowerCase(),
      ),
    );
    if (!live) {
      _callPoll?.cancel();
      _callPoll = null;
      return;
    }
    _callPoll ??= Timer.periodic(const Duration(seconds: 10), (_) {
      if (mounted && !loading) _load(quiet: true);
    });
  }

  Future<void> _load({bool quiet = false}) async {
    if (job.id == 0) {
      setState(() => loading = false);
      return;
    }
    if (!quiet) {
      setState(() {
        loading = true;
        error = null;
      });
    }
    final api = AppScope.of(context).api;
    // The job's numbers alongside; a failure keeps the ones shown.
    unawaited(
      api
          .job(job.id)
          .then((fresh) {
            if (mounted) setState(() => _fresh = jobCard(fresh));
          })
          .catchError((Object _) {}),
    );
    try {
      final response = await api.applicants(job.id, stage: stage);
      final rows = response['data'] as List? ?? const [];
      if (!mounted) return;
      setState(() {
        applicants = rows
            .whereType<Map>()
            .map((item) => Applicant.fromJson(Map<String, dynamic>.from(item)))
            .toList();
        counts = response['counts'] is Map
            ? Map<String, dynamic>.from(response['counts'])
            : const {};
      });
      _watchCalls();
    } catch (exception) {
      if (mounted && !quiet) setState(() => error = errorText(exception));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void _message(String value) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(value)));

  Future<void> _shortlist(Applicant applicant) async {
    try {
      final response = await AppScope.of(context).api.shortlist(applicant.id);
      _message('${response['message'] ?? 'Applicant shortlisted.'}');
      // Reload the applicant returned by the server so its new screening_call
      // is rendered immediately (Dialing or Scheduled).
      await _load(quiet: true);
    } catch (exception) {
      _message(errorText(exception));
    }
  }

  /// Takes a rejection back (the AI's auto-reject included): the server
  /// sets the application to pending and shortlists it.
  Future<void> _shortlistAgain(Applicant applicant) async {
    final sure = await confirmAction(
      context,
      title: 'Shortlist ${applicant.worker.name} again?',
      message:
          'This takes the rejection back. They will be told they are shortlisted.',
      confirmLabel: 'Shortlist',
      destructive: false,
    );
    if (!sure || !mounted) return;
    await _shortlist(applicant);
  }

  /// The reasons the server takes (ReferenceData::EMPLOYER_REJECTION_REASONS).
  static const _rejectReasons = {
    'skills_mismatch': 'Skills don’t match',
    'less_experience': 'Not enough experience',
    'wage_too_high': 'Asks for more pay',
    'too_far': 'Lives too far',
    'not_reachable': 'Didn’t answer the phone',
    'position_filled': 'Position already filled',
    'other': 'Other',
  };

  /// Reject with a reason. The reason stays with the employer; the karigar
  /// is only told they were not selected.
  Future<void> _reject(Applicant applicant) async {
    final note = TextEditingController();
    String? reason;
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) {
          final needsNote = reason == 'other';
          final canReject =
              reason != null && (!needsNote || note.text.trim().isNotEmpty);
          return Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              20,
              20,
              20 + MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Reject ${applicant.worker.name}?',
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Why? Only you see the reason. The karigar is just told they were not selected.',
                    style: TextStyle(color: context.mutedText, fontSize: 13),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final entry in _rejectReasons.entries)
                        ChoiceChip(
                          label: Text(entry.value),
                          selected: reason == entry.key,
                          onSelected: (_) =>
                              setSheetState(() => reason = entry.key),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: note,
                    maxLength: 500,
                    maxLines: 2,
                    // Keep the Reject button above the keyboard too, and
                    // don't count leading spaces (QA 4 Dec 2026).
                    scrollPadding: const EdgeInsets.only(bottom: 140),
                    buildCounter:
                        (
                          _, {
                          required currentLength,
                          required isFocused,
                          maxLength,
                        }) => Text(
                          '${note.text.trimLeft().length}/${maxLength ?? 500}',
                          style: const TextStyle(fontSize: 11),
                        ),
                    onChanged: (_) => setSheetState(() {}),
                    decoration: InputDecoration(
                      labelText: context.tr(
                        needsNote ? 'Reason *' : 'Note (optional)',
                      ),
                      hintText: context.tr(
                        'e.g. Wants ₹30,000, we pay ₹18,000',
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(sheetContext, false),
                          child: const Text('Cancel'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.red.shade700,
                          ),
                          onPressed: canReject
                              ? () => Navigator.pop(sheetContext, true)
                              : null,
                          child: const Text('Reject'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    final noteText = note.text.trim();
    disposeAfterClose([note]);
    if (confirmed != true || !mounted) return;
    try {
      await AppScope.of(context).api.applicantStatus(
        applicant.id,
        'rejected',
        reason: reason,
        note: noteText.isEmpty ? null : noteText,
      );
      await _load(quiet: true);
    } catch (exception) {
      _message(errorText(exception));
    }
  }

  /// Book an interview for a shortlisted applicant, or move / change a booked
  /// one: date, time, how (workplace, phone, video) and a note. The server
  /// tells the karigar what changed (QA 4 Dec 2026: the app could only move
  /// an interview the AI call had booked, never set one).
  Future<void> _reschedule(Applicant applicant) async {
    final booked = applicant.interview;
    // interview_at is Indian wall-clock as typed: read the digits, never
    // convert time zones.
    final current = DateTime.tryParse('${booked?['at'] ?? ''}')?.toUtc();
    final now = DateTime.now();
    var at = current == null
        ? DateTime(now.year, now.month, now.day + 1, 11)
        : DateTime(
            current.year,
            current.month,
            current.day,
            current.hour,
            current.minute,
          );
    var mode = '${booked?['mode'] ?? 'site'}';
    if (!const ['site', 'phone', 'video'].contains(mode)) mode = 'site';
    final note = TextEditingController(text: booked?['note']?.toString() ?? '');
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            0,
            20,
            20 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  booked == null ? 'Schedule interview' : 'Change interview',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${applicant.worker.name} · ${job.title}',
                  style: TextStyle(color: context.mutedText, fontSize: 13),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final date = await showDatePicker(
                            context: context,
                            initialDate: at.isBefore(now) ? now : at,
                            firstDate: DateTime(now.year, now.month, now.day),
                            lastDate: now.add(const Duration(days: 365)),
                          );
                          if (date != null) {
                            setSheet(
                              () => at = DateTime(
                                date.year,
                                date.month,
                                date.day,
                                at.hour,
                                at.minute,
                              ),
                            );
                          }
                        },
                        icon: const Icon(LucideIcons.calendarDays, size: 17),
                        label: Text(_dateLabel(at)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final time = await showTimePicker(
                            context: context,
                            initialTime: TimeOfDay.fromDateTime(at),
                          );
                          if (time != null) {
                            setSheet(
                              () => at = DateTime(
                                at.year,
                                at.month,
                                at.day,
                                time.hour,
                                time.minute,
                              ),
                            );
                          }
                        },
                        icon: const Icon(LucideIcons.clock, size: 17),
                        label: Text(TimeOfDay.fromDateTime(at).format(context)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Text(
                  'How',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final option in const [
                      ('site', 'At workplace', LucideIcons.mapPin),
                      ('phone', 'Phone call', LucideIcons.phone),
                      ('video', 'Video call', LucideIcons.video),
                    ])
                      ChoiceChip(
                        avatar: Icon(option.$3, size: 16),
                        label: Text(option.$2),
                        selected: mode == option.$1,
                        onSelected: (_) => setSheet(() => mode = option.$1),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: note,
                  maxLines: 2,
                  maxLength: 1000,
                  decoration: InputDecoration(
                    labelText: context.tr('Note for the karigar (optional)'),
                    hintText: context.tr('e.g. Ask for Ramesh at gate 2'),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () {
                      if (!at.isAfter(DateTime.now())) {
                        ScaffoldMessenger.of(sheetContext).showSnackBar(
                          const SnackBar(
                            content: Text('Pick a time in the future.'),
                          ),
                        );
                        return;
                      }
                      Navigator.pop(sheetContext, true);
                    },
                    child: Text(
                      booked == null ? 'Send interview invite' : 'Save changes',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    final noteText = note.text.trim();
    disposeAfterClose([note]);
    if (confirmed != true || !mounted) return;
    try {
      final response = await AppScope.of(context).api.scheduleInterview(
        applicant.id,
        interviewAt: at.toIso8601String(),
        mode: mode,
        note: noteText.isEmpty ? null : noteText,
      );
      await _load(quiet: true);
      _message('${response['message'] ?? 'Interview invite sent.'}');
    } catch (exception) {
      if (mounted) _message(errorText(exception));
    }
  }

  Future<void> _hire(Applicant applicant) async {
    final api = AppScope.of(context).api;
    final wage = TextEditingController(
      text: applicant.expectedWage?.toStringAsFixed(0) ?? '',
    );
    final offerMessage = TextEditingController();
    DateTime startDate = DateTime.now().add(const Duration(days: 1));
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Hire ${applicant.worker.name}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'For: ${job.title}',
                  style: TextStyle(color: context.mutedText, fontSize: 13),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: wage,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: context.tr('Monthly salary * (₹ / month)'),
                  hintText: context.tr('e.g. 23400'),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: offerMessage,
                maxLines: 3,
                maxLength: 1000,
                decoration: InputDecoration(
                  labelText: context.tr('Message (optional)'),
                  hintText: context.tr('Reporting time or site instructions'),
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () async {
                  final value = await showDatePicker(
                    context: context,
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 730)),
                  );
                  if (value != null) setDialogState(() => startDate = value);
                },
                icon: const Icon(LucideIcons.calendarDays),
                label: Text('Joining date * · ${_dateLabel(startDate)}'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (num.tryParse(wage.text.trim()) == null ||
                    num.parse(wage.text.trim()) < 0) {
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    const SnackBar(
                      content: Text('Enter a valid monthly salary.'),
                    ),
                  );
                  return;
                }
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Send offer'),
            ),
          ],
        ),
      ),
    );
    final offeredWage = num.tryParse(wage.text);
    final message = offerMessage.text.trim();
    disposeAfterClose([wage, offerMessage]);
    if (confirmed != true) return;
    try {
      await api.applicantStatus(
        applicant.id,
        'accepted',
        offeredWage: offeredWage,
        startDate: _dateValue(startDate),
        message: message.isEmpty ? null : message,
      );
      await _load(quiet: true);
      _message('Hire offer sent.');
    } catch (exception) {
      _message(errorText(exception));
    }
  }

  Future<void> _cancelInterview(Applicant applicant) async {
    // One tap used to cancel at once (QA 4 Dec 2026).
    final sure = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cancel this interview?'),
        content: Text(
          context.trArgs(
            '{name} will be told the interview is cancelled. They stay shortlisted.',
            {'name': applicant.worker.name},
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Keep it'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Cancel interview'),
          ),
        ],
      ),
    );
    if (sure != true || !mounted) return;
    try {
      await AppScope.of(context).api.cancelInterview(applicant.id);
      await _load(quiet: true);
      _message('Interview cancelled.');
    } catch (exception) {
      if (mounted) _message(errorText(exception));
    }
  }

  Future<void> _chat(Applicant applicant, Worker worker) async {
    try {
      final response = await AppScope.of(
        context,
      ).api.startConversation(workerId: applicant.worker.userId, jobId: job.id);
      final conversation = response['conversation'];
      final id = conversation is Map
          ? (conversation['id'] as num?)?.toInt()
          : null;
      if (!mounted || id == null) return;
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChatScreen(worker: worker, conversationId: id),
        ),
      );
    } catch (exception) {
      if (mounted) _message(errorText(exception));
    }
  }

  Future<void> _aiShortlist() async {
    var count = 5;
    var autoCall = true;
    DateTime? callAt;
    final messageController = TextEditingController();
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      constraints: const BoxConstraints(maxWidth: 640),
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            4,
            20,
            20 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'AI shortlist from database',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              const Text('We will rank relevant karigars for this job.'),
              const SizedBox(height: 18),
              const Text(
                'How many karigars?',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [3, 5, 10]
                    .map(
                      (value) => ChoiceChip(
                        label: Text('$value'),
                        selected: count == value,
                        onSelected: (_) => setSheetState(() => count = value),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 12),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('Schedule AI screening call'),
                subtitle: const Text(
                  'Book a screening call for selected matches',
                ),
                value: autoCall,
                onChanged: (value) => setSheetState(() => autoCall = value),
              ),
              if (autoCall)
                OutlinedButton.icon(
                  onPressed: () async {
                    final date = await showDatePicker(
                      context: context,
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 15)),
                      initialDate:
                          callAt ?? DateTime.now().add(const Duration(days: 1)),
                    );
                    if (date == null || !context.mounted) return;
                    final time = await showTimePicker(
                      context: context,
                      initialTime: TimeOfDay.fromDateTime(
                        callAt ?? DateTime.now(),
                      ),
                    );
                    if (time != null) {
                      setSheetState(
                        () => callAt = DateTime(
                          date.year,
                          date.month,
                          date.day,
                          time.hour,
                          time.minute,
                        ),
                      );
                    }
                  },
                  icon: const Icon(LucideIcons.calendarClock),
                  label: Text(
                    callAt == null
                        ? 'Choose call time (optional)'
                        : '${dayMonthYear(callAt!)} · ${MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(callAt!))}',
                  ),
                ),
              const SizedBox(height: 10),
              TextField(
                controller: messageController,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: context.tr('Invite message (optional)'),
                  hintText: context.tr(
                    'We found your profile suitable for this job.',
                  ),
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => Navigator.pop(sheetContext, true),
                  icon: const Icon(LucideIcons.sparkles),
                  label: const Text('Find matching karigars'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (confirmed != true || !mounted) {
      disposeAfterClose([messageController]);
      return;
    }
    try {
      final response = await AppScope.of(context).api.aiShortlist(
        job.id,
        count: count,
        autoCall: autoCall,
        callAt: callAt?.toIso8601String(),
        message: messageController.text.trim().isEmpty
            ? null
            : messageController.text.trim(),
      );
      if (!mounted) return;
      final picked = response['picked'] as List? ?? const [];
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('AI shortlist from database'),
          content: SizedBox(
            width: 360,
            child: picked.isEmpty
                ? Text('${response['message'] ?? 'No good matches found.'}')
                : ListView.separated(
                    shrinkWrap: true,
                    itemCount: picked.length,
                    separatorBuilder: (_, _) => const Divider(height: 18),
                    itemBuilder: (_, index) {
                      final item = Map<String, dynamic>.from(
                        picked[index] as Map,
                      );
                      final details = [
                        if ('${item['location_label'] ?? ''}'.isNotEmpty)
                          '${item['location_label']}',
                        if ('${item['summary'] ?? ''}'.isNotEmpty)
                          '${item['summary']}',
                      ];
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${item['name'] ?? 'Karigar'}',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          Text('${item['score'] ?? 0}/100 match'),
                          if (details.isNotEmpty) Text(details.join(' · ')),
                        ],
                      );
                    },
                  ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Done'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (mounted) _message(errorText(e));
    } finally {
      disposeAfterClose([messageController]);
    }
  }

  Future<void> _downloadResume(Applicant applicant) async {
    try {
      final download = await AppScope.of(
        context,
      ).api.applicantResume(applicant.id);
      if (!mounted) return;
      final suggestedName =
          download.filename ??
          applicant.resume?['name']?.toString() ??
          '${applicant.worker.name.replaceAll(RegExp(r'\s+'), '-')}-resume.pdf';
      final path = await FilePicker.platform.saveFile(
        dialogTitle: 'Save applicant resume',
        fileName: suggestedName,
        bytes: Uint8List.fromList(download.bytes),
      );
      if (!mounted || path == null) return;
      if (!Platform.isAndroid && !Platform.isIOS) {
        await File(path).writeAsBytes(download.bytes, flush: true);
      }
      _message('Resume saved.');
    } catch (exception) {
      if (mounted) _message(errorText(exception));
    }
  }

  /// "27 Nov 2026" for the button; [_dateValue] stays the API's format.
  String _dateLabel(DateTime value) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${value.day} ${months[value.month - 1]} ${value.year}';
  }

  String _dateValue(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-'
      '${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';

  Future<void> _editJob() async {
    final details = await AppScope.of(context).api.job(job.id);
    if (!mounted) return;
    final changed = await Navigator.push<Object?>(
      context,
      MaterialPageRoute(builder: (_) => PostJobScreen(job: details)),
    );
    if (changed != null && mounted) Navigator.pop(context, changed);
  }

  /// Held by the safety check, or turned down: karigars can't see the job.
  // Closed too: inviting to a closed job is refused (QA 4 Dec 2026).
  bool get _hidden =>
      job.status == 'Under review' ||
      job.status == 'Not approved' ||
      job.status.toLowerCase() == 'closed';

  Future<void> _jobActions() async {
    if (job.moderationStatus == 'checking') {
      _message(
        'This job is being checked right now. Please try again in a minute.',
      );
      return;
    }
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit),
              title: const Text('Edit job'),
              onTap: () => Navigator.pop(context, 'edit'),
            ),
            ListTile(
              leading: const Icon(LucideIcons.share2),
              title: const Text('Copy share link'),
              onTap: () => Navigator.pop(context, 'share'),
            ),
            if (job.status.toLowerCase() != 'closed')
              ListTile(
                leading: const Icon(LucideIcons.circleX, color: Colors.red),
                title: const Text(
                  'Close job',
                  style: TextStyle(color: Colors.red),
                ),
                onTap: () => Navigator.pop(context, 'close'),
              ),
          ],
        ),
      ),
    );
    if (action == null || !mounted) return;
    try {
      if (action == 'edit') {
        await _editJob();
      } else if (action == 'share') {
        final details = await AppScope.of(context).api.job(job.id);
        if (details.shareUrl.isEmpty) {
          _message('Share link is not available.');
        } else {
          await Clipboard.setData(ClipboardData(text: details.shareUrl));
          _message('Share link copied.');
        }
      } else if (action == 'close') {
        final sure = await confirmAction(
          context,
          title: 'Close this job?',
          message:
              'Karigars will no longer see it or apply. Its applicants stay in your list.',
          confirmLabel: 'Close job',
        );
        if (!sure || !mounted) return;
        final jobsController = AppScope.of(context).jobs;
        await AppScope.of(context).api.closeJob(job.id);
        jobsController.markClosed(job.id);
        _message('Job closed.');
        if (mounted) Navigator.pop(context, JobManageResult.closed);
      }
    } catch (exception) {
      _message(errorText(exception));
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final jobLive = job.status.toLowerCase() == 'active';
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Job'),
        actions: [
          if (job.moderationStatus != 'checking')
            IconButton(
              onPressed: job.id == 0 ? null : _jobActions,
              icon: const Icon(LucideIcons.ellipsisVertical),
            ),
        ],
      ),
      // Pull to refresh did nothing (QA 4 Dec 2026).
      body: RefreshIndicator(
        onRefresh: () => _load(quiet: true),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            _JobSummaryCard(job: job),
            // The reason was shown once, in the post dialog, and then gone;
            // Edit was hidden in the ⋮ menu.
            if (_hidden) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.amberBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.amber.withValues(alpha: .35),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      job.status == 'Not approved'
                          ? 'This job was not approved'
                          : 'Our team is checking this job',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.amber,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      job.status == 'Not approved'
                          ? 'Karigars can’t see it. Change what is below and publish it again.'
                          : 'Karigars can’t see it yet. It usually goes live within a working day, or change what is below to publish it now.',
                      style: const TextStyle(height: 1.35),
                    ),
                    for (final reason in job.moderationReasons)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          '• $reason',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    if ((job.moderationNote ?? '').trim().isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text('Note: ${job.moderationNote!.trim()}'),
                      ),
                    const SizedBox(height: 10),
                    FilledButton.icon(
                      onPressed: job.id == 0 ? null : _editJob,
                      icon: const Icon(LucideIcons.pencilLine, size: 17),
                      label: const Text('Edit job'),
                    ),
                  ],
                ),
              ),
            ],
            // A job still in review has had no views: four zero tiles said
            // nothing. One that was live before keeps its numbers.
            if (!_hidden || job.views + job.applied > 0) ...[
              const SectionTitle('Performance'),
              // How far applicants got, so a hired karigar also counts as
              // shortlisted; the filters under Applicants show where each one is
              // now. Same counting as Home and the website.
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(
                  'Everyone who reached each step. A hired karigar also counts as shortlisted.',
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              _JobMetrics(
                values: [
                  ('Views', job.views, LucideIcons.eye),
                  ('Applied', job.applied, LucideIcons.fileText),
                  ('Shortlisted', job.shortlisted, LucideIcons.bookmarkCheck),
                  ('Hired', job.hired, LucideIcons.circleCheck),
                ],
              ),
            ],
            const SectionTitle('Applicants'),
            // Inviting from a job karigars can't see sent them to nothing.
            if (job.id != 0 && !_hidden) ...[
              FilledButton.icon(
                onPressed: _aiShortlist,
                icon: const Icon(LucideIcons.sparkles, size: 18),
                label: const Text('AI shortlist from database'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => MatchedWorkersScreen(jobId: job.id),
                  ),
                ),
                icon: const Icon(LucideIcons.sparkles, size: 18),
                label: const Text('View matched karigars'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(46),
                  backgroundColor: context.brandTint,
                  foregroundColor: context.accentText(AppColors.brandDark),
                  side: BorderSide(color: context.brandTintBorder),
                ),
              ),
              const SizedBox(height: 12),
            ],
            // One scrollable row of slim chips (QA 7 Dec 2026): they
            // wrapped onto two rows and pushed the applicants down.
            SizedBox(
              height: 32,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children:
                    const [
                      ('all', 'All'),
                      ('pending', 'Pending'),
                      ('shortlisted', 'Shortlisted'),
                      ('interview', 'Interview'),
                      ('hired', 'Hired'),
                      ('rejected', 'Rejected'),
                    ].map((item) {
                      final selected = stage == item.$1;
                      return Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          selected: selected,
                          showCheckmark: false,
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          labelPadding: const EdgeInsets.symmetric(
                            horizontal: 6,
                          ),
                          label: Text(
                            '${context.tr(item.$2)} (${counts[item.$1] ?? 0})',
                          ),
                          selectedColor: AppColors.primary,
                          backgroundColor: Theme.of(
                            context,
                          ).colorScheme.surface,
                          side: BorderSide(
                            color: selected
                                ? AppColors.primary
                                : AppColors.line,
                          ),
                          labelStyle: TextStyle(
                            color: selected ? Colors.white : context.mutedText,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                          onSelected: (_) {
                            if (selected) return;
                            setState(() => stage = item.$1);
                            _load();
                          },
                        ),
                      );
                    }).toList(),
              ),
            ),
            const SizedBox(height: 12),
            if (loading)
              const Center(child: CircularProgressIndicator())
            else if (error != null)
              OutlinedButton(onPressed: _load, child: const Text('Retry'))
            else if (applicants.isEmpty)
              Text(
                'No applicants yet',
                style: TextStyle(color: colors.onSurfaceVariant),
              )
            else
              ...applicants.map((applicant) {
                final profile = applicant.worker;
                final worker = Worker(
                  profile.name,
                  profile.skills.isEmpty ? 'Karigar' : profile.skills.first,
                  profile.experienceYears,
                  profile.rating.average,
                  profile.distanceKm ?? 0,
                  profile.expectedWage,
                  profile.skills,
                  status: applicant.stageLabel,
                  verified: profile.verified,
                );
                // One card per applicant. The details used to sit in a second
                // box under it, so one applicant looked like two.
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Card(
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        WorkerCard(
                          flat: true,
                          worker: worker,
                          onTap: () {
                            if (profile.id <= 0) {
                              _message(
                                'This applicant has not completed a profile yet.',
                              );
                              return;
                            }
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => WorkerProfileScreen(
                                  worker: worker,
                                  profileId: profile.id,
                                  workerUserId: profile.userId,
                                  jobId: job.id,
                                  phone: profile.phone,
                                  contactUnlocked: true,
                                  canMessage: true,
                                  alwaysShowContact: true,
                                ),
                              ),
                            );
                          },
                        ),
                        const Divider(height: 1, indent: 14, endIndent: 14),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (applicant.ai != null)
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: BrandChip(
                                    '${context.tr('AI match')} ${applicant.ai?['score'] ?? 0}% · '
                                    '${context.tr('${applicant.ai?['recommendation_label'] ?? applicant.ai?['recommendation'] ?? ''}')}',
                                  ),
                                ),
                              const SizedBox(height: 8),

                              if (applicant.screeningCall != null)
                                ApplicantScreeningCallPanel(
                                  call: applicant.screeningCall,
                                  workerName: profile.name,
                                ),

                              if (applicant.interview != null &&
                                  applicant.interviewReminderCall != null)
                                InterviewReminderCallPanel(
                                  call: applicant.interviewReminderCall,
                                  workerName: profile.name,
                                ),

                              if (applicant.resume != null)
                                SizedBox(
                                  width: double.infinity,
                                  child: OutlinedButton.icon(
                                    onPressed: () => _downloadResume(applicant),
                                    icon: const Icon(
                                      LucideIcons.fileText,
                                      size: 17,
                                    ),
                                    label: Text(
                                      'Resume · ${applicant.resume?['name'] ?? 'PDF'}',
                                    ),
                                  ),
                                ),
                              SizedBox(
                                width: double.infinity,
                                child: TextButton.icon(
                                  onPressed: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => ScreeningCallsScreen(
                                        applicantId: applicant.id,
                                        workerName: profile.name,
                                      ),
                                    ),
                                  ).then((_) => _load(quiet: true)),
                                  icon: const Icon(
                                    LucideIcons.phoneCall,
                                    size: 17,
                                  ),
                                  label: const Text('AI screening calls'),
                                ),
                              ),
                              const SizedBox(height: 8),
                              ContactActions(
                                phone: profile.phone,
                                email: profile.email,
                                expanded: true,
                                onChat: () => _chat(applicant, worker),
                              ),
                              // Withdrawn, or the job is closed: nothing to
                              // act on (QA 4 Dec 2026).
                              if (applicant.stage == 'withdrawn' ||
                                  (!jobLive &&
                                      applicant.stage != 'hired' &&
                                      applicant.stage != 'rejected'))
                                Text(
                                  applicant.stage == 'withdrawn'
                                      ? 'The karigar withdrew this application.'
                                      : 'This job is closed.',
                                  style: TextStyle(
                                    color: context.mutedText,
                                    fontSize: 13,
                                  ),
                                ),
                              if (jobLive &&
                                  applicant.stage != 'hired' &&
                                  applicant.stage != 'rejected' &&
                                  applicant.stage != 'withdrawn')
                                Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton(
                                        onPressed: () => _shortlist(applicant),
                                        child: Text(
                                          applicant.stage == 'interview' ||
                                                  applicant.stage ==
                                                      'shortlisted'
                                              ? context.tr('Shortlisted ★')
                                              : 'Shortlist',
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: FilledButton(
                                        onPressed: () => _hire(applicant),
                                        child: const Text('Hire'),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    IconButton.outlined(
                                      onPressed: () => _reject(applicant),
                                      color: Colors.red,
                                      icon: const Icon(LucideIcons.x, size: 18),
                                    ),
                                  ],
                                ),
                              // Rejections from before 3 Dec don't say who
                              // rejected: no panel rather than a guess.
                              if (applicant.stage == 'rejected' &&
                                  applicant.rejection?['by'] != null)
                                _RejectionPanel(
                                  rejection: applicant.rejection!,
                                ),
                              // Book one by hand; the AI call isn't the only
                              // way any more (QA 4 Dec 2026).
                              if (jobLive && applicant.stage == 'shortlisted')
                                SizedBox(
                                  width: double.infinity,
                                  child: OutlinedButton.icon(
                                    onPressed: () => _reschedule(applicant),
                                    icon: const Icon(
                                      LucideIcons.calendarPlus,
                                      size: 17,
                                    ),
                                    label: const Text('Schedule interview'),
                                  ),
                                ),
                              // A rejection (often the AI's) can be overruled.
                              if (jobLive && applicant.stage == 'rejected')
                                SizedBox(
                                  width: double.infinity,
                                  child: OutlinedButton.icon(
                                    onPressed: () => _shortlistAgain(applicant),
                                    icon: const Icon(
                                      LucideIcons.undo2,
                                      size: 17,
                                    ),
                                    label: const Text('Shortlist again'),
                                  ),
                                ),
                              if (applicant.stage == 'interview' &&
                                  applicant.interview != null)
                                _InterviewPanel(
                                  interview: applicant.interview!,
                                ),
                              if (jobLive && applicant.stage == 'interview')
                                Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton.icon(
                                        onPressed: () => _reschedule(applicant),
                                        icon: const Icon(
                                          LucideIcons.calendarClock,
                                          size: 17,
                                        ),
                                        label: const Text('Change'),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: TextButton(
                                        onPressed: () =>
                                            _cancelInterview(applicant),
                                        child: const Text('Cancel interview'),
                                      ),
                                    ),
                                  ],
                                ),
                              if (applicant.stage == 'hired' &&
                                  applicant.offer != null)
                                _OfferSentCard(offer: applicant.offer!),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}
