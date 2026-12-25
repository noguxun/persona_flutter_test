import 'package:flutter/material.dart';

import 'screens/home_screen.dart';
import 'storage/template_store.dart';

void main() {
  runApp(PersonaTemplateApp(store: TemplateStore()));
}

class PersonaTemplateApp extends StatelessWidget {
  const PersonaTemplateApp({super.key, required this.store});

  final TemplateStore store;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Persona Templates',
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      home: HomeScreen(store: store),
    );
  }
}
