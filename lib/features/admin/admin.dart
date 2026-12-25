import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../auth/auth.dart';
import '../chat/chat.dart';
import '../products/products.dart';

Future<String?> ask(BuildContext context, String title) {
  final input = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (c) => AlertDialog(title: Text(title), content: TextField(controller: input), actions: [
      TextButton(onPressed: () => Navigator.pop(c), child: const Text('إلغاء')),
      TextButton(onPressed: () => Navigator.pop(c, input.text.trim()), child: const Text('تأكيد')),
    ]),
  );
}

Future<void> setStatus(String id, String status, [String reason = '']) async {
  final list = await db.collection('products').where('storeId', isEqualTo: id).get();
  for (var i = 0; i < list.docs.length; i += 400) {
    final batch = db.batch();
    for (final p in list.docs.skip(i).take(400)) {
      batch.update(p.reference, {'storeActive': status == 'approved'});
    }
    await batch.commit();
  }
  await db.doc('stores/$id').update({'status': status, 'rejectReason': reason});
  const text = {'approved': 'تم اعتماد متجرك', 'rejected': 'رُفض طلب متجرك', 'suspended': 'أُوقف متجرك مؤقتاً'};
  await db.collection('shop_users/$id/notifications').add({'title': text[status], 'body': reason, 'createdAt': FieldValue.serverTimestamp()});
}

Future<void> deleteProduct(DocumentReference ref) async {
  final batch = db.batch();
  for (var i = 0; i < 5; i++) {
    batch.delete(ref.collection('images').doc('$i'));
  }
  batch.delete(ref);
  await batch.commit();
}

class AdminHome extends StatelessWidget {
  const AdminHome({super.key});

  Widget list(String name, Widget Function(BuildContext, QueryDocumentSnapshot<Map<String, dynamic>>) row) => StreamBuilder(
        stream: db.collection(name).limit(100).snapshots(),
        builder: (context, s) {
          if (s.hasError) return const Center(child: Text('تعذر التحميل.'));
          return ListView(children: [for (final d in s.data?.docs ?? <QueryDocumentSnapshot<Map<String, dynamic>>>[]) row(context, d)]);
        },
      );

  Widget menu(BuildContext context, Map<String, Future<void> Function()> actions) => PopupMenuButton<String>(
        itemBuilder: (_) => [for (final k in actions.keys) PopupMenuItem(value: k, child: Text(k))],
        onSelected: (k) => guard(context, actions[k]!),
      );

  Future<List<String>> stats() async {
    final now = DateTime.now();
    Future<int?> n(Query q) async => (await q.count().get()).count;
    final out = <String>[
      'المستخدمون: ${await n(db.collection('shop_users'))}',
      'المتاجر: ${await n(db.collection('stores'))}',
      'المعتمدة: ${await n(db.collection('stores').where('status', isEqualTo: 'approved'))}',
      'المعلقة: ${await n(db.collection('stores').where('status', isEqualTo: 'pending'))}',
      'المنتجات: ${await n(db.collection('products'))}',
    ];
    for (final (label, from) in [('اليوم', DateTime(now.year, now.month, now.day)), ('هذا الشهر', DateTime(now.year, now.month))]) {
      out.add('$label: ${await n(db.collection('shop_users').where('createdAt', isGreaterThanOrEqualTo: from))} مستخدم، ${await n(db.collection('products').where('createdAt', isGreaterThanOrEqualTo: from))} منتج');
    }
    return out;
  }

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 5,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('لوحة الإدارة'),
            actions: [
              IconButton(tooltip: 'الرسائل', icon: const Icon(Icons.chat), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ChatsPage()))),
              signOutButton,
            ],
            bottom: const TabBar(isScrollable: true, tabs: [Tab(text: 'إحصاءات'), Tab(text: 'المتاجر'), Tab(text: 'المنتجات'), Tab(text: 'المستخدمون'), Tab(text: 'أدوات')]),
          ),
          body: TabBarView(children: [
            FutureBuilder(
              future: stats(),
              builder: (context, s) => ListView(children: [
                if (s.hasError) const ListTile(title: Text('تعذر حساب الإحصاءات.')),
                for (final line in s.data ?? <String>[]) ListTile(title: Text(line)),
              ]),
            ),
            list('stores', (context, d) {
              final m = d.data();
              return ListTile(
                title: Text('${m['name']} (${m['status']})'),
                subtitle: Text('${m['city']}\n${m['description']}\nواتساب: ${m['whatsapp']}'),
                trailing: menu(context, {
                  'قبول / تفعيل': () => setStatus(d.id, 'approved'),
                  'رفض': () async {
                    final reason = await ask(context, 'سبب الرفض');
                    if (reason != null && reason.isNotEmpty) await setStatus(d.id, 'rejected', reason);
                  },
                  'إيقاف': () => setStatus(d.id, 'suspended'),
                  'حذف': () async {
                    if (await ask(context, 'تأكيد حذف المتجر ومنتجاته') == null) return;
                    final items = await db.collection('products').where('storeId', isEqualTo: d.id).get();
                    for (final p in items.docs) {
                      await deleteProduct(p.reference);
                    }
                    await d.reference.delete();
                  },
                  'مراسلة المالك': () => startChat(context, d.id, m['name']),
                }),
              );
            }),
            list('products', (context, d) => ListTile(
                  title: Text('${d['name']}${d['hidden'] ? ' (مخفي)' : ''}'),
                  subtitle: Text('${d['storeName']}\n${d['description']}'),
                  trailing: menu(context, {
                    'إخفاء / إظهار': () => d.reference.update({'hidden': !d['hidden']}),
                    'حذف': () => deleteProduct(d.reference),
                  }),
                )),
            list('shop_users', (context, d) => ListTile(
                  title: Text('${d['email']}'),
                  subtitle: Text('${d['role']} · ${d['status']}'),
                  trailing: menu(context, {'إيقاف / تفعيل': () => d.reference.update({'status': d['status'] == 'active' ? 'suspended' : 'active'})}),
                )),
            ListView(padding: const EdgeInsets.all(16), children: [
              FilledButton(
                onPressed: () => guard(context, () async {
                  final body = await ask(context, 'نص الإعلان');
                  if (body != null && body.isNotEmpty) await db.collection('announcements').add({'title': 'إعلان من الإدارة', 'body': body, 'createdAt': FieldValue.serverTimestamp()});
                }),
                child: const Text('إرسال إعلان للجميع'),
              ),
              OutlinedButton(
                onPressed: () => guard(context, () async {
                  final text = await ask(context, 'قسم جديد، أو اسم قسم موجود لحذفه');
                  if (text == null || text.isEmpty) return;
                  final next = [...categories];
                  if (!next.remove(text)) next.add(text);
                  if (next.isEmpty) return;
                  await db.doc('categories/list').set({'names': next});
                  categories = next;
                }),
                child: const Text('إضافة أو حذف قسم'),
              ),
            ]),
          ]),
        ),
      );
}
