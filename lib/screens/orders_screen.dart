import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../store.dart';
import '../widgets.dart';

/// The customer's own orders. Shows status, never the restaurant.
class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key, required this.onReorder});

  final VoidCallback onReorder;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppStore>();
    final theme = Theme.of(context);
    final mine = s.orders.where((o) => o.customerId == s.customer?.id).toList();

    if (mine.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('No orders yet.\nYour orders will appear here.', textAlign: TextAlign.center),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        for (final o in mine)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text('Order #${o.number}', style: theme.textTheme.titleMedium),
                      ),
                      StatusChip(status: o.status),
                    ],
                  ),
                  if (o.status != OrderStatus.cancelled) ...[
                    const SizedBox(height: 6),
                    LinearProgressIndicator(value: o.status.progress),
                  ],
                  const SizedBox(height: 8),
                  for (final l in o.lines)
                    Text('${qtyText(l.qty)}${l.unit == 'kg' ? ' kg' : ' x'} ${l.dishName}'),
                  const SizedBox(height: 8),
                  Text(
                    'To: ${kPlaceTypes[o.placeType] ?? o.placeType} - ${o.place}'
                    '${o.detail.isEmpty ? '' : ' (${o.detail})'}',
                    style: theme.textTheme.bodySmall,
                  ),
                  const Divider(),
                  if (o.loyaltyDiscount > 0)
                    summaryRow(context, 'Loyalty reward', '- ${money(o.loyaltyDiscount)}'),
                  summaryRow(context, 'Total', money(o.total), bold: true),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      if (o.status == OrderStatus.placed)
                        TextButton(
                          onPressed: () => s.setStatus(o, OrderStatus.cancelled),
                          child: const Text('Cancel order'),
                        ),
                      const Spacer(),
                      OutlinedButton.icon(
                        onPressed: () {
                          final n = s.reorder(o);
                          if (n == 0) {
                            toast(context, 'Those dishes are not available right now.');
                          } else {
                            onReorder();
                          }
                        },
                        icon: const Icon(Icons.replay),
                        label: const Text('Order again'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
