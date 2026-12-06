import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'models.dart';
import 'screens/role_gate.dart';
import 'store.dart';

void main() {
  runApp(
    ChangeNotifierProvider<AppStore>(
      create: (_) => AppStore.seeded(),
      child: const MadinahMealsApp(),
    ),
  );
}

class MadinahMealsApp extends StatelessWidget {
  const MadinahMealsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: kBrand,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF2F6B3F),
      ),
      home: const RoleGate(),
    );
  }
}
