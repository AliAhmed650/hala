import 'package:flutter/material.dart';

import '../core/strings.dart';

class Section extends StatelessWidget {
  const Section({super.key, this.title, required this.child});
  final String? title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Card(
        elevation: 0,
        margin: const EdgeInsets.only(bottom: 12),
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (title != null) ...[
                Text(title!,
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
              ],
              child,
            ],
          ),
        ),
      );
}

/// Multi-select chips. Mutates [selected] and calls [onChanged].
class MultiChips extends StatelessWidget {
  const MultiChips(
      {super.key,
      required this.options,
      required this.selected,
      required this.onChanged});
  final Options options;
  final Set<String> selected;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) => Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          for (final e in options.entries)
            FilterChip(
              label: Text(context.t(e.value.$1, e.value.$2)),
              selected: selected.contains(e.key),
              onSelected: (on) {
                on ? selected.add(e.key) : selected.remove(e.key);
                onChanged();
              },
            ),
        ],
      );
}

/// Single optional choice; tapping the selected chip clears it.
class OneOf extends StatelessWidget {
  const OneOf(
      {super.key,
      required this.labels,
      required this.value,
      required this.onChanged});
  final List<String> labels;
  final int? value;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) => Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          for (var i = 0; i < labels.length; i++)
            ChoiceChip(
              label: Text(labels[i]),
              selected: value == i,
              onSelected: (on) => onChanged(on ? i : null),
            ),
        ],
      );
}

/// A number the user may leave unknown.
class OptionalNumber extends StatelessWidget {
  const OptionalNumber(
      {super.key,
      required this.value,
      required this.min,
      required this.max,
      required this.initial,
      required this.onChanged,
      this.step = 1});
  final num? value;
  final num min, max, initial, step;
  final ValueChanged<num?> onChanged;

  @override
  Widget build(BuildContext context) {
    final v = value;
    return Row(
      children: [
        IconButton.filledTonal(
          onPressed: () =>
              onChanged(v == null ? initial : (v - step).clamp(min, max)),
          icon: const Icon(Icons.remove),
        ),
        Expanded(
          child: Text(
            v == null ? context.t('غير محدد', 'Not set') : '$v',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        IconButton.filledTonal(
          onPressed: () =>
              onChanged(v == null ? initial : (v + step).clamp(min, max)),
          icon: const Icon(Icons.add),
        ),
        IconButton(
          tooltip: context.t('مسح', 'Clear'),
          onPressed: v == null ? null : () => onChanged(null),
          icon: const Icon(Icons.close),
        ),
      ],
    );
  }
}
