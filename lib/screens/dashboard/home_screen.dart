import 'package:flutter/material.dart' hide Text;
import 'package:employer_kariger_app/core/push/push_router.dart' as router;
import 'package:employer_kariger_app/core/api/api_exception.dart';
import '../../widgets/localized_text.dart';
import '../../widgets/contact_actions.dart';
import '../../widgets/job_summary_card.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:employer_kariger_app/core/app_scope.dart';
import 'package:employer_kariger_app/core/app_strings.dart';
import 'package:employer_kariger_app/widgets/common.dart' show yrs;
import 'package:employer_kariger_app/core/data.dart';
import 'package:employer_kariger_app/core/theme.dart';
import 'package:employer_kariger_app/models/api_models.dart';
import 'package:employer_kariger_app/screens/dashboard/main_shell.dart';
import 'package:employer_kariger_app/screens/jobs/job_manage_screen.dart';
import 'package:employer_kariger_app/screens/jobs/ai_credits_screen.dart';
import 'package:employer_kariger_app/screens/jobs/applicant_features_screen.dart';
import 'package:employer_kariger_app/screens/jobs/jobs_screen.dart';
import 'package:employer_kariger_app/screens/jobs/post_job_screen.dart';
import 'package:employer_kariger_app/screens/messages/messages_screen.dart';
import 'package:employer_kariger_app/screens/messages/chat_screen.dart';
import 'package:employer_kariger_app/screens/profile/kyc_screen.dart';
import 'package:employer_kariger_app/screens/profile/plans_screen.dart';
import 'package:employer_kariger_app/screens/profile/profile_screen.dart';
import 'package:employer_kariger_app/screens/workers/worker_profile_screen.dart';
import 'package:employer_kariger_app/screens/workers/shortlisted_screen.dart';
import 'package:employer_kariger_app/screens/workers/workers_screen.dart';
import 'package:employer_kariger_app/core/dialog_controllers.dart';
import 'package:employer_kariger_app/widgets/confirm_action.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  late final controller = AppScope.of(context).dashboard;
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loaded) {
      _loaded = true;
      controller.addListener(_refresh);
      WidgetsBinding.instance.addObserver(this);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) controller.load();
      });
    } else if (Visibility.of(context)) {
      _retryAfterError();
    }
  }

  /// Back on Home (or in the app) after a failed load, e.g. once the net is
  /// back: try again by itself instead of waiting for Retry.
  void _retryAfterError() {
    if (controller.error != null && !controller.loading) controller.load();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) _retryAfterError();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  void _message(String value) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(value)));

  /// To the AI credit packs; the balance is fresh on return.
  Future<void> _openAiCredits() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AiCreditsScreen()),
    );
    if (mounted) _refresh();
  }

  void _openProfile() => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => const ProfileScreen()),
  );

  Future<void> _applicantAction(int applicantId, String action) async {
    try {
      final api = AppScope.of(context).api;
      if (action == 'shortlist') {
        final response = await api.shortlist(applicantId);
        // The server decides whether an AI call is dialling, scheduled, or not
        // possible. Keep that explanation intact instead of guessing locally.
        _message('${response['message'] ?? 'Applicant shortlisted.'}');
      } else if (action == 'interview') {
        final date = await showDatePicker(
          context: context,
          firstDate: DateTime.now(),
          lastDate: DateTime.now().add(const Duration(days: 365)),
        );
        if (date == null || !mounted) return;
        final time = await showTimePicker(
          context: context,
          initialTime: TimeOfDay.now(),
        );
        if (time == null || !mounted) return;
        final at = DateTime(
          date.year,
          date.month,
          date.day,
          time.hour,
          time.minute,
        );
        await api.scheduleInterview(
          applicantId,
          interviewAt: at.toIso8601String(),
          mode: 'site',
        );
        _message('Interview invitation sent.');
      } else if (action == 'hire') {
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Hire applicant?'),
            content: const Text('The karigar will receive your hire offer.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Send offer'),
              ),
            ],
          ),
        );
        if (confirmed != true) return;
        await api.applicantStatus(applicantId, 'accepted');
        _message('Hire offer sent.');
      } else if (action == 'reject') {
        final sure = await confirmAction(
          context,
          title: 'Reject this applicant?',
          message: 'They will be told they were not selected for this job.',
          confirmLabel: 'Reject',
        );
        if (!sure) return;
        await api.applicantStatus(applicantId, 'rejected');
        _message('Applicant rejected.');
      }
      await controller.load();
    } catch (exception) {
      if (mounted) await showContactError(context, exception);
    }
  }

  Future<void> _chatApplicant(Applicant applicant, Worker worker) async {
    try {
      final response = await AppScope.of(context).api.startConversation(
        workerId: applicant.worker.userId,
        jobId: (applicant.job?['id'] as num?)?.toInt(),
      );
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

  Future<void> _hireApplicant(Applicant applicant) async {
    final wage = TextEditingController(
      text: applicant.expectedWage?.toStringAsFixed(0) ?? '',
    );
    final message = TextEditingController();
    var startDate = DateTime.now().add(const Duration(days: 1));
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setSheetState) => AlertDialog(
          title: Text('Hire ${applicant.worker.name}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: wage,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: context.tr('Monthly salary * (₹ / month)'),
                ),
              ),
              TextField(
                controller: message,
                maxLines: 3,
                maxLength: 1000,
                decoration: InputDecoration(
                  labelText: context.tr('Message (optional)'),
                ),
              ),
              OutlinedButton.icon(
                onPressed: () async {
                  final date = await showDatePicker(
                    context: context,
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 730)),
                  );
                  if (date != null) setSheetState(() => startDate = date);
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
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Send offer'),
            ),
          ],
        ),
      ),
    );
    final offeredWage = num.tryParse(wage.text.trim());
    final offerMessage = message.text.trim();
    disposeAfterClose([wage, message]);
    if (confirmed != true || offeredWage == null) {
      if (confirmed == true) _message('Enter a valid monthly salary.');
      return;
    }
    if (!mounted) return;
    try {
      await AppScope.of(context).api.applicantStatus(
        applicant.id,
        'accepted',
        offeredWage: offeredWage,
        startDate: _dateValue(startDate),
        message: offerMessage.isEmpty ? null : offerMessage,
      );
      _message('Hire offer sent.');
      await controller.load();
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
      '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';

  @override
  void dispose() {
    if (_loaded) {
      controller.removeListener(_refresh);
      WidgetsBinding.instance.removeObserver(this);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = controller.data;
    final stats = data?.stats ?? const <String, dynamic>{};
    final greeting = data?.greeting.isNotEmpty == true
        ? data!.greeting
        : controller.savedGreeting?.isNotEmpty == true
        ? controller.savedGreeting!
        : 'Your business';
    final initials = greeting
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .map((part) => part[0])
        .take(2)
        .join()
        .toUpperCase();
    final logoUrl = data?.profile?.logoUrl?.trim();
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 58,
        leadingWidth: 58,
        leading: Padding(
          padding: const EdgeInsets.only(left: 16, top: 9, bottom: 9),
          child: InkWell(
            onTap: _openProfile,
            borderRadius: BorderRadius.circular(20),
            child: CircleAvatar(
              backgroundColor: AppColors.brand100,
              backgroundImage: logoUrl?.isNotEmpty == true
                  ? NetworkImage(logoUrl!)
                  : null,
              child: logoUrl?.isNotEmpty == true
                  ? null
                  : Text(
                      initials.isEmpty ? 'K' : initials,
                      style: const TextStyle(
                        color: AppColors.brandDark,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
          ),
        ),
        titleSpacing: 8,
        title: InkWell(
          onTap: _openProfile,
          borderRadius: BorderRadius.circular(8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                // "Welcome back" on the very first open read wrong.
                context.tr(
                  AppScope.of(context).dashboard.data?.stats['first_day'] ==
                          true
                      ? 'Welcome 👋'
                      : 'Welcome back 👋',
                ),
                style: TextStyle(
                  fontSize: 11.5,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w400,
                ),
              ),
              Text(
                greeting,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        actions: [
          // The dot shows only when there is something unread, and the counts
          // are fetched again on the way back.
          _HeaderAction(
            icon: LucideIcons.messageSquare,
            showDot: (data?.unreadMessages ?? 0) > 0,
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const MessagesScreen()),
              );
              if (mounted) controller.load();
            },
          ),
          _HeaderAction(
            icon: LucideIcons.bell,
            showDot: (data?.unreadNotifications ?? 0) > 0,
            onTap: () async {
              await openNotifications(context);
              if (mounted) controller.load();
            },
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: !controller.hasLoaded
          ? const Center(child: CircularProgressIndicator())
          : controller.error != null && data == null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(controller.error!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: controller.load,
                      child: Text(context.tr('Retry')),
                    ),
                  ],
                ),
              ),
            )
          : RefreshIndicator(
              onRefresh: controller.load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                children: [
                  if (data?.hiringPaused == true) ...[
                    const _HiringPausedCard(),
                    const SizedBox(height: 14),
                  ],
                  _PostJobBanner(
                    onTap: () async {
                      final created = await Navigator.push<Object?>(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const PostJobScreen(),
                        ),
                      );
                      if (created != null && mounted) await controller.load();
                    },
                  ),
                  const SizedBox(height: 10),
                  // One slim card instead of four tall tiles, so recent
                  // applicants start in the top half of the screen.
                  _StatStrip(
                    items: [
                      _StatItem(
                        icon: LucideIcons.briefcaseBusiness,
                        value: '${stats['active_jobs'] ?? 0}',
                        label: 'Active Jobs',
                        color: AppColors.primary,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const JobsScreen()),
                        ),
                      ),
                      _StatItem(
                        icon: LucideIcons.usersRound,
                        value: '${stats['total_applicants'] ?? 0}',
                        label: 'Applicants',
                        color: AppColors.indigo,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const WorkersScreen(initialTab: 2),
                          ),
                        ),
                      ),
                      _StatItem(
                        icon: LucideIcons.star,
                        value: '${stats['shortlisted'] ?? 0}',
                        label: 'Shortlisted',
                        color: AppColors.amber,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const ShortlistedScreen(),
                          ),
                        ),
                      ),
                      _StatItem(
                        icon: LucideIcons.check,
                        value: '${stats['hired'] ?? 0}',
                        label: 'Hired',
                        color: AppColors.green,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const WorkersScreen(
                              initialTab: 2,
                              initialContactFilters: {'stage': 'hired'},
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  // One card for the plan: days left, job posts and
                  // unlocks left, and the AI credit balance with its Buy
                  // button (user, 2 Dec).
                  if (data?.plan != null)
                    _PlanCard(
                      plan: data!.plan!,
                      aiCredits: data.aiCredits,
                      onPlans: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const PlansScreen()),
                      ),
                      onBuyCredits: _openAiCredits,
                    )
                  else ...[
                    _DatabaseCard(
                      title: (data?.database.title ?? 'Karigar Database')
                          .replaceAll('Worker', 'Karigar')
                          .replaceAll('worker', 'karigar'),
                      subtitle:
                          data?.database.subtitle ??
                          'Buy a database plan to see karigar numbers',
                      cta: data?.database.cta ?? 'Buy Database',
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              const PlansScreen(focusDatabase: true),
                        ),
                      ),
                    ),
                    if (data?.aiCredits != null) ...[
                      const SizedBox(height: 10),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          child: _AiCreditsLine(
                            credits: data!.aiCredits!,
                            onBuy: _openAiCredits,
                          ),
                        ),
                      ),
                    ],
                  ],
                  if (data?.verificationEnabled == true &&
                      data?.profile?.verified != true) ...[
                    const SizedBox(height: 10),
                    _VerifyCard(
                      status: '${data?.stats['kyc_status'] ?? 'not_started'}',
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const KycScreen()),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  _ListHeading(
                    context.tr('Recent applicants'),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const WorkersScreen(initialTab: 2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  if ((data?.applicants ?? const []).isEmpty)
                    _EmptyLine(
                      (data?.jobs ?? const []).isEmpty
                          ? 'Post a job and the karigars who apply show up here.'
                          : 'No applicants yet. Matching karigars got your job alert.',
                    ),
                  ...(data?.applicants ?? const []).map((applicant) {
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
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _ApplicantCard(
                        worker: worker,
                        displayName: profile.name,
                        status: applicant.stageLabel,
                        stage: applicant.stage,
                        skills: profile.skills,
                        phone: profile.phone,
                        distanceLabel: profile.distanceLabel,
                        locationLabel: profile.locationLabel,
                        ai: applicant.ai,
                        screeningCall: applicant.screeningCall,
                        onChat: () => _chatApplicant(applicant, worker),
                        onPrimary: () =>
                            _applicantAction(applicant.id, 'shortlist'),
                        onHire: () => _hireApplicant(applicant),
                        onReject: () =>
                            _applicantAction(applicant.id, 'reject'),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => WorkerProfileScreen(
                              worker: worker,
                              profileId: profile.id,
                              workerUserId: profile.userId,
                              jobId: (applicant.job?['id'] as num?)?.toInt(),
                              phone: profile.phone,
                              contactUnlocked: true,
                              canMessage: true,
                              alwaysShowContact: true,
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: 22),
                  _ListHeading(
                    context.tr('Your active jobs'),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const JobsScreen()),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if ((data?.jobs ?? const []).isEmpty)
                    const _EmptyLine(
                      'No live jobs. Tap Post Job above to reach karigars near you.',
                    ),
                  ...(data?.jobs ?? const []).take(2).map((item) {
                    final job = router.jobCard(item);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: JobSummaryCard(
                        job: job,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => JobManageScreen(job: job),
                          ),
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

class _HeaderAction extends StatelessWidget {
  const _HeaderAction({
    required this.icon,
    required this.onTap,
    this.showDot = false,
  });
  final IconData icon;
  final VoidCallback onTap;
  final bool showDot;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: Stack(
        children: [
          InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                border: Border.all(color: colors.outlineVariant),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 21),
            ),
          ),
          if (showDot)
            Positioned(
              top: 7,
              right: 7,
              child: Container(
                width: 6,
                height: 6,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PostJobBanner extends StatelessWidget {
  const _PostJobBanner({required this.onTap});
  final VoidCallback onTap;

  // One row: the question on the left, the button on the right. It used to
  // stack into three rows on phones with a large display size.
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(14, 10, 12, 10),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [AppColors.brandDark, AppColors.gradientEnd],
      ),
      borderRadius: BorderRadius.circular(18),
    ),
    child: Row(
      children: [
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  'Hiring today?',
                  maxLines: 1,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              SizedBox(height: 2),
              Text(
                'Post a job — reach karigars near you instantly',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: Color(0xFFFBECE5), fontSize: 11.5),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          height: 40,
          child: FilledButton.icon(
            onPressed: onTap,
            style: FilledButton.styleFrom(
              minimumSize: Size.zero,
              backgroundColor: Colors.white,
              foregroundColor: AppColors.brandDark,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: const Icon(LucideIcons.plus, size: 18),
            label: const Text('Post Job'),
          ),
        ),
      ],
    ),
  );
}

class _StatItem {
  const _StatItem({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
    required this.onTap,
  });
  final IconData icon;
  final String value, label;
  final Color color;
  final VoidCallback onTap;
}

/// Four equal columns in one card: icon + number on top, label below.
class _StatStrip extends StatelessWidget {
  const _StatStrip({required this.items});
  final List<_StatItem> items;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final cells = <Widget>[];
    for (var i = 0; i < items.length; i++) {
      if (i > 0) {
        cells.add(
          VerticalDivider(width: 1, thickness: 1, color: colors.outlineVariant),
        );
      }
      final item = items[i];
      cells.add(
        Expanded(
          child: Semantics(
            button: true,
            label: '${context.tr(item.label)}: ${item.value}',
            child: InkWell(
              onTap: item.onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 4,
                  vertical: 10,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            item.icon,
                            color: context.accentText(item.color),
                            size: 15,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            item.value,
                            maxLines: 1,
                            style: TextStyle(
                              color: context.accentText(item.color),
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        item.label,
                        maxLines: 1,
                        style: TextStyle(
                          color: colors.onSurfaceVariant,
                          fontSize: 11.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border.all(color: colors.outlineVariant),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Material(
        color: Colors.transparent,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: cells,
          ),
        ),
      ),
    );
  }
}

/// The plan at a glance: how long it runs, job posts and contact unlocks
/// left, and the AI credit balance.
class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.plan,
    required this.aiCredits,
    required this.onPlans,
    required this.onBuyCredits,
  });
  final CurrentPlan plan;
  final AiCreditBalance? aiCredits;
  final VoidCallback onPlans, onBuyCredits;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final days = plan.daysLeft;
    final ending = days != null && days <= 5;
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
    final ends = plan.endsAt?.toLocal();
    final endDate = ends == null
        ? null
        : '${ends.day} ${months[ends.month - 1]}';
    final when = [
      if (days != null)
        days == 0
            ? context.tr('Ends today')
            : context.trArgs(
                days == 1 ? '{count} day left' : '{count} days left',
                {'count': '$days'},
              ),
      if (endDate != null)
        context.trArgs(plan.renews ? 'renews {date}' : 'ends {date}', {
          'date': endDate,
        }),
    ].join(' · ');
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: isDark
                        ? colors.primary.withValues(alpha: .18)
                        : AppColors.brand50,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: const Icon(
                    LucideIcons.crown,
                    color: AppColors.primary,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        plan.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (when.isNotEmpty)
                        Text(
                          when,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: ending
                                ? FontWeight.w700
                                : FontWeight.w400,
                            color: ending
                                ? AppColors.rose
                                : colors.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: onPlans,
                  child: Text(context.tr(ending ? 'Renew' : 'View plans')),
                ),
              ],
            ),
            // Posts, unlocks and AI credits side by side in one row: the
            // three stacked boxes pushed Recent applicants down to 62% of the
            // screen (QA 4 Dec 2026, compact-home rule).
            if (plan.jobPosts != null ||
                plan.unlocks != null ||
                aiCredits != null) ...[
              const SizedBox(height: 8),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (plan.jobPosts != null)
                      Expanded(
                        child: _Allowance(
                          label: 'Job posts',
                          allowance: plan.jobPosts!,
                        ),
                      ),
                    if (plan.unlocks != null) ...[
                      if (plan.jobPosts != null) const SizedBox(width: 6),
                      Expanded(
                        child: _Allowance(
                          label: 'Unlocks',
                          allowance: plan.unlocks!,
                        ),
                      ),
                    ],
                    if (aiCredits != null) ...[
                      if (plan.jobPosts != null || plan.unlocks != null)
                        const SizedBox(width: 6),
                      Expanded(
                        child: _CreditsCell(
                          credits: aiCredits!,
                          onBuy: onBuyCredits,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// "1 left" over "2/3 used" with a bar, for one allowance of the plan.
class _Allowance extends StatelessWidget {
  const _Allowance({required this.label, required this.allowance});
  final String label;
  final PlanAllowance allowance;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final none = allowance.remaining <= 0;
    final share = allowance.limit <= 0
        ? 0.0
        : (allowance.used / allowance.limit).clamp(0.0, 1.0);
    return _MiniCell(
      label: label,
      value: context.trArgs('{count} left', {
        'count': '${allowance.remaining}',
      }),
      valueColor: none ? AppColors.rose : null,
      footer: [
        Text(
          context.trArgs('{used}/{limit} used', {
            'used': '${allowance.used}',
            'limit': '${allowance.limit}',
          }),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 10.5, color: colors.onSurfaceVariant),
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: share,
            minHeight: 3,
            backgroundColor: colors.outlineVariant.withValues(alpha: .5),
            color: none ? AppColors.rose : AppColors.primary,
          ),
        ),
      ],
    );
  }
}

/// The AI credit balance as the plan card's third cell; tapping buys more.
class _CreditsCell extends StatelessWidget {
  const _CreditsCell({required this.credits, required this.onBuy});
  final AiCreditBalance credits;
  final VoidCallback onBuy;

  @override
  Widget build(BuildContext context) {
    final low = credits.low || credits.available <= 0;
    return _MiniCell(
      label: 'AI credits',
      value: '${credits.available}',
      valueColor: low ? AppColors.rose : null,
      onTap: onBuy,
      footer: [
        Row(
          children: [
            Icon(
              LucideIcons.plus,
              size: 12,
              color: context.accentText(AppColors.primary),
            ),
            const SizedBox(width: 2),
            Flexible(
              child: Text(
                context.tr('Buy credits'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: context.accentText(AppColors.primary),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// One small bordered cell of the plan card: label, big value, footer.
class _MiniCell extends StatelessWidget {
  const _MiniCell({
    required this.label,
    required this.value,
    required this.footer,
    this.valueColor,
    this.onTap,
  });
  final String label, value;
  final Color? valueColor;
  final List<Widget> footer;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.fromLTRB(9, 7, 9, 8),
        decoration: BoxDecoration(
          border: Border.all(color: colors.outlineVariant),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              context.tr(label),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11, color: colors.onSurfaceVariant),
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                value,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: valueColor,
                ),
              ),
            ),
            const SizedBox(height: 2),
            ...footer,
          ],
        ),
      ),
    );
  }
}

/// The AI call credit balance with a button to the credit packs.
class _AiCreditsLine extends StatelessWidget {
  const _AiCreditsLine({required this.credits, required this.onBuy});
  final AiCreditBalance credits;
  final VoidCallback onBuy;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(
          LucideIcons.sparkles,
          size: 18,
          color: credits.low && credits.available > 0
              ? AppColors.rose
              : AppColors.primary,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.trArgs('{count} AI credits', {
                  'count': '${credits.available}',
                }),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: credits.low && credits.available > 0
                      ? AppColors.rose
                      : null,
                ),
              ),
              Text(
                // Nothing bought yet is not "running low": say what the
                // credits are for.
                credits.available <= 0
                    ? context.tr(
                        'AI calls karigars for you. Buy credits to use it.',
                      )
                    : context.trArgs(
                        credits.low
                            ? 'Running low · about {minutes} min of AI calls'
                            : 'About {minutes} min of AI calls',
                        {'minutes': '${credits.minutes}'},
                      ),
                style: TextStyle(fontSize: 11, color: colors.onSurfaceVariant),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 34,
          child: FilledButton.icon(
            onPressed: onBuy,
            icon: const Icon(LucideIcons.plus, size: 15),
            label: Text(context.tr('Buy credits')),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(11),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _DatabaseCard extends StatelessWidget {
  const _DatabaseCard({
    required this.title,
    required this.subtitle,
    required this.cta,
    required this.onTap,
  });
  final String title, subtitle, cta;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: isDark
                    ? colors.primary.withValues(alpha: .18)
                    : AppColors.brand50,
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Icon(
                LucideIcons.layers,
                color: AppColors.primary,
                size: 18,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              height: 36,
              child: FilledButton(
                onPressed: onTap,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(54, 36),
                  padding: const EdgeInsets.symmetric(horizontal: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(11),
                  ),
                ),
                child: Text(cta),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One muted line under an empty section: the headings sat over blank
/// space.
class _EmptyLine extends StatelessWidget {
  const _EmptyLine(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      context.tr(text),
      style: TextStyle(
        fontSize: 13,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    ),
  );
}

class _VerifyCard extends StatelessWidget {
  const _VerifyCard({required this.onTap, this.status = 'not_started'});
  final VoidCallback onTap;

  /// not_started | pending | rejected: "Complete KYC" showed right after
  /// the proofs were sent.
  final String status;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: context.brandTint,
      border: Border.all(color: context.brandTintBorder),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                switch (status) {
                  'pending' => 'KYC under review',
                  'rejected' => 'KYC needs a fix',
                  _ => 'Complete KYC Verification',
                },
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),
              Text(switch (status) {
                'pending' =>
                  'We are checking your proofs, usually within a working day.',
                'rejected' => 'Something in your proofs needs changing.',
                _ => 'Verified employers get 3x more applicants',
              }, style: TextStyle(fontSize: 11, color: context.mutedText)),
            ],
          ),
        ),
        SizedBox(
          height: 38,
          child: FilledButton(
            onPressed: onTap,
            style: FilledButton.styleFrom(
              minimumSize: const Size(64, 38),
              padding: const EdgeInsets.symmetric(horizontal: 14),
            ),
            child: Text(switch (status) {
              'pending' => 'View',
              'rejected' => 'Fix',
              _ => 'KYC',
            }),
          ),
        ),
      ],
    ),
  );
}

class _ListHeading extends StatelessWidget {
  const _ListHeading(this.title, {required this.onTap});
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          title.toUpperCase(),
          style: TextStyle(
            color: context.mutedText,
            fontSize: 13,
            fontWeight: FontWeight.w700,
            letterSpacing: .3,
          ),
        ),
      ),
      TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(
          minimumSize: const Size(60, 32),
          padding: const EdgeInsets.symmetric(horizontal: 4),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        child: const Text(
          'See all →',
          style: TextStyle(color: AppColors.primary, fontSize: 12),
        ),
      ),
    ],
  );
}

class _ApplicantCard extends StatelessWidget {
  const _ApplicantCard({
    required this.worker,
    required this.displayName,
    required this.status,
    required this.stage,
    required this.skills,
    required this.phone,
    this.distanceLabel,
    this.locationLabel,
    this.ai,
    this.screeningCall,
    required this.onChat,
    required this.onPrimary,
    required this.onHire,
    required this.onReject,
    required this.onTap,
  });
  final Worker worker;
  final String displayName;
  final String status;
  final String stage;
  final List<String> skills;
  final String? phone;
  final String? distanceLabel, locationLabel;
  final Map<String, dynamic>? ai, screeningCall;
  final VoidCallback onChat, onPrimary, onHire, onReject;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final normalizedStatus = stage.toLowerCase();
    // A karigar who withdrew can't be shortlisted or hired (QA 4 Dec 2026:
    // the Home card still offered both).
    final canManage = !{
      'hired',
      'accepted',
      'rejected',
      'withdrawn',
    }.contains(normalizedStatus);
    final place = [
      if (distanceLabel?.trim().isNotEmpty == true) distanceLabel!.trim(),
      if (locationLabel?.trim().isNotEmpty == true) locationLabel!.trim(),
    ];
    final statusColor = normalizedStatus == 'shortlisted'
        ? AppColors.indigo
        : normalizedStatus == 'accepted' || normalizedStatus == 'hired'
        ? AppColors.green
        : normalizedStatus == 'withdrawn'
        ? context.mutedText
        : normalizedStatus == 'rejected'
        ? AppColors.rose
        : AppColors.amber;
    final statusBackground = normalizedStatus == 'shortlisted'
        ? AppColors.indigoBg
        : normalizedStatus == 'accepted' || normalizedStatus == 'hired'
        ? AppColors.greenBg
        : normalizedStatus == 'withdrawn'
        ? context.softSurface
        : normalizedStatus == 'rejected'
        ? AppColors.roseBg
        : AppColors.amberBg;
    final visibleSkills = skills.take(2).toList();
    final shortlisted =
        normalizedStatus == 'shortlisted' || normalizedStatus == 'interview';
    final aiScore = (ai?['score'] as num?)?.round();
    final aiLabel =
        '${ai?['recommendation_label'] ?? ai?['recommendation'] ?? ''}'.trim();
    final initials = displayName
        .split(RegExp(r'\s+'))
        .where((e) => e.isNotEmpty)
        .map((e) => e[0])
        .take(2)
        .join()
        .toUpperCase();
    return Card(
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 5, color: statusColor),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Container(
                                width: 46,
                                height: 46,
                                alignment: Alignment.center,
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      AppColors.brand400,
                                      AppColors.brandDark,
                                    ],
                                  ),
                                ),
                                child: Text(
                                  initials,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              if (worker.verified)
                                Positioned(
                                  right: -2,
                                  bottom: -2,
                                  child: Container(
                                    padding: const EdgeInsets.all(1.5),
                                    decoration: BoxDecoration(
                                      color: context.cardSurface,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      LucideIcons.badgeCheck,
                                      size: 16,
                                      color: context.accentText(
                                        AppColors.green,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  displayName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 1),
                                Text(
                                  [
                                    worker.trade,
                                    if (worker.experience > 0)
                                      yrs(worker.experience),
                                    if (worker.rating > 0)
                                      '★ ${worker.rating.toStringAsFixed(1)}',
                                  ].join(' · '),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w500,
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                                if (place.isNotEmpty) ...[
                                  const SizedBox(height: 3),
                                  Row(
                                    children: [
                                      Icon(
                                        LucideIcons.mapPin,
                                        size: 12,
                                        color: context.accentText(
                                          AppColors.primary,
                                        ),
                                      ),
                                      const SizedBox(width: 3),
                                      Expanded(
                                        child: Text(
                                          place.join(' · '),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: colors.onSurfaceVariant,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: context.accentBackground(
                                statusColor,
                                statusBackground,
                              ),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: context.accentText(statusColor),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  status,
                                  style: TextStyle(
                                    color: context.accentText(statusColor),
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (visibleSkills.isNotEmpty || aiScore != null) ...[
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            if (aiScore != null)
                              _AiMatchBadge(score: aiScore, label: aiLabel),
                            ...visibleSkills.map(_ApplicantSkill.new),
                            if (skills.length > visibleSkills.length)
                              _ApplicantSkill(
                                '+${skills.length - visibleSkills.length}',
                              ),
                          ],
                        ),
                      ],
                      if (screeningCall != null) ...[
                        const SizedBox(height: 10),
                        ApplicantScreeningCallPanel(
                          call: screeningCall,
                          workerName: displayName,
                          summaryMaxLines: 2,
                        ),
                      ],
                      const SizedBox(height: 10),
                      ContactActions(
                        phone: phone,
                        expanded: true,
                        onChat: onChat,
                        compact: true,
                        inline: true,
                      ),
                      if (canManage) ...[
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: onPrimary,
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size.fromHeight(40),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                  ),
                                  foregroundColor: shortlisted
                                      ? context.accentText(AppColors.amber)
                                      : colors.onSurface,
                                  backgroundColor: shortlisted
                                      ? context.accentBackground(
                                          AppColors.amber,
                                          AppColors.amberBg,
                                        )
                                      : null,
                                  side: BorderSide(
                                    color: shortlisted
                                        ? AppColors.amber.withValues(alpha: .5)
                                        : colors.outlineVariant,
                                  ),
                                ),
                                icon: Icon(
                                  LucideIcons.star,
                                  size: 16,
                                  color: context.accentText(AppColors.amber),
                                ),
                                label: Text(
                                  shortlisted ? 'Shortlisted' : 'Shortlist',
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: FilledButton.icon(
                                onPressed: onHire,
                                style: FilledButton.styleFrom(
                                  minimumSize: const Size.fromHeight(40),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                  ),
                                ),
                                icon: const Icon(
                                  LucideIcons.userCheck,
                                  size: 16,
                                ),
                                label: const Text('Hire'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            SizedBox(
                              width: 42,
                              height: 40,
                              child: IconButton(
                                onPressed: onReject,
                                tooltip: context.tr('Reject'),
                                style: IconButton.styleFrom(
                                  padding: EdgeInsets.zero,
                                  backgroundColor: context.accentBackground(
                                    AppColors.rose,
                                    AppColors.roseBg,
                                  ),
                                  foregroundColor: context.accentText(
                                    AppColors.rose,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                icon: const Icon(LucideIcons.x, size: 18),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "92% match" as one bold pill, coloured by the score (the recommendation
/// label stays in the semantics so the chips fit on one row).
class _AiMatchBadge extends StatelessWidget {
  const _AiMatchBadge({required this.score, required this.label});
  final int score;
  final String label;

  @override
  Widget build(BuildContext context) {
    final color = score >= 75
        ? AppColors.green
        : score >= 50
        ? AppColors.amber
        : context.mutedText;
    final accent = context.accentText(color);
    return Semantics(
      label: label.isEmpty
          ? context.trArgs('{score}% match', {'score': '$score'})
          : '${context.trArgs('{score}% match', {'score': '$score'})}, ${context.tr(label)}',
      excludeSemantics: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: 28),
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: context.accentBackground(color, color.withValues(alpha: .10)),
          border: Border.all(color: color.withValues(alpha: .35)),
          borderRadius: BorderRadius.circular(9),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(LucideIcons.sparkles, size: 13, color: accent),
            const SizedBox(width: 4),
            Text(
              context.trArgs('{score}% match', {'score': '$score'}),
              style: TextStyle(
                color: accent,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ApplicantSkill extends StatelessWidget {
  const _ApplicantSkill(this.label);
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 28),
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: context.brandTint,
      border: Border.all(color: context.brandTintBorder),
      borderRadius: BorderRadius.circular(9),
    ),
    child: Text(
      label,
      style: TextStyle(
        color: context.accentText(AppColors.brandDark),
        fontSize: 11.5,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

/// Shown while the job plan has run out: the jobs still say "Active" in the
/// list, but karigars can't see them or apply.
class _HiringPausedCard extends StatelessWidget {
  const _HiringPausedCard();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.errorContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(LucideIcons.eyeOff, color: colors.onErrorContainer),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Your plan has ended',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: colors.onErrorContainer,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Your jobs are hidden from karigars and closed to new applications.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: colors.onErrorContainer,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const PlansScreen()),
            ),
            child: const Text('Renew'),
          ),
        ],
      ),
    );
  }
}
