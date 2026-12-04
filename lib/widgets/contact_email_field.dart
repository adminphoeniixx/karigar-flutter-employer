import 'package:employer_kariger_app/core/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/api/api_exception.dart';
import '../core/app_scope.dart';
import '../core/theme.dart';

final _emailShape = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]{2,}$');

bool looksLikeEmail(String value) => _emailShape.hasMatch(value.trim());

/// The contact email of a job post, proved with a code sent to it.
class ContactEmailField extends StatefulWidget {
  const ContactEmailField({
    super.key,
    required this.controller,
    required this.verifiedEmail,
    required this.onVerified,
    this.errorText,
  });

  final TextEditingController controller;

  /// The email already proved, in small letters; null when none.
  final String? verifiedEmail;
  final ValueChanged<String> onVerified;
  final String? errorText;

  @override
  State<ContactEmailField> createState() => _ContactEmailFieldState();
}

class _ContactEmailFieldState extends State<ContactEmailField> {
  bool sending = false;
  String? problem;

  Future<void> _sendCode() async {
    final email = widget.controller.text.trim().toLowerCase();
    if (!looksLikeEmail(email)) {
      setState(() => problem = 'Enter a valid email address.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      sending = true;
      problem = null;
    });
    final api = AppScope.of(context).api;
    try {
      final response = await api.sendContactEmailCode(email);
      if (!mounted) return;
      if (response['verified'] == true) {
        widget.onVerified(email);
        return;
      }
      await _askCode(email, '${response['message'] ?? ''}');
    } on ApiException catch (error) {
      if (!mounted) return;
      // A code went out moments ago: it can still be typed.
      if (error.statusCode == 429 && error.message.contains('just sent')) {
        await _askCode(email, error.message);
      } else {
        setState(() => problem = error.message);
      }
    } catch (error) {
      if (mounted) setState(() => problem = errorText(error));
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  Future<void> _askCode(String email, String message) async {
    final verified = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _EmailCodeDialog(email: email, message: message),
    );
    if (verified == true && mounted) widget.onVerified(email);
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: widget.controller,
    builder: (context, value, _) {
      final verified =
          widget.verifiedEmail != null &&
          value.text.trim().toLowerCase() == widget.verifiedEmail;
      final shown = problem ?? widget.errorText;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: widget.controller,
            keyboardType: TextInputType.emailAddress,
            autocorrect: false,
            maxLength: 255,
            onChanged: (_) {
              if (problem != null) setState(() => problem = null);
            },
            decoration: InputDecoration(
              hintText: context.tr('e.g. hr@yourcompany.in'),
              counterText: '',
              errorText: verified ? null : shown,
              errorMaxLines: 3,
            ),
          ),
          const SizedBox(height: 6),
          if (verified)
            const Row(
              children: [
                Icon(LucideIcons.circleCheck, size: 16, color: AppColors.green),
                SizedBox(width: 6),
                Text(
                  'Email verified',
                  style: TextStyle(
                    color: AppColors.green,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            )
          else
            TextButton.icon(
              onPressed: sending ? null : _sendCode,
              icon: const Icon(LucideIcons.mailCheck, size: 16),
              label: Text(sending ? 'Sending…' : 'Send verification code'),
            ),
        ],
      );
    },
  );
}

class _EmailCodeDialog extends StatefulWidget {
  const _EmailCodeDialog({required this.email, required this.message});
  final String email, message;

  @override
  State<_EmailCodeDialog> createState() => _EmailCodeDialogState();
}

class _EmailCodeDialogState extends State<_EmailCodeDialog> {
  final code = TextEditingController();
  bool busy = false;
  String? problem;
  late String note = widget.message;

  @override
  void dispose() {
    code.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      busy = true;
      problem = null;
    });
    try {
      await action();
    } on ApiException catch (error) {
      if (mounted) setState(() => problem = error.message);
    } catch (error) {
      if (mounted) setState(() => problem = errorText(error));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _verify() async {
    if (code.text.length != 6) {
      setState(() => problem = 'Enter the 6-digit code.');
      return;
    }
    await _run(() async {
      await AppScope.of(
        context,
      ).api.verifyContactEmail(widget.email, code.text);
      if (mounted) Navigator.pop(context, true);
    });
  }

  Future<void> _resend() => _run(() async {
    final response = await AppScope.of(
      context,
    ).api.sendContactEmailCode(widget.email);
    if (mounted) setState(() => note = '${response['message'] ?? ''}');
  });

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Verify your email'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          note.isEmpty ? 'We sent a 6-digit code to ${widget.email}.' : note,
        ),
        const SizedBox(height: 14),
        TextField(
          controller: code,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(6),
          ],
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 22, letterSpacing: 6),
          onSubmitted: (_) => _verify(),
          decoration: InputDecoration(
            hintText: context.tr('······'),
            errorText: problem,
            errorMaxLines: 3,
          ),
        ),
        TextButton(
          onPressed: busy ? null : _resend,
          child: const Text('Send again'),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: busy ? null : () => Navigator.pop(context, false),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: busy ? null : _verify,
        child: Text(busy ? 'Checking…' : 'Verify'),
      ),
    ],
  );
}
