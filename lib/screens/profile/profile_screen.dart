import 'package:flutter/material.dart' hide Text;
import '../../widgets/localized_text.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:employer_kariger_app/core/app_scope.dart';
import 'package:employer_kariger_app/core/app_strings.dart';
import 'package:employer_kariger_app/core/theme.dart';
import 'package:employer_kariger_app/models/api_models.dart';
import 'package:employer_kariger_app/screens/jobs/jobs_screen.dart';
import 'package:employer_kariger_app/screens/profile/kyc_screen.dart';
import 'package:employer_kariger_app/screens/profile/invoices_screen.dart';
import 'package:employer_kariger_app/screens/profile/plans_screen.dart';
import 'package:employer_kariger_app/screens/profile/order_history_screen.dart';
import 'package:employer_kariger_app/screens/profile/profile_edit_screen.dart';
import 'package:employer_kariger_app/screens/profile/reviews_screen.dart';
import 'package:employer_kariger_app/screens/profile/settings_screen.dart';
import 'package:employer_kariger_app/screens/workers/shortlisted_screen.dart';
import 'package:employer_kariger_app/widgets/common.dart';

/// What the verification was done with. An individual / household verifies
/// with Aadhaar and a residence proof, a business with its GST number or,
/// without one, its PAN and documents.
@visibleForTesting
String kycSubtitle(EmployerProfile? profile) {
  if (profile?.verified != true) return 'Complete your business verification';
  if (profile!.hiringAs == 'individual') return 'Aadhaar & address verified';
  if (profile.gstin?.trim().isNotEmpty == true) return 'GST verified';
  return 'Business verified';
}

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with WidgetsBindingObserver {
  late final controller = AppScope.of(context).profile;
  bool requested = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!requested) {
      requested = true;
      WidgetsBinding.instance.addObserver(this);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) controller.load();
      });
    } else if (Visibility.of(context)) {
      _retryAfterError();
    }
  }

  /// Shown again after a failed load (e.g. the app opened offline): try once
  /// more by itself rather than waiting for Retry.
  void _retryAfterError() {
    if (controller.error != null && !controller.loading) controller.load();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) _retryAfterError();
  }

  @override
  void dispose() {
    if (requested) WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _open(Widget page, {bool refresh = false}) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => page),
    );
    if (refresh && changed == true) await controller.load();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    // The KYC row depends on the dashboard; without listening to it the row
    // stayed hidden when Profile was opened before Home finished loading.
    listenable: Listenable.merge([controller, AppScope.of(context).dashboard]),
    builder: (context, _) {
      final profile = controller.profile;
      final verificationEnabled =
          AppScope.of(context).dashboard.data?.verificationEnabled ?? false;
      return Scaffold(
        appBar: AppBar(
          toolbarHeight: 58,
          title: Text(
            context.tr('Business Profile'),
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: InkWell(
                onTap: () => _open(const SettingsScreen()),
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
                  child: const Icon(LucideIcons.settings, size: 21),
                ),
              ),
            ),
          ],
        ),
        body: !controller.hasLoaded || (controller.loading && profile == null)
            ? const Center(child: CircularProgressIndicator())
            : controller.error != null && profile == null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Only a Retry button used to show, with no reason.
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
                onRefresh: () async {
                  await controller.load();
                  // The last profile stays on screen; say it is not fresh.
                  if (!context.mounted || controller.error == null) return;
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text(controller.error!)));
                },
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                  children: [
                    _BusinessHeader(profile: profile),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () =>
                            _open(const ProfileEditScreen(), refresh: true),
                        icon: const Icon(LucideIcons.pencil, size: 18),
                        label: Text(context.tr('Edit Business Profile')),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Theme.of(
                            context,
                          ).colorScheme.primary,
                          side: BorderSide(
                            color: Theme.of(context).colorScheme.outlineVariant,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    // Nothing picked yet: an empty box read as a fault.
                    if (profile?.hiringCategories.isNotEmpty ?? false)
                      _ProfileSection(
                        title: 'Usually hiring for',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: profile!.hiringCategories
                                  .map((value) => BrandChip(value))
                                  .toList(),
                            ),
                          ],
                        ),
                      ),
                    const _ProfileSectionTitle('Business & hiring'),
                    _ProfileRow(
                      icon: LucideIcons.briefcaseBusiness,
                      title: context.tr('My Jobs'),
                      subtitle: 'Active, closed & drafts',
                      trailing: '→',
                      onTap: () => _open(const JobsScreen()),
                    ),
                    if (verificationEnabled)
                      _ProfileRow(
                        icon: LucideIcons.shield,
                        title: context.tr('KYC Verification'),
                        subtitle: kycSubtitle(profile),
                        verified: profile?.verified == true,
                        onTap: () => _open(const KycScreen(), refresh: true),
                      ),
                    const _ProfileSectionTitle('Account'),
                    _ProfileRow(
                      icon: LucideIcons.star,
                      title: context.tr('Shortlisted Karigars'),
                      subtitle: 'Candidates saved across all jobs',
                      trailing: '→',
                      onTap: () => _open(const ShortlistedScreen()),
                    ),
                    _ProfileRow(
                      icon: LucideIcons.star,
                      title: context.tr('Reviews & Ratings'),
                      subtitle: 'How karigars rated you',
                      trailing:
                          '★ ${profile?.rating.average.toStringAsFixed(1) ?? '0.0'} →',
                      onTap: () => _open(const ReviewsScreen()),
                    ),
                    _ProfileRow(
                      icon: LucideIcons.layers,
                      title: 'Plans & Karigar Database',
                      subtitle: 'Subscriptions and karigar contacts',
                      trailing: '→',
                      onTap: () => _open(const PlansScreen()),
                    ),
                    _ProfileRow(
                      icon: LucideIcons.receiptText,
                      title: 'Order History',
                      subtitle: 'Payments, renewals and tax invoices',
                      trailing: '→',
                      onTap: () => _open(const OrderHistoryScreen()),
                    ),
                    _ProfileRow(
                      icon: LucideIcons.fileText,
                      title: 'Invoices',
                      subtitle: 'View and download tax invoices',
                      trailing: '→',
                      onTap: () => _open(const InvoicesScreen()),
                    ),
                    _ProfileRow(
                      icon: LucideIcons.slidersHorizontal,
                      title: context.tr('Settings'),
                      subtitle: 'Language, security, theme',
                      trailing: '→',
                      onTap: () => _open(const SettingsScreen()),
                    ),
                  ],
                ),
              ),
      );
    },
  );
}

