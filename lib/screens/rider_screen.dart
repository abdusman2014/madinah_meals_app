import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../store.dart';
import '../widgets.dart';

/// The rider's job list: where to pick up, where to deliver, how much cash.
class RiderScreen extends StatelessWidget {
  const RiderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppStore>();
    final r = s.rider;
    if (r == null) {
      return const Scaffold(body: Center(child: Text('No rider selected')));
    }
    final mine = s.orders.where((o) => o.riderId == r.id).toList();
    final active = mine.where((o) => o.status.isOpen).toList();
    final cash = mine
        .where((o) => o.status == OrderStatus.delivered && o.payment == 'cash')
        .fold<double>(0, (a, o) => a + o.total);

    return Scaffold(
      appBar: AppBar(
        title: Text('Rider - ${r.name}'),
        actions: [
          IconButton(
            tooltip: 'Log out',
            onPressed: s.logout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.payments),
              title: const Text('Cash collected (delivered)'),
              trailing: Text(money(cash)),
            ),
          ),
          if (active.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text('No jobs assigned to you right now.', textAlign: TextAlign.center),
            ),
          for (final o in active) _JobCard(order: o),
        ],
      ),
    );
  }
}

class _JobCard extends StatelessWidget {
  const _JobCard({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final s = context.read<AppStore>();
    final theme = Theme.of(context);
    final o = order;
    final canPickUp = o.status == OrderStatus.accepted || o.status == OrderStatus.preparing;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text('Order #${o.number}', style: theme.textTheme.titleMedium)),
                StatusChip(status: o.status),
              ],
            ),
            const SizedBox(height: 8),
            Text('1. Pick up', style: theme.textTheme.titleSmall),
            for (final e in o.byRestaurant.entries) ...[
              Text(
                s.restaurantName(e.key),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              if ((s.restaurantById(e.key)?.address ?? '').isNotEmpty)
                Text(s.restaurantById(e.key)!.address),
              if ((s.restaurantById(e.key)?.phone ?? '').isNotEmpty)
                Text('Phone: ${s.restaurantById(e.key)!.phone}'),
              for (final l in e.value)
                Text('  ${qtyText(l.qty)}${l.unit == 'kg' ? ' kg' : ' x'} ${l.dishName}'),
              const SizedBox(height: 4),
            ],
            const SizedBox(height: 4),
            Text('2. Deliver to', style: theme.textTheme.titleSmall),
            Text(
              '${kPlaceTypes[o.placeType] ?? o.placeType}: ${o.place}'
              '${o.detail.isEmpty ? '' : ' (${o.detail})'}',
            ),
            Text('${o.customerName} - ${o.customerPhone}'),
            Text('When: ${o.timing}'),
            if (o.notes.isNotEmpty) Text('Notes: ${o.notes}'),
            const SizedBox(height: 8),
            Text(
              o.payment == 'cash'
                  ? 'Collect cash: ${money(o.total)}'
                  : 'Card on delivery: ${money(o.total)}',
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            if (o.status == OrderStatus.onTheWay)
              FilledButton.icon(
                onPressed: () => s.setStatus(o, OrderStatus.delivered),
                icon: const Icon(Icons.check_circle),
                label: const Text('Delivered'),
              )
            else if (canPickUp)
              FilledButton.icon(
                onPressed: () => s.setStatus(o, OrderStatus.onTheWay),
                icon: const Icon(Icons.two_wheeler),
                label: const Text('Picked up - on my way'),
              )
            else
              const Text('Waiting for the office to confirm this order.'),
          ],
        ),
      ),
    );
  }
}
