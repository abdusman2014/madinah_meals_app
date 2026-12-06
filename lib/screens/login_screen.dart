import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../store.dart';
import '../widgets.dart';

/// Demo sign-in. One app, three roles. Real accounts (phone code for
/// customers, email and password for staff) come with the backend step.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  Role _role = Role.customer;
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _pin = TextEditingController();
  String? _riderId;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _pin.dispose();
    super.dispose();
  }

  void _go() {
    final s = context.read<AppStore>();
    switch (_role) {
      case Role.customer:
        {
          if (_name.text.trim().isEmpty || _phone.text.trim().length < 6) {
            setState(() => _error = 'Please enter your name and phone number.');
            return;
          }
          s.loginCustomer(_name.text, _phone.text);
        }
      case Role.admin:
        {
          if (!s.loginAdmin(_pin.text.trim())) {
            setState(() => _error = 'Wrong PIN.');
          }
        }
      case Role.rider:
        {
          final r = s.riderById(_riderId ?? '');
          if (r == null) {
            setState(() => _error = 'Please choose a rider.');
            return;
          }
          s.loginRider(r);
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppStore>();
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(Icons.restaurant, size: 56, color: theme.colorScheme.primary),
                  const SizedBox(height: 8),
                  Text(
                    kBrand,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Food delivery for Madinah visitors',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 24),
                  SegmentedButton<Role>(
                    segments: const <ButtonSegment<Role>>[
                      ButtonSegment<Role>(
                        value: Role.customer,
                        label: Text('Customer'),
                        icon: Icon(Icons.person),
                      ),
                      ButtonSegment<Role>(
                        value: Role.rider,
                        label: Text('Rider'),
                        icon: Icon(Icons.two_wheeler),
                      ),
                      ButtonSegment<Role>(
                        value: Role.admin,
                        label: Text('Admin'),
                        icon: Icon(Icons.admin_panel_settings),
                      ),
                    ],
                    selected: {_role},
                    onSelectionChanged: (v) => setState(() {
                      _role = v.first;
                      _error = null;
                    }),
                  ),
                  const SizedBox(height: 16),
                  if (_role == Role.customer) ...[
                    TextField(
                      controller: _name,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Your name',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _phone,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Phone / WhatsApp number',
                        hintText: '+92 ...',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                  if (_role == Role.rider)
                    LabeledDropdown<String>(
                      label: 'Who are you?',
                      value: _riderId,
                      items: [
                        for (final r in s.riders)
                          DropdownMenuItem<String>(value: r.id, child: Text(r.name)),
                      ],
                      onChanged: (v) => setState(() => _riderId = v),
                    ),
                  if (_role == Role.admin)
                    TextField(
                      controller: _pin,
                      obscureText: true,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Admin PIN (demo PIN: 1234)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
                    ),
                  const SizedBox(height: 20),
                  FilledButton(onPressed: _go, child: const Text('Continue')),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
