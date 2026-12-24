import 'package:flutter/material.dart';

ThemeData appTheme(Brightness b) => ThemeData(
      brightness: b,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF0F4C3A),
        secondary: const Color(0xFFB99B5F),
        brightness: b,
      ),
      inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder()),
    );

Widget page(String title, List<Widget> children, {List<Widget>? actions}) => Scaffold(
      appBar: AppBar(title: Text(title), actions: actions),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(padding: const EdgeInsets.all(20), children: [
            for (final c in children) Padding(padding: const EdgeInsets.only(bottom: 12), child: c),
          ]),
        ),
      ),
    );

Future<void> guard(BuildContext context, Future<void> Function() action) async {
  try {
    await action();
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('تعذر تنفيذ العملية. تحقق من البيانات والاتصال.')));
    }
    debugPrint('$e');
  }
}
