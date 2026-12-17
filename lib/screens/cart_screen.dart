import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../store.dart';
import '../widgets.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key, required this.onPlaced});

  final VoidCallback onPlaced;

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final _place = TextEditingController();
  final _detail = TextEditingController();
  final _time = TextEditingController();
  final _notes = TextEditingController();
  String _placeType = 'hotel';
  String _timing = 'asap';
  String _payment = 'cash';
  bool _placing = false;

  @override
  void dispose() {
    _place.dispose();
    _detail.dispose();
    _time.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_place.text.trim().isEmpty) {
      toast(context, 'Please tell us where to deliver.');
      return;
    }
    if (_timing == 'later' && _time.text.trim().isEmpty) {
      toast(context, 'Please enter the delivery time.');
      return;
    }
    setState(() => _placing = true);
    final s = context.read<AppStore>();
    try {
      final o = await s.placeOrder(
        placeType: _placeType,
        place: _place.text.trim(),
        detail: _detail.text.trim(),
        timing: _timing == 'asap' ? 'As soon as possible' : 'At ${_time.text.trim()}',
        payment: _payment,
        notes: _notes.text.trim(),
      );
      if (!mounted) return;
      if (o == null) return;
      _notes.clear();
      toast(context, 'Order #${o.number} placed. We will confirm shortly.');
      widget.onPlaced();
    } catch (e) {
      if (!mounted) return;
      toast(context, 'Failed to place order. Please try again.');
    } finally {
      if (mounted) setState(() => _placing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppStore>();
    final theme = Theme.of(context);
    final q = s.quote();

    if (q.lines.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Your cart is empty.\nAdd dishes from the Menu tab.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    final placeLabel = _placeType == 'hotel'
        ? 'Hotel name'
        : _placeType == 'masjid'
            ? 'Meeting point (for example gate number)'
            : 'Address or map link';
    final detailLabel = _placeType == 'hotel' ? 'Room number' : 'Landmark (optional)';

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Text('Your order', style: theme.textTheme.titleLarge),
        const SizedBox(height: 8),
        for (final l in q.lines)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l.dishName, style: theme.textTheme.titleSmall),
                        Text(
                          '${money(l.unitPrice)}${l.unit == 'kg' ? ' / kg' : ' each'}',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  if (s.dishById(l.dishId) != null) QtyStepper(dish: s.dishById(l.dishId)!),
                  SizedBox(
                    width: 78,
                    child: Text(
                      money(l.total),
                      textAlign: TextAlign.end,
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                summaryRow(context, 'Food', money(q.subtotal)),
                if (q.dealSavings > 0)
                  summaryRow(context, 'Deals already applied', '- ${money(q.dealSavings)}'),
                if (q.loyaltyDiscount > 0)
                  summaryRow(context, 'Loyalty reward', '- ${money(q.loyaltyDiscount)}'),
                summaryRow(
                  context,
                  'Delivery',
                  q.deliveryFee == 0 ? 'Free' : money(q.deliveryFee),
                ),
                const Divider(),
                summaryRow(context, 'Total', money(q.total), bold: true),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text('Delivery details', style: theme.textTheme.titleLarge),
        const SizedBox(height: 8),
        LabeledDropdown<String>(
          label: 'Deliver to',
          value: _placeType,
          items: [
            for (final e in kPlaceTypes.entries)
              DropdownMenuItem<String>(value: e.key, child: Text(e.value)),
          ],
          onChanged: (v) => setState(() => _placeType = v ?? 'hotel'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _place,
          decoration: InputDecoration(labelText: placeLabel, border: const OutlineInputBorder()),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _detail,
          decoration: InputDecoration(labelText: detailLabel, border: const OutlineInputBorder()),
        ),
        const SizedBox(height: 12),
        LabeledDropdown<String>(
          label: 'When',
          value: _timing,
          items: const [
            DropdownMenuItem<String>(value: 'asap', child: Text('As soon as possible')),
            DropdownMenuItem<String>(value: 'later', child: Text('Choose a time')),
          ],
          onChanged: (v) => setState(() => _timing = v ?? 'asap'),
        ),
        if (_timing == 'later') ...[
          const SizedBox(height: 12),
          TextField(
            controller: _time,
            decoration: const InputDecoration(
              labelText: 'Time (for example 8:30 pm)',
              border: OutlineInputBorder(),
            ),
          ),
        ],
        const SizedBox(height: 12),
        LabeledDropdown<String>(
          label: 'Payment',
          value: _payment,
          items: [
            for (final e in kPayments.entries)
              DropdownMenuItem<String>(value: e.key, child: Text(e.value)),
          ],
          onChanged: (v) => setState(() => _payment = v ?? 'cash'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _notes,
          maxLines: 2,
          decoration: const InputDecoration(
            labelText: 'Notes (spice level, allergies, ...)',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: _placing ? null : _submit,
          icon: _placing
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.check),
          label: Text('Place order - ${money(q.total)}'),
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}
