import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'models.dart';
import 'store.dart';

/// "+ / -" buttons for a dish. Steps by 0.5 for dishes sold per kg.
class QtyStepper extends StatelessWidget {
  const QtyStepper({super.key, required this.dish});

  final Dish dish;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppStore>();
    final q = s.qtyOf(dish.id);
    final step = s.stepFor(dish);
    if (q == 0) {
      return FilledButton.tonal(
        onPressed: () => s.setQty(dish, step),
        child: const Text('Add'),
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton.outlined(
          onPressed: () => s.setQty(dish, q - step),
          icon: const Icon(Icons.remove),
        ),
        SizedBox(
          width: 52,
          child: Text(
            dish.unit == 'kg' ? '${qtyText(q)} kg' : qtyText(q),
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        IconButton.filled(
          onPressed: () => s.setQty(dish, q + step),
          icon: const Icon(Icons.add),
        ),
      ],
    );
  }
}

/// One dish on the customer menu. Shows NO restaurant name on purpose.
class DishTile extends StatelessWidget {
  const DishTile({super.key, required this.dish});

  final Dish dish;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppStore>();
    final theme = Theme.of(context);
    final pct = s.dealPercent(dish);
    final price = s.effectivePrice(dish);
    final unit = dish.unit == 'kg' ? ' / kg' : '';
    final imgUrl = dish.imageUrl;
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (imgUrl != null)
            Image.network(
              imgUrl,
              height: 160,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              loadingBuilder: (ctx, child, progress) {
                if (progress == null) return child;
                return Container(
                  height: 160,
                  color: Theme.of(ctx).colorScheme.surfaceContainerHighest,
                  child: Center(
                    child: CircularProgressIndicator(
                      value: progress.expectedTotalBytes != null
                          ? progress.cumulativeBytesLoaded /
                              progress.expectedTotalBytes!
                          : null,
                      strokeWidth: 2,
                    ),
                  ),
                );
              },
            ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(dish.name, style: theme.textTheme.titleMedium),
                      const SizedBox(height: 2),
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        children: [
                          Text(
                            '${money(price)}$unit',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                          if (pct > 0)
                            Text(
                              money(dish.price),
                              style: theme.textTheme.bodySmall?.copyWith(
                                decoration: TextDecoration.lineThrough,
                              ),
                            ),
                          if (pct > 0)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.tertiaryContainer,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                '${qtyText(pct)}% off',
                                style: theme.textTheme.labelSmall,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                QtyStepper(dish: dish),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.status});

  final OrderStatus status;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    Color bg;
    switch (status) {
      case OrderStatus.placed:
        bg = cs.secondaryContainer;
      case OrderStatus.accepted:
      case OrderStatus.preparing:
        bg = cs.tertiaryContainer;
      case OrderStatus.onTheWay:
        bg = cs.primaryContainer;
      case OrderStatus.delivered:
        bg = Colors.green.shade200;
      case OrderStatus.cancelled:
        bg = cs.errorContainer;
    }
    return Chip(
      label: Text(status.label),
      backgroundColor: bg,
      visualDensity: VisualDensity.compact,
      side: BorderSide.none,
    );
  }
}

/// A drop-down with a floating label (works on every Flutter version).
class LabeledDropdown<T> extends StatelessWidget {
  const LabeledDropdown({
    super.key,
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final String label;
  final T? value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) {
    return InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          isExpanded: true,
          value: value,
          items: items,
          onChanged: onChanged,
        ),
      ),
    );
  }
}

/// "Label ........ value" row used in totals.
Widget summaryRow(BuildContext context, String a, String b, {bool bold = false}) {
  final t = Theme.of(context).textTheme;
  final st = bold ? t.titleMedium : t.bodyMedium;
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(child: Text(a, style: st)),
        const SizedBox(width: 8),
        Text(b, style: st),
      ],
    ),
  );
}

/// Small pop-up asking for a few text values. Returns null if cancelled.
Future<List<String>?> askFields(
  BuildContext context, {
  required String title,
  required List<String> labels,
  List<String>? initial,
}) {
  final ctls = <TextEditingController>[
    for (var i = 0; i < labels.length; i++)
      TextEditingController(text: (initial != null && i < initial.length) ? initial[i] : ''),
  ];
  return showDialog<List<String>>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < labels.length; i++)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: TextField(
                  controller: ctls[i],
                  decoration: InputDecoration(
                    labelText: labels[i],
                    border: const OutlineInputBorder(),
                  ),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, [for (final c in ctls) c.text.trim()]),
          child: const Text('Save'),
        ),
      ],
    ),
  );
}

void toast(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}
