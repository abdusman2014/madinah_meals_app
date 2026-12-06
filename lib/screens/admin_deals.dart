import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../store.dart';
import '../widgets.dart';

/// Discounts on one dish or on a whole category (for example 20% off a dish).
/// The best single deal applies to each dish; deals do not stack.
class AdminDealsScreen extends StatelessWidget {
  const AdminDealsScreen({super.key});

  Future<void> _add(BuildContext context) async {
    final s = context.read<AppStore>();
    final result = await showDialog<Deal>(
      context: context,
      builder: (_) => const DealEditor(),
    );
    if (result != null) s.upsertDeal(result);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppStore>();
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        onPressed: () => _add(context),
        icon: const Icon(Icons.add),
        label: const Text('New deal'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
        children: [
          if (s.deals.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text('No deals yet. Tap "New deal".', textAlign: TextAlign.center),
            ),
          for (final d in s.deals)
            Card(
              child: ListTile(
                leading: const Icon(Icons.local_offer),
                title: Text(s.dealLabel(d)),
                subtitle: Text(
                  '${d.target == DealTarget.dish ? 'On one dish' : 'On a whole category'}'
                  ' - ${d.active ? 'Active' : 'Paused'}',
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Switch(value: d.active, onChanged: (v) => s.setDealActive(d, v)),
                    IconButton(
                      tooltip: 'Delete',
                      onPressed: () => s.deleteDeal(d),
                      icon: const Icon(Icons.delete_outline),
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

class DealEditor extends StatefulWidget {
  const DealEditor({super.key});

  @override
  State<DealEditor> createState() => _DealEditorState();
}

class _DealEditorState extends State<DealEditor> {
  DealTarget _target = DealTarget.dish;
  String? _targetId;
  final _percent = TextEditingController(text: '20');
  String? _error;

  @override
  void dispose() {
    _percent.dispose();
    super.dispose();
  }

  void _save() {
    final p = double.tryParse(_percent.text.trim());
    if (_targetId == null || p == null || p <= 0 || p > 100) {
      setState(() => _error = 'Choose what the deal is for and a percent between 1 and 100.');
      return;
    }
    final s = context.read<AppStore>();
    Navigator.pop(
      context,
      Deal(id: s.newId('deal'), target: _target, targetId: _targetId!, percent: p),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppStore>();
    return AlertDialog(
      title: const Text('New deal'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SegmentedButton<DealTarget>(
              segments: const <ButtonSegment<DealTarget>>[
                ButtonSegment<DealTarget>(value: DealTarget.dish, label: Text('One dish')),
                ButtonSegment<DealTarget>(value: DealTarget.category, label: Text('Category')),
              ],
              selected: {_target},
              onSelectionChanged: (v) => setState(() {
                _target = v.first;
                _targetId = null;
              }),
            ),
            const SizedBox(height: 12),
            LabeledDropdown<String>(
              label: _target == DealTarget.dish ? 'Dish' : 'Category',
              value: _targetId,
              items: _target == DealTarget.dish
                  ? [
                      for (final d in s.dishes)
                        DropdownMenuItem<String>(value: d.id, child: Text(d.name)),
                    ]
                  : [
                      for (final c in s.categories)
                        DropdownMenuItem<String>(value: c.id, child: Text(c.name)),
                    ],
              onChanged: (v) => setState(() => _targetId = v),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _percent,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Percent off',
                suffixText: '%',
                border: OutlineInputBorder(),
              ),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(onPressed: _save, child: const Text('Create')),
      ],
    );
  }
}
