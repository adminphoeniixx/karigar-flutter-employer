import 'package:employer_kariger_app/core/app_strings.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:employer_kariger_app/core/api/api_exception.dart';
import '../../widgets/localized_text.dart';
import '../../widgets/contact_actions.dart';
import '../profile/plans_screen.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:employer_kariger_app/core/app_scope.dart';
import 'package:employer_kariger_app/core/data.dart';
import 'package:employer_kariger_app/core/theme.dart';
import 'package:employer_kariger_app/models/api_models.dart';
import 'package:employer_kariger_app/screens/messages/chat_screen.dart';
import 'package:employer_kariger_app/widgets/common.dart';

class WorkerProfileScreen extends StatefulWidget {
  const WorkerProfileScreen({
    super.key,
    required this.worker,
    this.workerUserId,
    this.profileId,
    this.jobId,
    this.phone,
    this.contactUnlocked = false,
    this.canMessage = false,
    this.alwaysShowContact = false,
    this.onUnlock,
  });
  final Worker worker;
  final int? workerUserId, profileId, jobId;
  final String? phone;
  final bool contactUnlocked, canMessage, alwaysShowContact;
  final Future<String?> Function()? onUnlock;
  @override
  State<WorkerProfileScreen> createState() => _WorkerProfileScreenState();
}

class _WorkerProfileScreenState extends State<WorkerProfileScreen> {
  late bool unlocked;
  String? phone;
  bool busy = false;
  bool loadedProfile = false;
  bool loadingProfile = false;
  WorkerProfile? profile;

