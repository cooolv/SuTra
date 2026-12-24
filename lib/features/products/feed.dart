import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../favorites/favorites.dart';
import 'package:url_launcher/url_launcher.dart';
import 'products.dart';
import '../chat/chat.dart';

typedef Doc = QueryDocumentSnapshot<Map<String, dynamic>>;

void openPage(BuildContext c, Widget w) => Navigator.push(c, MaterialPageRoute(builder: (_) => w));

Widget photo(Blob? data, {double height = 300}) => data == null
    ? SizedBox(height: height, child: const Icon(Icons.image))
    : Image.memory(data.bytes, height: height, width: double.infinity, fit: BoxFit.contain, gaplessPlayback: true);

/// Product feed: the home page, or one store's page when [storeId] is set.
class Feed extends StatefulWidget {
  const Feed({super.key, this.storeId});
  final String? storeId;
  @override
  State<Feed> createState() => _FeedState();
}

class _FeedState extends State<Feed> {
  final docs = <Doc>[];
  bool busy = false, more = true, failed = false, availableOnly = false, suggested = false;
  Doc? last;
  String search = '', store = '', size = '', color = '';
  String? category;
  double? min, max;
  int generation = 0;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load({bool reset = false}) async {
    if (reset) {
      generation++;
      docs.clear();
      more = true;
      last = null;
      busy = false;
    }
    if (busy || !more) return;
    final current = generation;
    setState(() {
      busy = true;
      failed = false;
    });
    try {
      var q = FirebaseFirestore.instance.collection('products').where('storeActive', isEqualTo: true).where('hidden', isEqualTo: false);
      if (widget.storeId != null) q = q.where('storeId', isEqualTo: widget.storeId);
      final terms = words(search);
      if (widget.storeId == null && terms.isNotEmpty) q = q.where('keywords', arrayContains: terms.first);
      q = q.orderBy('createdAt', descending: true);
      if (last != null) q = q.startAfterDocument(last!);
      final result = await q.limit(10).get();
      if (!mounted || current != generation) return;
      final batch = result.docs.toList();
      if (batch.isNotEmpty) last = batch.last;
      if (suggested) batch.shuffle();
      docs.addAll(batch);
      more = result.docs.length == 10;
    } catch (e) {
      debugPrint('$e');
      if (current != generation) return;
      failed = true;
    }
    if (mounted) setState(() => busy = false);
  }

  bool matches(Doc d) {
    final p = d.data();
    final price = (p['salePrice'] ?? p['price']) as num;
    bool has(String key, String v) => v.isEmpty || (p[key] as List).any((x) => normalize('$x') == normalize(v));
    return words(search).every((w) => (p['keywords'] as List).contains(w)) &&
        (category == null || p['category'] == category) &&
        (min == null || price >= min!) &&
        (max == null || price <= max!) &&
        (!availableOnly || p['available'] == true) &&
        normalize('${p['storeName']}').contains(normalize(store)) &&
        has('sizes', size) &&
        has('colors', color);
  }

  Widget field(String label, void Function(String) set) =>
      TextField(decoration: InputDecoration(labelText: label), onChanged: (v) => setState(() => set(v.trim())));

  Widget get filters => ExpansionTile(title: const Text('تصفية'), maintainState: true, children: [
        DropdownButton<String?>(
          value: category,
          isExpanded: true,
          items: [
            const DropdownMenuItem(value: null, child: Text('كل الأقسام')),
            for (final c in categories) DropdownMenuItem(value: c, child: Text(c)),
          ],
          onChanged: (v) => setState(() => category = v),
        ),
        field('أقل سعر', (v) => min = double.tryParse(v)),
        field('أعلى سعر', (v) => max = double.tryParse(v)),
        field('المقاس', (v) => size = v),
        field('اللون', (v) => color = v),
        field('اسم المتجر', (v) => store = v),
        SwitchListTile(title: const Text('المتاح فقط'), value: availableOnly, onChanged: (v) => setState(() => availableOnly = v)),
      ]);

