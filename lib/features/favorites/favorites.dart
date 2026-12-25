import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../products/feed.dart';

CollectionReference<Map<String, dynamic>> favorites() =>
    FirebaseFirestore.instance.collection('shop_users/${FirebaseAuth.instance.currentUser!.uid}/favorites');

class FavoriteButton extends StatelessWidget {
  const FavoriteButton({super.key, required this.type, required this.id});
  final String type, id;
  @override
  Widget build(BuildContext context) => StreamBuilder(
        stream: favorites().doc(id).snapshots(),
        builder: (context, s) {
          final saved = s.data?.exists ?? false;
          return IconButton(
            tooltip: saved ? 'إزالة من المفضلة' : 'إضافة للمفضلة',
            icon: Icon(saved ? Icons.favorite : Icons.favorite_border),
            onPressed: () => guard(context, () => saved ? favorites().doc(id).delete() : favorites().doc(id).set({'type': type})),
          );
        },
      );
}

class FavoritesPage extends StatelessWidget {
  const FavoritesPage({super.key});
  @override
  Widget build(BuildContext context) => StreamBuilder(
        stream: favorites().snapshots(),
        builder: (context, s) => page('المفضلة', [
          if (s.hasError) const Text('تعذر تحميل المفضلة.'),
          if (s.data?.docs.isEmpty ?? false) const Text('اضغط القلب على منتج أو متجر لحفظه هنا.'),
          for (final f in s.data?.docs ?? []) FavoriteTile(key: ValueKey(f.id), type: f['type'], id: f.id),
        ]),
      );
}

class FavoriteTile extends StatelessWidget {
  const FavoriteTile({super.key, required this.type, required this.id});
  final String type, id;
  @override
  Widget build(BuildContext context) => FutureBuilder(
        future: FirebaseFirestore.instance.doc('${type}s/$id').get(),
        builder: (context, s) {
          final d = s.data?.data();
          return ListTile(
            title: Text(d?['name'] ?? (s.hasError || s.hasData ? 'لم يعد متاحاً' : '…')),
            trailing: FavoriteButton(type: type, id: id),
            onTap: d == null ? null : () => openPage(context, type == 'store' ? Feed(storeId: id) : ProductPage(id: id, data: d)),
          );
        },
      );
}
