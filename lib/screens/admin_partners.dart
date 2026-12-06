import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../store.dart';
import '../widgets.dart';

/// Partner restaurants: who they are, whether they are open for orders,
/// and how much we owe them.
class AdminPartnersScreen extends StatelessWidget {
  const AdminPartnersScreen({super.key});

  Future<void> _add(BuildContext context) async {
    final s = context.read<AppStore>();
    final v = await askFields(
      context,
      title: 'New partner restaurant',
      labels: const ['Name', 'Phone / WhatsApp', 'Address'],
    );
    if (v != null && v[0].isNotEmpty) s.addRestaurant(v[0], v[1], v[2]);
  }

  Future<void> _edit(BuildContext context, Restaurant r) async {
    final s = context.read<AppStore>();
    final v = await askFields(
      context,
      title: 'Edit restaurant',
      labels: const ['Name', 'Phone / WhatsApp', 'Address'],
      initial: [r.name, r.phone, r.address],
    );
    if (v != null && v[0].isNotEmpty) s.editRestaurant(r, v[0], v[1], v[2]);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppStore>();
    final theme = Theme.of(context);
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _add(context),
        icon: const Icon(Icons.add),
        label: const Text('Add partner'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
        children: [
          for (final r in s.restaurants)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text(r.name, style: theme.textTheme.titleMedium)),
                        Switch(
                          value: r.active,
                          onChanged: (v) => s.setRestaurantActive(r, v),
                        ),
                        IconButton(
                          tooltip: 'Edit',
                          onPressed: () => _edit(context, r),
                          icon: const Icon(Icons.edit),
                        ),
                      ],
                    ),
                    if (r.phone.isNotEmpty) Text('Phone: ${r.phone}'),
                    if (r.address.isNotEmpty) Text(r.address),
                    const SizedBox(height: 4),
                    Text(
                      '${s.dishCountOf(r.id)} dishes - '
                      'cooked for delivered orders: ${money(s.deliveredCost(r.id))} - '
                      'paid: ${money(r.paid)}',
                      style: theme.textTheme.bodySmall,
                    ),
                    if (!r.active)
                      Text(
                        'Switched off: its dishes are hidden from customers.',
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Text(
                          'To pay: ${money(s.owed(r))}',
                          style: theme.textTheme.titleSmall,
                        ),
                        const Spacer(),
                        if (s.owed(r) > 0)
                          OutlinedButton(
                            onPressed: () => s.payRestaurant(r),
                            child: const Text('Mark as paid'),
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
