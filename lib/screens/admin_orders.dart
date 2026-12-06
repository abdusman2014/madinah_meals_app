import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../store.dart';
import '../widgets.dart';

bool _isToday(DateTime d) {
  final n = DateTime.now();
  return d.year == n.year && d.month == n.month && d.day == n.day;
}

class AdminOrdersScreen extends StatelessWidget {
  const AdminOrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppStore>();
    final todays = s.orders
        .where(
          (o) => _isToday(o.createdAt) && o.status != OrderStatus.cancelled,
        )
        .toList();
    final sales = todays.fold<double>(0, (a, o) => a + o.total);

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Row(
          children: [
            Expanded(
              child: _Stat(label: 'Orders today', value: '${todays.length}'),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _Stat(label: 'Sales today', value: money(sales)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (s.orders.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'No orders yet. Place one from the Customer login to test.',
              textAlign: TextAlign.center,
            ),
          ),
        for (final o in s.orders)
          Card(
            child: ListTile(
              isThreeLine: true,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => AdminOrderDetail(orderId: o.id),
                ),
              ),
              title: Text('#${o.number} - ${o.customerName}'),
              subtitle: Text(
                '${o.lines.length} item(s) - ${money(o.total)}\n'
                'Kitchen: ${s.restaurantNamesFor(o)}',
              ),
              trailing: StatusChip(status: o.status),
            ),
          ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: t.bodySmall),
            Text(value, style: t.titleLarge),
          ],
        ),
      ),
    );
  }
}

String _restaurantMessage(Order o, List<OrderLine> lines) {
  final b = StringBuffer('New order #${o.number} ($kBrand)\n');
  for (final l in lines) {
    b.writeln(
      '- ${qtyText(l.qty)}${l.unit == 'kg' ? ' kg' : ' x'} ${l.dishName}',
    );
  }
  if (o.notes.isNotEmpty) b.writeln('Notes: ${o.notes}');
  b.write('A rider will collect it. Please confirm the preparation time.');
  return b.toString();
}

/// Full order view for the admin. This is where the secret
/// dish-to-restaurant mapping becomes visible.
class AdminOrderDetail extends StatelessWidget {
  const AdminOrderDetail({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppStore>();
    final theme = Theme.of(context);
    final o = s.orderById(orderId);
    if (o == null) {
      return const Scaffold(body: Center(child: Text('Order not found')));
    }
    final groups = o.byRestaurant;
    final margin = r2(o.total - o.costTotal);

    return Scaffold(
      appBar: AppBar(title: Text('Order #${o.number}')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Customer', style: theme.textTheme.titleMedium),
                  Text('${o.customerName} - ${o.customerPhone}'),
                  const SizedBox(height: 8),
                  Text('Delivery', style: theme.textTheme.titleMedium),
                  Text(
                    '${kPlaceTypes[o.placeType] ?? o.placeType}: ${o.place}'
                    '${o.detail.isEmpty ? '' : ' (${o.detail})'}',
                  ),
                  Text('When: ${o.timing}'),
                  Text('Payment: ${kPayments[o.payment] ?? o.payment}'),
                  if (o.notes.isNotEmpty) Text('Notes: ${o.notes}'),
                ],
              ),
            ),
          ),
          for (final e in groups.entries)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Cook at: ${s.restaurantName(e.key)}',
                      style: theme.textTheme.titleMedium,
                    ),
                    if ((s.restaurantById(e.key)?.phone ?? '').isNotEmpty)
                      Text('Phone: ${s.restaurantById(e.key)!.phone}'),
                    const SizedBox(height: 6),
                    for (final l in e.value)
                      Text(
                        '${qtyText(l.qty)}${l.unit == 'kg' ? ' kg' : ' x'} ${l.dishName}',
                      ),
                    const SizedBox(height: 6),
                    Text(
                      'We pay this kitchen: ${money(r2(e.value.fold<double>(0, (a, l) => a + l.costTotal)))}',
                      style: theme.textTheme.bodySmall,
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Clipboard.setData(
                            ClipboardData(text: _restaurantMessage(o, e.value)),
                          );
                          toast(
                            context,
                            'Message copied. Paste it into WhatsApp.',
                          );
                        },
                        icon: const Icon(Icons.copy),
                        label: const Text('Copy message for kitchen'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  summaryRow(context, 'Food (after deals)', money(o.subtotal)),
                  if (o.loyaltyDiscount > 0)
                    summaryRow(
                      context,
                      'Loyalty reward',
                      '- ${money(o.loyaltyDiscount)}',
                    ),
                  summaryRow(context, 'Delivery fee', money(o.deliveryFee)),
                  const Divider(),
                  summaryRow(
                    context,
                    'Customer pays',
                    money(o.total),
                    bold: true,
                  ),
                  summaryRow(context, 'Kitchen cost', money(o.costTotal)),
                  summaryRow(
                    context,
                    'Margin (before rider pay)',
                    money(margin),
                  ),
                ],
              ),
            ),
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Expanded(child: Text('Status')),
                      DropdownButton<OrderStatus>(
                        value: o.status,
                        items: [
                          for (final st in OrderStatus.values)
                            DropdownMenuItem<OrderStatus>(
                              value: st,
                              child: Text(st.label),
                            ),
                        ],
                        onChanged: (v) {
                          if (v != null) s.setStatus(o, v);
                        },
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      const Expanded(child: Text('Rider')),
                      DropdownButton<String?>(
                        value: o.riderId,
                        items: [
                          const DropdownMenuItem<String?>(
                            value: null,
                            child: Text('Not assigned'),
                          ),
                          for (final r in s.riders)
                            DropdownMenuItem<String?>(
                              value: r.id,
                              child: Text(r.name),
                            ),
                        ],
                        onChanged: (v) => s.assignRider(o, v),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
