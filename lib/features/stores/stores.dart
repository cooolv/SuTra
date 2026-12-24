import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../products/products.dart';
import '../../core/theme.dart';
import '../auth/auth.dart';
import '../chat/chat.dart';
import '../map/map.dart';
import '../favorites/favorites.dart';
import '../products/feed.dart';
import 'package:image_picker/image_picker.dart';
import '../products/product_form.dart';

final stores = FirebaseFirestore.instance.collection('stores');
const fields = {'name': 'اسم المتجر', 'description': 'الوصف', 'governorate': 'المحافظة', 'city': 'المدينة', 'address': 'العنوان', 'whatsapp': 'واتساب بالرمز الدولي (2010…)', 'phone': 'الهاتف', 'email': 'البريد', 'social': 'روابط التواصل', 'shipping': 'هل يتوفر شحن أو استلام من المتجر؟', 'shippingCost': 'تكلفة الشحن', 'areas': 'مناطق الشحن', 'days': 'مدة التوصيل', 'returns': 'الاستبدال والاسترجاع'};

class StoreForm extends StatefulWidget {
  const StoreForm({super.key, required this.uid, this.old});
  final String uid;
  final Map<String, dynamic>? old;
  @override
  State<StoreForm> createState() => _StoreFormState();
}

class _StoreFormState extends State<StoreForm> {
  late final inputs = {for (final k in fields.keys) k: TextEditingController(text: '${widget.old?[k] ?? ''}')};
  final images = <String, Blob>{};
  LatLng? location;