class _BusinessHeader extends StatelessWidget {
  const _BusinessHeader({required this.profile});
  final EmployerProfile? profile;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [AppColors.primary, AppColors.gradientEnd],
      ),
      borderRadius: BorderRadius.all(Radius.circular(22)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        CircleAvatar(
          radius: 32,
          backgroundColor: Colors.white,
          backgroundImage: profile?.logoUrl?.trim().isNotEmpty == true
              ? NetworkImage(profile!.logoUrl!)
              : null,
          child: profile?.logoUrl?.trim().isNotEmpty == true
              ? null
              : const Icon(
                  LucideIcons.building2,
                  size: 30,
                  color: AppColors.primary,
                ),
        ),
        const SizedBox(width: 14),
        Expanded(
          // Keep the avatar vertically centered; only the name/details need
          // breathing room above them inside the orange header.
          child: Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  // An individual has no business name: show their own
                  // name rather than "Your business".
                  profile?.companyName.isNotEmpty == true
                      ? profile!.companyName
                      : profile?.name.isNotEmpty == true
                      ? profile!.name
                      : 'Your business',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  profile?.industry ?? 'Complete your business profile',
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(
                      LucideIcons.mapPin,
                      color: Colors.white,
                      size: 15,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        [profile?.city, profile?.state]
                            .whereType<String>()
                            .where((value) => value.isNotEmpty)
                            .join(', '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      '★ ${profile?.rating.average.toStringAsFixed(1) ?? '0.0'} '
                      '(${profile?.rating.count ?? 0})',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                if (profile?.verified == true) ...[
                  const SizedBox(height: 8),
                  const _VerifiedEmployerPill(),
                ],
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

class _VerifiedEmployerPill extends StatelessWidget {
  const _VerifiedEmployerPill();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: .2),
      borderRadius: BorderRadius.circular(20),
    ),
    child: const Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(LucideIcons.shieldCheck, color: Colors.white, size: 14),
        SizedBox(width: 5),
        Text(
          'Verified Employer',
          style: TextStyle(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ),
  );
}

class _ProfileSection extends StatelessWidget {
  const _ProfileSection({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.tr(title).toUpperCase(),
            style: TextStyle(
              color: colors.onSurfaceVariant,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: .8,
            ),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _ProfileSectionTitle extends StatelessWidget {
  const _ProfileSectionTitle(this.title);
  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 22, 4, 10),
    child: Text(
      context.tr(title).toUpperCase(),
      style: TextStyle(
        color: Theme.of(context).colorScheme.onSurfaceVariant,
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: .8,
      ),
    ),
  );
}

class _ProfileRow extends StatelessWidget {
  const _ProfileRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.trailing,
    this.verified = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final String? trailing;
  final bool verified;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            constraints: const BoxConstraints(minHeight: 76),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              border: Border.all(color: colors.outlineVariant),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(icon, color: colors.onPrimaryContainer, size: 20),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        style: TextStyle(
                          color: colors.onSurfaceVariant,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
                if (verified)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    // Green like every other "done" state in the app (Hired,
                    // payment success); the theme's tertiary is a pending
                    // yellow.
                    decoration: BoxDecoration(
                      color: AppColors.greenBg,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          LucideIcons.badgeCheck,
                          size: 13,
                          color: AppColors.green,
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Verified',
                          style: TextStyle(
                            color: AppColors.green,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  )
                else ...[
                  if (trailing?.startsWith('★') == true)
                    Text(
                      trailing!.replaceAll(' →', ''),
                      style: const TextStyle(
                        color: AppColors.amber,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  const SizedBox(width: 6),
                  Icon(
                    LucideIcons.chevronRight,
                    size: 18,
                    color: colors.onSurfaceVariant,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
