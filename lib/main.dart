import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'core/theme.dart';
import 'features/auth/auth.dart';
import 'features/products/products.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: const FirebaseOptions(
      apiKey: String.fromEnvironment('API_KEY'),
      appId: String.fromEnvironment('APP_ID'),
      messagingSenderId: String.fromEnvironment('SENDER_ID'),
      projectId: String.fromEnvironment('PROJECT_ID'),
      authDomain: '${String.fromEnvironment('PROJECT_ID')}.firebaseapp.com',
    ),
  );
  try {
    final list = await FirebaseFirestore.instance.doc('categories/list').get();
    if (list.exists) categories = List<String>.from(list['names']);
  } catch (e) {
    debugPrint('$e');
  }
  runApp(MaterialApp(
    title: 'سُترة',
    debugShowCheckedModeBanner: false,
    theme: appTheme(Brightness.light),
    darkTheme: appTheme(Brightness.dark),
    locale: const Locale('ar'),
    supportedLocales: const [Locale('ar')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    home: const AuthGate(),
  ));
}
