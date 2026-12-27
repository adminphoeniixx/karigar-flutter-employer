import 'dart:async';
import 'dart:developer' as developer;
import '../../core/api/api_exception.dart';
import 'package:employer_kariger_app/core/analytics/meta_analytics.dart';
import '../../core/billing/billing.dart';
import '../../models/api_models.dart';
import 'package:employer_kariger_app/core/app_strings.dart';
import 'package:flutter/material.dart' hide Text;
import '../../widgets/localized_text.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

import 'package:employer_kariger_app/core/app_scope.dart';
import 'package:employer_kariger_app/core/theme.dart';
import 'package:employer_kariger_app/widgets/common.dart';
import 'package:employer_kariger_app/screens/profile/kyc_screen.dart';
import 'package:employer_kariger_app/screens/profile/payment_success_screen.dart';

class PlansScreen extends StatefulWidget {
  const PlansScreen({super.key, this.focusDatabase = false});
  final bool focusDatabase;

  @override
  State<PlansScreen> createState() => _PlansScreenState();
}

class _PlansScreenState extends State<PlansScreen> {
  Razorpay? razorpay;
  bool loading = true;
  String? error;
  Map<String, dynamic> unlocks = const {};
  List<Map<String, dynamic>> plans = const [];
  List<Map<String, dynamic>> aiCallPacks = const [];
  List<String> aiCallRules = const [];
  Json? aiCredits;
  bool canBuyAiCredits = false;
  List<Map<String, dynamic>> currentPlans = const [];
  // The running plan of each type: buying another plan of that type ends it.
  Map<String, dynamic>? currentJobPlan, currentDatabasePlan;
  Json? database;
  Json payment = {};
  Json? jobPosts;
  String? billingEmail;
  bool checkingOut = false;
  int? checkoutPlanId;
  bool verifyingPayment = false;
  String? pendingSubscriptionId;
  String? pendingAiOrderId;
  int? checkoutAiPackId;
  late String selectedTab;

  @override
  void initState() {
    super.initState();
    selectedTab = widget.focusDatabase ? 'database' : 'jobs';
    unawaited(
      MetaAnalytics.instance.viewContent('plan_catalog', 'employer_plans'),
    );
    _initializeRazorpay();
  }

  Future<void> _initializeRazorpay() async {
    try {
      final recovered = await const MethodChannel(
        'razorpay_flutter',
      ).invokeMapMethod<String, dynamic>('resync');
      if (!mounted) return;
      razorpay = Razorpay()
        ..on(Razorpay.EVENT_PAYMENT_SUCCESS, _paymentSuccess)
        ..on(Razorpay.EVENT_PAYMENT_ERROR, _paymentError)
        ..on(Razorpay.EVENT_EXTERNAL_WALLET, _externalWallet);
      final recoveredData = recovered?['data'];
      if (recovered?['type'] == 0 && recoveredData is Map) {
        await _paymentSuccess(PaymentSuccessResponse.fromMap(recoveredData));
      }
    } on MissingPluginException {
      // A full restart registers newly added native plugins.
    } on PlatformException {
      // Checkout will remain disabled until the native SDK is available.
    }
  }

