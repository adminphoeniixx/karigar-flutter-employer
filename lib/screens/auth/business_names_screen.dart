import 'package:flutter/material.dart';

import '../../core/api/api_exception.dart';
import '../../core/app_scope.dart';
import '../../core/app_strings.dart';
import '../../core/business_name.dart';
import '../../widgets/common.dart';
import '../dashboard/main_shell.dart';

/// Asks an employer who signed up before the business and legal names were
/// compulsory (27 Dec 2026) for them, once, before the app opens. The website
/// does the same with its setup page.
class BusinessNamesScreen extends StatefulWidget {
  const BusinessNamesScreen({super.key});

  @override
  State<BusinessNamesScreen> createState() => _BusinessNamesScreenState();
}

class _BusinessNamesScreenState extends State<BusinessNamesScreen> {
  final company = TextEditingController();
  final legal = TextEditingController();
  String? companyError, legalError, saveError;
  bool filled = false, saving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (filled) return;
    filled = true;
    final user = AppScope.of(context).auth.user ?? const {};
    // An email typed as the company name is asked again, not offered back.
    final saved = '${user['company_name'] ?? ''}'.trim();
    if (companyNameProblem(saved) == null) company.text = saved;
    legal.text = '${user['legal_name'] ?? ''}'.trim();
  }

  @override
  void dispose() {
    company.dispose();
    legal.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (saving) return;
    setState(() {
      companyError = companyNameProblem(company.text);
      legalError = legalNameProblem(legal.text);
      saveError = null;
    });
    if (companyError != null || legalError != null) return;
    setState(() => saving = true);
    final scope = AppScope.of(context);
    final names = {
      'company_name': company.text.trim(),
      'legal_name': legal.text.trim(),
    };
    try {
      await scope.api.updateProfile(names);
      await scope.auth.profileSaved(names);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        saving = false;
        saveError = errorText(error);
      });
      return;
    }
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const MainShell()),
      (_) => false,
    );
  }

  String? _said(String? problem) =>
      problem == null ? null : context.tr(problem);

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 32, 16, 24),
        children: [
          Text(
            context.tr('Your business name'),
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(
            context.tr(
              'Karigars see the business name on your jobs. The legal name is checked with your GST certificate or PAN card.',
            ),
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 24),
          LabeledField(
            context.tr('Business / Company name *'),
            hint: context.tr('e.g. Sri Sai Constructions'),
            controller: company,
            errorText: _said(companyError),
            textCapitalization: TextCapitalization.words,
          ),
          LabeledField(
            context.tr('Legal name *'),
            hint: 'e.g. Sri Sai Constructions Pvt Ltd',
            controller: legal,
            errorText: _said(legalError),
            textCapitalization: TextCapitalization.words,
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => setState(() {
                legal.text = company.text.trim();
                legalError = null;
              }),
              child: Text(context.tr('Same as business name')),
            ),
          ),
          if (saveError != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                context.tr(saveError!),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: saving ? null : _save,
            child: Text(context.tr(saving ? 'Saving…' : 'Save and continue')),
          ),
        ],
      ),
    ),
  );
}
