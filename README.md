> **Web development branch** — See [website setup and deployment](pairing-server/README.md) for 5.3.1, Android build changes, deployment prerequisites and disabled payment flows. Earlier release notes below describe their original versions.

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

## AVOOZA PRO 4.7 — independent trial (Android)
- 15 days without card, subscription or automatic charge: user explicitly starts the trial, server records the first activation. The client never grants a fresh trial based on local clock or storage.
- Annual: target EUR 5/year in Belgium, recurring only after an explicit store purchase.
- Lifetime: target EUR 10 once, non-consumable, no recurring charge. Neither purchase includes media or playlists.
- Debug preview: Settings → AVOOZA PRO shows all three options without purchase. Production relies on verified store entitlement or a short online trial lease.
- Android 8+ app-specific device ID is hashed on the device; server persists only HMAC of that hash and first activation time. Normal reinstall with same signing key/user/device does not ordinarily change the Android identifier; factory reset, profile or signing-key changes can change it. This does not constitute device attestation. Do not claim perfect abuse prevention.
- Consent before sending trial ID; app checks periodically and requires a valid TLS endpoint. An offline trial lease lasts no more than five minutes; paid entitlement is separate.
- Keep the trial server development-only until a real device/account proof flow is integrated. Store configuration and HTTPS deployment are still required. No payment or service has been activated.

### Store configuration still required
1. Google Play: configure annual auto-renewing subscription avooza_pro_annual with yearly base plan priced at EUR 5 in Belgium. Remove the earlier planned free-trial offer; the independent trial does not enroll anyone in billing. Configure non-consumable one-time product avooza_pro_lifetime at EUR 10.
2. RevenueCat: import both products under entitlement pro and add packages $rc_annual and $rc_lifetime to the current Offering. Set RC_ANDROID_KEY to the public SDK key, never a secret. Actual prices come from the store.
3. Build a signed release via Play Console testing, using original application ID and signing key. Test trial expiry, reinstall, renewal, cancellation, refund, restore, annual and lifetime, and the settings management link.
4. For manual Android builds, copy android-support/MainActivity.kt into the generated Android project's correct Kotlin package (adapt only the package declaration to the original app ID). Preserve the app ID and signing key; CI applies it automatically. iOS independent trial is not implemented.
5. Before publication complete privacy/terms, support links, production attestation, persistent database backups and security review. See pairing-server/README.md.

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



## 5.1 — Poster and browsing performance
- Separate explicit live stream routes from movies even when a provider's group
  name contains "Movies"; prioritize the actual provider poster/cover fields.
- Home uses up to 12 recently added films and a separate recently updated series
  section. The film banner rotates only while Home is active. When no date exists,
  the UI labels items as coming from the user's playlist rather than inventing dates.
- Reject explicit logo/placeholder URLs, repeated home artwork across unrelated
  titles, SVG and non-portrait images for film/series cards. Live channel artwork
  and country flags are unchanged. Where the source has no usable poster, use a
  neutral title card. No unlicensed metadata or third-party API key is bundled.
- Keep visited tabs alive using a non-scrollable lazy PageView, debounce large
  catalogue searches, cache parsed catalogues and failures, and perform larger
  artwork/catalogue processing on background isolates. Images decode at smaller
  display sizes; optional details queries stay bounded.
- CI builds an AOT-compiled Android **profile** APK for internal speed testing.
  Explicit AVOOZA_PREVIEW mode is allowed in debug/profile builds only; the
  production release gate remains unchanged. This is not a Play-signed update.
- Actual performance depends on the device, playlist size and provider network.
  Validate on the real device with authorized credentials before publishing.


## 5.2 — Real series and visible PRO information
- Correct false series classifications from names such as 24X7, 2x2 and 1X2.
  Keep explicit series/movie/live routes authoritative.
- Group local episodes under their real show titles; show one poster per show,
  choose source images, and open the available episodes from Home or Series.
- For compatible authorized get.php playlists, use the same provider's get_series
  catalogue for missing cover images. Match only unambiguous exact normalized
  titles; never equate series IDs with episode IDs or invent external artwork.
- Place the PRO badge and 15-day trial information directly on Home. In debug/
  profile preview, display the trial offer but disable payment and identify the
  preview. A live trial shows only the verified server remainder; no local trial
  clock or entitlement bypass in release builds.
- PRO details show the configured plans, trial terms and subscription management.
  The planned prices remain EUR 5/year and EUR 10/lifetime; actual store pricing
  and trial service deployment are still required.


## 5.3 — Catalogue accuracy and HTTPS pairing diagnostics
- Identify the Majestic channel bouquet as Live TV despite misleading cinema groups; don't mistake credential path segments for media routes. Prefer explicit routes/metadata and require episode evidence for ambiguous series. Film collections are not featured as TV shows.
- Home ranks actual provider poster candidates before blank cards. Within each ranked class provider dates govern order; mixed dates are labelled as playlist content. Image checks, caching and bounded lazy fallbacks remain unchanged. Actual artwork depends on the authorized source.
- Device setup identifies when a real HTTPS pairing site is not configured. For a deployed service, show the full /pair URL, open/copy controls and sanitized TLS, missing API, redirect and rate-limit errors. No certificate bypass, fake activation code or automatic HTTP downgrade.
- Pairing service includes /healthz for deployment verification. No service is deployed by this build; use the verified final HTTPS origin in AVOOZA_PAIRING_ORIGIN and follow pairing-server/README.md. The 15-day trial remains preview information until the production service and billing are configured.