  Future<void> pick(String key) async {
    final file = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 60, maxWidth: key == 'logo' ? 300 : 800);
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (bytes.length > 200000) throw StateError('image too large');
    if (mounted) setState(() => images[key] = Blob(bytes));
  }

  Future<void> save() async {
    final data = <String, Object>{for (final e in inputs.entries) e.key: e.value.text.trim(), ...images, if (location != null) 'lat': location!.latitude, if (location != null) 'lng': location!.longitude};
    if (['name', 'description', 'city', 'governorate', 'whatsapp'].any((k) => data[k] == '')) throw StateError('empty');
    final doc = stores.doc(widget.uid);
    final status = widget.old?['status'];
    if (status == null) {
      await doc.set({...data, 'status': 'pending', 'createdAt': FieldValue.serverTimestamp()});
    } else {
      await doc.update({...data, if (status == 'rejected') 'status': 'pending'});
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => page('بيانات المتجر', [
        for (final e in fields.entries)
          TextField(
              controller: inputs[e.key],
              enabled: !(e.key == 'name' && widget.old?['status'] == 'approved'),
              decoration: InputDecoration(labelText: e.value)),
        OutlinedButton(
            onPressed: () async {
              final point = await Navigator.push(context, MaterialPageRoute(builder: (_) => const PickLocation()));
              if (point != null) setState(() => location = point);
            },
            child: Text(location != null || widget.old?['lat'] != null ? 'تم تحديد الموقع' : 'حدد موقع المتجر على الخريطة')),
        for (final e in {'logo': 'الشعار', 'cover': 'صورة الغلاف'}.entries)
          OutlinedButton(
              onPressed: () => guard(context, () => pick(e.key)),
              child: Text(images.containsKey(e.key) ? 'تم اختيار ${e.value}' : 'اختر ${e.value}')),
        FilledButton(onPressed: () => guard(context, save), child: const Text('حفظ')),
      ]);
}

class OwnerHome extends StatelessWidget {
  const OwnerHome({super.key, required this.uid});
  final String uid;

  @override
  Widget build(BuildContext context) => StreamBuilder(
        stream: stores.doc(uid).snapshots(),
        builder: (context, s) {
          if (s.hasError) return page('متجري', const [Text('تعذر تحميل المتجر.')], actions: [signOutButton]);
          if (!s.hasData) return loading;
          final d = s.data!.data();
          final status = d?['status'];
          return page('متجري', [
            if (status == 'pending') const Text('طلبك قيد المراجعة.'),
            if (status == 'suspended') const Text('المتجر موقوف مؤقتاً.'),
            if (status == 'rejected') Text('رُفض الطلب: ${d!['rejectReason']}'),
            if (status != 'suspended')
              OutlinedButton(
                  onPressed: () => openPage(context, StoreForm(uid: uid, old: d)),
                  child: Text(d == null ? 'إنشاء طلب متجر' : 'تعديل بيانات المتجر')),
            if (status == 'approved') ...[
              FilledButton(onPressed: () => openPage(context, ProductForm(storeId: uid, storeName: d!['name'])), child: const Text('إضافة منتج')),
              OwnerProducts(uid: uid, storeName: d!['name']),
            ],
            OutlinedButton(onPressed: () => openPage(context, const ChatsPage()), child: const Text('الرسائل')),
            OutlinedButton(onPressed: () => openPage(context, const NotificationsPage()), child: const Text('الإشعارات')),
            TextButton(onPressed: () => openPage(context, const CustomerHome()), child: const Text('تصفح السوق')),
          ], actions: [signOutButton]);
        },
      );
}

class CustomerHome extends StatefulWidget {
  const CustomerHome({super.key});
  @override
  State<CustomerHome> createState() => _CustomerHomeState();
}

class _CustomerHomeState extends State<CustomerHome> {
  int tab = 0;
  @override
  Widget build(BuildContext context) => Scaffold(
        body: [
          const Feed(),
          const StoresPage(),
          const MapPage(),
          const ChatsPage(),
          const FavoritesPage(),
          page('حسابي', [
            Text(FirebaseAuth.instance.currentUser!.email ?? ''),
            OutlinedButton(onPressed: () => openPage(context, const NotificationsPage()), child: const Text('الإشعارات')),
            if (Navigator.of(context).canPop())
              FilledButton(onPressed: () => Navigator.pop(context), child: const Text('رجوع لمتجري'))
            else
              signOutButton,
          ]),
        ][tab],
        bottomNavigationBar: NavigationBar(
          selectedIndex: tab,
          onDestinationSelected: (i) => setState(() => tab = i),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home), label: 'الرئيسية'),
            NavigationDestination(icon: Icon(Icons.storefront), label: 'المتاجر'),
            NavigationDestination(icon: Icon(Icons.map), label: 'الخريطة'),
            NavigationDestination(icon: Icon(Icons.chat), label: 'الرسائل'),
            NavigationDestination(icon: Icon(Icons.favorite), label: 'المفضلة'),
            NavigationDestination(icon: Icon(Icons.person), label: 'حسابي'),
          ],
        ),
      );
}

class StoresPage extends StatefulWidget {
  const StoresPage({super.key});
  @override
  State<StoresPage> createState() => _StoresPageState();
}

class _StoresPageState extends State<StoresPage> {
  late final result = stores.where('status', isEqualTo: 'approved').limit(100).get();
  String search = '';
  @override
  Widget build(BuildContext context) => FutureBuilder(
        future: result,
        builder: (context, s) => page('المتاجر', [
          TextField(decoration: const InputDecoration(labelText: 'اسم المتجر أو المدينة أو المحافظة'), onChanged: (v) => setState(() => search = normalize(v))),
          if (s.hasError) const Text('تعذر تحميل المتاجر.'),
          if (!s.hasData && !s.hasError) const LinearProgressIndicator(),
          for (final d in s.data?.docs ?? [])
            if (normalize('${d.data()['name']} ${d.data()['city']} ${d.data()['governorate']} ${d.data()['address']}').contains(search))
              ListTile(title: Text(d.data()['name']), subtitle: Text('${d.data()['city']}'), onTap: () => openPage(context, Feed(storeId: d.id))),
        ]),
      );
}

