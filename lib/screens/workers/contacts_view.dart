import 'package:employer_kariger_app/core/app_strings.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:employer_kariger_app/core/push/push_router.dart' as router;
import 'package:employer_kariger_app/core/api/api_exception.dart';
import '../../widgets/localized_text.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../core/app_scope.dart';
import '../../core/data.dart';
import '../../core/theme.dart';
import '../../models/api_models.dart';
import '../../widgets/common.dart';
import '../../widgets/contact_actions.dart';
import '../jobs/job_manage_screen.dart';
import '../profile/plans_screen.dart';
import 'worker_profile_screen.dart';

class ContactsView extends StatefulWidget {
  const ContactsView({
    super.key,
    required this.source,
    required this.onUsage,
    this.initialFilters = const {},
  });
  final String source;
  final ValueChanged<Json> onUsage;
  final Json initialFilters;
  @override
  State<ContactsView> createState() => _ContactsViewState();
}

class _ContactsViewState extends State<ContactsView> {
  final search = TextEditingController();
  Json filters = {}, usage = {};
  List<Json> rows = [], jobs = [];
  bool loading = false, started = false;
  String? error;
  int page = 1, lastPage = 1, generation = 0;
  // Rows across every page; the heading showed only the loaded page (20).
  int? total;

  @override
  void initState() {
    super.initState();
    filters = Json.from(widget.initialFilters);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!started) {
      started = true;
      _load();
    }
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  Future<void> _load({bool more = false}) async {
    final request = ++generation;
    final next = more ? page + 1 : 1;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final result = await AppScope.of(context).api.contacts(widget.source, {
        ...filters,
        'q': search.text.trim(),
        'page': next,
      });
      if (!mounted || request != generation) return;
      final contacts = result['contacts'] is Map
          ? Json.from(result['contacts'])
          : <String, dynamic>{};
      final incoming = (contacts['data'] as List? ?? [])
          .whereType<Map>()
          .map(Json.from)
          .toList();
      setState(() {
        rows = more ? [...rows, ...incoming] : incoming;
        usage = result['usage'] is Map ? Json.from(result['usage']) : {};
        jobs = (result['jobs'] as List? ?? [])
            .whereType<Map>()
            .map(Json.from)
            .toList();
        page = next;
        lastPage = asInt(contacts['last_page']);
        total = contacts['total'] == null ? null : asInt(contacts['total']);
      });
      widget.onUsage(usage);
    } catch (e) {
      if (mounted && request == generation) {
        setState(() => error = errorText(e));
      }
    } finally {
      if (mounted && request == generation) setState(() => loading = false);
    }
  }

  Future<void> _filters() async {
    try {
      final reference = await AppScope.of(context).api.reference();
      if (!mounted) return;
      final draft = Json.from(filters);
      var cities = draft['state'] == null
          ? <String>[]
          : await AppScope.of(context).api.cities('${draft['state']}');
      if (!mounted) return;
      final result = await showModalBottomSheet<Json>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        builder: (sheet) => StatefulBuilder(
          builder: (sheet, update) {
            Widget picker(
              String key,
              String label,
              List<String> values,
            ) => Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: DropdownButtonFormField<String>(
                initialValue: values.contains(draft[key]) ? draft[key] : null,
                isExpanded: true,
                decoration: InputDecoration(labelText: label),
                items: [
                  const DropdownMenuItem(value: '', child: Text('All')),
                  ...values
                      .toSet()
                      .where((v) => v.isNotEmpty)
                      .map((v) => DropdownMenuItem(value: v, child: Text(v))),
                ],
                onChanged: (value) async {
                  update(() {
                    if (value == null || value.isEmpty) {
                      draft.remove(key);
                    } else {
                      draft[key] = value;
                    }
                    if (key == 'state') {
                      draft.remove('city');
                      cities = [];
                    }
                  });
                  if (key == 'state' && value?.isNotEmpty == true) {
                    try {
                      final loaded = await AppScope.of(
                        context,
                      ).api.cities(value!);
                      if (sheet.mounted && draft['state'] == value) {
                        update(() => cities = loaded);
                      }
                    } catch (e) {
                      if (sheet.mounted) await showContactError(sheet, e);
                    }
                  }
                },
              ),
            );
            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                20,
                0,
                20,
                24 + MediaQuery.viewInsetsOf(sheet).bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Filter contacts',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  picker('skill', 'Skill', asStrings(reference['skills'])),
                  picker('state', 'State', asStrings(reference['states'])),
                  KeyedSubtree(
                    key: ValueKey(draft['state']),
                    child: picker('city', 'City', cities),
                  ),
                  picker('sort', 'Sort', ['recent', 'oldest', 'name']),
                  if (widget.source == 'database')
                    picker('period', 'Period', ['all', 'cycle']),
                  if (widget.source == 'applicants') ...[
                    picker('stage', 'Stage', [
                      'all',
                      'pending',
                      'shortlisted',
                      'interview',
                      'hired',
                      'rejected',
                    ]),
                    DropdownButtonFormField<String>(
                      initialValue: draft['job']?.toString(),
                      isExpanded: true,
                      decoration: InputDecoration(labelText: context.tr('Job')),
                      items: [
                        const DropdownMenuItem(
                          value: '',
                          child: Text('All jobs'),
                        ),
                        ...jobs.map(
                          (j) => DropdownMenuItem(
                            value: '${j['id']}',
                            child: Text('${j['title']}'),
                          ),
                        ),
                      ],
                      onChanged: (v) {
                        if (v == null || v.isEmpty) {
                          draft.remove('job');
                        } else {
                          draft['job'] = v;
                        }
                      },
                    ),
                  ],
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () => Navigator.pop(sheet, draft),
                    child: const Text('Apply filters'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(sheet, <String, dynamic>{}),
                    child: const Text('Clear filters'),
                  ),
                ],
              ),
            );
          },
        ),
      );
      if (result != null && mounted) {
        filters = result;
        await _load();
      }
    } catch (e) {
      if (mounted) await showContactError(context, e);
    }
  }

  Future<void> _open(Json row) async {
    if (widget.source == 'applicants' && row['job'] is Map) {
      try {
        final job = await AppScope.of(context).api.job(asInt(row['job']['id']));
        if (!mounted) return;
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => JobManageScreen(job: router.jobCard(job)),
          ),
        );
      } catch (e) {
        if (mounted) await showContactError(context, e);
      }
      return;
    }
    final skills = asStrings(row['skills']);
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => WorkerProfileScreen(
          worker: Worker(
            '${row['name'] ?? 'Karigar'}',
            skills.firstOrNull ?? 'Karigar',
            asInt(row['experience_years']),
            0,
            0,
            asInt(row['expected_wage']),
            skills,
          ),
          profileId: asInt(row['profile_id']),
          workerUserId: asInt(row['worker_id']),
          phone: row['phone']?.toString(),
          contactUnlocked: true,
          canMessage: true,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final reset = DateTime.tryParse('${usage['resets_at'] ?? ''}');
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          _ContactsHeader(
            applicants: widget.source == 'applicants',
            count: total ?? rows.length,
          ),
          const SizedBox(height: 14),
          TextField(
            controller: search,
            onSubmitted: (_) => _load(),
            decoration: InputDecoration(
              hintText: context.tr('Search name or phone'),
              prefixIcon: const Icon(LucideIcons.search, size: 18),
              suffixIcon: IconButton(
                onPressed: _load,
                icon: const Icon(LucideIcons.arrowRight, size: 18),
              ),
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: _filters,
              icon: const Icon(Icons.tune),
              label: Text(
                filters.isEmpty ? 'Filters' : 'Filters (${filters.length})',
              ),
            ),
          ),
          // Database unlocks only matter on the Database list: applicants'
          // numbers are always shown, so "subscribe to unlock" misled there.
          if (usage.isNotEmpty && widget.source == 'database')
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Card(
                clipBehavior: Clip.antiAlias,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (usage['plan'] == null) ...[
                        const Text(
                          'Subscribe to a plan to unlock karigar contacts',
                        ),
                        TextButton(
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const PlansScreen(),
                            ),
                          ),
                          child: const Text('See plans'),
                        ),
                      ] else ...[
                        Text(
                          '${usage['plan']} · ${asInt(usage['limit']) == 0 ? 'Unlimited' : usage['limit']} database unlocks per month',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          // Applicants are never unlocked, so the split
                          // "(3 database, 0 applicants)" was noise.
                          '${usage['used'] ?? 0} used this cycle',
                        ),
                        Text(
                          '${usage['remaining'] ?? 'Unlimited'} unlocks left',
                        ),
                        if (reset != null)
                          Text('Renews ${dayMonthYear(reset)}'),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          if (error != null)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Text(error!, textAlign: TextAlign.center),
                  TextButton(
                    onPressed: () =>
                        _load(more: rows.isNotEmpty && page < lastPage),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          if (!loading && error == null && rows.isEmpty)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Text(
                'No contacts found. Try changing your filters or unlock a karigar contact.',
                textAlign: TextAlign.center,
              ),
            ),
          ...rows.map(
            (row) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 22,
                            backgroundColor: AppColors.brand100,
                            child: Text(
                              '${row['name'] ?? 'K'}'
                                  .split(RegExp(r'\s+'))
                                  .where((v) => v.isNotEmpty)
                                  .map((v) => v[0])
                                  .take(2)
                                  .join()
                                  .toUpperCase(),
                              style: const TextStyle(
                                color: AppColors.brandDark,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${row['name'] ?? 'Karigar'}',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  [row['city'], row['state']]
                                      .where(
                                        (v) => v != null && '$v'.isNotEmpty,
                                      )
                                      .join(', '),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: context.mutedText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (widget.source == 'applicants')
                            StatusPill(
                              row['status'] == 'withdrawn'
                                  ? 'Withdrawn'
                                  : applicationStageLabel(
                                      '${row['stage'] ?? ''}',
                                    ),
                            ),
                        ],
                      ),
                      if (row['job'] is Map) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: context.brandTint,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'Applied for ${row['job']['title']}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.brandDark,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      if (asStrings(row['skills']).isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Icon(
                              LucideIcons.sparkles,
                              size: 13,
                              color: context.mutedText,
                            ),
                            SizedBox(width: 5),
                            Text(
                              'Skills',
                              style: TextStyle(
                                color: context.mutedText,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 7),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: asStrings(row['skills'])
                              .take(2)
                              .map((s) => BrandChip(s, neutral: true))
                              .toList(),
                        ),
                      ],
                      const SizedBox(height: 8),
                      if (row['phone'] != null) ...[
                        const Divider(height: 18),
                        Row(
                          children: [
                            Icon(
                              Icons.phone_outlined,
                              size: 16,
                              color: context.mutedText,
                            ),
                            const SizedBox(width: 7),
                            Expanded(
                              child: SelectableText(
                                '${row['phone']}',
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                      ],
                      ContactActions(
                        phone: row['phone']?.toString(),
                        email: row['email']?.toString(),
                        expanded: true,
                      ),
                      TextButton(
                        onPressed: () => _open(row),
                        child: Text(
                          // Opens the job's applicant list; a bare
                          // "Applicants" read like a stray heading.
                          widget.source == 'applicants'
                              ? 'Open job'
                              : 'View profile',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (loading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: CircularProgressIndicator(),
              ),
            ),
          if (!loading && page < lastPage)
            OutlinedButton(
              onPressed: () => _load(more: true),
              child: const Text('Load more'),
            ),
        ],
      ),
    );
  }
}

class _ContactsHeader extends StatelessWidget {
  const _ContactsHeader({required this.applicants, required this.count});
  final bool applicants;
  final int count;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: context.brandTint,
      border: Border.all(color: context.brandTintBorder),
      borderRadius: BorderRadius.circular(18),
    ),
    child: Row(
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: AppColors.brand100,
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(
            applicants ? LucideIcons.usersRound : LucideIcons.contact,
            color: AppColors.brandDark,
            size: 20,
          ),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                applicants ? 'APPLICATIONS' : 'SAVED CONTACTS',
                style: TextStyle(
                  color: context.mutedText,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: .8,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                applicants
                    ? '$count ${count == 1 ? 'application' : 'applications'}'
                    : '$count ${count == 1 ? 'contact' : 'contacts'}',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                applicants
                    ? 'Review every candidate in one place.'
                    : 'Your unlocked karigar contacts.',
                style: TextStyle(fontSize: 11.5, color: context.mutedText),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
