import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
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
  String? _existingImageUrl;
  XFile? _pickedImage;
  bool _saving = false;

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
    _existingImageUrl = d?.imageUrl;
  }

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    _cost.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (picked != null) setState(() => _pickedImage = picked);
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    final price = double.tryParse(_price.text.trim());
    final cost = double.tryParse(_cost.text.trim()) ?? 0;
    if (name.isEmpty || price == null || price <= 0) {
      setState(() => _error = 'Enter a name and a valid price.');
      return;
    }
    setState(() => _saving = true);
    final dishId = widget.existing?.id ?? newId();
    final store = context.read<AppStore>();
    String? imageUrl = _existingImageUrl;
    if (_pickedImage != null) {
      try {
        final bytes = await _pickedImage!.readAsBytes();
        imageUrl = await store.uploadDishImage(dishId, bytes);
      } catch (e) {
        setState(() {
          _error = 'Image upload failed: $e';
          _saving = false;
        });
        return;
      }
    }
    if (!mounted) return;
    Navigator.pop(
      context,
      Dish(
        id: dishId,
        name: name,
        categoryId: _cat,
        restaurantId: _rest,
        price: price,
        cost: cost,
        unit: _kg ? 'kg' : '',
        available: widget.existing?.available ?? true,
        imageUrl: imageUrl,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppStore>();
    const numKeys = TextInputType.numberWithOptions(decimal: true);
    final hasImage = _pickedImage != null || _existingImageUrl != null;
    return AlertDialog(
      title: Text(widget.existing == null ? 'Add dish' : 'Edit dish'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 4),
            // Image picker area
            GestureDetector(
              onTap: _saving ? null : _pickImage,
              child: Container(
                height: 140,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                ),
                clipBehavior: Clip.antiAlias,
                child: _pickedImage != null
                    ? FutureBuilder<Uint8List>(
                        future: _pickedImage!.readAsBytes(),
                        builder: (_, snap) => snap.hasData
                            ? Image.memory(snap.data!, fit: BoxFit.cover)
                            : const Center(child: CircularProgressIndicator()),
                      )
                    : _existingImageUrl != null
                        ? Image.network(
                            _existingImageUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => _ImagePlaceholder(hasImage: false),
                          )
                        : _ImagePlaceholder(hasImage: hasImage),
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: _saving ? null : _pickImage,
                icon: const Icon(Icons.photo_library, size: 18),
                label: Text(hasImage ? 'Change photo' : 'Add photo'),
              ),
            ),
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
              onChanged: _saving ? null : (v) => setState(() => _kg = v),
            ),
            LabeledDropdown<String>(
              label: 'Category',
              value: _cat,
              items: [
                for (final c in s.categories)
                  DropdownMenuItem<String>(value: c.id, child: Text(c.name)),
              ],
              onChanged: (v) { if (!_saving) setState(() => _cat = v ?? _cat); },
            ),
            const SizedBox(height: 12),
            LabeledDropdown<String>(
              label: 'Cooked by (hidden from customers)',
              value: _rest,
              items: [
                for (final r in s.restaurants)
                  DropdownMenuItem<String>(value: r.id, child: Text(r.name)),
              ],
              onChanged: (v) { if (!_saving) setState(() => _rest = v ?? _rest); },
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
            onPressed: _saving ? null : () {
              widget.onDelete!();
              Navigator.pop(context);
            },
            child: Text(
              'Delete',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Save'),
        ),
      ],
    );
  }
}

class _ImagePlaceholder extends StatelessWidget {
  const _ImagePlaceholder({required this.hasImage});
  final bool hasImage;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.add_photo_alternate_outlined, size: 40, color: cs.onSurfaceVariant),
        const SizedBox(height: 6),
        Text('Tap to add a photo', style: TextStyle(color: cs.onSurfaceVariant)),
      ],
    );
  }
}
