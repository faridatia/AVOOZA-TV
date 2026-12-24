import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

String setupText(String lang, String en, String ar, String fr, String nl) =>
    {'ar': ar, 'fr': fr, 'nl': nl}[lang] ?? en;

class BrandMark extends StatelessWidget {
  final double size;
  const BrandMark({super.key, this.size = 132});

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(size * .20),
    child: Image.asset('assets/brand.png', width: size, height: size,
      fit: BoxFit.cover, errorBuilder: (_, __, ___) => Container(
        width: size, height: size, color: const Color(0xFF18084D),
        child: Icon(Icons.play_arrow_rounded, color: const Color(0xFF19E6DC),
          size: size * .72),
      )),
  );
}

class BrandBackground extends StatelessWidget {
  final Widget child;
  const BrandBackground({super.key, required this.child});
  @override
  Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(gradient: RadialGradient(
      center: Alignment(0, -.55), radius: 1.15,
      colors: [Color(0xFF211060), Color(0xFF090B20), Color(0xFF040511)],
      stops: [0, .56, 1],
    )),
    child: child,
  );
}

class BrandedSplash extends StatelessWidget {
  final String lang;
  const BrandedSplash({super.key, required this.lang});
  @override
  Widget build(BuildContext context) => Scaffold(
    body: BrandBackground(child: SafeArea(child: Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const BrandMark(size: 168),
        const SizedBox(height: 22),
        const Text('AVOOZA', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, letterSpacing: 4)),
        const SizedBox(height: 5),
        const Text('PLAYER', style: TextStyle(fontSize: 13, letterSpacing: 5, color: Color(0xFF1DE8DF))),
        const SizedBox(height: 40),
        const SizedBox(width: 92, child: LinearProgressIndicator(
          minHeight: 3, borderRadius: BorderRadius.all(Radius.circular(3)))),
        const SizedBox(height: 12),
        Text(setupText(lang, 'Starting…', 'جارٍ التشغيل…', 'Démarrage…', 'Opstarten…'),
          style: const TextStyle(color: Colors.white70)),
      ]),
    ))),
  );
}

/// Random app-installation credentials: not hardware MAC/IMEI, not an
/// activation entitlement, and never transmitted by this offline screen.
class DeviceIdentity {
  final String id;
  final String key;
  const DeviceIdentity(this.id, this.key);
  static const _storage = FlutterSecureStorage();
  static Future<DeviceIdentity>? _pending;

