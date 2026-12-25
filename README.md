<div align="center">
  <img src="branding/web/icons/Icon-192.png" width="120" alt="سُترة">

# سُترة

**سوق عربي للملابس المحتشمة: متاجر العبايات والخمار والنقاب في مكان واحد**

[⬇️ تنزيل أحدث إصدار](https://github.com/cooolv/SuTra/releases/latest)
</div>

## المزايا
| للمشتري | لصاحب المتجر | للإدارة |
|---|---|---|
| تصفح المنتجات والمتاجر | طلب متجر بشعار وغلاف | قبول المتاجر ورفضها وإيقافها |
| بحث عربي وتصفية | إضافة المنتجات وتعديلها مع الصور | إدارة المنتجات والمستخدمين |
| خريطة المتاجر | تحديد الموقع وسياسة الشحن | الأقسام والإعلانات |
| محادثة ومفضلة وواتساب | الرد على العملاء | إحصاءات |

## التقنيات
Flutter (أندرويد وويب) · Firebase على الخطة المجانية (Authentication وFirestore وHosting) · خرائط OpenStreetMap · GitHub Actions

## إعداد نسختك
1. أنشئ مشروع Firebase، وفعّل Authentication (البريد وكلمة المرور) وFirestore وHosting.
2. في GitHub: ‏Settings ← Secrets and variables ← Actions:

| النوع | الأسماء |
|---|---|
| Variables | `API_KEY` `APP_ID` `SENDER_ID` `PROJECT_ID` |
| Secrets | `FIREBASE_SERVICE_ACCOUNT` `ANDROID_KEYSTORE_BASE64` `ANDROID_KEYSTORE_PASSWORD` `ANDROID_KEY_ALIAS` |

3. انشر `firestore.rules` من Firebase Console ← Firestore ← Rules. إن كان المشروع مشتركاً مع تطبيقات أخرى فراجعها قبل النشر.
4. أضف مستخدم الأدمن في Authentication، ثم شغّل **Firebase admin** من Actions (ينشر الموقع والفهارس ويمنح صلاحية الأدمن).

> لا ترفع مفتاح التوقيع أو ملف حساب الخدمة إلى المستودع أبداً.

## سير العمل
- **Release:** مع كل رفع على `main`: اختبارات، وAPK موقّع، وإصدار جديد، ونشر الموقع.
- **CI:** عند طلب الدمج أو يدوياً، ويشمل اختبار قواعد الأمان.
- **Firebase admin:** يدوياً.

## بنية المشروع
```
lib/core/         الثيم والمكونات المشتركة
lib/features/     auth · stores · products · map · chat · favorites · admin
branding/         الأيقونات
test/             اختبارات التطبيق
test_rules/       اختبارات قواعد الأمان
```

## حدود حالية
- الإشعارات داخل التطبيق فقط.
- لا يوجد دفع إلكتروني أو سلة طلبات.
- لا يوجد استرجاع لكلمة المرور ولا App Check بعد.
- صور المنتجات مضغوطة ومخزنة في Firestore، ضمن حدود الخطة المجانية.

تفاصيل الأمان في [docs/SECURITY.md](docs/SECURITY.md).
