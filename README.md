# سُترة: منصة الملابس المحتشمة (مجانية على خطة Spark)

## التشغيل
1. Firebase: فعّل Authentication (البريد وكلمة المرور) وFirestore وHosting.
2. GitHub ← Settings ← Secrets and variables ← Actions:
   - Variables: `API_KEY`, `APP_ID`, `SENDER_ID`, `PROJECT_ID`
   - Secret: `FIREBASE_SERVICE_ACCOUNT` (محتوى ملف المفتاح)
3. ارفع كل الملفات كما هي، ومنها مجلد `.github`.
4. أضف مستخدم الأدمن من Firebase Authentication.
5. Actions ← Firebase admin ← اكتب بريد الأدمن.
6. افتح `https://PROJECT_ID.web.app` أو نزّل APK من نتيجة CI.

## المنجز
الحسابات والأدوار، المتاجر وموافقة الأدمن، المنتجات، البحث، المفضلة، الخريطة، المحادثات، الإشعارات الداخلية، لوحة الأدمن.

## المتبقي
اختبارات التكامل، وApp Check، وتجربة الإطلاق الفعلية.

## الإصدارات الرسمية
1. أنشئ مفتاح توقيع مرة واحدة من Android Studio (Build ← Generate Signed App Bundle / APK ← Create new)، واحتفظ بنسخة منه: ضياعه يمنع تحديث التطبيق.
2. حوّله إلى نص base64. على Linux: `base64 -w0 key.jks > key.txt`، وعلى Windows: `certutil -encodehex -f key.jks key.txt 0x40000001`.
3. أضف Secrets: ‏`ANDROID_KEYSTORE_BASE64` و`ANDROID_KEYSTORE_PASSWORD` و`ANDROID_KEY_ALIAS` (كلمة مرور المفتاح هي نفسها كلمة مرور الملف).
4. من GitHub: Releases ← Draft a new release ← أنشئ Tag مثل `v1.0.0` ← Publish. بعد دقائق يُرفق `sutra.apk` و`sutra-web.zip`.

راجع `docs/SECURITY.md`.