  @override
  void dispose() {
    razorpay?.clear();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (loading && plans.isEmpty && error == null) _load();
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final api = AppScope.of(context).api;
      final response = await api.plans();
      if (!mounted) return;
      setState(() {
        unlocks = response['unlocks'] is Map
            ? Map<String, dynamic>.from(response['unlocks'])
            : {};
        database = response['database'] is Map
            ? Json.from(response['database'])
            : null;
        payment = response['payment'] is Map
            ? Json.from(response['payment'])
            : {};
        jobPosts = response['job_posts'] is Map
            ? Json.from(response['job_posts'])
            : null;
        billingEmail = response['billing_email']?.toString();
        aiCredits = response['ai_credits'] is Map
            ? Json.from(response['ai_credits'])
            : null;
        aiCallPacks = _maps(response['ai_call_packs']);
        aiCallRules = (response['ai_call_rules'] as List? ?? const [])
            .map((rule) => '$rule')
            .where((rule) => rule.isNotEmpty)
            .toList();
        canBuyAiCredits = response['can_buy_ai_credits'] == true;
        currentJobPlan = response['current'] is Map
            ? Json.from(response['current'])
            : null;
        currentDatabasePlan = response['current_database'] is Map
            ? Json.from(response['current_database'])
            : null;
        currentPlans = _maps([
          if (response['current'] is Map) response['current'],
          if (response['current_database'] is Map) response['current_database'],
        ]);
        plans = _markCurrentPlans(_maps(response['plans']), currentPlans)
          ..sort((a, b) {
            if (!widget.focusDatabase) return 0;
            final aDatabase = a['type'] == 'database';
            final bDatabase = b['type'] == 'database';
            return aDatabase == bDatabase ? 0 : (aDatabase ? -1 : 1);
          });
        if (selectedTab == 'database' &&
            !plans.any((plan) => plan['type'] == 'database')) {
          selectedTab = 'jobs';
        }
      });
    } catch (exception) {
      if (mounted) setState(() => error = errorText(exception));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  List<Map<String, dynamic>> _maps(dynamic value) =>
      (value as List? ?? const [])
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();

  List<Map<String, dynamic>> _markCurrentPlans(
    List<Map<String, dynamic>> catalog,
    List<Map<String, dynamic>> current,
  ) => catalog.map((plan) {
    final matchingCurrent = current.where((activePlan) {
      final activeName =
          activePlan['plan']?.toString().trim() ??
          activePlan['name']?.toString().trim() ??
          '';
      return (activeName.isNotEmpty &&
              activeName == plan['name']?.toString()) ||
          (activePlan['plan_id'] != null &&
              activePlan['plan_id'].toString() == plan['id']?.toString());
    }).firstOrNull;
    if (matchingCurrent == null) return plan;
    return {
      ...plan,
      'is_current': true,
      'current_status': matchingCurrent['status'],
      'current_ends_at': matchingCurrent['ends_at'],
    };
  }).toList();

  Future<void> _subscribe(Map<String, dynamic> plan) async {
    if (checkingOut || pendingSubscriptionId != null) {
      return;
    }
    final planId = (plan['id'] as num?)?.toInt();
    if (planId == null) return;
    final checkout = razorpay;
    if (checkout == null) {
      _checkoutUnavailable();
      return;
    }
    final email = await _invoiceEmail();
    if (!mounted || email == null) return;
    Object? refused;
    try {
      setState(() {
        checkingOut = true;
        checkoutPlanId = planId;
      });
      final response = await AppScope.of(
        context,
      ).api.subscribe(planId, email: email.isEmpty ? null : email);
      if (!mounted) return;
      // The server quote is ready. Do not leave a loading spinner behind the
      // confirmation dialog; loading resumes only after the user confirms.
      setState(() {
        checkingOut = false;
        checkoutPlanId = null;
      });
      if (!await _confirmCheckout(response, plan: plan) || !mounted) {
        return;
      }
      final subscriptionId =
          response['razorpay_subscription_id'] ?? response['subscription_id'];
      if (subscriptionId is! String ||
          !subscriptionId.startsWith('sub_') ||
          response['razorpay_key'] == null) {
        throw const FormatException(
          'Payment details are missing. Please try again.',
        );
      }
      pendingSubscriptionId = subscriptionId;
      setState(() {
        checkingOut = true;
        checkoutPlanId = planId;
      });
      unawaited(
        AppScope.of(context).api.analytics.checkoutStarted(subscriptionId),
      );
      checkout.open({
        // Razorpay subscription checkout must receive its subscription ID. Do
        // not pass an amount here: the server-created subscription is the
        // source of truth for the recurring amount.
        'key': response['razorpay_key'],
        'subscription_id': pendingSubscriptionId,
        'name': 'Super Karigar',
        'description': '${plan['name'] ?? 'Employer plan'} subscription',
        'theme': {'color': '#BF3A16'},
        'retry': {'enabled': true, 'max_count': 3},
        'prefill': {
          if (email.isNotEmpty) 'email': email,
          if (_checkoutPhone.isNotEmpty) 'contact': _checkoutPhone,
        },
      });
    } catch (exception) {
      pendingSubscriptionId = null;
      refused = exception;
    } finally {
      if (mounted) {
        setState(() {
          checkingOut = false;
          checkoutPlanId = null;
        });
      }
    }
    if (refused == null || !mounted) return;
    if (refused is ApiException && refused.code == 'verification_required') {
      await showVerificationNeeded(context, refused.message);
      return;
    }
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(errorText(refused))));
  }

  Future<void> _buyAiCallPack(Map<String, dynamic> pack) async {
    if (checkingOut ||
        pendingSubscriptionId != null ||
        pendingAiOrderId != null) {
      return;
    }
    final packId = (pack['id'] as num?)?.toInt();
    final checkout = razorpay;
    if (packId == null || !canBuyAiCredits) return;
    if (checkout == null) {
      _checkoutUnavailable();
      return;
    }
    final email = await _invoiceEmail();
    if (!mounted || email == null) return;
    try {
      setState(() {
        checkingOut = true;
        checkoutAiPackId = packId;
      });
      final order = await AppScope.of(
        context,
      ).api.aiCreditsCheckout(packId, email: email);
      final orderId = order['razorpay_order_id']?.toString();
      if (orderId == null ||
          order['razorpay_key'] == null ||
          order['amount_paise'] == null) {
        throw const FormatException(
          'Payment details are missing. Please try again.',
        );
      }
      pendingAiOrderId = orderId;
      checkout.open({
        'key': order['razorpay_key'],
        'order_id': orderId,
        'amount': order['amount_paise'],
        'currency': 'INR',
        'name': 'Super Karigar',
        'description': '${pack['name'] ?? 'AI call credits'}',
        'theme': {'color': '#BF3A16'},
        'prefill': {
          if (email.isNotEmpty) 'email': email,
          if (_checkoutPhone.isNotEmpty) 'contact': _checkoutPhone,
        },
      });
    } catch (exception) {
      pendingAiOrderId = null;
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(errorText(exception))));
      }
    } finally {
      if (mounted) {
        setState(() {
          checkingOut = false;
          checkoutAiPackId = null;
        });
      }
    }
  }

  String get _checkoutPhone {
    final source =
        AppScope.of(context).profile.profile?.phone ??
        AppScope.of(context).auth.user?['phone']?.toString() ??
        '';
    return source.replaceAll(RegExp(r'[^0-9]'), '');
  }

  Future<String?> _invoiceEmail() async {
    final existing = billingEmail?.trim() ?? '';
    if (_isValidInvoiceEmail(existing)) return existing;
    final savedEmail =
        AppScope.of(context).profile.profile?.email?.trim() ?? '';
    if (_isValidInvoiceEmail(savedEmail)) {
      billingEmail = savedEmail;
      return savedEmail;
    }
    try {
      final api = AppScope.of(context).api;
      final profile = await api.profile();
      if (!mounted) return null;
      final profileEmail = (profile.email ?? '').trim();
      if (_isValidInvoiceEmail(profileEmail)) {
        billingEmail = profileEmail;
        return profileEmail;
      }
    } catch (_) {
      // Ask for an email if the profile cannot be loaded.
    }
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Email for your GST invoice'),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.emailAddress,
          decoration: InputDecoration(
            hintText: context.tr('accounts@company.com'),
            helperText: context.tr(
              'We will email each tax invoice to this address.',
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, ''),
            child: const Text('Not now'),
          ),
          FilledButton(
            onPressed: () {
              final value = controller.text.trim();
              if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value)) {
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  const SnackBar(content: Text('Enter a valid email address.')),
                );
                return;
              }
              Navigator.pop(dialogContext, value);
            },
            child: const Text('Continue'),
          ),
        ],
      ),
    );
    // Navigator.pop completes before the dialog's TextField has finished its
    // exit-frame rebuild. Dispose after that frame so TextField never receives
    // an already-disposed controller during the route transition.
    WidgetsBinding.instance.addPostFrameCallback((_) => controller.dispose());
    return result;
  }

  bool _isValidInvoiceEmail(String email) =>
      email.isNotEmpty &&
      !email.endsWith('@phone.karigar') &&
      RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email);

  Future<bool> _confirmCheckout(Json response, {Json? plan}) async {
    // Buying a plan while another of its type runs replaces it at once; the
    // days left on the old one are not carried over. Say so before paying.
    final running = plan == null
        ? null
        : (plan['type'] == 'database' ? currentDatabasePlan : currentJobPlan);
    final runningEnds = DateTime.tryParse('${running?['ends_at'] ?? ''}');
    final replaces =
        running != null &&
        running['plan']?.toString() != plan?['name']?.toString() &&
        (runningEnds == null || runningEnds.isAfter(DateTime.now()));
    final raw = response['amounts'];
    if (raw is! Map || raw['total'] == null) {
      throw const FormatException(
        'Checkout amount is unavailable. Please try again.',
      );
    }
    final amounts = Json.from(raw);
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Confirm payment'),
            content: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (asDouble(amounts['discount']) > 0)
                    Text('Discount: −${money(amounts['discount'])}'),
                  Text('Taxable subtotal: ${money(amounts['subtotal'])}'),
                  ...taxLines(
                    amounts,
                  ).map((line) => Text('${line.label}: ${money(line.amount)}')),
                  if (amounts['place_of_supply'] != null)
                    Text('Place of supply: ${amounts['place_of_supply']}'),
                  const Divider(),
                  Text(
                    'Total payable: ${money(amounts['total'])}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  if (replaces) ...[
                    const SizedBox(height: 12),
                    Text(
                      'Your ${running['plan']} plan'
                      '${runningEnds == null ? '' : ' (till ${dayMonthYear(runningEnds)})'}'
                      ' ends as soon as this one starts. Its remaining days are not carried over.',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Continue to payment'),
              ),
            ],
          ),
        ) ??
        false;
  }

  String _usageLabel(BuildContext context) {
    final usage = jobPosts!;
    final reset = DateTime.tryParse('${usage['resets_at'] ?? ''}');
    final used = usage['used'] ?? 0;
    final limit = usage['limit'] ?? 0;
    return '$used of $limit job post${limit == 1 ? '' : 's'} used'
        '${reset == null ? '' : ' · resets ${dayMonthYear(reset)}'}';
  }

  void _checkoutUnavailable() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Payment service is initializing. Fully restart the app and try again.',
        ),
      ),
    );
  }

  Future<void> _paymentSuccess(PaymentSuccessResponse response) async {
    if (!mounted || verifyingPayment) return;
    verifyingPayment = true;
    final aiOrderId =
        pendingAiOrderId ?? response.data?['razorpay_order_id']?.toString();
    if (aiOrderId != null) {
      try {
        if (response.paymentId == null || response.signature == null) {
          throw const FormatException(
            'Payment details are incomplete. Refresh plans to check payment status.',
          );
        }
        await AppScope.of(context).api.aiCreditsCallback({
          'razorpay_payment_id': response.paymentId,
          'razorpay_order_id': aiOrderId,
          'razorpay_signature': response.signature,
        });
        if (!mounted) return;
        await _load();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('AI call credits added.')),
          );
        }
      } catch (exception) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(errorText(exception))));
        }
      } finally {
        verifyingPayment = false;
        pendingAiOrderId = null;
      }
      return;
    }
    pendingSubscriptionId ??= response.data?['razorpay_subscription_id']
        ?.toString();
    try {
      if (response.paymentId == null ||
          response.signature == null ||
          pendingSubscriptionId == null) {
        throw const FormatException(
          'Payment details are incomplete. Refresh plans to check payment status.',
        );
      }
      if (pendingSubscriptionId != null) {
        await AppScope.of(context).api.subscriptionCallback({
          'razorpay_payment_id': response.paymentId,
          'razorpay_subscription_id': pendingSubscriptionId,
          'razorpay_signature': response.signature,
        });
      }
      if (!mounted) return;
      await _load();
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => const PaymentSuccessScreen(),
          fullscreenDialog: true,
        ),
      );
    } catch (exception) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(errorText(exception))));
      }
    } finally {
      verifyingPayment = false;
      pendingSubscriptionId = null;
    }
  }

  void _paymentError(PaymentFailureResponse response) {
    developer.log(
      'Razorpay payment failed: code=${response.code}, '
      'message=${response.message}, details=${response.error}',
      name: 'SuperKarigar.Payment',
    );
    pendingSubscriptionId = null;
    pendingAiOrderId = null;
    if (mounted) {
      final cancelled = response.code == Razorpay.PAYMENT_CANCELLED;
      final detail =
          response.error?['reason'] ??
          response.error?['description'] ??
          response.message;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            cancelled
                ? 'Payment cancelled.'
                : readableMessage(
                    '$detail',
                    fallback:
                        'Payment could not be completed. Please try again.',
                  ),
          ),
        ),
      );
    }
  }

  void _externalWallet(ExternalWalletResponse response) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Selected wallet: ${response.walletName}')),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Plans & Karigar Database')),
    body: loading && plans.isEmpty
        ? const Center(child: CircularProgressIndicator())
        : error != null && plans.isEmpty
        ? Center(
            child: OutlinedButton(onPressed: _load, child: const Text('Retry')),
          )
        : RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                16,
                16,
                16,
                24 + MediaQuery.paddingOf(context).bottom,
              ),
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.primary, AppColors.gradientEnd],
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        selectedTab == 'ai_calls'
                            ? LucideIcons.botMessageSquare
                            : LucideIcons.walletCards,
                        color: Colors.white,
                        size: 28,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              (selectedTab == 'ai_calls'
                                      ? '${aiCredits?['available'] ?? aiCredits?['balance'] ?? 0} AI call credits'
                                      : database?['title']?.toString() ??
                                            (unlocks['unmetered'] == true
                                                ? 'Unlimited unlocks'
                                                : '${unlocks['plan_remaining'] ?? 0} unlocks'))
                                  .replaceAll('Worker', 'Karigar')
                                  .replaceAll('worker', 'karigar'),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              (selectedTab == 'ai_calls'
                                      ? 'About ${aiCredits?['minutes'] ?? aiCredits?['available'] ?? 0} minutes of AI calling available'
                                      : database?['subtitle']?.toString() ??
                                            'Choose a plan to unlock karigar contacts')
                                  .replaceAll('Worker', 'Karigar')
                                  .replaceAll('worker', 'karigar'),
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (DateTime.tryParse('${unlocks['unlocks_reset_at'] ?? ''}')
                    case final DateTime reset)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      'Database unlocks renew on ${dayMonthYear(reset)}',
                    ),
                  ),
                if (jobPosts != null && jobPosts!['unlimited'] != true)
                  Padding(
                    padding: const EdgeInsets.only(top: 12, bottom: 12),
                    child: Text(_usageLabel(context)),
                  ),
                _ActivePlanBanner(plans: plans, currentPlans: currentPlans),
                const SizedBox(height: 26),
                _CatalogTabs(
                  selected: selectedTab,
                  showDatabase: plans.any((plan) => plan['type'] == 'database'),
                  showAiCalls: aiCallPacks.isNotEmpty,
                  onChanged: (value) => setState(() => selectedTab = value),
                ),
                const SizedBox(height: 20),
                if (selectedTab == 'jobs')
                  _PlanSection(
                    title: 'Job plans',
                    subtitle:
                        'Post jobs, see applicants and open the Karigar Database.',
                    plans: plans
                        .where((plan) => plan['type'] != 'database')
                        .toList(),
                    gstPercent: asDouble(payment['gst_percent']),
                    checkoutPlanId: checkoutPlanId,
                    onChoose: _subscribe,
                  )
                else if (selectedTab == 'database')
                  _PlanSection(
                    title: 'Database plans',
                    subtitle:
                        'Get karigar contacts on their own or alongside a job plan.',
                    plans: plans
                        .where((plan) => plan['type'] == 'database')
                        .toList(),
                    gstPercent: asDouble(payment['gst_percent']),
                    checkoutPlanId: checkoutPlanId,
                    onChoose: _subscribe,
                  )
                else
                  _AiCallsSection(
                    credits: aiCredits,
                    packs: aiCallPacks,
                    rules: aiCallRules,
                    canBuy: canBuyAiCredits,
                    buyingPackId: checkoutAiPackId,
                    onBuy: _buyAiCallPack,
                  ),
              ],
            ),
          ),
  );
}

