import 'package:flutter/material.dart' hide Text;
import 'package:employer_kariger_app/core/api/api_exception.dart';
import '../../widgets/localized_text.dart';
import '../../widgets/contact_actions.dart';
import '../../models/api_models.dart';
import 'contacts_view.dart';
import 'karigar_filters_sheet.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:employer_kariger_app/core/app_strings.dart';
import 'package:employer_kariger_app/core/app_scope.dart';
import 'package:employer_kariger_app/core/data.dart';
import 'package:employer_kariger_app/core/theme.dart';
import 'package:employer_kariger_app/screens/workers/worker_profile_screen.dart';
import 'package:employer_kariger_app/widgets/common.dart';

class WorkersScreen extends StatefulWidget {
  const WorkersScreen({
    super.key,
    this.initialTab = 2,
    this.initialContactFilters = const {},
  });
  final int initialTab;
  final Map<String, dynamic> initialContactFilters;

  @override
  State<WorkersScreen> createState() => _WorkersScreenState();
}

class _WorkersScreenState extends State<WorkersScreen> {
  int tab = 0;
  Json contactCounts = {};
  final _tabKeys = List.generate(4, (_) => GlobalKey());

  /// "Rejected · 1", or just "Rejected" until the count has loaded: it read
  /// "Rejected · 0" while the web said 1 (QA 4 Dec 2026).
  String _counted(String label, String key) {
    final count = contactCounts[key];
    return count == null ? context.tr(label) : '${context.tr(label)} · $count';
  }

  int? unlocking;
  int? rejecting;
  String query = '';
  String category = 'All';
  Map<String, dynamic> advancedFilters = {};
  late final controller = AppScope.of(context).workers;
  late final ScrollController _scrollController = ScrollController()
    ..addListener(_loadNextPageIfNeeded);
  bool _loaded = false;

  /// Whether the shared list holds this screen's Find results. The Rejected
  /// tab replaces them, and a screen opened on Database or Applicants never
  /// asks for them, so Find loads them when it is next shown.
  bool _findLoaded = false;

  List<String> categories = const ['All'];

