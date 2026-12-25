import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../stores/stores.dart';
import '../admin/admin.dart';

const loading = Scaffold(body: Center(child: CircularProgressIndicator()));
final signOutButton = IconButton(
    tooltip: 'تسجيل الخروج', icon: const Icon(Icons.logout), onPressed: () => FirebaseAuth.instance.signOut());

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});
  @override
  Widget build(BuildContext context) => StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, s) {
          if (s.connectionState == ConnectionState.waiting) return loading;
          final user = s.data;
          return user == null ? const LoginPage() : RoleRouter(key: ValueKey(user.uid), user: user);
        },
      );
}

class RoleRouter extends StatefulWidget {
  const RoleRouter({super.key, required this.user});
  final User user;
  @override
  State<RoleRouter> createState() => _RoleRouterState();
}

class _RoleRouterState extends State<RoleRouter> {
  late final token = widget.user.getIdTokenResult(true);
  late final profile = FirebaseFirestore.instance.doc('shop_users/${widget.user.uid}').snapshots();

  Future<void> create(String role) => FirebaseFirestore.instance.doc('shop_users/${widget.user.uid}').set({
        'name': widget.user.email!.split('@').first,
        'email': widget.user.email,
        'role': role,
        'status': 'active',
        'createdAt': FieldValue.serverTimestamp(),
      });

  @override
  Widget build(BuildContext context) => FutureBuilder(
        future: token,
        builder: (context, t) {
          if (t.hasError) return page('خطأ', const [Text('تعذر التحقق من الجلسة.')], actions: [signOutButton]);
          if (!t.hasData) return loading;
          if (t.data!.claims?['admin'] == true) return const AdminHome();
          return StreamBuilder(
            stream: profile,
            builder: (context, s) {
              if (s.hasError) return page('خطأ', const [Text('تعذر تحميل الحساب.')], actions: [signOutButton]);
              if (!s.hasData) return loading;
              final data = s.data!.data();
              if (data == null) {
                return page('اختر نوع الحساب', [
                  FilledButton(onPressed: () => guard(context, () => create('customer')), child: const Text('أنا مشترٍ')),
                  OutlinedButton(onPressed: () => guard(context, () => create('owner')), child: const Text('أنا صاحب متجر')),
                ], actions: [signOutButton]);
              }
              if (data['status'] != 'active') {
                return page('الحساب موقوف', const [Text('تواصل مع الإدارة.')], actions: [signOutButton]);
              }
              return data['role'] == 'owner' ? OwnerHome(uid: widget.user.uid) : const CustomerHome();
            },
          );
        },
      );
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final email = TextEditingController(), password = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return page('سُترة', [
      TextField(controller: email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'البريد الإلكتروني')),
      TextField(controller: password, obscureText: true, decoration: const InputDecoration(labelText: 'كلمة المرور')),
      FilledButton(
          onPressed: () => guard(context, () => FirebaseAuth.instance.signInWithEmailAndPassword(email: email.text.trim(), password: password.text)),
          child: const Text('دخول')),
      OutlinedButton(
          onPressed: () => guard(context, () => FirebaseAuth.instance.createUserWithEmailAndPassword(email: email.text.trim(), password: password.text)),
          child: const Text('إنشاء حساب')),
    ]);
  }
}
