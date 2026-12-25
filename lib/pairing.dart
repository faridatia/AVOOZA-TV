import 'trial.dart' show TrialApi;
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'startup.dart' show setupText, DeviceIdentity;

Uri? pairingOrigin(String value) {
  final uri = Uri.tryParse(value.trim());
  if (uri == null || uri.scheme != 'https' || uri.host.isEmpty ||
      uri.userInfo.isNotEmpty || uri.hasQuery || uri.hasFragment ||
      (uri.path.isNotEmpty && uri.path != '/')) return null;
  return uri.replace(path: '');
}
Uri? sourceUri(Object? input) {
  if (input is! String || input.length > 8192) return null;
  final uri = Uri.tryParse(input.trim());
  if (uri == null || !['https','http'].contains(uri.scheme) || uri.host.isEmpty ||
      uri.userInfo.isNotEmpty || uri.hasFragment) return null;
  return uri;
}

class LinkedSource {
  final String type, url, server, username, password;
  const LinkedSource._(this.type, this.url, this.server, this.username, this.password);
  factory LinkedSource.fromJson(Object? value) {
    if (value is! Map) throw const FormatException('invalid source');
    if (value['type'] == 'remove') return const LinkedSource._('remove','','','','');
    if (value['type'] == 'm3u' && sourceUri(value['url']) != null) {
      return LinkedSource._('m3u', sourceUri(value['url'])!.toString(), '', '', '');
    }
    final server = sourceUri(value['server']);
    final user = value['username'], pass = value['password'];
    if (value['type'] == 'xtream' && server != null && !server.hasQuery &&
        user is String && user.isNotEmpty && user.length <= 512 &&
        pass is String && pass.isNotEmpty && pass.length <= 512) {
      return LinkedSource._('xtream', '', server.toString(), user, pass);
    }
    throw const FormatException('invalid source');
  }
  String get host => Uri.parse(type == 'm3u' ? url : server).host;
}

class LinkSession {
  final String code, pollToken, deviceId;
  final DateTime expires;
  const LinkSession(this.code, this.pollToken, this.expires, this.deviceId);
  Uri qr(Uri origin) => origin.replace(path: '/pair', fragment: 'device=$deviceId&code=$code');
}

class PairingApi {
  static const configuredOrigin = String.fromEnvironment('AVOOZA_PAIRING_ORIGIN');
  static Uri? get origin => pairingOrigin(configuredOrigin);
  final Uri base;
  final http.Client _client;
  PairingApi(this.base, {http.Client? client}) : _client = client ?? http.Client() {
    if (pairingOrigin(base.toString()) == null) throw ArgumentError('HTTPS origin required');
  }

  Future<Map<String, dynamic>> _post(String route, {String? token, Map<String,dynamic> data = const {}}) async {
    final req = http.Request('POST', base.resolve(route))..followRedirects = false;
    req.headers.addAll({
      'Content-Type':'application/json',
      'Accept':'application/json',
      if (token != null) 'Authorization':'Bearer $token',
    });
    req.body = jsonEncode(data);
    try {
      final response = await _client.send(req).timeout(const Duration(seconds: 12));
      final result = await http.Response.fromStream(response).timeout(const Duration(seconds: 12));
      if (result.statusCode == 404 && route != '/v1/pair/start') throw const PairingExpired();
      if (result.statusCode == 404) throw const PairingFailure('endpoint');
      if (result.statusCode >= 300 && result.statusCode < 400) throw const PairingFailure('redirect');
      if (result.statusCode == 429) throw const PairingFailure('rate');
      if (result.statusCode < 200 || result.statusCode >= 300) throw const PairingFailure('server');
      final json = jsonDecode(result.body);
      if (json is! Map<String, dynamic>) throw const PairingFailure('endpoint');
      return json;
    } on PairingExpired { rethrow; }
      on PairingFailure { rethrow; }
      on TimeoutException { throw const PairingFailure('timeout'); }
      on FormatException { throw const PairingFailure('endpoint'); }
      catch (e) {
        final diagnostic=e.toString().toLowerCase(); // classify locally; never display raw exception or URL
        if(diagnostic.contains('certificate')||diagnostic.contains('handshake')||diagnostic.contains('ssl')||diagnostic.contains('tls')){
          throw const PairingFailure('tls');
        }
        throw const PairingFailure('network');
      }
  }

