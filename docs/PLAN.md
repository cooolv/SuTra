# خطة منصة الملابس المحتشمة

## 1. التقنية
Flutter + Firebase: كود واحد لـ Android وiOS وWeb، ودعم RTL ممتاز.
**Windows:** إضافات Firebase عليه للتطوير فقط وليست مدعومة للإنتاج. نقترح لمستخدمي Windows نسخة Web قابلة للتثبيت (PWA).
الإدارة: Riverpod للحالة، go_router للتنقل.

## 2. المعمارية (Clean، حسب الميزات)
`lib/core` (ثيم، أخطاء، تنقل) و`lib/features/<ميزة>/{data,domain,presentation}`.
الواجهة ← Repository (واجهة مجردة) ← Firebase. الميزات: auth, stores, products, feed, search, map, chat, favorites, notifications, admin, orders.
النسخة الحالية مختصرة في ملفات قليلة، وتُقسَّم إلى الطبقات في المرحلة 3.

## 3. قاعدة البيانات
| المجموعة | الحقول | ملاحظات |
|---|---|---|
| users/{uid} | name, email, role(customer/owner), status, createdAt | الأدمن Custom Claim وليس حقلاً |
| stores/{ownerUid} | name, description, city, governorate, geo, geohash, whatsapp, phone, email, social, logo, cover, shipping{enabled,cost,areas,days,pickup,returns}, status, rejectReason, createdAt | متجر لكل مالك. هذا المستند هو طلب الإنشاء (بدل store_requests) |
| products/{id} | storeId, storeName, storeLogo, name, description, price, salePrice, images[], categoryId, sizes[], colors[], material, qty, available, keywords[], storeActive, hidden, createdAt, random | random لخلط الـFeed |
| categories/{id} | name, order, active | يديرها الأدمن |
| conversations/{customerId_storeId} | participants[], storeId, lastMessage, updatedAt, unread{} | |
| conversations/{id}/messages/{id} | senderId, text, imageUrl, createdAt, readAt | |
| users/{uid}/favorites/{id} | type, refId, createdAt | |
| users/{uid}/notifications/{id} | type, title, body, read, createdAt | |
| reports, admin_logs | reporter/actor, target, reason, createdAt | |
| orders (لاحقاً) | customerId, storeId, items[], address, shipping, total, status | |

**الفهارس المركبة:** products(storeActive, hidden, createdAt↓)، وproducts(storeActive, hidden, categoryId, price)، وproducts(storeId, createdAt↓)، وstores(status, governorate, city)، وconversations(participants array, updatedAt↓).

**البحث:** keywords بعد توحيد الحروف العربية، ثم Algolia أو Typesense عند الحاجة لبحث نصي كامل.
**الخريطة:** flutter_map مع OpenStreetMap (بلا مفتاح، مع مراعاة سياسة استخدام الخرائط)، والقرب بواسطة geohash.

## 4. الأدوار
زائر: يشاهد المعتمد فقط. مشترٍ: مفضلة ومحادثات. مالك: متجره ومنتجاته. أدمن: claim باسم admin تمنحه أداة خادمية فقط.

## 5. CI/CD
- كل Push: تحليل واختبارات وبناء Web تجريبي وAPK تجريبي.
- Tag مثل v1.0.0: ‏Release موقّع (APK/AAB وWeb). ‏iOS على macOS ويحتاج حساب Apple Developer.
- Secrets لاحقاً: مفتاح توقيع Android وكلمات مروره، وشهادات Apple.

## 6. المكتبات
firebase_core, firebase_auth, cloud_firestore, firebase_storage, firebase_messaging, firebase_app_check, cloud_functions, flutter_riverpod, go_router, cached_network_image, image_picker, flutter_map, geolocator, url_launcher, share_plus.

**مجاني بالكامل (خطة Spark):** لا Storage ولا Cloud Functions. الصور المضغوطة تُحفظ في Firestore. ما ورد عنهما أعلاه ملغى.

## 7. المراحل
1. التحليل (هذا الملف) ✅
2. المشروع والمصادقة والأدوار (البداية هنا)، مع طلب المتجر والموافقة
3. المتاجر والمنتجات والـFeed والبحث
4. الخريطة والمحادثات والإشعارات
5. لوحة الأدمن الكاملة (إيقاف المتجر يحدّث storeActive لمنتجاته)
6. الإصدارات التلقائية
7. اختبارات القواعد والأداء وApp Check والإطلاق
