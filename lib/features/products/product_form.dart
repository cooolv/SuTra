import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/theme.dart';
import 'products.dart';

final products = FirebaseFirestore.instance.collection('products');
const labels = {'name': 'اسم المنتج', 'description': 'الوصف', 'price': 'السعر', 'salePrice': 'السعر بعد الخصم (اختياري)', 'material': 'الخامة', 'sizes': 'المقاسات (افصل بفاصلة)', 'colors': 'الألوان (افصل بفاصلة)', 'qty': 'الكمية'};

class OwnerProducts extends StatelessWidget {
  const OwnerProducts({super.key, required this.uid, required this.storeName});
  final String uid, storeName;
  @override
  Widget build(BuildContext context) => StreamBuilder(
        stream: products.where('storeId', isEqualTo: uid).snapshots(),
        builder: (context, s) {
          if (s.hasError) return const Text('تعذر تحميل المنتجات.');
          if (!s.hasData) return const LinearProgressIndicator();
          if (s.data!.docs.isEmpty) return const Text('أضف أول منتج لمتجرك.');
          return Column(children: [
            for (final d in s.data!.docs)
              ListTile(
                title: Text(d['name']),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ProductForm(storeId: uid, storeName: storeName, doc: d))),
                trailing: IconButton(tooltip: 'حذف', icon: const Icon(Icons.delete), onPressed: () async {
                  final yes = await showDialog<bool>(
                    context: context,
                    builder: (c) => AlertDialog(title: const Text('حذف المنتج؟'), actions: [TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('حذف'))]),
                  );
                  if (yes == true && context.mounted) await guard(context, () {
                    final batch = FirebaseFirestore.instance.batch();
                    for (var i = 0; i < 5; i++) {
                      batch.delete(d.reference.collection('images').doc('$i'));
                    }
                    batch.delete(d.reference);
                    return batch.commit();
                  });
                }),
              ),
          ]);
        },
      );
}

class ProductForm extends StatefulWidget {
  const ProductForm({super.key, required this.storeId, required this.storeName, this.doc});
  final String storeId, storeName;
  final QueryDocumentSnapshot<Map<String, dynamic>>? doc;
  @override
  State<ProductForm> createState() => _ProductFormState();
}

class _ProductFormState extends State<ProductForm> {
  late final old = widget.doc?.data();
  late final inputs = {
    for (final k in labels.keys)
      k: TextEditingController(text: old?[k] is List ? (old![k] as List).join('، ') : '${old?[k] ?? ''}')
  };
  late String category = old?['category'] ?? categories.first;
  late bool available = old?['available'] ?? true;
  final picked = <XFile>[];
  bool saving = false;

  Future<void> save() async {
    String v(String k) => inputs[k]!.text.trim();
    final price = double.parse(v('price'));
    final sale = v('salePrice').isEmpty ? null : double.parse(v('salePrice'));
    if (v('name').isEmpty || price < 0 || (sale != null && sale >= price) || (picked.isEmpty && old == null)) throw StateError('invalid');
    final bytes = [for (final x in picked.take(5)) await x.readAsBytes()];
    if (bytes.any((b) => b.length > 200000)) throw StateError('image too large');
    final data = <String, Object?>{
      'name': v('name'), 'description': v('description'), 'material': v('material'), 'price': price, 'salePrice': sale,
      'sizes': splitList(v('sizes')), 'colors': splitList(v('colors')), 'qty': int.tryParse(v('qty')) ?? 0,
      'category': category, 'available': available, if (bytes.isNotEmpty) 'thumb': Blob(bytes.first),
      'keywords': keywords('${v('name')} $category'),
    };
    final ref = widget.doc?.reference ?? products.doc();
    final batch = FirebaseFirestore.instance.batch();
    if (widget.doc != null) {
      batch.update(ref, data);
    } else {
      batch.set(ref, {...data, 'storeId': widget.storeId, 'storeName': widget.storeName, 'storeActive': true, 'hidden': false, 'createdAt': FieldValue.serverTimestamp()});
    }
    if (bytes.isNotEmpty) {
      for (var i = 0; i < 5; i++) {
        final image = ref.collection('images').doc('$i');
        if (i < bytes.length) {
          batch.set(image, {'data': Blob(bytes[i])});
        } else if (widget.doc != null) {
          batch.delete(image);
        }
      }
    }
    await batch.commit();
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => page(old == null ? 'إضافة منتج' : 'تعديل المنتج', [
        for (final e in labels.entries) TextField(controller: inputs[e.key], decoration: InputDecoration(labelText: e.value)),
        DropdownButton<String>(value: category, isExpanded: true, items: [for (final c in {...categories, category}) DropdownMenuItem(value: c, child: Text(c))], onChanged: (v) => setState(() => category = v!)),
        SwitchListTile(title: const Text('متوفر'), value: available, onChanged: (v) => setState(() => available = v)),
        OutlinedButton(
          onPressed: () async {
            final files = await ImagePicker().pickMultiImage(imageQuality: 60, maxWidth: 800);
            setState(() => picked..clear()..addAll(files));
          },
          child: Text(picked.isEmpty ? 'اختر الصور (حتى 5)' : 'تم اختيار ${picked.length}'),
        ),
        FilledButton(
          onPressed: saving ? null : () async {
            setState(() => saving = true);
            await guard(context, save);
            if (mounted) setState(() => saving = false);
          },
          child: Text(saving ? 'جارٍ الحفظ…' : 'حفظ المنتج'),
        ),
      ]);
}
