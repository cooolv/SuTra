import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:modest_market/features/auth/auth.dart';

void main() {
  testWidgets('login screen shows fields and actions', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: LoginPage()));
    expect(find.byType(TextField), findsNWidgets(2));
    expect(find.text('دخول'), findsOneWidget);
    expect(find.text('إنشاء حساب'), findsOneWidget);
  });
}
