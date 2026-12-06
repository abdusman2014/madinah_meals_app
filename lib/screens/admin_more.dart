import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../store.dart';
import '../widgets.dart';

/// Loyalty and delivery settings, riders, and the customer list.
class AdminMoreScreen extends StatefulWidget {
  const AdminMoreScreen({super.key});

  @override
  State<AdminMoreScreen> createState() => _AdminMoreScreenState();
}

class _AdminMoreScreenState extends State<AdminMoreScreen> {
  late final TextEditingController _every;
  late final TextEditingController _percent;
  late final TextEditingController _cap;
  late final TextEditingController _fee;
  late final TextEditingController _free;

  @override
  void initState() {
    super.initState();
    final st = context.read<AppStore>().settings;
    _every = TextEditingController(text: '${st.loyaltyEvery}');
    _percent = TextEditingController(text: numText(st.loyaltyPercent));
    _cap = TextEditingController(text: numText(st.loyaltyCap));
    _fee = TextEditingController(text: numText(st.deliveryFee));
    _free = TextEditingController(text: numText(st.freeDeliveryOver));
  }

  @override
  void dispose() {
    _every.dispose();
    _percent.dispose();
    _cap.dispose();
    _fee.dispose();
    _free.dispose();
    super.dispose();
  }

  void _save() {
    final s = context.read<AppStore>();
    final old = s.settings;
    s.updateSettings(Settings(
      loyaltyEvery: int.tryParse(_every.text.trim()) ?? old.loyaltyEvery,
      loyaltyPercent: double.tryParse(_percent.text.trim()) ?? old.loyaltyPercent,
      loyaltyCap: double.tryParse(_cap.text.trim()) ?? old.loyaltyCap,
      deliveryFee: double.tryParse(_fee.text.trim()) ?? old.deliveryFee,
      freeDeliveryOver: double.tryParse(_free.text.trim()) ?? old.freeDeliveryOver,
    ));
    toast(context, 'Settings saved.');
  }

  Widget _field(TextEditingController c, String label, {String? suffix}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextField(
        controller: c,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(
          labelText: label,
          suffixText: suffix,
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppStore>();
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Text('Loyalty and delivery', style: theme.textTheme.titleLarge),
        const SizedBox(height: 8),
        _field(_every, 'Every Nth order gets the reward (0 = off)'),
        _field(_percent, 'Reward discount', suffix: '%'),
        _field(_cap, 'Maximum reward per order (0 = no limit)', suffix: 'SAR'),
        _field(_fee, 'Delivery fee', suffix: 'SAR'),
        _field(_free, 'Free delivery above (0 = never)', suffix: 'SAR'),
        FilledButton(onPressed: _save, child: const Text('Save settings')),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(child: Text('Riders', style: theme.textTheme.titleLarge)),
            TextButton.icon(
              onPressed: () async {
                final v = await askFields(
                  context,
                  title: 'New rider',
                  labels: const ['Name', 'Phone'],
                );
                if (v != null && v[0].isNotEmpty) s.addRider(v[0], v[1]);
              },
              icon: const Icon(Icons.add),
              label: const Text('Add'),
            ),
          ],
        ),
        for (final r in s.riders)
          ListTile(
            leading: const Icon(Icons.two_wheeler),
            title: Text(r.name),
            subtitle: r.phone.isEmpty ? null : Text(r.phone),
          ),
        const SizedBox(height: 24),
        Text('Customers', style: theme.textTheme.titleLarge),
        if (s.customers.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text('No customers yet.'),
          ),
        for (final c in s.customers)
          ListTile(
            leading: const Icon(Icons.person),
            title: Text(c.name),
            subtitle: Text(
              '${c.phone} - ${s.ordersCount(c.id)} orders - spent ${money(s.spent(c.id))}',
            ),
          ),
        const SizedBox(height: 24),
      ],
    );
  }
}