  @override
  void initState() {
    super.initState();
    tab = widget.initialTab.clamp(0, 3);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final tabContext = _tabKeys[tab].currentContext;
      if (tabContext != null && tab != 2) {
        Scrollable.ensureVisible(tabContext, alignment: .5);
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // As a bottom tab this screen is built hidden at app start; it loads the
    // first time it is shown, not before.
    if (!_loaded && Visibility.of(context)) {
      _loaded = true;
      controller.addListener(_refresh);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _initializeDirectory();
      });
    }
  }

  Future<void> _initializeDirectory() async {
    await _loadCategories();
    // Database and Applicants load their own lists.
    if (mounted && (tab == 0 || tab == 3)) await _search();
  }

  /// The craft chips. Asked again on Retry if the first try failed (the app
  /// opened offline), or the chips never came back.
  Future<void> _loadCategories() async {
    try {
      final reference = await AppScope.of(context).api.reference();
      final values = (reference['job_categories'] as List? ?? const [])
          .map((item) => '$item')
          .where((item) => item.isNotEmpty)
          .toList();
      if (mounted && values.isNotEmpty) {
        setState(() => categories = ['All', ...values]);
      }
    } catch (_) {
      // The directory remains searchable even if reference options are offline.
    }
  }

  void _refresh() {
    if (mounted) {
      setState(() {
        contactCounts = {...contactCounts, ...controller.contactCounts};
      });
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _loadNextPageIfNeeded(),
      );
    }
  }

  void _loadNextPageIfNeeded() {
    if (!_scrollController.hasClients ||
        controller.loading ||
        !controller.hasMore) {
      return;
    }
    final position = _scrollController.position;
    if (position.maxScrollExtent - position.pixels <= 200) {
      controller.loadMore();
    }
  }

  @override
  void dispose() {
    if (_loaded) controller.removeListener(_refresh);
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _search({String? selectedCategory}) async {
    final activeCategory = selectedCategory ?? category;
    final filters = <String, dynamic>{
      if (query.trim().isNotEmpty) 'q': query.trim(),
      if (activeCategory != 'All') 'skill': activeCategory,
      ...advancedFilters,
      if (tab == 3) 'rejected': 1,
    };
    // A job picked under "Matching skills" is where the server measures
    // distances from, so the business address is not sent then.
    final matchesOneJob = int.tryParse('${filters['match_job'] ?? ''}') != null;
    final needsLocation =
        !matchesOneJob &&
        (filters['radius_km'] != null || filters['sort'] == 'nearest');
    if (needsLocation) {
      final profileController = AppScope.of(context).profile;
      if (profileController.profile == null && !profileController.loading) {
        await profileController.load();
        if (!mounted) return;
      }
      final profile = profileController.profile;
      if (profile?.latitude != null && profile?.longitude != null) {
        filters['latitude'] = profile!.latitude;
        filters['longitude'] = profile.longitude;
      } else {
        filters.remove('radius_km');
        if (filters['sort'] == 'nearest') filters['sort'] = 'best_match';
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Set your business location before using the distance filter.',
            ),
          ),
        );
      }
    }
    _findLoaded = !filters.containsKey('rejected');
    await controller.search(filters);
  }

  /// Pull down or Retry: karigars who joined since the list was loaded.
  Future<void> _reload() async {
    if (categories.length <= 1) await _loadCategories();
    if (mounted) await _search();
  }

  Future<void> _selectCategory(String value) async {
    if (category == value) return;
    setState(() => category = value);
    await _search(selectedCategory: value);
  }

  @override
  Widget build(BuildContext context) {
    final visible = controller.items
        .map(
          (item) => _WorkerView(
            profileId: item.id,
            profile: item,
            worker: Worker(
              item.name,
              item.skills.isEmpty ? 'Karigar' : item.skills.first,
              item.experienceYears,
              item.rating.average,
              item.distanceKm ?? 0,
              item.expectedWage,
              item.skills,
              verified: item.verified,
            ),
            name: item.name,
            experience: item.experienceYears,
            rating: item.rating.average,
            reviews: item.rating.count,
            distance: item.distanceKm ?? 0,
            wage: item.expectedWage,
            skills: item.skills,
          ),
        )
        .toList();

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 58,
        title: const Text(
          'Karigars',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        actions: [
          // Sort has its own icon, beside the filters (QA 7 Dec 2026).
          if (tab == 0)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: InkWell(
                key: const ValueKey('karigar-sort'),
                onTap: _showSort,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: Theme.of(context).colorScheme.outlineVariant,
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    LucideIcons.arrowUpDown,
                    size: 20,
                    color:
                        (advancedFilters['sort'] ?? 'best_match') ==
                            'best_match'
                        ? null
                        : AppColors.primary,
                  ),
                ),
              ),
            ),
          if (tab == 0)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: InkWell(
                key: const ValueKey('karigar-filters'),
                onTap: () => _showFilters(context),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: Theme.of(context).colorScheme.outlineVariant,
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    LucideIcons.listFilter,
                    size: 20,
                    color: advancedFilters.keys.any(karigarFilterKeys.contains)
                        ? AppColors.primary
                        : null,
                  ),
                ),
              ),
            ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(52),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
            child: SizedBox(
              height: 38,
              // Applicants, Find, Database, Rejected: Applicants first and
              // open by default (QA 7 Dec 2026). Indexes stay 0 Find,
              // 1 Database, 2 Applicants, 3 Rejected for the callers.
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  _DirectoryTab(
                    key: _tabKeys[2],
                    label: _counted('Applicants', 'applicants_total'),
                    selected: tab == 2,
                    onSelected: () => setState(() => tab = 2),
                  ),
                  const SizedBox(width: 8),
                  _DirectoryTab(
                    key: _tabKeys[0],
                    label: 'Find',
                    selected: tab == 0,
                    onSelected: () {
                      setState(() => tab = 0);
                      if (!_findLoaded) _search();
                    },
                  ),
                  const SizedBox(width: 8),
                  _DirectoryTab(
                    key: _tabKeys[1],
                    label: _counted('Database', 'database_total'),
                    selected: tab == 1,
                    onSelected: () => setState(() => tab = 1),
                  ),
                  const SizedBox(width: 8),
                  _DirectoryTab(
                    key: _tabKeys[3],
                    label: _counted('Rejected', 'rejected_count'),
                    selected: tab == 3,
                    onSelected: () {
                      setState(() => tab = 3);
                      _search();
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: tab != 0 && tab != 3
          ? ContactsView(
              key: ValueKey(tab),
              source: tab == 1 ? 'database' : 'applicants',
              initialFilters: tab == 2
                  ? widget.initialContactFilters
                  : const {},
              onUsage: (usage) {
                // Merged: replacing lost the Rejected count.
                if (mounted) {
                  setState(() => contactCounts = {...contactCounts, ...usage});
                }
              },
            )
          : !controller.hasLoaded
          // Not shown yet: a spinner here would keep the hidden tab drawing.
          ? (_loaded
                ? const Center(child: CircularProgressIndicator())
                : const SizedBox.shrink())
          : Column(
              children: [
                Container(
                  color: Theme.of(context).colorScheme.surface,
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                  child: Column(
                    children: [
                      SizedBox(
                        height: 44,
                        child: TextField(
                          onChanged: (value) => query = value,
                          onSubmitted: (_) => _search(),
                          decoration: InputDecoration(
                            prefixIcon: Icon(
                              LucideIcons.search,
                              size: 18,
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurfaceVariant,
                            ),
                            hintText: context.tr(
                              'Search skill, trade, name...',
                            ),
                            hintStyle: TextStyle(
                              fontSize: 14,
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurfaceVariant,
                            ),
                            fillColor: Theme.of(
                              context,
                            ).colorScheme.surfaceContainerHighest,
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 32,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: categories.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 8),
                          itemBuilder: (_, index) {
                            final item = categories[index];
                            final selected = category == item;
                            return ChoiceChip(
                              label: Text(item),
                              selected: selected,
                              onSelected: (_) => _selectCategory(item),
                              showCheckmark: false,
                              selectedColor: AppColors.primary,
                              backgroundColor: Theme.of(
                                context,
                              ).colorScheme.surfaceContainerHighest,
                              side: BorderSide(
                                color: selected
                                    ? AppColors.primary
                                    : Theme.of(
                                        context,
                                      ).colorScheme.outlineVariant,
                              ),
                              labelStyle: TextStyle(
                                color: selected
                                    ? Colors.white
                                    : Theme.of(
                                        context,
                                      ).colorScheme.onSurfaceVariant,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: _reload,
                    child: ListView(
                      controller: _scrollController,
                      // A short or empty list can be pulled down too.
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
                      children: [
                        if (controller.loading && visible.isEmpty)
                          const Padding(
                            padding: EdgeInsets.all(32),
                            child: Center(child: CircularProgressIndicator()),
                          ),
                        if (controller.error != null && visible.isEmpty)
                          Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              children: [
                                Text(
                                  controller.error!,
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 8),
                                OutlinedButton(
                                  onPressed: _reload,
                                  child: const Text('Retry'),
                                ),
                              ],
                            ),
                          ),
                        // No count beside a load error: "0 karigar found" read
                        // as if nobody matched.
                        if (controller.error == null || visible.isNotEmpty)
                          Text(
                            controller.total == 1 ||
                                    (controller.total == 0 &&
                                        visible.length == 1)
                                ? '1 karigar found'
                                : '${_grouped(controller.total == 0 ? visible.length : controller.total)} karigars found',
                            style: TextStyle(
                              color: context.mutedText,
                              fontSize: 11.5,
                            ),
                          ),
                        if (tab == 0 &&
                            controller.originLabel != null &&
                            visible.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              'Distances from your job: ${controller.originLabel}',
                              style: TextStyle(
                                color: context.mutedText,
                                fontSize: 11.5,
                              ),
                            ),
                          ),
                        const SizedBox(height: 11),
                        if (visible.isEmpty &&
                            !controller.loading &&
                            controller.error == null)
                          const _EmptyWorkerResults(),
                        ...visible.map(
                          (item) => Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _WorkerResultCard(
                              data: item,
                              busy: unlocking == item.profileId,
                              onUnlock: () => _unlock(item.profile),
                              rejected: item.profile.rejected,
                              rejecting: rejecting == item.profileId,
                              onReject: () => _reject(item.profile),
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => WorkerProfileScreen(
                                    worker: item.worker,
                                    profileId: item.profileId,
                                    workerUserId: item.profile.userId,
                                    phone: item.profile.phone,
                                    contactUnlocked:
                                        item.profile.contactUnlocked,
                                    canMessage: item.profile.contactUnlocked,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        if (controller.loading && visible.isNotEmpty)
                          const Padding(
                            padding: EdgeInsets.all(16),
                            child: Center(child: CircularProgressIndicator()),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Future<void> _unlock(WorkerProfile profile) async {
    if (unlocking != null) return;
    final left = controller.unlocks['plan_remaining'];
    final sure = await confirmUnlock(
      context,
      name: profile.name,
      left: left is num ? left.toInt() : null,
    );
    if (!sure || !mounted) return;
    setState(() => unlocking = profile.id);
    try {
      await AppScope.of(context).api.unlockWorker(profile.id);
      if (!mounted) return;
      await _search();
      if (!mounted) return;
      final now = controller.unlocks['plan_remaining'];
      _message(unlockedText(now is num ? now.toInt() : null));
      await AppScope.of(context).dashboard.load();
    } catch (error) {
      if (mounted) await showContactError(context, error);
    } finally {
      if (mounted) setState(() => unlocking = null);
    }
  }

  Future<void> _reject(WorkerProfile profile) async {
    if (rejecting != null) return;
    setState(() => rejecting = profile.id);
    try {
      final api = AppScope.of(context).api;
      if (profile.rejected) {
        await api.restoreWorker(profile.id);
      } else {
        await api.rejectWorker(profile.id);
      }
      if (mounted) await _search();
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            profile.rejected
                ? '${profile.name} is back in Find.'
                : '${profile.name} moved to Rejected.',
          ),
          // Undo right after: there was none.
          action: profile.rejected
              ? null
              : SnackBarAction(
                  label: 'Undo',
                  onPressed: () async {
                    await api.restoreWorker(profile.id);
                    if (mounted) await _search();
                  },
                ),
        ),
      );
    } catch (error) {
      if (mounted) _message(errorText(error));
    } finally {
      if (mounted) setState(() => rejecting = null);
    }
  }

  void _message(String value) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(value)));

  Future<void> _showSort() async {
    final current = '${advancedFilters['sort'] ?? 'best_match'}';
    final picked = await showKarigarSortSheet(context, current);
    if (picked == null || picked == current || !mounted) return;
    setState(() => advancedFilters = {...advancedFilters, 'sort': picked});
    await _search();
  }

  Future<void> _showFilters(BuildContext context) async {
    final result = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black45,
      builder: (_) => KarigarFiltersSheet(
        initial: advancedFilters,
        categories: categories,
        initialCategory: category,
        matchJobs: controller.matchJobs,
        workerVerificationEnabled:
            AppScope.of(context).dashboard.data?.workerVerificationEnabled ??
            true,
      ),
    );
    if (result == null) return;
    final filters = Map<String, dynamic>.from(result);
    final selectedCategory = filters.remove('_category')?.toString() ?? 'All';
    setState(() {
      // The sort has its own icon now: keep it across filter changes.
      advancedFilters = {
        ...filters,
        if (advancedFilters['sort'] != null) 'sort': advancedFilters['sort'],
      };
      category = selectedCategory;
    });
    await _search(selectedCategory: selectedCategory);
  }
}

class _DirectoryTab extends StatelessWidget {
  const _DirectoryTab({
    super.key,
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) => ChoiceChip(
    label: Text(label),
    selected: selected,
    showCheckmark: false,
    onSelected: (_) => onSelected(),
    selectedColor: AppColors.primary,
    backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
    side: BorderSide(
      color: selected
          ? AppColors.primary
          : Theme.of(context).colorScheme.outlineVariant,
    ),
    labelStyle: TextStyle(
      color: selected
          ? Colors.white
          : Theme.of(context).colorScheme.onSurfaceVariant,
      fontSize: 11.5,
      fontWeight: FontWeight.w600,
    ),
    padding: const EdgeInsets.symmetric(horizontal: 10),
  );
}

class _EmptyWorkerResults extends StatelessWidget {
  const _EmptyWorkerResults();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 48),
    child: Center(
      child: Column(
        children: [
          Icon(
            LucideIcons.usersRound,
            size: 34,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 12),
          const Text(
            'No karigars found',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 5),
          Text(
            'Try changing your search or filters.',
            textAlign: TextAlign.center,
            style: TextStyle(color: context.mutedText, fontSize: 12.5),
          ),
        ],
      ),
    ),
  );
}

class _WorkerView {
  const _WorkerView({
    required this.profileId,
    required this.profile,
    required this.worker,
    required this.name,
    required this.experience,
    required this.rating,
    required this.reviews,
    required this.distance,
    required this.wage,
    required this.skills,
  });

  final WorkerProfile profile;
  final Worker worker;
  final int profileId;
  final String name;
  final int experience;
  final double rating;
  final int reviews;
  final double distance;
  final int wage;
  final List<String> skills;
}

class _WorkerResultCard extends StatelessWidget {
  const _WorkerResultCard({
    required this.data,
    required this.onTap,
    required this.onUnlock,
    required this.onReject,
    required this.busy,
    required this.rejected,
    required this.rejecting,
  });
  final VoidCallback onUnlock;
  final VoidCallback onReject;
  final bool busy;
  final bool rejected, rejecting;
  final _WorkerView data;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: AppColors.brand100,
                  child: Text(
                    data.worker.initials,
                    style: const TextStyle(
                      color: AppColors.brandDark,
                      fontWeight: FontWeight.w700,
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
                              data.name,
                              style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 5),
                          if (AppScope.of(
                                    context,
                                  ).dashboard.data?.workerVerificationEnabled !=
                                  false &&
                              data.profile.verified)
                            const Icon(
                              LucideIcons.badgeCheck,
                              size: 15,
                              color: AppColors.green,
                            ),
                        ],
                      ),
                      Text(
                        [
                          data.worker.trade,
                          yrs(data.experience),
                          if (data.reviews > 0)
                            '★ ${data.rating} (${data.reviews})',
                        ].join(' · '),
                        style: TextStyle(
                          color: context.mutedText,
                          fontSize: 11,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        runSpacing: 4,
                        children: [
                          Icon(
                            LucideIcons.mapPin,
                            size: 15,
                            color: context.mutedText,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            [
                                  data.profile.distanceLabel,
                                  data.profile.locationLabel,
                                ]
                                .whereType<String>()
                                .where((value) => value.isNotEmpty)
                                .join(' · '),
                            style: TextStyle(
                              color: context.mutedText,
                              fontSize: 11.5,
                            ),
                          ),
                          if (data.wage > 0) ...[
                            const SizedBox(width: 12),
                            Text(
                              payText(data.wage, data.profile.wageType),
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(width: 8),
                          ],
                          if (data.profile.available) ...[
                            const SizedBox(width: 8),
                            const Text(
                              '● Available',
                              style: TextStyle(
                                color: AppColors.green,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 5,
              runSpacing: 5,
              children: data.skills
                  .map(
                    (skill) => BrandChip(skill, neutral: true, compact: true),
                  )
                  .toList(),
            ),
            const SizedBox(height: 10),
            if (data.profile.appliedSimilarCount > 0)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    const Icon(
                      Icons.check_circle_outline,
                      size: 15,
                      color: AppColors.green,
                    ),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        context.trArgs(
                          data.profile.appliedSimilarCount == 1
                              ? 'Applied to {count} similar job'
                              : 'Applied to {count} similar jobs',
                          {'count': '${data.profile.appliedSimilarCount}'},
                        ),
                        style: const TextStyle(
                          color: AppColors.green,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            if (data.profile.unlockedByCount > 0)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  'Unlocked by ${data.profile.unlockedByCount} other HR${data.profile.unlockedByCount == 1 ? '' : 's'}',
                  style: TextStyle(color: context.mutedText, fontSize: 12),
                ),
              ),
            if (data.profile.contactUnlocked) ...[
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
                    child: Text(
                      data.profile.phone ?? 'Contact unlocked',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ContactActions(
                phone: data.profile.phone,
                email: data.profile.email,
                expanded: true,
              ),
            ] else if (data.profile.canUnlock)
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: busy ? null : onUnlock,
                      icon: const Icon(Icons.lock_open, size: 18),
                      // One line: the label broke into two on 360 dp phones.
                      label: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(busy ? 'Unlocking…' : 'Unlock contact'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: rejecting ? null : onReject,
                    icon: Icon(
                      rejected ? LucideIcons.undo2 : LucideIcons.thumbsDown,
                      size: 17,
                    ),
                    label: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        rejecting
                            ? 'Please wait'
                            : rejected
                            ? 'Restore'
                            : 'Not interested',
                      ),
                    ),
                  ),
                ],
              )
            else
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Contact locked · view profile for plan access',
                    ),
                  ),
                  TextButton(
                    onPressed: rejecting ? null : onReject,
                    child: Text(rejected ? 'Restore' : 'Not interested'),
                  ),
                ],
              ),
          ],
        ),
      ),
    ),
  );
}

/// 1000 as "1,000".
String _grouped(int value) => value.toString().replaceAllMapped(
  RegExp(r'\B(?=(\d{3})+(?!\d))'),
  (_) => ',',
);