  Future<LinkSession> start({required String deviceId, String? trialDevice}) async {
    if (!DeviceIdentity.validPublicId(deviceId)) throw const FormatException('invalid device ID');
    final obj = await _post('/v1/pair/start', data:{'device_id':deviceId,'manage':true,if(trialDevice!=null)'device':trialDevice});
    final code = obj['code'], token = obj['poll_token'], seconds = obj['expires_in'];
    if (code is! String || !RegExp(r'^[0-9]{8}$').hasMatch(code) ||
        token is! String || !RegExp(r'^[a-f0-9]{64}$').hasMatch(token) ||
        seconds is! int || seconds < 1 || seconds > 300) {
      throw const FormatException('invalid session');
    }
    return LinkSession(code, token, DateTime.now().add(Duration(seconds: seconds)), deviceId);
  }
  Future<LinkedSource?> poll(LinkSession session) async {
    if (!DateTime.now().isBefore(session.expires)) throw const PairingExpired();
    final obj = await _post('/v1/pair/status', token: session.pollToken);
    if (obj['status'] == 'waiting') return null;
    if (obj['status'] != 'ready') throw const FormatException('invalid status');
    return LinkedSource.fromJson(obj['source']);
  }
  Future<void> cancel(LinkSession session) async {
    try { await _post('/v1/pair/cancel', token: session.pollToken); } catch (_) {}
  }
  void close() => _client.close();
}

class PairingFailure implements Exception {
  final String kind;
  const PairingFailure(this.kind);
  @override String toString()=>kind;
}

class PairingExpired implements Exception {
  const PairingExpired();
}

class PairingPage extends StatefulWidget {
  final String lang;
  final Uri origin;
  final bool replacesSource;
  const PairingPage({super.key, required this.lang, required this.origin, required this.replacesSource});
  @override
  State<PairingPage> createState() => _PairingPageState();
}

class _PairingPageState extends State<PairingPage> {
  late final PairingApi api;
  LinkSession? session;
  LinkedSource? delivered;
  Timer? timer;
  bool starting = false, polling = false;
  String? issue;
  int attempt = 0;

  String t(String en, String ar, String fr, String nl) => setupText(widget.lang, en, ar, fr, nl);

  @override
  void initState() {
    super.initState();
    api = PairingApi(widget.origin);
    _begin();
  }

  Future<void> _begin() async {
    final generation = ++attempt;
    timer?.cancel();
    final old = session;
    if (old != null) unawaited(api.cancel(old));
    setState(() { starting = true; session = null; delivered = null; issue = null; });
    try {
      final identity = await DeviceIdentity.load();
      if (!mounted || generation != attempt) return;
      String? trialDevice;
      final trial = TrialApi(widget.origin);
      try {
        if (await trial.hasConsent()) {
          trialDevice = await const MethodChannel('com.avooza.player/trial').invokeMethod<String>('deviceHash');
        }
      } catch (_) { /* Pairing works independently of trial availability. */ }
      finally { trial.close(); }
      if (!mounted || generation != attempt) return;
      final linked = await api.start(deviceId: identity.id, trialDevice: trialDevice);
      if (!mounted || generation != attempt) { await api.cancel(linked); return; }
      setState(() => session = linked);
      timer = Timer.periodic(const Duration(seconds: 2), (_) => _poll());
    } on PairingFailure catch (e) {
      if (mounted && generation == attempt) setState(() => issue = e.kind);
    } catch (_) {
      if (mounted && generation == attempt) setState(() => issue = 'failed');
    } finally {
      if (mounted && generation == attempt) setState(() => starting = false);
    }
  }