  static Future<DeviceIdentity> load() => _pending ??= _read();
  static Future<DeviceIdentity> _read() async {
    try {
      final currentId = await _storage.read(key: 'avooza_device_id_v1');
      final currentKey = await _storage.read(key: 'avooza_device_key_v1');
      String randomHex(int bytes) {
        final random = Random.secure();
        return List.generate(bytes, (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0')).join().toUpperCase();
      }
      final id = currentId ?? 'AV-${randomHex(8)}';
      final key = currentKey ?? randomHex(16);
      if (currentId == null) await _storage.write(key: 'avooza_device_id_v1', value: id);
      if (currentKey == null) await _storage.write(key: 'avooza_device_key_v1', value: key);
      return DeviceIdentity(id, key);
    } catch (_) {
      _pending = null;
      rethrow;
    }
  }
}

class DeviceSetupPage extends StatefulWidget {
  final String lang;
  final Future<bool> Function(String source) onAddSource;
  final bool configured;
  final Future<bool> Function()? onPair;
  final VoidCallback? onContinue;
  final Future<DeviceIdentity> Function()? loadIdentity;
  const DeviceSetupPage({super.key, required this.lang, required this.onAddSource,
    required this.configured, this.onContinue, this.loadIdentity, this.onPair});

  @override
  State<DeviceSetupPage> createState() => _DeviceSetupPageState();
}

class _DeviceSetupPageState extends State<DeviceSetupPage> {
  late Future<DeviceIdentity> identity;
  late bool configured;
  bool reveal = false, busy = false;

  @override
  void initState() {
    super.initState();
    configured = widget.configured;
    identity = (widget.loadIdentity ?? DeviceIdentity.load)();
  }
  String txt(String en, String ar, String fr, String nl) => setupText(widget.lang, en, ar, fr, nl);

  Future<void> add(String source) async {
    setState(() => busy = true);
    try {
      final ready = source == 'website' && widget.onPair != null
        ? await widget.onPair!()
        : await widget.onAddSource(source);
      if (mounted) setState(() => configured = ready);
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(txt('Could not open source settings', 'تعذر فتح إعدادات المصدر', 'Impossible d’ouvrir les paramètres', 'Instellingen niet beschikbaar'))));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> copy(String value) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(txt('Copied', 'تم النسخ', 'Copié', 'Gekopieerd'))));
  }

  Widget credential(String label, String value, {bool secret = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(color: const Color(0xFF11152B), borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF333B61))),
      child: Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(fontSize: 12, color: Colors.white70)),
          const SizedBox(height: 6),
          Text(secret && !reveal ? '•••• •••• •••• ••••' : value,
            textDirection: TextDirection.ltr, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
        ])),
        if (secret) IconButton(onPressed: () => setState(() => reveal = !reveal),
          tooltip: reveal ? txt('Hide key','إخفاء المفتاح','Masquer la clé','Sleutel verbergen')
            : txt('Show key','إظهار المفتاح','Afficher la clé','Sleutel tonen'),
          icon: Icon(reveal ? Icons.visibility_off_outlined : Icons.visibility_outlined)),
        IconButton(onPressed: secret && !reveal ? null : () => copy(value), tooltip: txt('Copy','نسخ','Copier','Kopiëren'),
          icon: const Icon(Icons.copy_rounded)),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(backgroundColor: const Color(0xFF090B20), title: Text(txt('Set up device', 'إعداد الجهاز', 'Configurer l’appareil', 'Apparaat instellen'))),
    body: BrandBackground(child: SafeArea(child: Center(child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 520),
      child: ListView(shrinkWrap: true, padding: const EdgeInsets.all(20), children: [
        const Center(child: BrandMark(size: 104)),
        const SizedBox(height: 14),
        Text(txt('Your player. Your playlists.', 'مشغلك، قوائمك الخاصة', 'Votre lecteur. Vos listes.', 'Jouw speler. Jouw afspeellijsten.'),
          textAlign: TextAlign.center, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
        const SizedBox(height: 14),
        FutureBuilder<DeviceIdentity>(future: identity, builder: (context, snap) {
          if (snap.hasError) return OutlinedButton(onPressed: () => setState(() {
            identity = (widget.loadIdentity ?? DeviceIdentity.load)();
          }), child: Text(txt('Retry device identity','أعد محاولة معرف الجهاز','Réessayer l’identifiant','Apparaat-ID opnieuw proberen')));
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          return Column(children: [
            credential('Device ID', snap.data!.id),
            credential('Device Key', snap.data!.key, secret: true),
          ]);
        }),
        Text(widget.onPair == null
          ? txt('Local identifiers. Website pairing will be enabled after the service launches.',
            'معرّفات محلية. سيُفعّل الربط بعد إطلاق خدمة الموقع.',
            'Identifiants locaux. L’association sera activée après le lancement.',
            'Lokale ID’s. Koppeling wordt na de lancering geactiveerd.')
          : txt('Local identifiers. Use a separate temporary QR code to link online.',
            'معرّفات محلية. استعمل رمز QR مؤقتاً منفصلاً للربط.',
            'Identifiants locaux. Utilisez un code QR temporaire distinct.',
            'Lokale ID’s. Gebruik een aparte tijdelijke QR-code.'),
          style: const TextStyle(fontSize: 12, color: Colors.white70)),
        const SizedBox(height: 23),
        Row(children: [
          Icon(configured ? Icons.check_circle_outline : Icons.info_outline,
            color: configured ? const Color(0xFF1DE8DF) : Colors.white60),
          const SizedBox(width: 8),
          Expanded(child: Text(configured ? txt('Source saved','تم حفظ المصدر','Source enregistrée','Bron opgeslagen')
            : txt('No source added','لم تتم إضافة مصدر','Aucune source ajoutée','Geen bron toegevoegd'))),
        ]),
        const SizedBox(height: 14),
        FilledButton.icon(onPressed: busy ? null : () => add('m3u'),
          icon: const Icon(Icons.playlist_add_rounded), label: const Text('M3U URL')),
        const SizedBox(height: 8),
        OutlinedButton.icon(onPressed: busy ? null : () => add('xtream'),
          icon: const Icon(Icons.dns_rounded), label: const Text('Xtream Codes')),
        const SizedBox(height: 8),
        OutlinedButton.icon(onPressed: busy || widget.onPair == null ? null : () => add('website'),
          icon: const Icon(Icons.qr_code_rounded),
          label: Text(widget.onPair != null
            ? txt('Link via website','الربط عبر الموقع','Associer via le site','Koppelen via website')
            : txt('Website linking · coming soon','الربط بالموقع · قريباً','Association web · bientôt','Website koppelen · binnenkort'))),
        const SizedBox(height: 8),
        TextButton(onPressed: busy ? null : (widget.onContinue ?? () => Navigator.pop(context)),
          child: Text(configured ? txt('Continue','متابعة','Continuer','Doorgaan')
            : txt('Explore player','استكشاف المشغل','Explorer le lecteur','Speler verkennen'))),
        if (busy) const LinearProgressIndicator(),
      ]),
    )))),
  );
}
