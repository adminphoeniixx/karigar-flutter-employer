import 'package:flutter/material.dart' hide Text;
import 'localized_text.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/api/api_exception.dart';
import '../core/theme.dart';
import '../screens/profile/kyc_screen.dart';
import '../screens/profile/plans_screen.dart';

/// Asks before an unlock spends one of the plan's unlocks: it used to go
/// straight away, with no word of what was left.
Future<bool> confirmUnlock(
  BuildContext context, {
  required String name,
  int? left,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          'Unlock ${name.trim().isEmpty ? 'this karigar' : name.trim()}’s number?',
        ),
        content: Text(
          left == null
              ? 'This uses one unlock from your plan.'
              : 'This uses 1 of your $left ${left == 1 ? 'unlock' : 'unlocks'} left.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Unlock'),
          ),
        ],
      ),
    ) ??
    false;

/// "Number unlocked · 46 unlocks left".
String unlockedText(int? left) => left == null
    ? 'Number unlocked.'
    : 'Number unlocked · $left ${left == 1 ? 'unlock' : 'unlocks'} left';

Future<void> showContactError(BuildContext context, Object error) async {
  if (error is ApiException &&
      (error.code == 'no_plan' || error.code == 'unlock_limit_reached')) {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const PlansScreen(focusDatabase: true)),
    );
    return;
  }
  if (error is ApiException && error.code == 'verification_required') {
    await showVerificationNeeded(context, error.message);
    return;
  }
  ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(errorText(error))));
}

class ContactActions extends StatelessWidget {
  const ContactActions({
    super.key,
    this.phone,
    this.email,
    this.expanded = false,
    this.onChat,
    this.showChat = false,
    this.compact = false,
    this.inline = false,
  });
  final String? phone, email;
  final bool expanded;
  final VoidCallback? onChat;
  final bool showChat;
  final bool compact;

  /// One row of equal buttons (icon + word, no caption), for list cards.
  final bool inline;

  Future<void> _open(BuildContext context, Uri uri) async {
    try {
      if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        throw const ApiException(
          'No app is available to open this contact action.',
        );
      }
    } catch (error) {
      if (context.mounted) await showContactError(context, error);
    }
  }

  @override
  Widget build(BuildContext context) {
    var digits = (phone ?? '').replaceAll(RegExp(r'\D'), '');
    if (digits.length == 10) digits = '91$digits';
    if (expanded && digits.isNotEmpty) {
      final actions = <_ContactActionData>[
        _ContactActionData(
          label: 'Call',
          caption: 'Phone call',
          icon: Icons.call_outlined,
          color: AppColors.primary,
          background: AppColors.brand50,
          onTap: () => _open(context, Uri(scheme: 'tel', path: '+$digits')),
        ),
        if (onChat != null || showChat)
          _ContactActionData(
            label: 'Chat',
            caption: 'In-app message',
            icon: Icons.chat_bubble_outline,
            color: AppColors.indigo,
            background: AppColors.indigoBg,
            onTap: onChat,
          ),
        _ContactActionData(
          label: 'WhatsApp',
          caption: 'Quick message',
          icon: Icons.chat_outlined,
          color: AppColors.green,
          background: AppColors.greenBg,
          onTap: () => _open(context, Uri.https('wa.me', '/$digits')),
        ),
        if (email?.trim().isNotEmpty == true)
          _ContactActionData(
            label: 'Email',
            caption: 'Send an email',
            icon: Icons.email_outlined,
            color: AppColors.amber,
            background: AppColors.amberBg,
            onTap: () => _open(context, Uri(scheme: 'mailto', path: email)),
          ),
      ];
      if (inline) {
        return Row(
          children: [
            for (var i = 0; i < actions.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(child: _InlineContactButton(action: actions[i])),
            ],
          ],
        );
      }
      return LayoutBuilder(
        builder: (context, constraints) {
          final width = (constraints.maxWidth - 8) / 2;
          return Wrap(
            spacing: 8,
            runSpacing: 8,
            children: actions
                .map(
                  (action) => SizedBox(
                    width: width,
                    child: _ContactActionTile(action: action),
                  ),
                )
                .toList(),
          );
        },
      );
    }
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        if (digits.isNotEmpty) ...[
          OutlinedButton.icon(
            onPressed: () =>
                _open(context, Uri(scheme: 'tel', path: '+$digits')),
            icon: const Icon(Icons.call, size: 18),
            label: const Text('Call'),
          ),
          OutlinedButton(
            onPressed: () => _open(context, Uri.https('wa.me', '/$digits')),
            child: const Text('WhatsApp'),
          ),
        ],
        if (email?.trim().isNotEmpty == true)
          OutlinedButton.icon(
            onPressed: () => _open(context, Uri(scheme: 'mailto', path: email)),
            icon: const Icon(Icons.email_outlined, size: 18),
            label: const Text('Email'),
          ),
        if (onChat != null)
          OutlinedButton.icon(
            onPressed: onChat,
            icon: const Icon(Icons.chat_bubble_outline, size: 18),
            label: const Text('Chat'),
          ),
      ],
    );
  }
}

class _ContactActionData {
  const _ContactActionData({
    required this.label,
    required this.caption,
    required this.icon,
    required this.color,
    required this.background,
    required this.onTap,
  });
  final String label, caption;
  final IconData icon;
  final Color color, background;
  final VoidCallback? onTap;
}

class _InlineContactButton extends StatelessWidget {
  const _InlineContactButton({required this.action});
  final _ContactActionData action;

  @override
  Widget build(BuildContext context) {
    final dark = context.isDarkTheme;
    final surface = Theme.of(context).colorScheme.surface;
    final background = dark
        ? Color.alphaBlend(action.color.withValues(alpha: .28), surface)
        : action.background;
    final foreground = dark
        ? Color.lerp(action.color, Colors.white, .55)!
        : action.color;
    return Semantics(
      button: true,
      label: action.caption,
      child: Material(
        color: action.onTap == null
            ? background.withValues(alpha: .52)
            : background,
        borderRadius: BorderRadius.circular(11),
        child: InkWell(
          onTap: action.onTap,
          borderRadius: BorderRadius.circular(11),
          child: SizedBox(
            height: 42,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(action.icon, size: 16, color: foreground),
                    const SizedBox(width: 6),
                    Text(
                      action.label,
                      maxLines: 1,
                      style: TextStyle(
                        color: foreground,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ContactActionTile extends StatelessWidget {
  const _ContactActionTile({required this.action});
  final _ContactActionData action;

  @override
  Widget build(BuildContext context) {
    // The light tint backgrounds stayed light in dark mode; there the tile
    // takes a dark wash of the action colour and lighter text instead.
    final dark = context.isDarkTheme;
    final surface = Theme.of(context).colorScheme.surface;
    final background = dark
        ? Color.alphaBlend(action.color.withValues(alpha: .28), surface)
        : action.background;
    final foreground = dark
        ? Color.lerp(action.color, Colors.white, .55)!
        : action.color;
    return Material(
      color: action.onTap == null
          ? background.withValues(alpha: .52)
          : background,
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        onTap: action.onTap,
        borderRadius: BorderRadius.circular(13),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 11),
          child: Row(
            children: [
              Container(
                width: 31,
                height: 31,
                decoration: BoxDecoration(
                  color: dark
                      ? surface.withValues(alpha: .45)
                      : Colors.white.withValues(alpha: .72),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(action.icon, size: 16, color: foreground),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      action.label,
                      style: TextStyle(
                        color: foreground,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      action.caption,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10.5,
                        color: dark
                            ? Theme.of(context).colorScheme.onSurfaceVariant
                            : context.mutedText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
