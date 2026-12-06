import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../store.dart';
import 'admin_deals.dart';
import 'admin_menu.dart';
import 'admin_more.dart';
import 'admin_orders.dart';
import 'admin_partners.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _tab = 0;
  static const _titles = ['Orders', 'Menu', 'Deals', 'Partners', 'More'];

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppStore>();
    final fresh = s.orders.where((o) => o.status == OrderStatus.placed).length;
    return Scaffold(
      appBar: AppBar(
        title: Text('Admin - ${_titles[_tab]}'),
        actions: [
          IconButton(
            tooltip: 'Log out',
            onPressed: s.logout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: IndexedStack(
        index: _tab,
        children: const [
          AdminOrdersScreen(),
          AdminMenuScreen(),
          AdminDealsScreen(),
          AdminPartnersScreen(),
          AdminMoreScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: [
          NavigationDestination(
            icon: Badge.count(
              count: fresh,
              isLabelVisible: fresh > 0,
              child: const Icon(Icons.receipt_long),
            ),
            label: 'Orders',
          ),
          const NavigationDestination(icon: Icon(Icons.restaurant_menu), label: 'Menu'),
          const NavigationDestination(icon: Icon(Icons.local_offer), label: 'Deals'),
          const NavigationDestination(icon: Icon(Icons.storefront), label: 'Partners'),
          const NavigationDestination(icon: Icon(Icons.more_horiz), label: 'More'),
        ],
      ),
    );
  }
}