class _CatalogTabs extends StatelessWidget {
  const _CatalogTabs({
    required this.selected,
    required this.showDatabase,
    required this.showAiCalls,
    required this.onChanged,
  });
  final String selected;
  final bool showDatabase, showAiCalls;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final tabs = <String, String>{
      'jobs': 'Job plans',
      if (showDatabase) 'database': 'Database plans',
      if (showAiCalls) 'ai_calls': 'AI calls',
    };
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: tabs.entries
            .map(
              (tab) => Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => onChanged(tab.key),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: selected == tab.key
                          ? Theme.of(context).colorScheme.surface
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      tab.value,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: selected == tab.key
                            ? Theme.of(context).colorScheme.primary
                            : Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}

class _AiCallsSection extends StatelessWidget {
  const _AiCallsSection({
    required this.credits,
    required this.packs,
    required this.rules,
    required this.canBuy,
    required this.buyingPackId,
    required this.onBuy,
  });
  final Json? credits;
  final List<Map<String, dynamic>> packs;
  final List<String> rules;
  final bool canBuy;
  final int? buyingPackId;
  final ValueChanged<Map<String, dynamic>> onBuy;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (credits != null)
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: context.brandTint,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(
            '${credits!['available'] ?? credits!['balance'] ?? 0} AI credits · about ${credits!['minutes'] ?? credits!['available'] ?? 0} min of calls',
            style: const TextStyle(
              color: AppColors.brandDark,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      if (credits != null) const SizedBox(height: 20),
      const Text(
        'AI call packs',
        style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
      ),
      const SizedBox(height: 4),
      Text(
        'Recharge once for AI calling. Credits never renew automatically.',
        style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
      ),
      const SizedBox(height: 16),
      ...packs.map(
        (pack) => _AiCallPackCard(
          pack: pack,
          canBuy: canBuy,
          buying:
              buyingPackId != null &&
              buyingPackId == (pack['id'] as num?)?.toInt(),
          onBuy: () => onBuy(pack),
        ),
      ),
      if (rules.isNotEmpty) ...[
        const SizedBox(height: 12),
        const Text(
          'How credits work',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        ...rules.map(
          (rule) => Padding(
            padding: const EdgeInsets.only(bottom: 5),
            child: Text('• $rule', style: TextStyle(color: context.mutedText)),
          ),
        ),
      ],
    ],
  );
}

class _AiCallPackCard extends StatelessWidget {
  const _AiCallPackCard({
    required this.pack,
    required this.canBuy,
    required this.buying,
    required this.onBuy,
  });
  final Map<String, dynamic> pack;
  final bool canBuy, buying;
  final VoidCallback onBuy;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(16),
      border: Border.all(
        color: pack['popular'] == true ? AppColors.primary : AppColors.line,
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '${pack['name'] ?? 'AI call pack'}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (pack['popular'] == true) const BrandChip('Most popular'),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          '${pack['total_credits'] ?? pack['credits'] ?? 0} credits${(pack['bonus_credits'] as num? ?? 0) > 0 ? ' (incl. ${pack['bonus_credits']} bonus)' : ''} · ≈ ${pack['minutes'] ?? 0} min of calls',
          style: TextStyle(color: context.mutedText),
        ),
        const SizedBox(height: 8),
        Text(
          '${money(pack['price_with_gst'])} incl. GST',
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: canBuy && !buying ? onBuy : null,
            child: buying
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Text(
                    canBuy
                        ? 'Buy credits'
                        : 'Only the account owner can buy credits',
                  ),
          ),
        ),
      ],
    ),
  );
}