  Future<void> _poll() async {
    final active = session;
    final generation = attempt;
    if (polling || active == null || delivered != null) return;
    polling = true;
    try {
      final received = await api.poll(active);
      if (!mounted || generation != attempt) return;
      if (received != null) {
        timer?.cancel();
        setState(() { delivered = received; session = null; issue = null; });
      } else {
        setState(() => issue = null);
      }
    } on PairingExpired {
      if (!mounted || generation != attempt) return;
      timer?.cancel();
      setState(() { session = null; issue = 'expired'; });
    } on PairingFailure catch(e) {
      if (mounted && generation == attempt) setState(() => issue = e.kind);
    } catch (_) {
      if (mounted && generation == attempt) setState(() => issue = 'retrying');
    } finally {
      polling = false;
    }
  }

  @override
  void dispose() {
    attempt++;
    timer?.cancel();
    final active = session;
    if (active == null) {
      api.close();
    } else {
      unawaited(api.cancel(active).whenComplete(api.close));
    }
    super.dispose();
  }

  String issueText(String kind)=>switch(kind){
    'expired'=>t('Code expired. Request a new one.','انتهت صلاحية الرمز. اطلب آخر.','Code expiré. Demandez-en un autre.','Code verlopen. Vraag een nieuwe aan.'),
    'tls'=>t('HTTPS certificate rejected. The website administrator must fix its certificate.','تعذر التحقق من شهادة HTTPS. يجب إصلاح شهادة الموقع على الخادم.','Certificat HTTPS refusé. L’administrateur doit le corriger.','HTTPS-certificaat geweigerd. De websitebeheerder moet het herstellen.'),
    'endpoint'=>t('Pairing API not found on the configured website. Contact AVOOZA support.','خدمة الربط غير موجودة على الموقع المحدد. تواصل مع دعم AVOOZA.','Service d’association introuvable sur ce site. Contactez AVOOZA.','Koppelservice niet gevonden op de ingestelde website. Neem contact op met AVOOZA.'),
    'redirect'=>t('The website redirects the pairing request. Configure the final HTTPS origin.','الموقع يعيد توجيه طلب الربط. يجب ضبط عنوان HTTPS النهائي.','Le site redirige l’association. Configurez l’adresse HTTPS finale.','De website stuurt het koppelverzoek door. Stel het definitieve HTTPS-adres in.'),
    'rate'=>t('Too many requests. Wait a minute and try again.','طلبات كثيرة. انتظر دقيقة ثم حاول.','Trop de requêtes. Réessayez dans une minute.','Te veel verzoeken. Probeer over een minuut opnieuw.'),
    'timeout'=>t('Website connection timed out. Try again.','انتهت مهلة الاتصال بالموقع. حاول مجدداً.','Délai de connexion dépassé. Réessayez.','Verbinding met website duurde te lang. Probeer opnieuw.'),
    _=>t('Website connection unavailable. Manual playlist setup is still available.','الاتصال بالموقع غير متاح؛ يمكن إضافة القائمة يدوياً.','Connexion au site indisponible. L’ajout manuel reste possible.','Websiteverbinding niet beschikbaar. Handmatig toevoegen blijft mogelijk.'),
  };
  Future<void> openWebsite(Uri url) async {
    try {
      if(!await launchUrl(url,mode:LaunchMode.externalApplication))throw const FormatException('unavailable');
    }catch(_){
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(t('Could not open browser. Copy the website address instead.','تعذر فتح المتصفح. انسخ عنوان الموقع.','Impossible d’ouvrir le navigateur. Copiez l’adresse.','Browser openen mislukt. Kopieer het websiteadres.'))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final active = session;
    final incoming = delivered;
    final website=widget.origin.resolve('/pair');
    return Scaffold(
      appBar: AppBar(title: Text(t('Website pairing','الربط عبر الموقع','Association web','Website koppelen'))),
      body: SafeArea(child: Center(child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: ListView(shrinkWrap: true, padding: const EdgeInsets.all(24), children: [
          if (starting) const Center(child: CircularProgressIndicator()),
          if (incoming != null) ...[
            const Icon(Icons.playlist_add_check_rounded, color: Color(0xFF22E4D6), size: 50),
            const SizedBox(height: 16),
            Text(incoming.type=='remove' ? t('Remove saved playlist?', 'حذف القائمة المحفوظة؟','Supprimer la liste enregistrée ?', 'Opgeslagen lijst verwijderen?') : t('Confirm import','تأكيد الاستيراد','Confirmer l’importation','Import bevestigen'),
                textAlign: TextAlign.center, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            if (incoming.type!='remove') Text('${incoming.type == 'm3u' ? 'M3U' : 'Xtream Codes'} · ${incoming.host}', textAlign: TextAlign.center),
            if (widget.replacesSource && incoming.type!='remove') Padding(padding: const EdgeInsets.all(12),
              child: Text(t('This replaces your saved playlist.','سيحل هذا محل قائمتك المحفوظة.',
                  'Cette liste remplacera votre liste enregistrée.','Dit vervangt je opgeslagen afspeellijst.'))),
            FilledButton(onPressed: () => Navigator.pop(context, incoming),
              child: Text(incoming.type=='remove' ? t('Remove','حذف','Supprimer','Verwijderen') : t('Import playlist','استيراد القائمة','Importer la liste','Lijst importeren'))),
            TextButton(onPressed: () => Navigator.pop(context),
              child: Text(t('Cancel','إلغاء','Annuler','Annuleren'))),
          ] else if (active != null) ...[
            Text(t('Scan to link your player','امسح الرمز لربط المشغل','Scannez pour associer le lecteur','Scan om de speler te koppelen'),
                textAlign: TextAlign.center, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
            const SizedBox(height: 14),
            Center(child: Container(padding: const EdgeInsets.all(10), color: Colors.white,
              child: QrImageView(data: active.qr(widget.origin).toString(), version: QrVersions.auto,
                size: 200, backgroundColor: Colors.white))),
            const SizedBox(height: 14),
            SelectableText(website.toString(),textAlign: TextAlign.center,textDirection:TextDirection.ltr),
            Wrap(alignment:WrapAlignment.center,children:[
              TextButton.icon(onPressed:()=>openWebsite(active.qr(widget.origin)),icon:const Icon(Icons.open_in_browser),
                label:Text(t('Open website','فتح الموقع','Ouvrir le site','Website openen'))),
              TextButton.icon(onPressed:()=>Clipboard.setData(ClipboardData(text:website.toString())),icon:const Icon(Icons.copy_rounded),
                label:Text(t('Copy website address','نسخ عنوان الموقع','Copier l’adresse','Websiteadres kopiëren'))),
            ]),
            const SizedBox(height: 7),
            Text('Device ID',textAlign:TextAlign.center,style:const TextStyle(color:Colors.white70)),
            SelectableText(active.deviceId,textDirection:TextDirection.ltr,textAlign:TextAlign.center,
              style:const TextStyle(fontSize:24,fontWeight:FontWeight.w800)),
            const SizedBox(height:12),
            Text(t('8-digit link code','رمز الربط (8 أرقام)','Code à 8 chiffres','8-cijferige koppelcode'),
              textAlign:TextAlign.center),
            SelectableText(active.code, textDirection: TextDirection.ltr, textAlign: TextAlign.center,
              style:const TextStyle(fontSize:32,letterSpacing:3,fontWeight:FontWeight.w900)),
            TextButton.icon(onPressed: () => Clipboard.setData(ClipboardData(text: active.code)),
              icon: const Icon(Icons.copy_rounded), label: Text(t('Copy link code','نسخ الرمز','Copier le code','Kopieer code'))),
            Text(t('This temporary code expires within five minutes. Do not share it.','ينتهي الرمز المؤقت خلال خمس دقائق. لا تشاركه.',
                'Ce code temporaire expire sous cinq minutes. Ne le partagez pas.','Deze tijdelijke code verloopt binnen vijf minuten. Deel hem niet.'),
                textAlign: TextAlign.center),
          ],
          if (issue != null) Padding(padding: const EdgeInsets.symmetric(vertical: 14),
            child: Text(issueText(issue!),
              textAlign: TextAlign.center)),
          if (incoming == null && !starting) OutlinedButton(onPressed: _begin,
            child: Text(t('New link code','رمز ربط جديد','Nouveau code','Nieuwe code'))),
        ]),
      ))),
    );
  }
}
