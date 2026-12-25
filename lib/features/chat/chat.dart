import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/theme.dart';
import '../products/feed.dart';

final db = FirebaseFirestore.instance;
String get uid => FirebaseAuth.instance.currentUser!.uid;

Future<void> startChat(BuildContext context, String storeId, String storeName) async {
  if (storeId == uid) return;
  final ref = db.doc('conversations/${uid}_$storeId');
  if (!(await ref.get()).exists) {
    await ref.set({'participants': [uid, storeId], 'storeId': storeId, 'title': storeName, 'customerName': FirebaseAuth.instance.currentUser!.email!.split('@').first, 'lastMessage': '', 'unread': '', 'updatedAt': FieldValue.serverTimestamp()});
  }
  if (context.mounted) openPage(context, ChatPage(id: ref.id, other: storeId, title: storeName));
}

class ChatsPage extends StatelessWidget {
  const ChatsPage({super.key});
  @override
  Widget build(BuildContext context) => StreamBuilder(
        stream: db.collection('conversations').where('participants', arrayContains: uid).snapshots(),
        builder: (context, s) {
          final list = [...?s.data?.docs];
          list.sort((a, b) => ((b['updatedAt'] as Timestamp?) ?? Timestamp.now()).compareTo((a['updatedAt'] as Timestamp?) ?? Timestamp.now()));
          return page('الرسائل', [
            if (s.hasError) const Text('تعذر تحميل المحادثات.'),
            if (s.hasData && list.isEmpty) const Text('لا توجد محادثات بعد.'),
            for (final d in list)
              ListTile(
                title: Text(d['storeId'] == uid ? d['customerName'] : d['title']),
                subtitle: Text(d['lastMessage'], maxLines: 1),
                trailing: d['unread'] == uid ? const Badge(label: Text('جديد')) : null,
                onTap: () => openPage(context, ChatPage(id: d.id, other: (d['participants'] as List).firstWhere((p) => p != uid), title: d['storeId'] == uid ? d['customerName'] : d['title'])),
              ),
          ]);
        },
      );
}

class ChatPage extends StatefulWidget {
  const ChatPage({super.key, required this.id, required this.other, required this.title});
  final String id, other, title;
  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final input = TextEditingController();
  late final ref = db.doc('conversations/${widget.id}');
  late final chat = ref.snapshots();
  late final messages = ref.collection('messages').orderBy('createdAt', descending: true).limit(50).snapshots();

  Future<void> send({String text = '', Blob? image}) async {
    if (text.isEmpty && image == null) return;
    final batch = db.batch();
    batch.set(ref.collection('messages').doc(), {'senderId': uid, 'text': text, if (image != null) 'image': image, 'createdAt': FieldValue.serverTimestamp()});
    batch.update(ref, {'lastMessage': image == null ? text : 'صورة', 'unread': widget.other, 'updatedAt': FieldValue.serverTimestamp()});
    await batch.commit();
    input.clear();
  }

  Future<void> sendImage() async {
    final file = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 60, maxWidth: 800);
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (bytes.length > 200000) throw StateError('image too large');
    await send(image: Blob(bytes));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.title)),
        body: StreamBuilder(
          stream: chat,
          builder: (context, c) {
            final unread = c.data?.data()?['unread'];
            if (unread == uid) ref.update({'unread': ''}).ignore();
            return Column(children: [
              Expanded(
                child: StreamBuilder(
                  stream: messages,
                  builder: (context, s) => ListView(reverse: true, children: [
                    for (final (i, m) in (s.data?.docs ?? []).indexed)
                      ListTile(
                        tileColor: m['senderId'] == uid ? Theme.of(context).colorScheme.primaryContainer : null,
                        title: m.data()['image'] == null ? Text(m['text']) : photo(m['image'], height: 200),
                        subtitle: Text('${(m['createdAt'] as Timestamp?)?.toDate().toString().substring(0, 16) ?? '…'}${i == 0 && m['senderId'] == uid ? (unread == widget.other ? '  ✓ أُرسلت' : '  ✓✓ قُرئت') : ''}'),
                      ),
                  ]),
                ),
              ),
              SafeArea(
                child: Row(children: [
                  IconButton(tooltip: 'إرسال صورة', icon: const Icon(Icons.image), onPressed: () => guard(context, sendImage)),
                  Expanded(child: TextField(controller: input, maxLength: 1000, decoration: const InputDecoration(hintText: 'اكتب رسالة', counterText: ''))),
                  IconButton(tooltip: 'إرسال', icon: const Icon(Icons.send), onPressed: () => guard(context, () => send(text: input.text.trim()))),
                ]),
              ),
            ]);
          },
        ),
      );
}

class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});
  Widget section(Query<Map<String, dynamic>> q) => StreamBuilder(
        stream: q.orderBy('createdAt', descending: true).limit(30).snapshots(),
        builder: (context, s) => Column(children: [
          if (s.hasError) const Text('تعذر التحميل.'),
          for (final d in s.data?.docs ?? []) ListTile(leading: const Icon(Icons.notifications), title: Text(d['title']), subtitle: Text(d['body'])),
        ]),
      );
  @override
  Widget build(BuildContext context) => page('الإشعارات', [section(db.collection('shop_users/$uid/notifications')), section(db.collection('announcements'))]);
}