class _ActivePlanBanner extends StatelessWidget {
  const _ActivePlanBanner({required this.plans, required this.currentPlans});
  final List<Map<String, dynamic>> plans;
  final List<Map<String, dynamic>> currentPlans;

  @override
  Widget build(BuildContext context) {
    final current =
        currentPlans.firstOrNull ??
        plans.where((plan) => plan['is_current'] == true).firstOrNull;
    if (current == null) return const SizedBox.shrink();
    final colors = Theme.of(context).colorScheme;
    final name = current['plan'] ?? current['name'] ?? '';
    final endsAt = DateTime.tryParse(
      '${current['ends_at'] ?? current['current_ends_at'] ?? ''}',
    );
    final status = current['status'] ?? current['current_status'];
    final willNotRenew = status == 'cancelled' || status == 'completed';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Row(
        children: [
          Icon(LucideIcons.circleCheck, color: colors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Current plan: $name',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                if (willNotRenew && endsAt != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    'Ends on ${dayMonthYear(endsAt)}, will not renew',
                    style: TextStyle(
                      color: colors.onPrimaryContainer.withValues(alpha: .78),
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: colors.primary.withValues(alpha: .14),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              willNotRenew ? 'Ends soon' : 'Active',
              style: TextStyle(color: colors.primary),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlanSection extends StatelessWidget {
  const _PlanSection({
    required this.title,
    required this.subtitle,
    required this.plans,
    required this.gstPercent,
    required this.checkoutPlanId,
    required this.onChoose,
  });
  final String title, subtitle;
  final List<Map<String, dynamic>> plans;
  final double gstPercent;
  final int? checkoutPlanId;
  final ValueChanged<Map<String, dynamic>> onChoose;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final columns = constraints.maxWidth >= 1100
          ? 4
          : constraints.maxWidth >= 680
          ? 2
          : 1;
      final gap = 16.0;
      final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 3),
          Text(
            subtitle,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: gap,
            runSpacing: gap,
            children: plans
                .map(
                  (plan) => SizedBox(
                    width: width,
                    child: _Plan(
                      // Its own state per plan: opening "more features" on one
                      // tab's first card opened the other tab's first card too.
                      key: ValueKey('plan-${plan['id']}-${plan['type'] ?? ''}'),
                      plan: plan,
                      gstPercent: gstPercent,
                      available: plan['purchasable'] == true,
                      canPurchase: plan['can_purchase'] is bool
                          ? plan['can_purchase'] == true
                          : plan['purchasable'] == true &&
                                plan['is_current'] != true,
                      // Only while that plan's checkout runs: null == null for an id-less
                      // plan would spin every such button forever.
                      selected:
                          checkoutPlanId != null &&
                          checkoutPlanId == (plan['id'] as num?)?.toInt(),
                      onChoose:
                          (plan['can_purchase'] is bool
                              ? plan['can_purchase'] == true
                              : plan['purchasable'] == true &&
                                    plan['is_current'] != true)
                          ? () => onChoose(plan)
                          : null,
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      );
    },
  );
}

class _Plan extends StatefulWidget {
  const _Plan({
    super.key,
    required this.plan,
    required this.onChoose,
    required this.gstPercent,
    required this.available,
    required this.canPurchase,
    required this.selected,
  });
  final double gstPercent;
  final Map<String, dynamic> plan;
  final VoidCallback? onChoose;
  final bool available, canPurchase, selected;

  @override
  State<_Plan> createState() => _PlanState();
}

class _PlanState extends State<_Plan> {
  bool showAllFeatures = false;

  String _recommendedBadge(Map<String, dynamic> plan) {
    final badge = plan['badge']?.toString().trim() ?? '';
    return badge.isEmpty ? 'Most popular' : badge;
  }

  String _planPrice(dynamic value) {
    final amount = asDouble(value).round();
    final digits = amount.abs().toString();
    if (digits.length <= 3) return '₹$amount';
    final lastThree = digits.substring(digits.length - 3);
    var remaining = digits.substring(0, digits.length - 3);
    final groups = <String>[];
    while (remaining.length > 2) {
      groups.insert(0, remaining.substring(remaining.length - 2));
      remaining = remaining.substring(0, remaining.length - 2);
    }
    if (remaining.isNotEmpty) groups.insert(0, remaining);
    return '${amount.isNegative ? '−' : ''}₹${groups.join(',')},$lastThree';
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final plan = widget.plan;
    final featureLabels = (plan['feature_list'] as List? ?? const [])
        .whereType<String>()
        .toList();
    final visibleFeatures = showAllFeatures
        ? featureLabels
        : featureLabels.take(3).toList();
    final tagline = plan['tagline']?.toString().trim() ?? '';
    final hasMrp = plan['mrp'] != null && asDouble(plan['mrp']) > 0;
    final discount = plan['discount_percent'];
    final hasDiscount = hasMrp && discount != null && asDouble(discount) > 0;
    final jobLiveDays =
        (plan['job_live_days'] as num?)?.toInt() ??
        int.tryParse('${plan['job_live_days'] ?? ''}');
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: plan['is_current'] == true
              ? AppColors.primary
              : colors.outlineVariant,
          width: plan['is_current'] == true ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (plan['is_current'] == true)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(15),
              ),
              child: const Text(
                'CURRENT PLAN',
                style: TextStyle(
                  fontSize: 10,
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          if (plan['recommended'] == true)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: context.brandTint,
                borderRadius: BorderRadius.circular(15),
              ),
              child: Text(
                _recommendedBadge(plan),
                style: const TextStyle(
                  fontSize: 10,
                  color: AppColors.brandDark,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  '${plan['name'] ?? ''}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                _planPrice(plan['price']),
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          if (tagline.isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(tagline, style: TextStyle(color: colors.onSurfaceVariant)),
          ],
          if (hasMrp || hasDiscount) ...[
            const SizedBox(height: 7),
            Row(
              children: [
                if (hasMrp)
                  Text(
                    'MRP ${_planPrice(plan['mrp'])}',
                    style: TextStyle(
                      color: colors.onSurfaceVariant,
                      decoration: TextDecoration.lineThrough,
                    ),
                  ),
                if (hasMrp && hasDiscount) const SizedBox(width: 8),
                if (hasDiscount)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.green.withValues(alpha: .12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${percent(discount)}% OFF',
                      style: const TextStyle(
                        color: AppColors.green,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
          ],
          Text(
            // The price already stands at the top; no "/ 30 days" after it,
            // matching the website.
            'Valid for ${plan['interval_label'] ?? plan['interval'] ?? ''}',
            style: TextStyle(color: colors.onSurfaceVariant),
          ),
          if (widget.gstPercent > 0 &&
              asDouble(plan['price_with_gst']) > asDouble(plan['price']))
            Text(
              '+ ${percent(widget.gstPercent)}% GST · ${money(plan['price_with_gst'])} total',
            ),
          const SizedBox(height: 12),
          // Said once: "1 job post, live for 15 days" in the list already
          // tells it, under "Valid for 15 days" (QA 4 Dec 2026).
          if (jobLiveDays != null &&
              jobLiveDays > 0 &&
              !featureLabels.any(
                (feature) => feature.contains('live for $jobLiveDays day'),
              ))
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  const Icon(
                    LucideIcons.clock3,
                    size: 18,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Each job stays live for $jobLiveDays day${jobLiveDays == 1 ? '' : 's'}',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ...visibleFeatures.map(
            (feature) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  const Icon(
                    LucideIcons.check,
                    size: 18,
                    color: AppColors.green,
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(feature)),
                ],
              ),
            ),
          ),
          if (featureLabels.length > 3)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () =>
                    setState(() => showAllFeatures = !showAllFeatures),
                style: TextButton.styleFrom(
                  minimumSize: Size.zero,
                  padding: const EdgeInsets.only(top: 4, bottom: 2),
                ),
                child: Text(
                  showAllFeatures
                      ? 'Show fewer features'
                      : '+ ${featureLabels.length - 3} more ${featureLabels.length == 4 ? 'feature' : 'features'}',
                ),
              ),
            ),
          const SizedBox(height: 14),
          if (plan['already_purchased'] == true) ...[
            Text(
              '${plan['purchase_note'] ?? 'You already have this plan.'}',
              style: TextStyle(color: colors.onSurfaceVariant, fontSize: 12),
            ),
            const SizedBox(height: 8),
          ],
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: widget.selected || !widget.canPurchase
                  ? null
                  : widget.onChoose,
              child: widget.selected
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      plan['is_current'] == true &&
                              plan['already_purchased'] != true
                          ? 'Current plan'
                          : plan['already_purchased'] == true
                          ? 'Already purchased'
                          : !widget.available
                          ? 'Unavailable'
                          : 'Choose ${plan['name'] ?? ''}',
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