  @override
  Widget build(BuildContext context) {
    final shown = docs.where(matches).toList();
    return Scaffold(
      appBar: AppBar(title: Text(widget.storeId == null ? 'سُترة' : 'المتجر'), ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: RefreshIndicator(
            onRefresh: () => load(reset: true),
            child: NotificationListener<ScrollNotification>(
              onNotification: (n) {
                if (n.metrics.axis == Axis.vertical && n.metrics.extentAfter < 400 && !failed) load();
                return false;
              },
              child: ListView.builder(
                itemCount: shown.length + 2,
                itemBuilder: (context, i) {
                  if (i == 0) {
                    if (widget.storeId != null) return StoreHeader(id: widget.storeId!);
                    return Column(children: [
                      TextField(
                        decoration: const InputDecoration(labelText: 'ابحث عن منتج', prefixIcon: Icon(Icons.search)),
                        onSubmitted: (v) {
                          search = v;
                          load(reset: true);
                        },
                      ),
                      SwitchListTile(title: const Text('منتجات مقترحة (ترتيب متنوع)'), value: suggested, onChanged: (v) {
                        suggested = v;
                        load(reset: true);
                      }),
                      filters,
                    ]);
                  }
                  if (i <= shown.length) return ProductCard(doc: shown[i - 1], inStore: widget.storeId != null);
                  if (busy) return const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()));
                  if (failed) return TextButton(onPressed: load, child: const Text('تعذر التحميل. أعد المحاولة'));
                  if (more) return TextButton(onPressed: load, child: const Text('تحميل المزيد'));
                  return shown.isEmpty ? const Center(child: Text('لا توجد منتجات مطابقة.')) : const SizedBox();
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ProductCard extends StatelessWidget {
  const ProductCard({super.key, required this.doc, this.inStore = false});
  final Doc doc;
  final bool inStore;
  @override
  Widget build(BuildContext context) {
    final p = doc.data();
    return Card(
      margin: const EdgeInsets.all(8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        ListTile(title: Text(p['storeName']), leading: const Icon(Icons.storefront), trailing: FavoriteButton(type: 'product', id: doc.id), onTap: inStore ? null : () => openPage(context, Feed(storeId: p['storeId']))),
        InkWell(onTap: () => openPage(context, ProductPage(id: doc.id, data: p)), child: photo(p['thumb'])),
        ListTile(
          title: Text(p['name']),
          subtitle: Text('${priceText(p)}\n${p['available'] == true ? 'متوفر' : 'غير متوفر'}\nالمقاسات: ${(p['sizes'] as List).join('، ')}\nالألوان: ${(p['colors'] as List).join('، ')}'),
          onTap: () => openPage(context, ProductPage(id: doc.id, data: p)),
        ),
      ]),
    );
  }
}

String priceText(Map<String, dynamic> p) => p['salePrice'] == null ? '${p['price']} ج.م' : '${p['salePrice']} ج.م بدلاً من ${p['price']} ج.م';

class ProductPage extends StatelessWidget {
  const ProductPage({super.key, required this.id, required this.data});
  final String id;
  final Map<String, dynamic> data;
  @override
  Widget build(BuildContext context) => page(data['name'], [
        FutureBuilder(
          future: FirebaseFirestore.instance.collection('products/$id/images').get(),
          builder: (context, s) => s.hasData
              ? Column(children: [for (final image in s.data!.docs) photo(image['data'])])
              : photo(data['thumb']),
        ),
        Text(priceText(data), style: Theme.of(context).textTheme.titleLarge),
        Text(data['description']),
        Text('القسم: ${data['category']}\nالخامة: ${data['material']}\nالمقاسات: ${(data['sizes'] as List).join('، ')}\nالألوان: ${(data['colors'] as List).join('، ')}\nالكمية: ${data['qty']}'),
        FilledButton(onPressed: () => openPage(context, Feed(storeId: data['storeId'])), child: const Text('زيارة المتجر والتواصل')),
      ]);
}

class StoreHeader extends StatefulWidget {
  const StoreHeader({super.key, required this.id});
  final String id;
  @override
  State<StoreHeader> createState() => _StoreHeaderState();
}

class _StoreHeaderState extends State<StoreHeader> {
  late final store = FirebaseFirestore.instance.doc('stores/${widget.id}').get();
  String get id => widget.id;
  @override
  Widget build(BuildContext context) => FutureBuilder(
        future: store,
        builder: (context, s) {
          if (s.hasError) return const Text('المتجر غير متاح.');
          final d = s.data?.data();
          if (d == null) return const LinearProgressIndicator();
          const labels = {'description': '', 'governorate': 'المحافظة', 'city': 'المدينة', 'address': 'العنوان', 'phone': 'الهاتف', 'email': 'البريد', 'social': 'التواصل', 'shipping': 'الشحن', 'shippingCost': 'تكلفة الشحن', 'areas': 'مناطق الشحن', 'days': 'مدة التوصيل', 'returns': 'الاستبدال والاسترجاع'};
          final number = '${d['whatsapp']}'.replaceAll(RegExp(r'[^0-9]'), '');
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (d['cover'] != null) photo(d['cover'], height: 160),
              if (d['logo'] != null) photo(d['logo'], height: 80),
              Row(children: [
                Expanded(child: Text(d['name'], style: Theme.of(context).textTheme.headlineSmall)),
                FavoriteButton(type: 'store', id: id),
              ]),
              for (final e in labels.entries)
                if ((d[e.key] ?? '') != '') SelectableText(e.value.isEmpty ? d[e.key] : '${e.value}: ${d[e.key]}'),
              OutlinedButton(onPressed: () => guard(context, () => startChat(context, id, d['name'])), child: const Text('إرسال رسالة')),
              FilledButton.icon(
                icon: const Icon(Icons.chat),
                label: const Text('تواصل عبر واتساب'),
                onPressed: () => guard(context, () => launchUrl(Uri.parse('https://wa.me/$number'), mode: LaunchMode.externalApplication)),
              ),
            ]),
          );
        },
      );
}