  @override
  void initState() {
    super.initState();
    unlocked = widget.contactUnlocked || widget.alwaysShowContact;
    phone = widget.phone;
    loadingProfile = widget.profileId != null;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!loadedProfile && widget.profileId != null) {
      loadedProfile = true;
      _loadProfile();
    }
  }

  Future<void> _loadProfile() async {
    try {
      final response = await AppScope.of(
        context,
      ).api.worker(widget.profileId!, jobId: widget.jobId);
      final worker = response['worker'];
      if (worker is! Map || !mounted) return;
      final values = Map<String, dynamic>.from(worker);
      if (response['rating'] != null) values['rating'] = response['rating'];
      final loaded = WorkerProfile.fromJson(values);
      setState(() {
        profile = loaded;
        phone = loaded.phone;
        unlocked =
            widget.alwaysShowContact ||
            loaded.contactUnlocked ||
            (!loaded.locked && loaded.phone?.isNotEmpty == true);
      });
    } catch (exception) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(errorText(exception))));
      }
    } finally {
      if (mounted) setState(() => loadingProfile = false);
    }
  }

  Future<void> _unlock() async {
    final action = widget.onUnlock;
    if (busy || (action == null && widget.profileId == null)) return;
    // Applicants' numbers are free; a database karigar costs an unlock.
    if (action == null) {
      final sure = await confirmUnlock(
        context,
        name: profile?.name ?? widget.worker.name,
      );
      if (!sure || !mounted) return;
    }
    setState(() => busy = true);
    try {
      String? value;
      if (action != null) {
        value = await action();
      } else {
        final result = await AppScope.of(
          context,
        ).api.unlockWorker(widget.profileId!);
        value = (result['worker'] as Map?)?['phone']?.toString();
        final left = (result['unlocks'] as Map?)?['plan_remaining'];
        if (mounted && value?.isNotEmpty == true) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(unlockedText(left is num ? left.toInt() : null)),
            ),
          );
        }
      }
      if (mounted) {
        setState(() {
          unlocked = value?.isNotEmpty == true;
          phone = value ?? phone;
        });
      }
      if (mounted) await AppScope.of(context).dashboard.load();
    } catch (exception) {
      if (mounted) {
        await showContactError(context, exception);
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  /// Set once the employer turns the karigar down or restores them here.
  bool? _rejectedNow;
  bool get _rejected => _rejectedNow ?? profile?.rejected == true;
  bool _acting = false;

  /// Not interested / Restore, as on the list card (the profile had neither).
  Future<void> _toggleReject() async {
    final id = widget.profileId;
    if (id == null || _acting) return;
    setState(() => _acting = true);
    try {
      final api = AppScope.of(context).api;
      final rejected = _rejected;
      if (rejected) {
        await api.restoreWorker(id);
      } else {
        await api.rejectWorker(id);
      }
      if (!mounted) return;
      setState(() => _rejectedNow = !rejected);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            rejected
                ? 'Back in Find.'
                : 'Moved to Rejected. You can restore it there.',
          ),
        ),
      );
    } catch (exception) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(errorText(exception))));
      }
    } finally {
      if (mounted) setState(() => _acting = false);
    }
  }

  /// Invites the karigar to one of the employer's live jobs.
  Future<void> _invite() async {
    final userId = profile?.userId ?? widget.workerUserId;
    if (userId == null || _acting) return;
    setState(() => _acting = true);
    try {
      final api = AppScope.of(context).api;
      final jobs = await api.jobs(status: 'active');
      if (!mounted) return;
      if (jobs.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Post a job first, then invite karigars to it.'),
          ),
        );
        return;
      }
      final job = jobs.length == 1
          ? jobs.first
          : await showModalBottomSheet<EmployerJob>(
              context: context,
              showDragHandle: true,
              builder: (sheetContext) => SafeArea(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    const Padding(
                      padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
                      child: Text(
                        'Invite to which job?',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    for (final job in jobs)
                      ListTile(
                        title: Text(job.title),
                        subtitle: Text(job.locationLabel),
                        onTap: () => Navigator.pop(sheetContext, job),
                      ),
                  ],
                ),
              ),
            );
      if (job == null || !mounted) return;
      await api.invite(job.id, userId);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Invited to “${job.title}”.')));
    } catch (exception) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(errorText(exception))));
      }
    } finally {
      if (mounted) setState(() => _acting = false);
    }
  }

  Future<void> _message() async {
    final workerUserId = profile?.userId ?? widget.workerUserId;
    if (workerUserId == null || busy) return;
    setState(() => busy = true);
    try {
      final response = await AppScope.of(
        context,
      ).api.startConversation(workerId: workerUserId, jobId: widget.jobId);
      final conversation = response['conversation'];
      final conversationId = conversation is Map
          ? (conversation['id'] as num?)?.toInt()
          : null;
      if (!mounted || conversationId == null) return;
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) =>
              ChatScreen(worker: widget.worker, conversationId: conversationId),
        ),
      );
    } catch (exception) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(errorText(exception))));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.worker;
    final details = profile;
    // Once the full profile endpoint responds, it is the source of truth.
    // Do not leak list-card fallback data into fields the API explicitly
    // returns as empty or null.
    final hasApiProfile = details != null;
    final displayName = details?.name.trim().isNotEmpty == true
        ? details!.name
        : w.name;
    final displaySkills = hasApiProfile ? details.skills : w.skills;
    final displayTrade = displaySkills.firstOrNull ?? 'Karigar';
    final displayExperience = hasApiProfile
        ? details.experienceYears
        : w.experience;
    final displayWage = hasApiProfile ? details.expectedWage : w.wage;
    final displayDistance = hasApiProfile
        ? (details.distanceKm ?? 0)
        : w.distance;
    final initials = displayName
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part[0])
        .join()
        .toUpperCase();
    final languages = details?.languages ?? const <String>[];
    return Scaffold(
      appBar: AppBar(title: const Text('Karigar Profile')),
      body: loadingProfile
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [AppColors.primary, AppColors.gradientEnd],
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 28,
                            backgroundColor: AppColors.brand100,
                            // foregroundImage: a photo that fails to load
                            // leaves the initials, not a blank circle.
                            foregroundImage:
                                details?.avatarUrl?.trim().isNotEmpty == true
                                ? NetworkImage(details!.avatarUrl!)
                                : null,
                            onForegroundImageError:
                                details?.avatarUrl?.trim().isNotEmpty == true
                                ? (_, _) {}
                                : null,
                            child: Text(
                              initials.isEmpty ? 'K' : initials,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: AppColors.brandDark,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        displayName,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 18,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    if (widget.alwaysShowContact ||
                                        details?.verified == true ||
                                        w.verified) ...[
                                      const SizedBox(width: 6),
                                      const Icon(
                                        LucideIcons.badgeCheck,
                                        size: 18,
                                        color: Colors.white,
                                      ),
                                    ],
                                  ],
                                ),
                                Text(
                                  '$displayTrade · ${yrs(displayExperience)} experience',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 13.5,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  '${[details?.city, details?.state].whereType<String>().where((value) => value.trim().isNotEmpty).join(', ').isNotEmpty ? [details?.city, details?.state].whereType<String>().where((value) => value.trim().isNotEmpty).join(', ') : 'Location unavailable'}${displayDistance > 0 ? ' · ${formatKm(displayDistance)}' : ''}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 29,
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              if (widget.alwaysShowContact ||
                                  details?.verified == true)
                                const StatusPill('Verified'),
                              if (details?.available == true) ...[
                                const SizedBox(width: 8),
                                const BrandChip('● Available'),
                              ],
                              if (displayWage > 0) ...[
                                const SizedBox(width: 8),
                                BrandChip(
                                  payText(displayWage, details?.wageType),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Card(
                        elevation: 0,
                        clipBehavior: Clip.antiAlias,
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'CONTACT & ACTIONS',
                                style: TextStyle(
                                  fontSize: 11,
                                  letterSpacing: .7,
                                  fontWeight: FontWeight.w700,
                                  color: context.mutedText,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: context.brandTint,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Icon(
                                      LucideIcons.phone,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Contact number',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: context.mutedText,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          unlocked && phone?.isNotEmpty == true
                                              ? '+91 $phone'
                                              : 'Contact locked',
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              if (!unlocked &&
                                  (widget.onUnlock != null ||
                                      details?.canUnlock == true)) ...[
                                const SizedBox(height: 12),
                                SizedBox(
                                  width: double.infinity,
                                  child: FilledButton.icon(
                                    onPressed: busy ? null : _unlock,
                                    icon: const Icon(LucideIcons.lockOpen),
                                    label: Text(
                                      busy ? 'Unlocking…' : 'Unlock contact',
                                    ),
                                  ),
                                ),
                              ],
                              if (!unlocked &&
                                  widget.onUnlock == null &&
                                  details?.canUnlock != true) ...[
                                const SizedBox(height: 12),
                                SizedBox(
                                  width: double.infinity,
                                  child: OutlinedButton.icon(
                                    onPressed: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => const PlansScreen(
                                          focusDatabase: true,
                                        ),
                                      ),
                                    ),
                                    icon: const Icon(
                                      LucideIcons.badgeIndianRupee,
                                    ),
                                    label: const Text('View database plans'),
                                  ),
                                ),
                              ],
                              if (unlocked) ...[
                                const Divider(height: 24),
                                ContactActions(
                                  phone: phone,
                                  email: details?.email,
                                  expanded: true,
                                  compact: true,
                                  showChat: true,
                                  onChat: busy ? null : () => _message(),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      // The list card had these; the profile only had
                      // Unlock.
                      // Opened from an applicant: the Karigar Database's
                      // invite / not interested don't apply (QA 4 Dec 2026).
                      if (widget.profileId != null &&
                          profile != null &&
                          !widget.alwaysShowContact) ...[
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton.tonalIcon(
                                onPressed: _acting ? null : _invite,
                                icon: const Icon(LucideIcons.send, size: 17),
                                label: const Text('Invite to job'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _acting ? null : _toggleReject,
                                icon: Icon(
                                  _rejected
                                      ? LucideIcons.undo2
                                      : LucideIcons.thumbsDown,
                                  size: 17,
                                ),
                                label: Text(
                                  _rejected ? 'Restore' : 'Not interested',
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SectionTitle('About'),
                      Card(
                        elevation: 0,
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Text(
                            details?.bio.isNotEmpty == true
                                ? details!.bio
                                : 'Karigar profile details are not available.',
                            style: const TextStyle(fontSize: 14, height: 1.55),
                          ),
                        ),
                      ),
                      const SectionTitle('Skills'),
                      if (displaySkills.isEmpty)
                        Text(
                          'Not provided',
                          style: TextStyle(
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
                            fontSize: 13,
                          ),
                        )
                      else
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: displaySkills.map(BrandChip.new).toList(),
                        ),
                      const SectionTitle('Work details'),
                      Card(
                        margin: EdgeInsets.zero,
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: _InfoTile(
                                      icon: LucideIcons.briefcaseBusiness,
                                      label: 'Experience',
                                      value: yearsText(displayExperience),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: _InfoTile(
                                      icon: LucideIcons.indianRupee,
                                      label: 'Expected wage',
                                      value: displayWage > 0
                                          ? payText(
                                              displayWage,
                                              details?.wageType,
                                            )
                                          : 'Not disclosed',
                                    ),
                                  ),
                                ],
                              ),
                              const Divider(height: 26),
                              Row(
                                children: [
                                  Expanded(
                                    child: _InfoTile(
                                      icon: LucideIcons.mapPin,
                                      label: 'Location',
                                      value: details?.city.isNotEmpty == true
                                          ? '${details!.city}, ${details.state}'
                                          : 'Not provided',
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: _InfoTile(
                                      icon: LucideIcons.graduationCap,
                                      label: 'Education',
                                      value:
                                          details?.education?.isNotEmpty == true
                                          ? details!.education!
                                          : 'Not provided',
                                    ),
                                  ),
                                ],
                              ),
                              const Divider(height: 26),
                              Row(
                                children: [
                                  Expanded(
                                    child: _InfoTile(
                                      icon: LucideIcons.circleCheck,
                                      label: 'Availability',
                                      value: details?.available == true
                                          ? 'Available for work'
                                          : 'Not confirmed',
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: _InfoTile(
                                      icon: LucideIcons.navigation,
                                      label: 'Distance',
                                      value: displayDistance > 0
                                          ? '${formatKm(displayDistance)} away'
                                          : 'Not available',
                                    ),
                                  ),
                                ],
                              ),
                              const Divider(height: 26),
                              Row(
                                children: [
                                  Expanded(
                                    child: _InfoTile(
                                      icon: LucideIcons.walletCards,
                                      label: 'Wage type',
                                      value: switch (details?.wageType) {
                                        'daily' => 'Daily wage (Dihadi)',
                                        'piece' => 'Per-piece rate',
                                        'monthly' => 'Monthly salary',
                                        _ => 'Not provided',
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: _InfoTile(
                                      icon: LucideIcons.cake,
                                      label: 'Age',
                                      value: details?.age != null
                                          ? context.trArgs('{count} years', {
                                              'count': '${details!.age}',
                                            })
                                          : 'Not provided',
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SectionTitle('Languages'),
                      Card(
                        margin: EdgeInsets.zero,
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: context.brandTint,
                                  borderRadius: BorderRadius.circular(11),
                                ),
                                child: const Icon(
                                  LucideIcons.languages,
                                  size: 19,
                                  color: AppColors.primary,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Spoken languages',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: context.mutedText,
                                      ),
                                    ),
                                    const SizedBox(height: 7),
                                    if (languages.isEmpty)
                                      const Text(
                                        'Not provided',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      )
                                    else
                                      Wrap(
                                        spacing: 7,
                                        runSpacing: 7,
                                        children: languages
                                            .map(
                                              (value) => BrandChip(
                                                value,
                                                neutral: true,
                                              ),
                                            )
                                            .toList(),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (details != null && _hasMore(details)) ...[
                        const SectionTitle('More details'),
                        _MoreDetails(profile: details),
                      ],
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  bool _hasMore(WorkerProfile profile) =>
      profile.englishLevel != null ||
      (profile.skillCertificate?.isNotEmpty ?? false) ||
      profile.resources.isNotEmpty ||
      profile.shiftPreferences.isNotEmpty;
}

/// English, skill certificate, documents & resources, shifts: what the
/// karigar told us for the Karigar Database filters (QA 7 Dec 2026).
class _MoreDetails extends StatelessWidget {
  const _MoreDetails({required this.profile});
  final WorkerProfile profile;

  static const english = {
    'none': 'No English',
    'basic': 'Basic reading & billing',
    'conversational': 'Conversational',
    'fluent': 'Fluent',
  };
  static const resources = {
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
  static const shifts = {
    'day': 'Day shift',
    'night': 'Night shift',
    'part_time': 'Part-time',
    'overtime': 'Overtime ready',
    'rotational': 'Rotational',
    'flexible': 'Flexible',
  };

  @override
  Widget build(BuildContext context) {
    Widget row(String label, Widget child) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 12, color: context.mutedText)),
          const SizedBox(height: 6),
          child,
        ],
      ),
    );
    Widget chips(List<String> keys, Map<String, String> labels) => Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final key in keys)
          BrandChip(
            context.tr(labels[key] ?? key),
            neutral: true,
            compact: true,
          ),
      ],
    );
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (profile.englishLevel != null)
              row(
                'English comfort',
                Text(
                  english[profile.englishLevel] ?? profile.englishLevel!,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            if (profile.skillCertificate?.isNotEmpty ?? false)
              row(
                'Skill certificate',
                Text(
                  profile.skillCertificate!,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            if (profile.resources.isNotEmpty)
              row('Documents & resources', chips(profile.resources, resources)),
            if (profile.shiftPreferences.isNotEmpty)
              row('Shift preference', chips(profile.shiftPreferences, shifts)),
          ],
        ),
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
  });
  final IconData icon;
  final String label, value;
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, size: 16, color: AppColors.primary),
      const SizedBox(width: 8),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(color: context.mutedText, fontSize: 11),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    ],
  );
}
