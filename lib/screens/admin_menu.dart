import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../store.dart';
import '../widgets.dart';

/// Add, edit, remove dishes. Each dish is linked to the restaurant that
/// cooks it. Customers never see that link.
class AdminMenuScreen extends StatelessWidget {
  const AdminMenuScreen({super.key});

  Future<void> _edit(BuildContext context, Dish? existing) async {
    final s = context.read<AppStore>();
    final result = await showDialog<Dish>(
      context: context,
      builder: (_) => DishEditor(
        existing: existing,
        onDelete: existing == null ? null : () => s.deleteDish(existing),
      ),
    );
    if (result != null) s.upsertDish(result);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppStore>();
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        onPressed: () => _edit(context, null),
        icon: const Icon(Icons.add),
        label: const Text('Add dish'),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 90),
        children: [
          for (final c in s.categories)
            ExpansionTile(
              title: Text('${c.name} (${s.dishes.where((d) => d.categoryId == c.id).length})'),
              children: [
                for (final d in s.dishes.where((d) => d.categoryId == c.id))
                  ListTile(
                    onTap: () => _edit(context, d),
                    title: Text(d.name),
                    subtitle: Text(
                      '${money(d.price)}${d.unit == 'kg' ? ' / kg' : ''}'
                      ' - cost ${money(d.cost)}'
                      ' - ${s.restaurantName(d.restaurantId)}',
                    ),
                    trailing: Switch(
                      value: d.available,
                      onChanged: (v) => s.setAvailable(d, v),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class DishEditor extends StatefulWidget {
  const DishEditor({super.key, this.existing, this.onDelete});

  final Dish? existing;
  final VoidCallback? onDelete;

  @override
  State<DishEditor> createState() => _DishEditorState();
}

class _DishEditorState extends State<DishEditor> {
  late final TextEditingController _name;
  late final TextEditingController _price;
  late final TextEditingController _cost;
  late String _cat;
  late String _rest;
  late bool _kg;
  String? _error;

  @override
  void initState() {
    super.initState();
    final s = context.read<AppStore>();
    final d = widget.existing;
    _name = TextEditingController(text: d?.name ?? '');
    _price = TextEditingController(text: d == null ? '' : numText(d.price));
    _cost = TextEditingController(text: d == null ? '' : numText(d.cost));
    _cat = d?.categoryId ?? s.categories.first.id;
    _rest = d?.restaurantId ?? s.restaurants.first.id;
    _kg = d?.unit == 'kg';
  }

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    _cost.dispose();
    super.dispose();
  }

  void _save() {
    final name = _name.text.trim();
    final price = double.tryParse(_price.text.trim());
    final cost = double.tryParse(_cost.text.trim()) ?? 0;
    if (name.isEmpty || price == null || price <= 0) {
      setState(() => _error = 'Enter a name and a valid price.');
      return;
    }
    final s = context.read<AppStore>();
    Navigator.pop(
      context,
      Dish(
        id: widget.existing?.id ?? s.newId('d'),
        name: name,
        categoryId: _cat,
        restaurantId: _rest,
        price: price,
        cost: cost,
        unit: _kg ? 'kg' : '',
        available: widget.existing?.available ?? true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppStore>();
    const numKeys = TextInputType.numberWithOptions(decimal: true);
    return AlertDialog(
      title: Text(widget.existing == null ? 'Add dish' : 'Edit dish'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 4),
            TextField(
              controller: _name,
              decoration: const InputDecoration(
                labelText: 'Dish name',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _price,
                    keyboardType: numKeys,
                    decoration: const InputDecoration(
                      labelText: 'Customer price',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _cost,
                    keyboardType: numKeys,
                    decoration: const InputDecoration(
                      labelText: 'Our cost',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Sold per kg'),
              value: _kg,
              onChanged: (v) => setState(() => _kg = v),
            ),
            LabeledDropdown<String>(
              label: 'Category',
              value: _cat,
              items: [
                for (final c in s.categories)
                  DropdownMenuItem<String>(value: c.id, child: Text(c.name)),
              ],
              onChanged: (v) => setState(() => _cat = v ?? _cat),
            ),
            const SizedBox(height: 12),
            LabeledDropdown<String>(
              label: 'Cooked by (hidden from customers)',
              value: _rest,
              items: [
                for (final r in s.restaurants)
                  DropdownMenuItem<String>(value: r.id, child: Text(r.name)),
              ],
              onChanged: (v) => setState(() => _rest = v ?? _rest),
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
        if (widget.existing != null && widget.onDelete != null)
          TextButton(
            onPressed: () {
              widget.onDelete!();
              Navigator.pop(context);
            },
            child: Text(
              'Delete',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(onPressed: _save, child: const Text('Save')),
      ],
    );
  }
}
