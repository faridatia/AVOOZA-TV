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

## AVOOZA PRO 4.6 — Android
- Free trial: 15 days for eligible Google Play customers who explicitly accept the annual subscription offer. The trial automatically renews at the store-confirmed annual price unless cancelled. This is not a standalone no-payment-method trial.
- Annual: target EUR 5/year in Belgium, recurring until cancelled.
- Lifetime: target EUR 10 once, non-consumable, no recurring charge. This unlocks the player itself, not any content or playlist.
- Debug preview: Settings → AVOOZA PRO shows all three options without purchase; production always requires the verified pro entitlement. No local trial clock or fake activation.

### Store configuration still required (not deployed)
1. Google Play Console: configure annual auto-renewing subscription avooza_pro_annual with yearly base plan priced at EUR 5 in Belgium. Create a 15-day free-trial offer, Google Play new-customer eligibility, with no additional introductory phase. The store determines eligibility and actual prices. Set up a non-consumable one-time product avooza_pro_lifetime at EUR 10.
2. RevenueCat: import both products under entitlement pro and add packages $rc_annual and $rc_lifetime to the current Offering. Set RC_ANDROID_KEY to the public SDK key, never a secret. The app chooses an eligible 15-day annual offer or the annual base plan explicitly. Actual prices come from the store.
3. Build a signed release via Play Console testing, using original application ID and signing key. Test trial eligibility/expiry, renewal, cancellation, refund, restore after reinstall, annual and lifetime, and the settings management link. A user who accepts an annual trial can cancel before the paid period and choose lifetime once that access expires. The app does not cancel subscriptions automatically.
4. For iOS: configure the products and App Store-specific trial eligibility separately; the Android 15-day offer is not promised on iOS. Use RC_IOS_KEY. No iOS release built here.
5. Before publication complete privacy/terms, store disclosure and support links. A truly standalone 15-day trial with no subscription acceptance would require a durable authenticated account/entitlement service; do not emulate it with a resettable local timer.

## التحسينات والفحوص

- M3U: تحليل الفئات و HTTP/HTTPS وتخزين مؤقت مشترك. الأفلام والمسلسلات والراديو مصنفة
  حسب رابط المحتوى واسم الفئة؛ إذا كان مزود القائمة لا يضع بيانات مناسبة فقد يحتاج Xtream.
- Xtream: فئات مستقلة وقنوات وأفلام ومسلسلات؛ تخطي معرفات أو عناصر غير صالحة.
- بيانات الحساب: تخزين آمن وترحيل من SharedPreferences. اختيار مصدر واحد نشط.
- تشغيل مباشر: محاولة TS ثم HLS عند فشل التهيئة، إعادة محاولة، تحكم بالشاشة.
- VOD: شريط تقديم/ترجيع وإعادة المحاولة.
- واجهة الاشتراك: أربع لغات؛ السعر يعرض من المتجر عند تفعيله.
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
