import 'package:employer_kariger_app/core/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/theme.dart';

/// A tappable box that shows a picked time, or asks for one.
class TimeField extends StatelessWidget {
  const TimeField({
    super.key,
    required this.label,
    required this.time,
    required this.onTap,
  });

  final String label;
  final TimeOfDay? time;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 7),
          child: Text(
            label,
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
          ),
        ),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: InputDecorator(
            decoration: const InputDecoration(
              suffixIcon: Icon(LucideIcons.clock3, size: 19),
            ),
            child: Text(
              time == null ? 'Select time' : time!.format(context),
              maxLines: 1,
              style: TextStyle(
                color: time == null
                    ? colors.onSurfaceVariant
                    : colors.onSurface,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// A rotational job's shifts: a From and To for each, up to [maxShifts].
class RotationalShiftEditor extends StatelessWidget {
  const RotationalShiftEditor({
    super.key,
    required this.times,
    required this.maxShifts,
    required this.onPick,
    required this.onAdd,
    required this.onRemove,
    this.errorText,
  });

  /// Each shift's start and end, null until picked.
  final List<(TimeOfDay?, TimeOfDay?)> times;
  final int maxShifts;
  final void Function(int index, bool start) onPick;
  final VoidCallback onAdd;
  final ValueChanged<int> onRemove;
  final String? errorText;

  static String _ordinal(int n) => switch (n) {
    1 => '1st',
    2 => '2nd',
    3 => '3rd',
    _ => '${n}th',
  };

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (var i = 0; i < times.length; i++) ...[
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: Text(
                '${_ordinal(i + 1)} shift',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            if (times.length > 1)
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: context.tr('Remove this shift'),
                onPressed: () => onRemove(i),
                icon: const Icon(LucideIcons.x, size: 18),
              ),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
              child: TimeField(
                label: 'From',
                time: times[i].$1,
                onTap: () => onPick(i, true),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TimeField(
                label: 'To',
                time: times[i].$2,
                onTap: () => onPick(i, false),
              ),
            ),
          ],
        ),
      ],
      if (times.length < maxShifts)
        TextButton.icon(
          onPressed: onAdd,
          icon: const Icon(LucideIcons.plus, size: 16),
          label: const Text('Add another shift'),
        ),
      if (errorText != null) _ErrorLine(errorText!),
    ],
  );
}

/// A flexible job: total hours a day or a week, and an optional core window
/// inside those hours.
class FlexibleShiftEditor extends StatelessWidget {
  const FlexibleShiftEditor({
    super.key,
    required this.hoursController,
    required this.period,
    required this.onPeriodChanged,
    required this.addCoreHours,
    required this.onCoreChanged,
    required this.coreStart,
    required this.coreEnd,
    required this.onPickCore,
    this.hoursError,
    this.coreError,
  });

  final TextEditingController hoursController;

  /// `day` or `week`.
  final String period;
  final ValueChanged<String> onPeriodChanged;
  final bool addCoreHours;
  final ValueChanged<bool> onCoreChanged;
  final TimeOfDay? coreStart, coreEnd;
  final ValueChanged<bool> onPickCore;
  final String? hoursError, coreError;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text(
        'Total working hours *',
        style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
      ),
      const SizedBox(height: 7),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: TextField(
              controller: hoursController,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(3),
              ],
              decoration: InputDecoration(
                hintText: period == 'week' ? 'e.g. 48' : 'e.g. 8',
                errorText: hoursError,
                errorMaxLines: 3,
              ),
            ),
          ),
          const SizedBox(width: 12),
          SegmentedButton<String>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: 'day', label: Text('A day')),
              ButtonSegment(value: 'week', label: Text('A week')),
            ],
            selected: {period},
            onSelectionChanged: (value) => onPeriodChanged(value.first),
          ),
        ],
      ),
      SwitchListTile.adaptive(
        contentPadding: EdgeInsets.zero,
        title: const Text(
          'Core working time',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: const Text(
          'When the karigar must be there. It has to fit inside the flexible hours.',
        ),
        value: addCoreHours,
        onChanged: onCoreChanged,
      ),
      if (addCoreHours) ...[
        Row(
          children: [
            Expanded(
              child: TimeField(
                label: 'From',
                time: coreStart,
                onTap: () => onPickCore(true),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TimeField(
                label: 'To',
                time: coreEnd,
                onTap: () => onPickCore(false),
              ),
            ),
          ],
        ),
        if (coreError != null) _ErrorLine(coreError!),
      ],
    ],
  );
}

class _ErrorLine extends StatelessWidget {
  const _ErrorLine(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 6, left: 2),
    child: Text(
      text,
      style: const TextStyle(color: AppColors.rose, fontSize: 12, height: 1.25),
    ),
  );
}
