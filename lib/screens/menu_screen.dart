import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../store.dart';
import '../widgets.dart';

/// The customer menu. It shows dishes, prices and deals only,
/// never which restaurant cooks them.
class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key});

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  String? _cat; // null = all categories

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppStore>();
    final theme = Theme.of(context);
    final deals = s.deals.where((d) => d.active).toList();
    final children = <Widget>[];

    children.add(Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(
        'Hot meals, delivered to your hotel or near Masjid an-Nabawi',
        style: theme.textTheme.titleLarge,
      ),
    ));

    if (s.settings.loyaltyEvery > 0) {
      final left = s.ordersBeforeReward();
      final pct = qtyText(s.settings.loyaltyPercent);
      children.add(Card(
        color: theme.colorScheme.secondaryContainer,
        margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
        child: ListTile(
          leading: const Icon(Icons.card_giftcard),
          title: Text(left == 0
              ? 'Your next order is $pct% off!'
              : 'Place $left more order${left == 1 ? '' : 's'}, then your next one is $pct% off'),
        ),
      ));
    }

    if (deals.isNotEmpty) {
      children.add(SizedBox(
        height: 48,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          children: [
            for (final d in deals)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Chip(
                  avatar: const Icon(Icons.local_offer, size: 16),
                  label: Text(s.dealLabel(d)),
                ),
              ),
          ],
        ),
      ));
    }

    children.add(SizedBox(
      height: 52,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: const Text('All'),
              selected: _cat == null,
              onSelected: (_) => setState(() => _cat = null),
            ),
          ),
          for (final c in s.categories)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(c.name),
                selected: _cat == c.id,
                onSelected: (_) => setState(() => _cat = c.id),
              ),
            ),
        ],
      ),
    ));

    for (final c in s.categories) {
      if (_cat != null && _cat != c.id) continue;
      final items = s.dishes.where((d) => d.categoryId == c.id && s.isOrderable(d)).toList();
      if (items.isEmpty) continue;
      children.add(Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
        child: Text(
          c.name,
          style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.primary),
        ),
      ));
      for (final d in items) {
        children.add(DishTile(dish: d));
      }
    }

    return ListView(padding: const EdgeInsets.only(bottom: 24), children: children);
  }
}
