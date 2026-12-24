# AVOOZA TV Player 4.0 Preview • PRO

هذه ترقية مبنية على main.dart المحفوظ يوم 19/12/2026، وليست APK جاهزة.
التطبيق مشغل لقوائم المستخدم المرخصة فقط، ولا يتضمن اشتراكاً في قنوات أو محتوى مدفوعاً.

## التجربة على Windows / Android

1. تأكد أن Flutter 3.41 أو أحدث و Dart 3.11 أو أحدث و Android SDK متوفرة: `flutter doctor`.
2. فك ضغط الملف. افتح PowerShell في المجلد الذي يحتوي install.ps1.
3. نفذ: `powershell -NoProfile -File .\install.ps1`
   ينشئ المشروع في مجلد avooza_player_v3 جديد، ولا يحذف المشروع القديم.
4. `cd avooza_player_v3`
5. وصل الهاتف أو شغل محاكي Android، ثم:
   `flutter run --dart-define=AVOOZA_PREVIEW=true`
   هذه نسخة تطوير لا تحتاج دفعاً، ويظهر PREVIEW في العنوان. هذا الخيار لا يعمل في Release.
6. Settings → Add M3U أو Xtream Codes. اختر روابط تملك صلاحية استخدامها.

إذا عندك تطبيق منشور بالفعل، لا تغير Application ID القديم أو مفتاح التوقيع.
انقل ملفات lib و test إلى مشروعك الحالي بعد أخذ نسخة احتياطية.
استعمل الاعتماديات المذكورة في pubspec.yaml مع الإبقاء على اسم مشروعك وإعداداته الأصلية.
أضف INTERNET في manifest، واضبط minSdk على 24 أو أعلى و compileSdk على 35 أو أعلى.
يحتاج RevenueCat إلى Flutter 3.41 و Kotlin 2.1 أو أحدث.
للروابط HTTP القديمة يمكن تفعيل android:usesCleartextTraffic="true" داخل application.
HTTP يرسل البيانات بلا تشفير؛ استخدم HTTPS متى أمكن. لا يتم تعطيل التحقق من الشهادات.

## Pro و7 أيام Free

اختيار التصميم: تجربة مجانية رسمية لمدة أسبوع لمن يستوفي شروط المتجر، تبدأ عندما يوافق
على عرض الاشتراك داخل المتجر، ثم تجديد سنوي بمبلغ مستهدف 12 يورو، إلا إذا ألغى التجديد.
لا توجد نافذة دفع وهمية أو تاريخ محلي يفتح Pro. السعر النهائي وشروط الأهلية من المتجر.

### التفعيل الحقيقي (لم يُنفذ بعد)
- Google Play Console: أنشئ اشتراكاً سنوياً auto-renewing باسم avooza_pro_annual،
  واضبط السعر الأساسي على 12 EUR في بلجيكا حسب ما يسمح به المتجر، وعرض 7 أيام Free Trial
  للمستخدمين الجدد المؤهلين، مع ضبط الأسعار المحلية.
- RevenueCat: أنشئ مشروعاً وأضف تطبيق Android بنفس package ID الفعلي،
  اربط Google Play باستخدام الخطوات الرسمية، واستورد الاشتراك وألحقه بـ entitlement اسمه pro.
  أنشئ Offering حالي يحتوي Annual package ($rc_annual) مربوط بهذا الاشتراك.
- استخدم المفتاح العام Android من RevenueCat فقط (ليس مفتاحاً سرياً)، مثال:
  flutter run --dart-define=RC_ANDROID_KEY=YOUR_PUBLIC_ANDROID_KEY
- ابن APK/AAB للاختبار عبر مسار الاختبارات في Play Console باستخدام مفتاح التوقيع الخاص بك:
  flutter build appbundle --release --dart-define=RC_ANDROID_KEY=YOUR_PUBLIC_ANDROID_KEY
- لا تنشر قبل اختبار: اشتراك جديد مؤهل، مستخدم غير مؤهل، إلغاء الدفع، انقطاع الشبكة،
  انتهاء التجربة، تجديد، إلغاء، استعادة المشتريات، وإدارة الاشتراك من Settings.
- أضف روابط سياسة الخصوصية وشروط الاستخدام الفعلية وبيانات الدعم، وأكمل
  متطلبات متجر Google Play قبل النشر. لا توجد حسابات RevenueCat أو Play مرتبطة في هذه النسخة.
- بالنسبة إلى iOS: أنشئ iOS platform على Mac، اربط App Store Connect وRevenueCat بنفس
  entitlement، استخدم RC_IOS_KEY وفعّل In-App Purchase، واختبر الحماية وشروط الشبكة.
  لم يتم تجهيز ملفات iOS الأصلية في هذا المثبّت.

## التحسينات والفحوص

- M3U: تحليل الفئات و HTTP/HTTPS وتخزين مؤقت مشترك. الأفلام والمسلسلات والراديو مصنفة
  حسب رابط المحتوى واسم الفئة؛ إذا كان مزود القائمة لا يضع بيانات مناسبة فقد يحتاج Xtream.
- Xtream: فئات مستقلة وقنوات وأفلام ومسلسلات؛ تخطي معرفات أو عناصر غير صالحة.
- بيانات الحساب: تخزين آمن وترحيل من SharedPreferences. اختيار مصدر واحد نشط.
- تشغيل مباشر: محاولة TS ثم HLS عند فشل التهيئة، إعادة محاولة، تحكم بالشاشة.
- VOD: شريط تقديم/ترجيع وإعادة المحاولة.
- واجهة الاشتراك: أربع لغات (العربية، الإنجليزية، الفرنسية، الهولندية)؛ المشغل يحتفظ
  بلغاته السابقة. السعر يعرض من المتجر. التجربة ليست سبعة أيام مستقلة بدون تأكيد اشتراك.
- لا يمكن إصلاح شهادة HTTPS معطلة عند المزود من داخل التطبيق دون تقليل الحماية؛
  إذا فشل تشغيل رابط HTTPS تحقق من اسم النطاق، الشهادة، والخادم، ولا تحذف S تلقائياً.
- صيغ الفيديو تتبع دعم video_player ونظام الجهاز؛ لا يمكن ضمان كل ترميز، ولا كل مزود.
- لم يتوفر Flutter/Dart SDK في بيئة إنشاء الملف. لذلك لم تُشغّل اختبارات Flutter
  أو تُبنَ APK هنا. المثبّت يشغّل dart format وflutter analyze وflutter test على جهازك.
  إذا أظهر أي خطأ، أرسل لنا النص الكامل للخطأ.

مرجع إعداد الدفع:
https://www.revenuecat.com/docs/getting-started/installation/flutter
https://www.revenuecat.com/docs/getting-started/making-purchases

## 4.0 Preview restoration
- Combined 3.0 PRO with the 3.1 catalogue and dialog fixes.
- Kept the original Neon home and its four media destinations.
- Added a Settings shortcut, adaptive home tiles and searchable provider categories.
- Added parser and UI tests. CI creates a separate debug Android project using the old com.avooza.avooza_tv ID; not a signed production update.
- The latest Codex icon was not available. No media or credentials are bundled.
