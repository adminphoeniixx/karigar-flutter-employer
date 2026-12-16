import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/app_strings.dart';
import '../core/theme.dart';
import 'formatted_text.dart';
import 'localized_text.dart';

/// Bold and Bullet buttons over a job's description or note (16 Dec 2026, as
/// on the website). The text keeps **bold** and "• " lines; job pages show
/// them as bold words and a list (FormattedText).
class FormatToolbar extends StatelessWidget {
  const FormatToolbar({super.key, required this.controller, this.maxLength});

  final TextEditingController controller;
  final int? maxLength;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Row(
      children: [
        _button(
          context,
          icon: LucideIcons.bold,
          tooltip: 'Bold',
          onTap: () => _set(TextFormat.bold(controller.value)),
        ),
        const SizedBox(width: 6),
        _button(
          context,
          icon: LucideIcons.list,
          tooltip: 'Bullet points',
          onTap: () => _set(TextFormat.bullets(controller.value)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            'Select text, then tap B for bold or the list for bullet points.',
            style: TextStyle(color: context.mutedText, fontSize: 11.5),
          ),
        ),
      ],
    ),
  );

  void _set(TextEditingValue value) {
    if (maxLength != null && value.text.length > maxLength!) return;
    controller.value = value;
  }

  Widget _button(
    BuildContext context, {
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
  }) => Tooltip(
    message: context.tr(tooltip),
    child: Material(
      color: context.brandTint,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        // Taps keep the text box's selection: the buttons never take focus.
        canRequestFocus: false,
        onTap: onTap,
        child: SizedBox(
          width: 36,
          height: 32,
          child: Icon(
            icon,
            size: 17,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
      ),
    ),
  );
}

/// The edits behind the buttons, kept apart so tests can check them.
class TextFormat {
  const TextFormat._();

  static TextEditingValue _value(String text, int start, int end) =>
      TextEditingValue(
        text: text,
        selection: TextSelection(baseOffset: start, extentOffset: end),
      );

  static (int, int) _range(TextEditingValue value) {
    final selection = value.selection;
    if (!selection.isValid) return (value.text.length, value.text.length);
    return (selection.start, selection.end);
  }

  /// Wraps the selection in ** (or takes them off); with nothing selected,
  /// puts the marks in with the cursor between them, ready to type.
  static TextEditingValue bold(TextEditingValue value) {
    final text = value.text;
    final (start, end) = _range(value);
    final picked = text.substring(start, end);

    if (start >= 2 &&
        end + 2 <= text.length &&
        text.substring(start - 2, start) == '**' &&
        text.substring(end, end + 2) == '**') {
      return _value(
        text.substring(0, start - 2) + picked + text.substring(end + 2),
        start - 2,
        end - 2,
      );
    }
    if (picked.length > 4 && picked.startsWith('**') && picked.endsWith('**')) {
      final inner = picked.substring(2, picked.length - 2);
      return _value(
        text.substring(0, start) + inner + text.substring(end),
        start,
        start + inner.length,
      );
    }
    final word = picked.trim().isEmpty ? '' : picked;
    return _value(
      '${text.substring(0, start)}**$word**${text.substring(end)}',
      start + 2,
      start + 2 + word.length,
    );
  }

  /// Puts "• " before every line the selection touches, or takes it off
  /// when they all have one. An empty line gets a bullet to type after.
  static TextEditingValue bullets(TextEditingValue value) {
    final text = value.text;
    final (start, end) = _range(value);
    final from = start == 0 ? 0 : text.lastIndexOf('\n', start - 1) + 1;
    final nextBreak = text.indexOf('\n', end);
    final to = nextBreak == -1 ? text.length : nextBreak;
    final lines = text.substring(from, to).split('\n');
    final written = lines.where((line) => line.trim().isNotEmpty).toList();

    if (written.isEmpty) {
      final at = from + 2;
      return _value(
        '${text.substring(0, from)}• ${text.substring(to)}',
        at,
        at,
      );
    }

    final allBullets = written.every(FormattedTextParser.isBullet);
    final changed = lines
        .map((line) {
          if (allBullets) {
            return line.replaceFirst(RegExp(r'^\s*(?:•|-|\*)\s+'), '');
          }
          return line.trim().isEmpty || FormattedTextParser.isBullet(line)
              ? line
              : '• ${line.trimLeft()}';
        })
        .join('\n');
    final cursor = from + changed.length;
    return _value(
      text.substring(0, from) + changed + text.substring(to),
      cursor,
      cursor,
    );
  }
}

/// Enter on a bullet line starts the next bullet; Enter on an empty bullet
/// ends the list.
class BulletListFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final old = oldValue.text;
    final at = oldValue.selection.baseOffset;
    if (!oldValue.selection.isValid ||
        !oldValue.selection.isCollapsed ||
        newValue.text.length != old.length + 1 ||
        newValue.text != '${old.substring(0, at)}\n${old.substring(at)}') {
      return newValue;
    }

    final lineStart = at == 0 ? 0 : old.lastIndexOf('\n', at - 1) + 1;
    final line = old.substring(lineStart, at);
    final bulletOnly = line.trim() == '•';
    if (!FormattedTextParser.isBullet(line) && !bulletOnly) return newValue;

    // An empty bullet: Enter ends the list.
    if (line.replaceFirst(RegExp(r'^\s*(?:•|-|\*)\s*'), '').trim().isEmpty) {
      final text = old.substring(0, lineStart) + old.substring(at);
      return TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: lineStart),
      );
    }

    final text = '${old.substring(0, at)}\n• ${old.substring(at)}';
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: at + 3),
    );
  }
}
