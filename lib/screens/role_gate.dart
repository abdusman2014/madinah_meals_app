import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../store.dart';
import 'admin_shell.dart';
import 'customer_shell.dart';
import 'login_screen.dart';
import 'rider_screen.dart';

/// Shows the right app for whoever is signed in.
class RoleGate extends StatelessWidget {
  const RoleGate({super.key});

  @override
  Widget build(BuildContext context) {
    final role = context.select<AppStore, Role?>((s) => s.role);
    switch (role) {
      case Role.customer:
        return const CustomerShell();
      case Role.admin:
        return const AdminShell();
      case Role.rider:
        return const RiderScreen();
      case null:
        return const LoginScreen();
    }
  }
}
