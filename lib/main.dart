
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'playlist.dart';
import 'artwork.dart';
import 'catalogue_cache.dart';
import 'country_labels.dart';
import 'package:country_flags/country_flags.dart';
import 'pro.dart';
import 'startup.dart';
import 'pairing.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  PaintingBinding.instance.imageCache.maximumSizeBytes=40*1024*1024;
  PaintingBinding.instance.imageCache.maximumSize=250;
  runApp(const AvoozaApp());
}

class AvoozaApp extends StatefulWidget {
  const AvoozaApp({super.key});

  @override
  State<AvoozaApp> createState() => _AvoozaAppState();
}

class _AvoozaAppState extends State<AvoozaApp> {
  String lang = 'en';
  bool ready = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    String saved = 'en';
    try {
      final p = await SharedPreferences.getInstance();
      saved = p.getString('language') ?? 'en';
    } catch (_) {}
    if (!mounted) return;
    setState(() { lang = saved; ready = true; });
  }

  Future<void> _setLang(String value) async {
    final p = await SharedPreferences.getInstance();
    await p.setString('language', value);
    if (!mounted) return;
    setState(() => lang = value);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'AVOOZA Player',
      theme: ThemeData(
        brightness: Brightness.dark,
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFF050817),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF745CFF),
          brightness: Brightness.dark,
        ),
      ),
      builder: (context, child) => Directionality(
        textDirection: lang == 'ar' ? TextDirection.rtl : TextDirection.ltr,
        child: ready ? ProGate(lang: lang, onLangChanged: _setLang, child: child!)
            : BrandedSplash(lang: lang),
      ),
      home: HomeShell(lang: lang, onLangChanged: _setLang),
    );
  }
}

String t(String lang, String key) {
  const data = {
    'en': {
      'addSource': 'Add M3U or Xtream Codes in Settings.',
      'needXtream': 'Xtream Codes account required.',
      'noRadio': 'No radio categories available.',
      'failed': 'Connection or playback failed.',
      'connected': 'Connected successfully.',
      'invalid': 'Invalid URL or account.',
      'home': 'Home',
      'live': 'Live TV',
      'movies': 'Movies',
      'series': 'Series',
      'radio': 'Radio',
      'settings': 'Settings',
      'language': 'Language',
      'watch': 'Watch Now',
      'stories': 'A World of Stories',
      'storySub': 'Global entertainment in your language.',
      'search': 'Search...',
      'channels': 'Channels',
      'categories': 'Categories',
      'all': 'All',
      'addM3u': 'Add / Change M3U',
      'xtream': 'Xtream Codes',
      'server': 'Server URL',
      'username': 'Username',
      'password': 'Password',
      'save': 'Save',
      'cancel': 'Cancel',
      'removeM3u': 'Remove M3U',
      'removeXtream': 'Remove Xtream account',
      'about': 'About AVOOZA Player',
      'noContent': 'No content available',
      'retry': 'Retry',
      'season': 'Season',
      'episodes': 'Episodes',
    },
    'ar': {
      'addSource': 'أضف M3U أو Xtream Codes من الإعدادات.',
      'needXtream': 'يلزم حساب Xtream Codes.',
      'noRadio': 'لا توجد باقات راديو.',
      'failed': 'تعذر الاتصال أو التشغيل.',
      'connected': 'تم الاتصال بنجاح.',
      'invalid': 'الرابط أو الحساب غير صالح.',
      'home': 'الرئيسية',
      'live': 'البث المباشر',
      'movies': 'الأفلام',
      'series': 'المسلسلات',
      'radio': 'الراديو',
      'settings': 'الإعدادات',
      'language': 'اللغة',
      'watch': 'شاهد الآن',
      'stories': 'عالم من القصص',
      'storySub': 'ترفيه عالمي بلغتك.',
      'search': 'بحث...',
      'channels': 'القنوات',
      'categories': 'الباقات والتصنيفات',
      'all': 'الكل',
      'addM3u': 'إضافة / تغيير M3U',
      'xtream': 'Xtream Codes',
      'server': 'رابط السيرفر',
      'username': 'اسم المستخدم',
      'password': 'كلمة المرور',
      'save': 'حفظ',
      'cancel': 'إلغاء',
      'removeM3u': 'حذف M3U',
      'removeXtream': 'حذف حساب Xtream',
      'about': 'حول AVOOZA Player',
      'noContent': 'لا يوجد محتوى',
      'retry': 'إعادة المحاولة',
      'season': 'الموسم',
      'episodes': 'الحلقات',
    },
    'fr': {
      'addSource': 'Ajoutez M3U ou Xtream Codes dans les paramètres.',
      'needXtream': 'Compte Xtream Codes requis.',
      'noRadio': 'Aucune catégorie radio disponible.',
      'failed': 'Échec de connexion ou de lecture.',
      'connected': 'Connexion réussie.',
      'invalid': 'URL ou compte invalide.',
      'home': 'Accueil',
      'live': 'TV en direct',
      'movies': 'Films',
      'series': 'Séries',
      'radio': 'Radio',
      'settings': 'Paramètres',
      'language': 'Langue',
      'watch': 'Regarder',
      'stories': 'Un monde d’histoires',
      'storySub': 'Divertissement mondial dans votre langue.',
      'search': 'Rechercher...',
      'channels': 'Chaînes',
      'categories': 'Bouquets et catégories',
      'all': 'Tout',
      'addM3u': 'Ajouter / modifier M3U',
      'xtream': 'Xtream Codes',
      'server': 'URL du serveur',
      'username': 'Nom d’utilisateur',
      'password': 'Mot de passe',
      'save': 'Enregistrer',
      'cancel': 'Annuler',
      'removeM3u': 'Supprimer M3U',
      'removeXtream': 'Supprimer le compte Xtream',
      'about': 'À propos de AVOOZA Player',
      'noContent': 'Aucun contenu disponible',
      'retry': 'Réessayer',
      'season': 'Saison',
      'episodes': 'Épisodes',
    },
    'nl': {
      'addSource': 'Voeg M3U of Xtream Codes toe in de instellingen.',
      'needXtream': 'Xtream Codes-account vereist.',
      'noRadio': 'Geen radiocategorieën beschikbaar.',
      'failed': 'Verbinding of afspelen mislukt.',
      'connected': 'Verbinding geslaagd.',
      'invalid': 'Ongeldige URL of account.',
      'home': 'Home',
      'live': 'Live TV',
      'movies': 'Films',
      'series': 'Series',
      'radio': 'Radio',
      'settings': 'Instellingen',
      'language': 'Taal',
      'watch': 'Nu kijken',
      'stories': 'Een wereld vol verhalen',
      'storySub': 'Wereldwijd entertainment in jouw taal.',
      'search': 'Zoeken...',
      'channels': 'Kanalen',
      'categories': 'Pakketten en categorieën',
      'all': 'Alles',
      'addM3u': 'M3U toevoegen / wijzigen',
      'xtream': 'Xtream Codes',
      'server': 'Server URL',
      'username': 'Gebruikersnaam',
      'password': 'Wachtwoord',
      'save': 'Opslaan',
      'cancel': 'Annuleren',
      'removeM3u': 'M3U verwijderen',
      'removeXtream': 'Xtream-account verwijderen',
      'about': 'Over AVOOZA Player',
      'noContent': 'Geen inhoud beschikbaar',
      'retry': 'Opnieuw proberen',
      'season': 'Seizoen',
      'episodes': 'Afleveringen',
    },
    'de': {
      'addSource': 'M3U oder Xtream Codes in den Einstellungen hinzufügen.',
      'needXtream': 'Xtream-Konto erforderlich.',
      'noRadio': 'Keine Radiokategorien verfügbar.',
      'failed': 'Verbindung oder Wiedergabe fehlgeschlagen.',
      'connected': 'Erfolgreich verbunden.',
      'invalid': 'Ungültige URL oder Konto.',
      'home': 'Startseite',
      'live': 'Live-TV',
      'movies': 'Filme',
      'series': 'Serien',
      'radio': 'Radio',
      'settings': 'Einstellungen',
      'language': 'Sprache',
      'watch': 'Jetzt ansehen',
      'stories': 'Eine Welt voller Geschichten',
      'storySub': 'Weltweite Unterhaltung in deiner Sprache.',
      'search': 'Suchen...',
      'channels': 'Sender',
      'categories': 'Pakete und Kategorien',
      'all': 'Alle',
      'addM3u': 'M3U hinzufügen / ändern',
      'xtream': 'Xtream Codes',
      'server': 'Server-URL',
      'username': 'Benutzername',
      'password': 'Passwort',
      'save': 'Speichern',
      'cancel': 'Abbrechen',
      'removeM3u': 'M3U entfernen',
      'removeXtream': 'Xtream-Konto entfernen',
      'about': 'Über AVOOZA Player',
      'noContent': 'Keine Inhalte verfügbar',
      'retry': 'Erneut versuchen',
      'season': 'Staffel',
      'episodes': 'Folgen',
    },
    'es': {
      'addSource': 'Añade M3U o Xtream Codes en ajustes.',
      'needXtream': 'Se requiere una cuenta Xtream.',
      'noRadio': 'No hay categorías de radio.',
      'failed': 'Error de conexión o reproducción.',
      'connected': 'Conexión correcta.',
      'invalid': 'URL o cuenta no válida.',
      'home': 'Inicio',
      'live': 'TV en directo',
      'movies': 'Películas',
      'series': 'Series',
      'radio': 'Radio',
      'settings': 'Ajustes',
      'language': 'Idioma',
      'watch': 'Ver ahora',
      'stories': 'Un mundo de historias',
      'storySub': 'Entretenimiento global en tu idioma.',
      'search': 'Buscar...',
      'channels': 'Canales',
      'categories': 'Paquetes y categorías',
      'all': 'Todo',
      'addM3u': 'Añadir / cambiar M3U',
      'xtream': 'Xtream Codes',
      'server': 'URL del servidor',
      'username': 'Usuario',
      'password': 'Contraseña',
      'save': 'Guardar',
      'cancel': 'Cancelar',
      'removeM3u': 'Eliminar M3U',
      'removeXtream': 'Eliminar cuenta Xtream',
      'about': 'Acerca de AVOOZA Player',
      'noContent': 'Sin contenido disponible',
      'retry': 'Reintentar',
      'season': 'Temporada',
      'episodes': 'Episodios',
    },
    'it': {
      'addSource': 'Aggiungi M3U o Xtream Codes nelle impostazioni.',
      'needXtream': 'Account Xtream richiesto.',
      'noRadio': 'Nessuna categoria radio disponibile.',
      'failed': 'Connessione o riproduzione non riuscita.',
      'connected': 'Connessione riuscita.',
      'invalid': 'URL o account non valido.',
      'home': 'Home',
      'live': 'TV in diretta',
      'movies': 'Film',
      'series': 'Serie',
      'radio': 'Radio',
      'settings': 'Impostazioni',
      'language': 'Lingua',
      'watch': 'Guarda ora',
      'stories': 'Un mondo di storie',
      'storySub': 'Intrattenimento globale nella tua lingua.',
      'search': 'Cerca...',
      'channels': 'Canali',
      'categories': 'Pacchetti e categorie',
      'all': 'Tutti',
      'addM3u': 'Aggiungi / modifica M3U',
      'xtream': 'Xtream Codes',
      'server': 'URL del server',
      'username': 'Nome utente',
      'password': 'Password',
      'save': 'Salva',
      'cancel': 'Annulla',
      'removeM3u': 'Rimuovi M3U',
      'removeXtream': 'Rimuovi account Xtream',
      'about': 'Informazioni su AVOOZA Player',
      'noContent': 'Nessun contenuto disponibile',
      'retry': 'Riprova',
      'season': 'Stagione',
      'episodes': 'Episodi',
    },
    'zh': {
      'addSource': '请在设置中添加 M3U 或 Xtream Codes。',
      'needXtream': '需要 Xtream 账户。',
      'noRadio': '暂无广播分类。',
      'failed': '连接或播放失败。',
      'connected': '连接成功。',
      'invalid': '网址或账户无效。',
      'home': '首页',
      'live': '直播电视',
      'movies': '电影',
      'series': '剧集',
      'radio': '广播',
      'settings': '设置',
      'language': '语言',
      'watch': '立即观看',
      'stories': '故事的世界',
      'storySub': '用你的语言享受全球娱乐。',
      'search': '搜索...',
      'channels': '频道',
      'categories': '套餐和分类',
      'all': '全部',
      'addM3u': '添加或更改 M3U',
      'xtream': 'Xtream Codes',
      'server': '服务器地址',
      'username': '用户名',
      'password': '密码',
      'save': '保存',
      'cancel': '取消',
      'removeM3u': '删除 M3U',
      'removeXtream': '删除 Xtream 账户',
      'about': '关于 AVOOZA Player',
      'noContent': '暂无内容',
      'retry': '重试',
      'season': '季',
      'episodes': '集',
    },
    'hi': {
      'addSource': 'सेटिंग्स में M3U या Xtream Codes जोड़ें।',
      'needXtream': 'Xtream खाता आवश्यक है।',
      'noRadio': 'कोई रेडियो श्रेणी उपलब्ध नहीं है।',
      'failed': 'कनेक्शन या प्लेबैक विफल।',
      'connected': 'कनेक्शन सफल।',
      'invalid': 'अमान्य URL या खाता।',
      'home': 'होम',
      'live': 'लाइव टीवी',
      'movies': 'फ़िल्में',
      'series': 'सीरीज़',
      'radio': 'रेडियो',
      'settings': 'सेटिंग्स',
      'language': 'भाषा',
      'watch': 'अभी देखें',
      'stories': 'कहानियों की दुनिया',
      'storySub': 'अपनी भाषा में वैश्विक मनोरंजन।',
      'search': 'खोजें...',
      'channels': 'चैनल',
      'categories': 'पैकेज और श्रेणियाँ',
      'all': 'सभी',
      'addM3u': 'M3U जोड़ें / बदलें',
      'xtream': 'Xtream Codes',
      'server': 'सर्वर URL',
      'username': 'उपयोगकर्ता नाम',
      'password': 'पासवर्ड',
      'save': 'सहेजें',
      'cancel': 'रद्द करें',
      'removeM3u': 'M3U हटाएँ',
      'removeXtream': 'Xtream खाता हटाएँ',
      'about': 'AVOOZA Player के बारे में',
      'noContent': 'कोई सामग्री उपलब्ध नहीं',
      'retry': 'फिर कोशिश करें',
      'season': 'सीज़न',
      'episodes': 'एपिसोड',
    },
  };
  return data[lang]?[key] ?? data['en']![key] ?? key;
}

class SourceStore {
  static const _secure = FlutterSecureStorage();
  static int revision=0;
  static const keys = ['m3u_url', 'xtream_server', 'xtream_username', 'xtream_password'];
  static Future<String> get(String key) async {
    final stored = await _secure.read(key: key);
    if (stored != null) return stored;
    final prefs = await SharedPreferences.getInstance();
    final legacy = prefs.getString(key);
    if (legacy == null) return '';
    await _secure.write(key: key, value: legacy);
    await prefs.remove(key);
    return legacy;
  }
  static Future<void> put(String key, String value) async {
    await _secure.write(key: key, value: value);
    revision++;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(key);
  }
  static Future<void> remove(String key) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(key);
    await _secure.delete(key: key);
    revision++;
  }
  static Future<void> clearXtream() async {
    for (final k in keys.skip(1)) { await remove(k); }
  }
}

class Channel {
  final String name;
  final String url;
  final String group;
  final String logo;
  final List<String> logoAlternatives;
  final Future<List<String>> Function()? loadLogo;
  final MediaKind kind;
  final String? alternateUrl;

  const Channel({
    required this.name,
    required this.url,
    required this.group,
    required this.logo,
    this.logoAlternatives=const [], this.loadLogo,
    this.kind = MediaKind.live,
    this.alternateUrl,
  });
  factory Channel.fromPlaylist(PlaylistEntry entry,Uri? source)=>Channel(
    name:entry.name,url:entry.url,group:entry.group,logo:entry.logo,
    logoAlternatives:entry.artworkAlternatives,kind:entry.kind,
    loadLogo:source==null?null:()=>PlaylistArtworkApi.fallback(source,entry));
}

class XtreamAccount {
  final String server;
  final String username;
  final String password;

  const XtreamAccount({
    required this.server,
    required this.username,
    required this.password,
  });

  @override bool operator ==(Object other)=>other is XtreamAccount&&other.cleanServer==cleanServer&&other.username==username&&other.password==password;
  @override int get hashCode=>Object.hash(cleanServer,username,password);

  String get cleanServer {
    var s = server.trim();
    while (s.endsWith('/')) {
      s = s.substring(0, s.length - 1);
    }
    return s;
  }

  String api(String action, [Map<String, String> extra = const {}]) {
    final params = {
      'username': username,
      'password': password,
      if (action.isNotEmpty) 'action': action,
      ...extra,
    };
    final uri = Uri.parse('$cleanServer/player_api.php')
        .replace(queryParameters: params);
    return uri.toString();
  }
}

class CategoryItem {
  final String id;
  final String name;
  const CategoryItem(this.id, this.name);
}

/// Keep explicit provider categories; a sole catch-all should not add a screen.
bool directMediaCatalogue(List<CategoryItem> categories) {
  if (categories.isEmpty) return true;
  if (categories.length != 1) return false;
  final name = categories.single.name.trim().toLowerCase();
  return const {'other','others','all','all movies','all series','vod','movies','films','series','autres','autre','tout','tous','غير مصنف','أخرى','الكل'}.contains(name);
}

class MovieItem {
  final int id;
  final String name;
  final String poster;
  final List<String> artworkAlternatives;
  final String extension;
  final String categoryId;
  final double rating;
  final int added;

  const MovieItem({
    required this.id,
    required this.name,
    required this.poster,
    this.artworkAlternatives = const [],
    required this.extension,
    required this.categoryId,
    required this.rating,
    this.added = 0,
  });

  factory MovieItem.fromJson(Map<String, dynamic> j, {Uri? base}) {
    final images = artworkUrls(base ?? Uri(), [j['poster'],j['poster_path'],j['movie_image'],j['cover_big'],j['cover'],j['stream_icon'],j['thumbnail'],j['image'],j['images']]);
    return MovieItem(
      id: int.tryParse(j['stream_id']?.toString() ?? '') ?? 0,
      name: j['name']?.toString() ?? 'Movie',
      poster: images.isEmpty ? '' : images.first,
      artworkAlternatives: images.skip(1).toList(),
      extension: j['container_extension']?.toString() ?? 'mp4',
      categoryId: j['category_id']?.toString() ?? '',
      rating: double.tryParse(j['rating']?.toString() ?? '') ?? 0,
      added: int.tryParse(j['added']?.toString() ?? '') ?? 0,
    );
  }
}

class SeriesItem {
  final int id;
  final String name;
  final String cover;
  final List<String> artworkAlternatives;
  final String categoryId;
  final String plot;
  final String rating;
  final int added;

  const SeriesItem({
    required this.id,
    required this.name,
    required this.cover,
    this.artworkAlternatives = const [],
    required this.categoryId,
    required this.plot,
    required this.rating,
    this.added=0,
  });

  factory SeriesItem.fromJson(Map<String, dynamic> j, {Uri? base}) {
    final images = artworkUrls(base ?? Uri(), [j['poster'],j['poster_path'],j['cover'],j['cover_big'],j['movie_image'],j['stream_icon'],j['thumbnail'],j['image'],j['images']]);
    return SeriesItem(
      id: int.tryParse(j['series_id']?.toString() ?? '') ?? 0,
      name: j['name']?.toString() ?? 'Series',
      cover: images.isEmpty ? '' : images.first,
      artworkAlternatives: images.skip(1).toList(),
      categoryId: j['category_id']?.toString() ?? '',
      plot: j['plot']?.toString() ?? '',
      rating: j['rating']?.toString() ?? '',
      added: int.tryParse((j['last_modified']??j['added'])?.toString()??'')??0,
    );
  }
}

Object? decodeProviderJson(Uint8List bytes)=>jsonDecode(utf8.decode(bytes,allowMalformed:true));
bool declaredVod(Map row) {
  final kind=(row['stream_type']??row['type']??'').toString().toLowerCase();
  return !const {'live','radio','channel','tv'}.contains(kind)&&!brandedFilmChannel(row['name']?.toString()??'');
}
List<MovieItem> parseMovieItems((List<dynamic>,String) input) {
  final base=Uri.parse(input.$2);
  return input.$1.whereType<Map>().where(declaredVod)
    .map((e)=>MovieItem.fromJson(Map<String,dynamic>.from(e),base:base)).where((e)=>e.id>0).toList();
}
List<SeriesItem> parseSeriesItems((List<dynamic>,String) input) {
  final base=Uri.parse(input.$2);
  return input.$1.whereType<Map>().where(declaredVod)
    .map((e)=>SeriesItem.fromJson(Map<String,dynamic>.from(e),base:base)).where((e)=>e.id>0).toList();
}

/// Retain only the newest 12 records without constructing an entire catalogue
/// on the UI isolate. Recency comes from the provider, not guesses.
List<Map> latestProviderRows(List<dynamic> data,{required bool series,required Uri base}) {
  final rows=data.whereType<Map>().where((row)=>declaredVod(row)&&
    (int.tryParse(row[series?'series_id':'stream_id']?.toString()??'')??0)>0&&
    (!series||!filmCollectionGroup((row['category_name']??row['group_title']??'').toString()))).toList();
  final art=<Map,List<String>>{};
  Iterable<String> images(Map row)=>art.putIfAbsent(row,()=>artworkUrls(base,[row['poster'],row['poster_path'],row['cover'],
    row['cover_big'],row['movie_image'],row['stream_icon'],row['thumbnail'],row['image'],row['images']]));
  return featuredEntries(rows,title:(row)=>row['name']?.toString()??'',
    added:(row)=>int.tryParse((series?(row['last_modified']??row['added']):row['added'])?.toString()??'')??0,artwork:images);
}
List<MovieItem> parseHomeMovies((List<dynamic>,String) input)=>
  parseMovieItems((latestProviderRows(input.$1,series:false,base:Uri.parse(input.$2)),input.$2));
List<SeriesItem> parseHomeSeries((List<dynamic>,String) input)=>
  parseSeriesItems((latestProviderRows(input.$1,series:true,base:Uri.parse(input.$2)),input.$2));

Map<String,List<String>> parseProviderLogoIndex((Uint8List,String) data) {
  final source=Uri.parse(data.$2);
  final entries=parsePlaylist(utf8.decode(data.$1,allowMalformed:true),source);
  final logos=<String,List<String>>{};
  for(final e in entries){
    if(![MediaKind.live,MediaKind.movie].contains(e.kind)||e.logo.isEmpty)continue;
    final id=providerStreamId(source,e);
    if(id==null)continue;
    final key='${e.kind.name}:$id';
    logos[key]=[...?(logos[key]),e.logo,...e.artworkAlternatives].toSet().take(12).toList();
    if(logos.length>=100000)break;
  }
  return logos;
}

List<(String,String,String,List<String>)> parseLiveRows((List<dynamic>,String) input){
  final base=Uri.parse(input.$2);
  return input.$1.whereType<Map>().where((m)=>(int.tryParse(m['stream_id']?.toString()??'')??0)>0).map((m){
    final id=m['stream_id'].toString();
    final logos=artworkUrls(base,[m['stream_icon'],m['logo'],m['tvg_logo'],m['tvg-logo'],m['icon'],m['image'],m['channel_logo'],m['logo_url'],m['stream_logo'],m['images']]);
    return (id,m['name']?.toString()??'Channel',m['category_id']?.toString()??'',logos);
  }).toList();
}

class XtreamService {
  static final _catalogueCache=CatalogueCache();
  static final _parsedCache=CatalogueCache(maxBytes:12*1024*1024,maxEntries:16);
  static final _client=http.Client();
  /// Resolve details artwork from the authorized provider response. No title
  /// matching, guesses, or calls to public metadata services.
  static List<String> detailArtworks(Uri base, dynamic payload) {
    if (payload is! Map) return [];
    final maps = [payload['info'],payload['movie_data'],payload['series_data'],
      payload['movie'],payload['metadata'],payload['data'],payload].whereType<Map>();
    final values = <Object?>[];
    for(final map in maps) {
      for(final key in const ['poster','poster_path','movie_image','cover_big','cover','stream_icon',
        'thumbnail','image','images','backdrop_path']) {
        values.add(map[key]);
      }
    }
    return artworkUrls(base,values);
  }
  static String detailArtwork(Uri base, dynamic payload) {
    final images = detailArtworks(base,payload);
    return images.isEmpty ? '' : images.first;
  }

  /// Bound optional lookups to keep playback and browsing responsive.
  static final _artworkCache = <(XtreamAccount,String,int),(DateTime,Future<List<String>>)>{};
  static int _artworkActive = 0;
  static final _artworkWaiters = <Completer<void>>[];
  static final _providerLogoCache = <XtreamAccount,(DateTime,Future<Map<String,List<String>>>)>{};

  /// Shared provider M3U fallback. Keep negative results briefly, so a large
  /// list of missing logos cannot repeatedly download the same catalogue.
  static Future<Map<String,List<String>>> providerLogos(XtreamAccount account) {
    final prior=_providerLogoCache[account];
    if(prior!=null && DateTime.now().difference(prior.$1)<const Duration(minutes:5))return prior.$2;
    if(_providerLogoCache.length>=4)_providerLogoCache.remove(_providerLogoCache.keys.first);
    final pending=_fetchProviderLogos(account);
    _providerLogoCache[account]=(DateTime.now(),pending);
    return pending;
  }
  static Future<Map<String,List<String>>> _fetchProviderLogos(XtreamAccount account) async {
    final client=http.Client();
    final logos=<String,List<String>>{};
    try{
      final source=Uri.parse(account.cleanServer+'/get.php').replace(queryParameters:{
        'username':account.username,'password':account.password,'type':'m3u_plus','output':'ts'});
      final request=http.Request('GET',source)..followRedirects=false
        ..headers['Accept']='*/*'..headers['User-Agent']='AVOOZA-Player/2.1';
      final response=await client.send(request).timeout(const Duration(seconds:8));
      if(response.statusCode!=200)return logos;
      var bytes=0;
      final clock=Stopwatch()..start();
      final bounded=response.stream.map((chunk){
        bytes+=chunk.length;
        if(bytes>64*1024*1024||clock.elapsed>const Duration(seconds:25))throw const FormatException('artwork catalogue limit');
        return chunk;
      });
      final builder=BytesBuilder(copy:false);
      await for(final chunk in bounded.timeout(const Duration(seconds:8))){builder.add(chunk);}
      return await compute(parseProviderLogoIndex,(builder.takeBytes(),source.toString()));
    }catch(_){/* Keep browsing available even if provider artwork fallback fails. */}
    finally{client.close();}
    return logos;
  }
  static Future<List<String>> playlistChannelArtworks(XtreamAccount account,String id) async {
    final images=await providerLogos(account).timeout(const Duration(seconds:32),onTimeout:()=> <String,List<String>>{});
    return images['live:$id']??[];
  }
  static Future<List<String>> playlistMovieArtworks(XtreamAccount account,int id) async {
    final images=await providerLogos(account).timeout(const Duration(seconds:32),onTimeout:()=> <String,List<String>>{});
    return images['movie:$id']??[];
  }
  static void clearArtworkCache(){_artworkCache.clear();_providerLogoCache.clear();_catalogueCache.clear();_parsedCache.clear();ArtworkLoader.clear();}

  static Future<List<String>> detailsPosters(XtreamAccount account, int id, {bool series = false}) {
    final action = series ? 'get_series_info' : 'get_vod_info';
    final key = (account,action,id);
    final old=_artworkCache[key];
    if(old!=null && DateTime.now().difference(old.$1)<const Duration(minutes:10))return old.$2;
    if (_artworkWaiters.length >= 24) return Future.value(<String>[]);
    if (_artworkCache.length >= 200) _artworkCache.remove(_artworkCache.keys.first);
    final pending = _loadArtwork(account,id,action,series);
    _artworkCache[key] = (DateTime.now(),pending);
    return pending;
  }

  static Future<List<String>> _loadArtwork(XtreamAccount account, int id, String action, bool series) async {
    if (_artworkActive >= 2) {
      final ready = Completer<void>();
      _artworkWaiters.add(ready);
      await ready.future;
      // Slot transferred by the completing request.
    } else {
      _artworkActive++;
    }
    final client = http.Client();
    try {
      final uri = Uri.parse(account.api(action,{(series ? 'series_id' : 'vod_id'): '$id'}));
      final request = http.Request('GET',uri)..followRedirects = false
        ..headers['Accept'] = 'application/json'
        ..headers['User-Agent'] = 'AVOOZA-Player/4.8';
      final response = await client.send(request).timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) return [];
      final bytes = <int>[];
      await for (final chunk in response.stream.timeout(const Duration(seconds: 8))) {
        bytes.addAll(chunk);
        if (bytes.length > 2000000) return [];
      }
      return detailArtworks(Uri.parse(account.cleanServer + '/'),jsonDecode(utf8.decode(bytes,allowMalformed:true)));
    } catch (_) {
      return [];
    } finally {
      client.close();
      if (_artworkWaiters.isEmpty) {
        _artworkActive--;
      } else {
        _artworkWaiters.removeAt(0).complete();
      }
    }
  }

  static Future<XtreamAccount?> loadAccount() async {
    final values=await Future.wait(['xtream_server','xtream_username','xtream_password'].map(SourceStore.get));
    final server=values[0],username=values[1],password=values[2];
    if (webUri(server) == null || username.isEmpty || password.isEmpty) return null;
    return XtreamAccount(
      server: server,
      username: username,
      password: password,
    );
  }

  static Future<dynamic> getJson(String url,{bool cached=false}) async {
    Future<(Object?,int)> fetch() async {
      final r=await _client.get(Uri.parse(url),headers:const {
        'User-Agent':'AVOOZA-Player/2.1','Accept':'application/json',
      }).timeout(const Duration(seconds:30));
      if(r.statusCode!=200)throw Exception('HTTP ${r.statusCode}');
      final bytes=r.bodyBytes;
      if(bytes.length>64*1024*1024)throw const FormatException('Catalogue too large');
      final data=bytes.length>256*1024?await compute(decodeProviderJson,bytes):decodeProviderJson(bytes);
      return (data,bytes.length);
    }
    return cached?await _catalogueCache.get(url,fetch):(await fetch()).$1;
  }

  static Future<List<CategoryItem>> categories(
    XtreamAccount a,
    String action,
  ) async {
    final data = await getJson(a.api(action),cached:true);
    if (data is! List) return [];
    return data.whereType<Map>().map((e) {
      final m = Map<String, dynamic>.from(e);
      return CategoryItem(
        m['category_id']?.toString() ?? '',
        m['category_name']?.toString() ?? 'Category',
      );
    }).where((e) => e.id.isNotEmpty).toList();
  }

  static Future<List<Channel>> liveStreams(XtreamAccount a,{String? categoryId}) async {
    final key=a.api('get_live_streams',categoryId==null?{}:{'category_id':categoryId});
    return (await _parsedCache.get(key,()async{
      final data=await getJson(key,cached:true);
      if(data is! List)return (<Channel>[],0);
      final input=(data,a.cleanServer+'/');
      final rows=data.length>800?await compute(parseLiveRows,input):parseLiveRows(input);
      final prefix='${a.cleanServer}/live/${Uri.encodeComponent(a.username)}/${Uri.encodeComponent(a.password)}';
      final channels=rows.map((row){
        final id=row.$1,logos=row.$4;
        return Channel(name:row.$2,group:row.$3,url:'$prefix/$id.ts',alternateUrl:'$prefix/$id.m3u8',
          logo:logos.isEmpty?'':logos.first,logoAlternatives:logos.skip(1).toList(),
          loadLogo:()=>playlistChannelArtworks(a,id));
      }).toList();
      return (channels,channels.length*640);
    })) as List<Channel>;
  }

  static Future<List<MovieItem>> movies(XtreamAccount a,{String? categoryId}) async {
    final key=a.api('get_vod_streams',categoryId==null?{}:{'category_id':categoryId});
    return (await _parsedCache.get(key,()async{
      final data=await getJson(key,cached:true);
      if(data is! List)return (<MovieItem>[],0);
      final input=(data,a.cleanServer+'/');
      final rows=data.length>800?await compute(parseMovieItems,input):parseMovieItems(input);
      return (rows,rows.length*640);
    })) as List<MovieItem>;
  }

  /// Home needs twelve cards, not the entire decoded film catalogue.
  static Future<List<MovieItem>> homeMovies(XtreamAccount a) async {
    final data=await getJson(a.api('get_vod_streams'),cached:true);
    if(data is! List)return [];
    final input=(data,a.cleanServer+'/');
    return data.length>800?await compute(parseHomeMovies,input):parseHomeMovies(input);
  }
  static Future<List<SeriesItem>> homeSeries(XtreamAccount a) async {
    final data=await getJson(a.api('get_series'),cached:true);
    if(data is! List)return [];
    final input=(data,a.cleanServer+'/');
    return data.length>800?await compute(parseHomeSeries,input):parseHomeSeries(input);
  }

  static Future<List<SeriesItem>> series(XtreamAccount a,{String? categoryId}) async{
    final key=a.api('get_series',categoryId==null?{}:{'category_id':categoryId});
    return (await _parsedCache.get(key,()async{
      final data=await getJson(key,cached:true);
      if(data is! List)return (<SeriesItem>[],0);
      final input=(data,a.cleanServer+'/');
      final rows=data.length>800?await compute(parseSeriesItems,input):parseSeriesItems(input);
      return (rows,rows.length*800);
    })) as List<SeriesItem>;
  }

  static Future<Map<String, dynamic>> seriesInfo(
    XtreamAccount a,
    int seriesId,
  ) async {
    final data = await getJson(
      a.api('get_series_info', {'series_id': '$seriesId'}),cached:true,
    );
    if (data is Map) return Map<String, dynamic>.from(data);
    return {};
  }
}

class HomeMovie {
  final String title, poster, url, rating;
  final int added;
  final List<String> artworkAlternatives;
  final Future<List<String>> Function()? loadPoster, loadBackup;
  final SeriesItem? series;
  final XtreamAccount? seriesAccount;
  final String? localSeriesKey;
  const HomeMovie(this.title, this.poster, this.url, {this.rating = '', this.added = 0, this.artworkAlternatives = const [], this.loadPoster, this.loadBackup, this.series, this.seriesAccount,this.localSeriesKey});
}

class HomeCatalogue {
  final List<HomeMovie> movies;
  final bool dated;
  const HomeCatalogue(this.movies, this.dated);
  static HomeCatalogue fromMovies(List<HomeMovie> items) {
    final selected=featuredEntries(items,title:(item)=>item.title,added:(item)=>item.added,
      artwork:(item)=>[item.poster,...item.artworkAlternatives]);
    final dated=selected.isNotEmpty&&selected.every((item)=>item.added>0);
    final generic=genericArtwork(selected.map((m)=>(m.title,[m.poster,...m.artworkAlternatives])));
    return HomeCatalogue(selected.map((m){
      final art=[m.poster,...m.artworkAlternatives]
        .where((url)=>possiblePosterUrl(url)&&!generic.contains(url)).toSet().toList();
      Future<List<String>> Function()? clean(Future<List<String>> Function()? load) =>
        load==null?null:()async=>(await load()).where((url)=>possiblePosterUrl(url)&&!generic.contains(url)).toList();
      return HomeMovie(m.title,art.isEmpty?'':art.first,m.url,
        rating:m.rating,added:m.added,artworkAlternatives:art.skip(1).toList(),
        loadPoster:clean(m.loadPoster),loadBackup:clean(m.loadBackup),series:m.series,seriesAccount:m.seriesAccount,localSeriesKey:m.localSeriesKey);
    }).toList(), dated);
  }

  static Future<HomeCatalogue> load() async {
    final account = await XtreamService.loadAccount();
    if (account != null) {
      final data = await XtreamService.homeMovies(account);
      return fromMovies(data.map((movie) {
        final ext = RegExp(r'^[A-Za-z0-9]+$').hasMatch(movie.extension) ? movie.extension : 'mp4';
        final url = '${account.cleanServer}/movie/${Uri.encodeComponent(account.username)}/${Uri.encodeComponent(account.password)}/${movie.id}.$ext';
        return HomeMovie(movie.name, movie.poster, url,
          rating: movie.rating > 0 ? movie.rating.toString() : '', added: movie.added,
          artworkAlternatives: movie.artworkAlternatives,
           loadPoster: () => XtreamService.detailsPosters(account,movie.id));
      }).toList());
    }
    final source = await SourceStore.get('m3u_url');
    if (source.isEmpty) return const HomeCatalogue([], false);
    final list = await PlaylistCache.get(source);
    final input=(list,MediaKind.movie);
    final latest=list.length>800?await compute(latestLocalEntries,input):latestLocalEntries(input);
    return fromMovies(latest.map((item) => HomeMovie(item.name,item.logo,item.url,added:item.added,artworkAlternatives:item.artworkAlternatives,
        loadBackup:()=>PlaylistArtworkApi.fallback(Uri.parse(source),item))).toList());
  }
  static Future<HomeCatalogue> loadSeries() async {
    final account=await XtreamService.loadAccount();
    if(account!=null){
      final data=await XtreamService.homeSeries(account);
      return fromMovies(data.map((series)=>HomeMovie(series.name,series.cover,'',
        rating:series.rating,added:series.added,artworkAlternatives:series.artworkAlternatives,
        series:series,seriesAccount:account,loadPoster:()=>XtreamService.detailsPosters(account,series.id,series:true))).toList());
    }
    final source=await SourceStore.get('m3u_url');
    if(source.isEmpty)return const HomeCatalogue([],false);
    final list=await PlaylistCache.get(source);
    final input=(list,MediaKind.series);
    final latest=list.length>800?await compute(latestLocalEntries,input):latestLocalEntries(input);
    return fromMovies(latest.map((e)=>HomeMovie(seriesTitle(e.name),e.logo,e.url,added:e.added,
      artworkAlternatives:e.artworkAlternatives,localSeriesKey:seriesTitleKey(e.name),
      loadPoster:()=>PlaylistArtworkApi.seriesArtwork(Uri.parse(source),e.name))).toList());
  }

}

class HomeShell extends StatefulWidget {
  final String lang;
  final ValueChanged<String> onLangChanged;

  const HomeShell({
    super.key,
    required this.lang,
    required this.onLangChanged,
  });

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int index = 0;
  int revision = 0;
  final PageController pageController=PageController();
  bool checking = true, configured = false, showSetup = false;
  Future<HomeCatalogue>? catalogue, seriesCatalogue;

  @override
  void initState() {
    super.initState();
    _refreshSource(initial: true);
  }

  @override
  void dispose(){pageController.dispose();super.dispose();}

  Future<bool> _refreshSource({bool initial = false}) async {
    bool found = false;
    XtreamAccount? account;
    try {
      account=await XtreamService.loadAccount();
      found = account != null || webUri(await SourceStore.get('m3u_url')) != null;
    } catch (_) {}
    if (!mounted) return false;
    final sourceRevision=SourceStore.revision;
    setState(() {
      checking = false;
      configured = found;
      if (initial) showSetup = !found;
      catalogue = found ? HomeCatalogue.load() : null;
      catalogue?.then<void>((_) {}, onError: (Object _, StackTrace __) {});
      seriesCatalogue= catalogue==null?null:catalogue!.then<void>((_) {},
        onError:(Object _,StackTrace __){}).then<HomeCatalogue>((_)=>SourceStore.revision==sourceRevision?
          HomeCatalogue.loadSeries():const HomeCatalogue([],false));
      seriesCatalogue?.then<void>((_) {},onError:(Object _,StackTrace __){});
      revision++;
    });
    final current=account;
    if(current!=null){
      unawaited(XtreamService.categories(current,'get_live_categories').then<void>((_) {},onError:(Object _,StackTrace __){}));
      unawaited(XtreamService.categories(current,'get_vod_categories').then<void>((_) {},onError:(Object _,StackTrace __){}));
      unawaited(XtreamService.categories(current,'get_series_categories').then<void>((_) {},onError:(Object _,StackTrace __){}));
    }
    return found;
  }

  Future<bool> _sourceSettings(String source) async {
    final before=SourceStore.revision;
    await Navigator.push(context, MaterialPageRoute(builder: (_) =>
      SettingsPage(lang: widget.lang, onLangChanged: widget.onLangChanged, initialSource: source)));
    if(SourceStore.revision==before)return configured;
    PlaylistCache.clear(); XtreamService.clearArtworkCache();
    return _refreshSource();
  }

  Future<bool> _pairViaWebsite() async {
    final origin = PairingApi.origin;
    if (origin == null) return configured;
    final selected = await Navigator.push<LinkedSource>(context, MaterialPageRoute(builder: (_) =>
      PairingPage(lang: widget.lang, origin: origin, replacesSource: configured)));
    if (!mounted || selected == null) return configured;
    final prior = <String,String>{};
    try {
      for (final key in SourceStore.keys) { prior[key] = await SourceStore.get(key); }
      if (selected.type == 'remove') {
        await SourceStore.remove('m3u_url');
        await SourceStore.clearXtream();
      } else if (selected.type == 'm3u') {
        await SourceStore.put('m3u_url', selected.url);
        await SourceStore.clearXtream();
      } else {
        await SourceStore.put('xtream_server', selected.server);
        await SourceStore.put('xtream_username', selected.username);
        await SourceStore.put('xtream_password', selected.password);
        await SourceStore.remove('m3u_url');
      }
    } catch (_) {
      if (prior.length == SourceStore.keys.length) {
        try {
          for (final entry in prior.entries) {
            if (entry.value.isEmpty) { await SourceStore.remove(entry.key); }
            else { await SourceStore.put(entry.key, entry.value); }
          }
        } catch (_) { /* Existing settings can be inspected and re-entered manually. */ }
      }
      PlaylistCache.clear(); XtreamService.clearArtworkCache();
      await _refreshSource();
      throw const FormatException('source import failed');
    }
    PlaylistCache.clear(); XtreamService.clearArtworkCache();
    return _refreshSource();
  }

  Future<void> _device() async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) =>
      DeviceSetupPage(lang: widget.lang, configured: configured, onAddSource: _sourceSettings,
        onPair: PairingApi.origin == null ? null : _pairViaWebsite)));
  }

  void _select(int i) {
    if(i==index)return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(()=>index=i);
    if(pageController.hasClients)pageController.jumpToPage(i);
  }

  @override
  Widget build(BuildContext context) {
    if (checking) return BrandedSplash(lang: widget.lang);
    if (showSetup) return DeviceSetupPage(lang: widget.lang, configured: configured,
      onAddSource: _sourceSettings, onPair: PairingApi.origin == null ? null : _pairViaWebsite,
      onContinue: () => setState(() => showSetup = false));
    final wide = MediaQuery.sizeOf(context).width >= 850;
    final pages = [
      HomePage(
        lang: widget.lang,
        openSettings: _settings,
        openDevice: _device,
        sourceConfigured: configured,
        key: ValueKey('home_$revision'), catalogue: catalogue,
        seriesCatalogue: seriesCatalogue, active:index==0,
        onReload: () { PlaylistCache.clear(); XtreamService.clearArtworkCache(); _refreshSource(); },
        openTab: _select,
      ),
      LivePage(
        key: ValueKey('live_$revision'),
        lang: widget.lang,
      ),
      MoviesPage(
        key: ValueKey('movies_$revision'),
        lang: widget.lang,
      ),
      SeriesPage(
        key: ValueKey('series_$revision'),
        lang: widget.lang,
      ),
      RadioPage(
        key: ValueKey('radio_$revision'),
        lang: widget.lang,
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF070B1B),
        title: const Row(
          children: [
            BrandMark(size: 36),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'AVOOZA PLAYER',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: _language,
            icon: const Icon(Icons.language_rounded),
          ),
          IconButton(
            onPressed: _settings,
            icon: const Icon(Icons.settings_rounded),
          ),
        ],
      ),
      body: Row(children: [
        if (wide) NavigationRail(
          selectedIndex: index, onDestinationSelected: _select,
          backgroundColor: const Color(0xFF090B20),
          labelType: NavigationRailLabelType.all,
          destinations: [
            NavigationRailDestination(icon: const Icon(Icons.home_rounded), label: Text(t(widget.lang, 'home'))),
            NavigationRailDestination(icon: const Icon(Icons.live_tv_rounded), label: Text(t(widget.lang, 'live'))),
            NavigationRailDestination(icon: const Icon(Icons.movie_rounded), label: Text(t(widget.lang, 'movies'))),
            NavigationRailDestination(icon: const Icon(Icons.video_library_rounded), label: Text(t(widget.lang, 'series'))),
            NavigationRailDestination(icon: const Icon(Icons.radio_rounded), label: Text(t(widget.lang, 'radio'))),
          ],
        ),
        Expanded(child: NeonBackground(
          child: PageView.builder(controller:pageController,physics:const NeverScrollableScrollPhysics(),
            itemCount:pages.length,itemBuilder:(context,i)=>_RetainedTab(key:ValueKey((revision,i)),
              child:TickerMode(enabled:index==i,child:pages[i]))),
        )),
      ]),
      bottomNavigationBar: wide ? null : NavigationBar(
        selectedIndex: index,
        onDestinationSelected: _select,
        backgroundColor: const Color(0xFF070B1B),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home_rounded),
            label: t(widget.lang, 'home'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.live_tv_outlined),
            selectedIcon: const Icon(Icons.live_tv_rounded),
            label: t(widget.lang, 'live'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.movie_outlined),
            selectedIcon: const Icon(Icons.movie_rounded),
            label: t(widget.lang, 'movies'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.video_library_outlined),
            selectedIcon: const Icon(Icons.video_library_rounded),
            label: t(widget.lang, 'series'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.radio_outlined),
            selectedIcon: const Icon(Icons.radio_rounded),
            label: t(widget.lang, 'radio'),
          ),
        ],
      ),
    );
  }

  void _language() {
    const langs = {
      'en': 'English',
      'ar': 'العربية',
      'fr': 'Français',
      'nl': 'Nederlands',
      'de': 'Deutsch',
      'es': 'Español',
      'it': 'Italiano',
      'zh': '简体中文',
      'hi': 'हिन्दी',

    };

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF0D1128),
      builder: (_) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: langs.entries.map((e) {
            return ListTile(
              leading: const Icon(Icons.language_rounded),
              title: Text(e.value),
              trailing: widget.lang == e.key
                  ? const Icon(Icons.check_circle_rounded)
                  : null,
              onTap: () {
                widget.onLangChanged(e.key);
                Navigator.pop(context);
              },
            );
          }).toList(),
        ),
      ),
    );
  }

  Future<void> _settings() async {
    final before=SourceStore.revision;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SettingsPage(
          lang: widget.lang,
          onLangChanged: widget.onLangChanged,
        ),
      ),
    );
    if (!mounted || SourceStore.revision==before) return;
    PlaylistCache.clear(); XtreamService.clearArtworkCache();
    await _refreshSource();
  }
}

/// Keep scroll/search state without the IndexedStack laying out all catalogues.
class _RetainedTab extends StatefulWidget {
  final Widget child;
  const _RetainedTab({super.key,required this.child});
  @override State<_RetainedTab> createState()=>_RetainedTabState();
}
class _RetainedTabState extends State<_RetainedTab> with AutomaticKeepAliveClientMixin {
  @override bool get wantKeepAlive=>true;
  @override Widget build(BuildContext context){super.build(context);return widget.child;}
}

class NeonBackground extends StatelessWidget {
  final Widget child;
  const NeonBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF050817),
            Color(0xFF0C1230),
            Color(0xFF160B36),
          ],
        ),
      ),
      child: child,
    );
  }
}

class HomePage extends StatefulWidget {
  final String lang;
  final ValueChanged<int> openTab;
  final VoidCallback openSettings;
  final VoidCallback? openDevice, onReload;
  final bool sourceConfigured;
  final Future<HomeCatalogue>? catalogue,seriesCatalogue;
  final bool active;

  const HomePage({super.key, required this.lang, required this.openTab,
    required this.openSettings, this.openDevice, this.onReload,
    this.sourceConfigured = false, this.catalogue,this.seriesCatalogue,this.active=true});

  @override State<HomePage> createState()=>_HomePageState();
}
class _HomePageState extends State<HomePage>{
  int _heroIndex=0, _filmCount=0;
  Timer? _rotate;
  String get lang=>widget.lang;
  bool get sourceConfigured=>widget.sourceConfigured;
  VoidCallback get openSettings=>widget.openSettings;
  VoidCallback? get openDevice=>widget.openDevice;
  VoidCallback? get onReload=>widget.onReload;
  ValueChanged<int> get openTab=>widget.openTab;
  Future<HomeCatalogue>? get catalogue=>widget.catalogue;
  @override void initState(){super.initState();_observeMovies();}
  @override void didUpdateWidget(covariant HomePage old){
    super.didUpdateWidget(old);
    if(old.catalogue!=widget.catalogue){_heroIndex=0;_filmCount=0;_observeMovies();}
    else if(old.active!=widget.active){_startRotation();}
  }
  void _observeMovies(){
    _rotate?.cancel();
    final pending=widget.catalogue;
    pending?.then<void>((data){
      if(!mounted||widget.catalogue!=pending)return;
      _filmCount=data.movies.length;_startRotation();
    },onError:(Object _,StackTrace __){});
  }
  void _startRotation(){
    _rotate?.cancel();
    if(widget.active && _filmCount>1){
      _rotate=Timer.periodic(const Duration(seconds:8),(_){
        if(mounted && widget.active && TickerMode.of(context))setState(()=>_heroIndex++);
      });
    }
  }
  @override void dispose(){_rotate?.cancel();super.dispose();}
  String txt(String en, String ar, String fr, String nl) => setupText(lang, en, ar, fr, nl);

  void play(BuildContext context, HomeMovie movie) => Navigator.push(context,
    MaterialPageRoute(builder: (_) => movie.series!=null&&movie.seriesAccount!=null
      ? SeriesDetailsPage(lang:lang,account:movie.seriesAccount!,series:movie.series!)
      : movie.localSeriesKey!=null?LocalSeriesEpisodesPage(lang:lang,title:movie.title,seriesKey:movie.localSeriesKey!):VodPlayerPage(lang: lang, title: movie.title, url: movie.url)));

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.all(16),
    child: Center(child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 1400),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        ProStatusCard(lang:lang),
        FutureBuilder<HomeCatalogue>(future: catalogue, builder: (context, snap) {
          final library = snap.data;
          final filmCount=library?.movies.length??0;
          final featured = library != null && library.movies.isNotEmpty ? library.movies[_heroIndex%library.movies.length] : null;
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _hero(context, featured),
            if(filmCount>1)
              Row(mainAxisAlignment:MainAxisAlignment.end,children:[
                IconButton(tooltip:txt('Previous film','الفيلم السابق','Film précédent','Vorige film'),
                  onPressed:()=>setState(()=>_heroIndex=(_heroIndex+filmCount-1)%filmCount),
                  icon:const Icon(Icons.chevron_left)),
                Text('${_heroIndex%filmCount+1} / $filmCount',style:const TextStyle(color:Colors.white70)),
                IconButton(tooltip:txt('Next film','الفيلم التالي','Film suivant','Volgende film'),
                  onPressed:()=>setState(()=>_heroIndex++),icon:const Icon(Icons.chevron_right))
              ]),
            if (sourceConfigured && snap.connectionState == ConnectionState.waiting)
              const Padding(padding: EdgeInsets.symmetric(vertical: 14), child: LinearProgressIndicator()),
            if (sourceConfigured && snap.hasError)
              Padding(padding: const EdgeInsets.only(top: 14), child: OutlinedButton.icon(
                onPressed: onReload, icon: const Icon(Icons.refresh), label: Text(t(lang,'retry')))),
            if (library != null && library.movies.isNotEmpty) ...[
              const SizedBox(height: 24),
              Row(children: [
                Expanded(child: Text(library.dated
                  ? txt('Recently added films','أحدث الأفلام المضافة','Films récemment ajoutés','Recent toegevoegde films')
                  : txt('Films from your playlist','أفلام من قائمتك','Films de votre liste','Films uit je afspeellijst'),
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800))),
                TextButton(onPressed: () => openTab(2), child: Text(t(lang,'all'))),
              ]),
              const SizedBox(height: 8),
              SizedBox(height: 220, child: ListView.separated(scrollDirection: Axis.horizontal,
                itemCount: library.movies.length, separatorBuilder: (_, __) => const SizedBox(width: 14),
                itemBuilder: (_, i) {
                  final movie = library.movies[i];
                  return SizedBox(width: 126, child: PosterCard(title: movie.title,
                    key: ValueKey((movie.title,movie.added)), image: movie.poster, rating: movie.rating, alternatives: movie.artworkAlternatives, loadCandidates: movie.loadPoster, loadBackup: movie.loadBackup,
                    icon: Icons.movie_rounded, onTap: () => play(context, movie)));
                })),
            ],
          ]);
        }),
        if(widget.seriesCatalogue!=null)FutureBuilder<HomeCatalogue>(
          future:widget.seriesCatalogue,builder:(context,snap){
            final library=snap.data;
            if(library==null||library.movies.isEmpty)return const SizedBox.shrink();
            return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              const SizedBox(height:18),
              Row(children:[
                Expanded(child:Text(library.dated?
                  txt('Recently updated series','أحدث المسلسلات المحدثة','Séries récemment mises à jour','Recent bijgewerkte series'):
                  txt('Series from your playlist','مسلسلات من قائمتك','Séries de votre liste','Series uit je afspeellijst'),
                  style:const TextStyle(fontSize:20,fontWeight:FontWeight.w800))),
                TextButton(onPressed:()=>openTab(3),child:Text(t(lang,'all'))),
              ]),
              const SizedBox(height:8),
              SizedBox(height:220,child:ListView.separated(scrollDirection:Axis.horizontal,
                itemCount:library.movies.length,separatorBuilder:(_,__)=>const SizedBox(width:14),
                itemBuilder:(_,i){
                  final series=library.movies[i];
                  return SizedBox(width:126,child:PosterCard(key:ValueKey((series.title,series.added)),
                    title:series.title,image:series.poster,rating:series.rating,alternatives:series.artworkAlternatives,
                    loadCandidates:series.loadPoster,icon:Icons.video_library_rounded,onTap:()=>play(context,series)));
                })),
            ]);
          }),
        const SizedBox(height: 18),
        LayoutBuilder(builder: (context, constraints) {
          final count = constraints.maxWidth >= 740 ? 4 : constraints.maxWidth >= 270 ? 2 : 1;
          return GridView.count(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: count, crossAxisSpacing: 12, mainAxisSpacing: 12,
            mainAxisExtent: 118,
            children: [
              _tile(t(lang, 'live'), Icons.live_tv_rounded, const Color(0xFF31CFFF), () => openTab(1)),
              _tile(t(lang, 'movies'), Icons.movie_rounded, const Color(0xFFB88CFF), () => openTab(2)),
              _tile(t(lang, 'series'), Icons.video_library_rounded, const Color(0xFFF595D1), () => openTab(3)),
              _tile(t(lang, 'radio'), Icons.radio_rounded, const Color(0xFFFFB96C), () => openTab(4)),
            ]);
        }),
        const SizedBox(height: 14),
        Wrap(spacing: 10, runSpacing: 6, children: [
          OutlinedButton.icon(onPressed: openSettings, icon: const Icon(Icons.settings_rounded), label: Text(t(lang, 'settings'))),
          if (openDevice != null) OutlinedButton.icon(onPressed: openDevice,
            icon: const Icon(Icons.devices_rounded), label: Text(txt('Device','الجهاز','Appareil','Apparaat'))),
          if (onReload != null) OutlinedButton.icon(onPressed: onReload,
            icon: const Icon(Icons.refresh_rounded), label: Text(txt('Refresh','تحديث','Actualiser','Vernieuwen'))),
        ]),
      ]),
    )),
  );

  Widget _hero(BuildContext context, HomeMovie? featured) {
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: [Color(0xFF25114E), Color(0xFF111A3B), Color(0xFF0B1020)]),
        border: Border.all(color: const Color(0xFF514280))),
      child: Stack(children: [
        if (featured != null)
          PositionedDirectional(end: 0, top: 0, bottom: 0, width: MediaQuery.sizeOf(context).width>=850?340:180,
            child: ProviderArtworkImage(key: ValueKey((featured.title,featured.added)), image: featured.poster,
              alternatives: featured.artworkAlternatives, loadCandidates: featured.loadPoster, loadBackup: featured.loadBackup, posterOnly:true,cacheWidth:480,fallback: const SizedBox.shrink())),
        if (featured != null)
          Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(
            begin: AlignmentDirectional.centerStart, end: AlignmentDirectional.centerEnd,
            colors: const [Color(0xFF121435), Color(0xF5121435), Color(0x22121435)], stops: const [0, .56, 1])))),
        Padding(padding: const EdgeInsets.all(21), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const BrandMark(size: 60),
          const SizedBox(height: 14),
          Text(featured?.title ?? t(lang,'stories'), maxLines: 3, overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 30, height: 1.05, fontWeight: FontWeight.w900)),
          const SizedBox(height: 10),
          Text(sourceConfigured ? (featured != null && featured.rating.isNotEmpty ? '★ ${featured.rating}' : t(lang,'storySub'))
            : txt('Add an authorized playlist to start watching.', 'أضف قائمة تشغيل مصرح بها للبدء.',
              'Ajoutez une liste autorisée pour commencer.', 'Voeg een toegestane afspeellijst toe.'),
            style: const TextStyle(color: Colors.white70)),
          const SizedBox(height: 17),
          FilledButton.icon(onPressed: featured != null ? () => play(context, featured)
            : sourceConfigured ? () => openTab(1) : openDevice ?? openSettings,
            icon: Icon(sourceConfigured ? Icons.play_arrow_rounded : Icons.playlist_add_rounded),
            label: Text(sourceConfigured ? t(lang, 'watch') : txt('Add playlist','إضافة قائمة','Ajouter une liste','Lijst toevoegen'))),
        ])),
      ]),
    );
  }

  Widget _tile(String title, IconData icon, Color accent, VoidCallback onTap) => InkWell(
    onTap: onTap, borderRadius: BorderRadius.circular(18),
    focusColor: accent.withOpacity(.22),
    child: Container(padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(18),
        color: const Color(0xFF141A32), border: Border.all(color: accent.withOpacity(.36))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 31, color: accent),
        const Spacer(),
        Text(title, maxLines: 2, overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
      ])),
  );
}

String? categoryFlag(String name) {
  final code=categoryCountryCode(name);
  return code==null?null:String.fromCharCodes(code.codeUnits.map((c)=>c+127397));
}

class CountryTileFlag extends StatelessWidget {
  final String code;
  const CountryTileFlag({super.key,required this.code});
  @override Widget build(BuildContext context)=>CountryFlag.fromCountryCode(code,
    theme:const ImageTheme(width:48,height:32,shape:RoundedRectangle(5)));
}

class CategoryGrid extends StatefulWidget {
  final String lang;
  final String title;
  final List<CategoryItem> categories;
  final void Function(CategoryItem) onTap;

  const CategoryGrid({
    super.key,
    required this.lang,
    required this.title,
    required this.categories,
    required this.onTap,
  });

  @override
  State<CategoryGrid> createState() => _CategoryGridState();
}

class _CategoryGridState extends State<CategoryGrid> {
  String query = '';

  IconData _iconFor(String name) {
    final n = name.toLowerCase();
    if (n.contains('sport') || n.contains('bein')) return Icons.sports_soccer;
    if (n.contains('kid') || n.contains('cartoon')) return Icons.child_care;
    if (n.contains('news')) return Icons.newspaper;
    if (n.contains('movie') || n.contains('film')) return Icons.movie;
    if (n.contains('series')) return Icons.video_library;
    if (n.contains('radio')) return Icons.radio;
    if (n.contains('music')) return Icons.music_note;
    return Icons.folder_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final term=query.trim().toLowerCase();
    final categories=term.isEmpty?widget.categories:widget.categories.where((item){
      final code=categoryCountryCode(item.name);
      final country=code==null?null:categoryCountryName(code,widget.lang);
      return item.name.toLowerCase().contains(term)||(country?.toLowerCase().contains(term)??false);
    }).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.title.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
            child: Text(
              widget.title,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 4),
          child: TextField(
            onChanged: (value) => setState(() => query = value),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search_rounded),
              hintText: t(widget.lang, 'search'),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
            ),
          ),
        ),
        Expanded(
          child: categories.isEmpty
              ? Center(child: Text(t(widget.lang, 'noContent')))
              : GridView.builder(
            padding: const EdgeInsets.all(14),
            itemCount: categories.length,
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 260,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              mainAxisExtent: 108,
            ),
            itemBuilder: (_, i) {
              final c = categories[i];
              final code=categoryCountryCode(c.name);
              final country=code==null?null:categoryCountryName(code,widget.lang);
              final label=country!=null&&c.name.trim().length<=3?country:c.name;
              return InkWell(
                onTap: () => widget.onTap(c),
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    gradient: LinearGradient(
                      colors: [
                        const Color(0xFF17223D),
                        code != null ? const Color(0xFF203450) : const Color(0xFF302050),
                      ],
                    ),
                    border: Border.all(
                      color: Colors.white.withOpacity(.08),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (code != null) CountryTileFlag(code:code)
                      else Icon(_iconFor(c.name), size: 30, color: const Color(0xFF75E3EB)),
                      const Spacer(),
                      Text(
                        label,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class ChannelLogo extends StatelessWidget {
  final Channel channel;
  final double size;

  const ChannelLogo({
    super.key,
    required this.channel,
    this.size = 52,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: const Color(0xFF20284A),
        borderRadius: BorderRadius.circular(12),
      ),
      child: ClipRRect(borderRadius:BorderRadius.circular(8),
        child:ProviderArtworkImage(key:ValueKey(channel.name),image:channel.logo,
          alternatives:channel.logoAlternatives,loadBackup:channel.loadLogo,fit:BoxFit.contain,cacheWidth:144,
          fallback:_fallback())),
    );
  }

  Widget _fallback() {
    // A readable monogram, not a fabricated broadcaster logo.
    final clean = channel.name.replaceFirst(RegExp(r'^\s*[A-Za-z]{2,3}\s*[:|_-]\s*'), '').trim();
    final words = clean.split(RegExp(r'\s+')).where((w)=>w.isNotEmpty).take(2);
    final letters = words.map((w)=>String.fromCharCodes(w.runes.take(1))).join().toUpperCase();
    return Center(child: Text(letters.isEmpty ? 'TV' : letters,
      style: TextStyle(color: const Color(0xFFD8C8FF), fontSize: size * .30,
        fontWeight: FontWeight.w900), maxLines: 1));
  }
}

class LivePage extends StatefulWidget {
  final String lang;

  const LivePage({
    super.key,
    required this.lang,
  });

  @override
  State<LivePage> createState() => _LivePageState();
}

class _LivePageState extends State<LivePage> {
  bool loading = true;
  String? error;

  XtreamAccount? account;
  List<CategoryItem> categories = [];
  List<Channel> m3uChannels = [];

  @override
  void initState() {
    super.initState();
    _loadRoot();
  }

  Future<void> _loadRoot() async {
    setState(() {
      loading = true;
      error = null;
    });

    try {
      account = await XtreamService.loadAccount();

      if (account != null) {
        final cats = await XtreamService.categories(
          account!,
          'get_live_categories',
        );
        if (!mounted) return;
        setState(() {
          categories = cats;
          loading = false;
        });
        return;
      }

      final m3u = await SourceStore.get('m3u_url');
      if (m3u.isEmpty) {
        if (mounted) setState(() => loading = false);
        return;
      }
      final result = (await PlaylistCache.get(m3u))
          .where((e) => e.kind == MediaKind.live)
          .map((e) => Channel.fromPlaylist(e,webUri(m3u))).toList();
      final groups = result.map((e) => e.group).toSet().toList()..sort();

      if (!mounted) return;
      setState(() {
        m3uChannels = result;
        categories = groups
            .map((g) => CategoryItem(g, g))
            .toList();
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        loading = false;
        error = 'failed';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (error != null) {
      return Center(
        child: FilledButton.icon(
          onPressed: _loadRoot,
          icon: const Icon(Icons.refresh),
          label: Text(t(widget.lang, 'retry')),
        ),
      );
    }

    if (categories.isEmpty) {
      return _empty(
        t(widget.lang, 'addSource'),
      );
    }

    return CategoryGrid(
      lang: widget.lang,
      title: t(widget.lang, 'categories'),
      categories: categories,
      onTap: (cat) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => LiveCategoryPage(
              lang: widget.lang,
              title: cat.name,
              account: account,
              categoryId: account != null ? cat.id : null,
              localChannels: account == null
                  ? m3uChannels.where((c) => c.group == cat.name).toList()
                  : null,
            ),
          ),
        );
      },
    );
  }

  Widget _empty(String text) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Text(text, textAlign: TextAlign.center),
      ),
    );
  }
}

class LiveCategoryPage extends StatefulWidget {
  final String lang;
  final String title;
  final XtreamAccount? account;
  final String? categoryId;
  final List<Channel>? localChannels;
  final bool embedded;

  const LiveCategoryPage({
    super.key,
    required this.lang,
    required this.title,
    required this.account,
    required this.categoryId,
    required this.localChannels,
    this.embedded = false,
  });

  @override
  State<LiveCategoryPage> createState() => _LiveCategoryPageState();
}

class _LiveCategoryPageState extends State<LiveCategoryPage> {
  final search = TextEditingController();
  Timer? searchDebounce;
  List<Channel> all = [];
  List<Channel> visible = [];
  bool loading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    search.addListener(_filter);
    _load();
  }

  @override
  void dispose() {
    searchDebounce?.cancel();
    search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final data = widget.account != null
          ? await XtreamService.liveStreams(
              widget.account!,
              categoryId: widget.categoryId,
            )
          : (widget.localChannels ?? []);

      if (!mounted) return;
      setState(() {
        error = null;
        all = data;
        final q = search.text.toLowerCase().trim();
        visible = q.isEmpty?data:data.where((c) => c.name.toLowerCase().contains(q)).toList();
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        loading = false;
        error = 'failed';
      });
    }
  }

  void _filter() {
    searchDebounce?.cancel();
    searchDebounce=Timer(const Duration(milliseconds:130),(){
      if(!mounted)return;
      final q=search.text.toLowerCase().trim();
      setState(()=>visible=q.isEmpty?all:all.where((item)=>item.name.toLowerCase().contains(q)).toList());
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: widget.embedded ? null : AppBar(title: Text(widget.title)),
      body: NeonBackground(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(14),
              child: TextField(
                controller: search,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: t(widget.lang, 'search'),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
              ),
            ),
            Expanded(
              child: loading
                  ? const Center(child: CircularProgressIndicator())
                  : error != null
                      ? Center(child: FilledButton(onPressed: _load, child: Text(t(widget.lang, 'retry'))))
                      : all.isNotEmpty && all.every((c) => c.kind == MediaKind.movie || c.kind == MediaKind.series)
                        ? GridView.builder(cacheExtent:160,
                            padding: const EdgeInsets.all(14),
                            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                              maxCrossAxisExtent: 180, mainAxisExtent: 240,
                              mainAxisSpacing: 12, crossAxisSpacing: 12),
                            itemCount: visible.length,
                            itemBuilder: (_, i) {
                              final c = visible[i];
                              return PosterCard(key:ValueKey(c.url),title: c.name, image: c.logo, rating: '',alternatives:c.logoAlternatives,loadBackup:c.loadLogo,
                                icon: c.kind == MediaKind.movie ? Icons.movie_rounded : Icons.video_library_rounded,
                                onTap: () => Navigator.push(context, MaterialPageRoute(
                                  builder: (_) => VodPlayerPage(lang: widget.lang, title: c.name, url: c.url))));
                            })
                        : ListView.separated(cacheExtent:160,
                          padding: const EdgeInsets.all(14),
                          itemCount: visible.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 8),
                          itemBuilder: (_, i) {
                            final c = visible[i];

                            return ListTile(
                              tileColor: Colors.white.withOpacity(.06),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(18),
                              ),
                              leading: ChannelLogo(channel: c, size: 60),
                              title: Text(
                                c.name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              trailing:
                                  const Icon(Icons.play_arrow_rounded),
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => (c.kind == MediaKind.movie || c.kind == MediaKind.series)
                                      ? VodPlayerPage(lang: widget.lang, title: c.name, url: c.url)
                                      : PlayerPage(
                                      lang: widget.lang,
                                      channels: all,
                                      initialIndex: all.indexOf(c),
                                    ),
                                  ),
                                );
                              },
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A playlist-backed show opens its actual episodes, rather than playing an
/// arbitrary first/latest stream. The shared playlist cache avoids refetching.
class LocalSeriesEpisodesPage extends StatefulWidget {
  final String lang,title,seriesKey;
  const LocalSeriesEpisodesPage({super.key,required this.lang,required this.title,required this.seriesKey});
  @override State<LocalSeriesEpisodesPage> createState()=>_LocalSeriesEpisodesPageState();
}
class _LocalSeriesEpisodesPageState extends State<LocalSeriesEpisodesPage>{
  late Future<List<Channel>> pending;
  @override void initState(){super.initState();pending=load();}
  Future<List<Channel>> load()async{
    final source=await SourceStore.get('m3u_url');
    if(source.isEmpty)return [];
    final list=await PlaylistCache.get(source);
    final uri=webUri(source);
    final input=(list,widget.seriesKey);
    final episodes=list.length>800?await compute(filterSeriesEpisodes,input):filterSeriesEpisodes(input);
    return episodes.map((e)=>Channel.fromPlaylist(e,uri)).toList();
  }
  @override Widget build(BuildContext context)=>FutureBuilder<List<Channel>>(future:pending,builder:(context,snap){
    if(snap.connectionState==ConnectionState.done&&!snap.hasError&&snap.data?.isNotEmpty==true){
      return LiveCategoryPage(lang:widget.lang,title:widget.title,account:null,categoryId:null,localChannels:snap.data!);
    }
    return Scaffold(appBar:AppBar(title:Text(widget.title)),body:Center(child:
      snap.connectionState!=ConnectionState.done?const CircularProgressIndicator():
      snap.hasError?FilledButton(onPressed:()=>setState(()=>pending=load()),child:Text(t(widget.lang,'retry'))):
      Text(t(widget.lang,'noContent'))));
  });
}

Map<String,List<int>> localShowIndex(List<String> names){
  final shows=<String,List<int>>{};
  for(var i=0;i<names.length;i++){shows.putIfAbsent(seriesTitleKey(names[i]),()=>[]).add(i);}
  return shows;
}

/// Series cards are lazy and search is debounced. Selecting one opens only
/// that show's existing playlist episodes (in the original provider order).
class LocalSeriesShowsPage extends StatefulWidget {
  final String lang,title;
  final List<Channel> episodes;
  final bool embedded;
  const LocalSeriesShowsPage({super.key,required this.lang,required this.title,required this.episodes,this.embedded=false});
  @override State<LocalSeriesShowsPage> createState()=>_LocalSeriesShowsPageState();
}
class _LocalSeriesShowsPageState extends State<LocalSeriesShowsPage>{
  late Future<Map<String,List<int>>> pending;
  Timer? debounce;
  String query='';
  @override void initState(){super.initState();pending=loadIndex();}
  Future<Map<String,List<int>>> loadIndex(){
    final names=widget.episodes.map((e)=>e.name).toList();
    return names.length>800?compute(localShowIndex,names):Future.value(localShowIndex(names));
  }
  @override void dispose(){debounce?.cancel();super.dispose();}
  @override Widget build(BuildContext context)=>Scaffold(appBar:widget.embedded?null:AppBar(title:Text(widget.title)),
    body:NeonBackground(child:Column(children:[
      Padding(padding:const EdgeInsets.fromLTRB(14,8,14,4),child:TextField(
        decoration:InputDecoration(prefixIcon:const Icon(Icons.search_rounded),hintText:t(widget.lang,'search'),
          border:OutlineInputBorder(borderRadius:BorderRadius.circular(16))),
        onChanged:(text){debounce?.cancel();debounce=Timer(const Duration(milliseconds:130),(){
          if(mounted)setState(()=>query=text.trim().toLowerCase());
        });})),
      Expanded(child:FutureBuilder<Map<String,List<int>>>(future:pending,builder:(context,snap){
        if(snap.hasError)return Center(child:FilledButton(onPressed:()=>setState(()=>pending=loadIndex()),child:Text(t(widget.lang,'retry'))));
        if(!snap.hasData)return const Center(child:CircularProgressIndicator());
        final shows=snap.data!;
        final keys=shows.keys.where((key)=>query.isEmpty||key.contains(query)).toList();
        if(keys.isEmpty)return Center(child:Text(t(widget.lang,'noContent')));
        return GridView.builder(cacheExtent:160,padding:const EdgeInsets.all(14),itemCount:keys.length,
          gridDelegate:const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent:185,mainAxisExtent:240,
            crossAxisSpacing:12,mainAxisSpacing:12),
          itemBuilder:(context,i){
            final indices=shows[keys[i]]!;
            final first=widget.episodes[indices.first],title=seriesTitle(first.name);
            final candidates=<String>{};
            for(final index in indices.take(12)){
              final e=widget.episodes[index];
              candidates.addAll([e.logo,...e.logoAlternatives].where(possiblePosterUrl));
              if(candidates.length>=6)break;
            }
            final images=candidates.take(6).toList();
            return PosterCard(key:ValueKey(keys[i]),title:title,image:images.isEmpty?'':images.first,
              alternatives:images.skip(1).toList(),loadCandidates:first.loadLogo,rating:'',
              icon:Icons.video_library_rounded,onTap:()=>Navigator.push(context,MaterialPageRoute(
                builder:(_)=>LiveCategoryPage(lang:widget.lang,title:title,account:null,categoryId:null,
                  localChannels:indices.map((index)=>widget.episodes[index]).toList()))));
          });
      })),
    ])));
}

class LocalMediaPage extends StatefulWidget {
  final String lang;
  final MediaKind kind;
  const LocalMediaPage({super.key, required this.lang, required this.kind});
  @override
  State<LocalMediaPage> createState() => _LocalMediaPageState();
}
class _LocalMediaPageState extends State<LocalMediaPage> {
  late Future<List<Channel>> future;
  Future<List<Channel>> load() async {
    final source = await SourceStore.get('m3u_url');
    if (source.isEmpty) return [];
    final uri=webUri(source);
    return (await PlaylistCache.get(source))
        .where((e) => e.kind == widget.kind)
        .map((e) => Channel.fromPlaylist(e,uri)).toList();
  }
  @override
  void initState() { super.initState(); future = load(); }
  @override
  Widget build(BuildContext context) => FutureBuilder<List<Channel>>(
    future: future,
    builder: (context, snap) {
      if (snap.connectionState != ConnectionState.done) {
        return const Center(child: CircularProgressIndicator());
      }
      if (snap.hasError) return Center(child: FilledButton(
        onPressed: () => setState(() => future = load()),
        child: Text(t(widget.lang, 'retry'))));
      final channels = snap.data ?? [];
      if (channels.isEmpty) return Center(child: Text(t(widget.lang, 'noContent')));
      final groups = channels.map((e) => e.group).toSet().toList()..sort();
      if (directMediaCatalogue(groups.map((g)=>CategoryItem(g,g)).toList())) {
        if(widget.kind==MediaKind.series)return LocalSeriesShowsPage(lang:widget.lang,title:t(widget.lang,'series'),episodes:channels,embedded:true);
        return LiveCategoryPage(lang:widget.lang,title:t(widget.lang,widget.kind == MediaKind.movie ? 'movies' : 'series'),
          account:null,categoryId:null,localChannels:channels,embedded:true);
      }
      return CategoryGrid(lang: widget.lang, title: t(widget.lang, 'categories'),
        categories: groups.map((e) => CategoryItem(e, e)).toList(),
        onTap: (c) => Navigator.push(context, MaterialPageRoute(
          builder: (_) => widget.kind==MediaKind.series?
            LocalSeriesShowsPage(lang:widget.lang,title:c.name,episodes:channels.where((e)=>e.group==c.id).toList()):
            LiveCategoryPage(lang: widget.lang, title: c.name,account: null, categoryId: null,
              localChannels: channels.where((e) => e.group == c.id).toList()))));
    },
  );
}

class MoviesPage extends StatefulWidget {
  final String lang;
  const MoviesPage({super.key, required this.lang});

  @override
  State<MoviesPage> createState() => _MoviesPageState();
}

class _MoviesPageState extends State<MoviesPage> {
  bool loading = true;
  String? error;
  XtreamAccount? account;
  List<CategoryItem> categories = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if(mounted)setState((){loading=true;error=null;});
    try {
      account = await XtreamService.loadAccount();
      if (account == null) {
        if (!mounted) return;
        setState(() => loading = false);
        return;
      }

      final cats = await XtreamService.categories(
        account!,
        'get_vod_categories',
      );

      if (!mounted) return;
      setState(() {
        categories = cats;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        loading = false;
        error = 'failed';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (error != null) {
      return Center(
        child: FilledButton.icon(
          onPressed: _load,
          icon: const Icon(Icons.refresh),
          label: Text(t(widget.lang, 'retry')),
        ),
      );
    }

    if (account == null) {
      return LocalMediaPage(lang: widget.lang, kind: MediaKind.movie);
    }

    if (directMediaCatalogue(categories)) {
      return MovieCategoryPage(lang:widget.lang,account:account!,
        category:CategoryItem('',t(widget.lang,'movies')), embedded:true);
    }

    return CategoryGrid(
      lang: widget.lang,
      title: t(widget.lang, 'categories'),
      categories: categories,
      onTap: (cat) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => MovieCategoryPage(
              lang: widget.lang,
              account: account!,
              category: cat,
            ),
          ),
        );
      },
    );
  }

  Widget _needXtream() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Text(
          t(widget.lang, 'needXtream'),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}

class MovieCategoryPage extends StatefulWidget {
  final String lang;
  final XtreamAccount account;
  final CategoryItem category;
  final bool embedded;

  const MovieCategoryPage({
    super.key,
    required this.lang,
    required this.account,
    required this.category,
    this.embedded = false,
  });

  @override
  State<MovieCategoryPage> createState() => _MovieCategoryPageState();
}

class _MovieCategoryPageState extends State<MovieCategoryPage> {
  final search = TextEditingController();
  Timer? searchDebounce;
  List<MovieItem> all = [];
  List<MovieItem> visible = [];
  bool loading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    search.addListener(_filter);
    _load();
  }

  @override
  void dispose() {
    searchDebounce?.cancel();
    search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final data = await XtreamService.movies(
        widget.account,
        categoryId: widget.category.id.isEmpty ? null : widget.category.id,
      );
      if (!mounted) return;
      setState(() {
        error = null;
        all = data;
        final q=search.text.toLowerCase().trim();
        visible=q.isEmpty?data:data.where((item)=>item.name.toLowerCase().contains(q)).toList();
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        loading = false;
        error = 'failed';
      });
    }
  }

  void _filter() {
    searchDebounce?.cancel();
    searchDebounce=Timer(const Duration(milliseconds:130),(){
      if(!mounted)return;
      final q=search.text.toLowerCase().trim();
      setState(()=>visible=q.isEmpty?all:all.where((item)=>item.name.toLowerCase().contains(q)).toList());
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: widget.embedded ? null : AppBar(title: Text(widget.category.name)),
      body: NeonBackground(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(14),
              child: TextField(
                controller: search,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: t(widget.lang, 'search'),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
              ),
            ),
            Expanded(
              child: loading
                  ? const Center(child: CircularProgressIndicator())
                  : error != null
                      ? Center(child: FilledButton(onPressed: _load, child: Text(t(widget.lang, 'retry'))))
                      : _grid(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _grid() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final columns = w >= 1000
            ? 8
            : w >= 700
                ? 6
                : w >= 500
                    ? 4
                    : 3;

        return GridView.builder(cacheExtent:160,
          padding: const EdgeInsets.all(12),
          itemCount: visible.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 10,
            mainAxisSpacing: 14,
            childAspectRatio: .56,
          ),
          itemBuilder: (_, i) {
            final m = visible[i];
            return PosterCard(
              key: ValueKey(m.id), title: m.name,
              image: m.poster,
              alternatives: m.artworkAlternatives,
              loadCandidates: () => XtreamService.detailsPosters(widget.account,m.id),
              rating: m.rating > 0 ? m.rating.toString() : '',
              icon: Icons.movie_rounded,
              onTap: () {
                final ext = m.extension.isEmpty ? 'mp4' : m.extension;
                final url =
                    '${widget.account.cleanServer}/movie/${Uri.encodeComponent(widget.account.username)}/${Uri.encodeComponent(widget.account.password)}/${m.id}.$ext';
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => VodPlayerPage(
                      lang: widget.lang,
                      title: m.name,
                      url: url,
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}

class SeriesPage extends StatefulWidget {
  final String lang;
  const SeriesPage({super.key, required this.lang});

  @override
  State<SeriesPage> createState() => _SeriesPageState();
}

class _SeriesPageState extends State<SeriesPage> {
  bool loading = true;
  String? error;
  XtreamAccount? account;
  List<CategoryItem> categories = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if(mounted)setState((){loading=true;error=null;});
    try {
      account = await XtreamService.loadAccount();
      if (account == null) {
        if (!mounted) return;
        setState(() => loading = false);
        return;
      }

      final cats = await XtreamService.categories(
        account!,
        'get_series_categories',
      );

      if (!mounted) return;
      setState(() {
        categories = cats;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        loading = false;
        error = 'failed';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());

    if (error != null) {
      return Center(
        child: FilledButton.icon(
          onPressed: _load,
          icon: const Icon(Icons.refresh),
          label: Text(t(widget.lang, 'retry')),
        ),
      );
    }

    if (account == null) {
      return LocalMediaPage(lang: widget.lang, kind: MediaKind.series);
    }

    if (directMediaCatalogue(categories)) {
      return SeriesCategoryPage(lang:widget.lang,account:account!,
        category:CategoryItem('',t(widget.lang,'series')), embedded:true);
    }

    return CategoryGrid(
      lang: widget.lang,
      title: t(widget.lang, 'categories'),
      categories: categories,
      onTap: (cat) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => SeriesCategoryPage(
              lang: widget.lang,
              account: account!,
              category: cat,
            ),
          ),
        );
      },
    );
  }
}

class SeriesCategoryPage extends StatefulWidget {
  final String lang;
  final XtreamAccount account;
  final CategoryItem category;
  final bool embedded;

  const SeriesCategoryPage({
    super.key,
    required this.lang,
    required this.account,
    required this.category,
    this.embedded = false,
  });

  @override
  State<SeriesCategoryPage> createState() => _SeriesCategoryPageState();
}

class _SeriesCategoryPageState extends State<SeriesCategoryPage> {
  final search = TextEditingController();
  Timer? searchDebounce;
  List<SeriesItem> all = [];
  List<SeriesItem> visible = [];
  bool loading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    search.addListener(_filter);
    _load();
  }

  @override
  void dispose() {
    searchDebounce?.cancel();
    search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final data = await XtreamService.series(
        widget.account,
        categoryId: widget.category.id.isEmpty ? null : widget.category.id,
      );
      if (!mounted) return;
      setState(() {
        error = null;
        all = data;
        final q=search.text.toLowerCase().trim();
        visible=q.isEmpty?data:data.where((item)=>item.name.toLowerCase().contains(q)).toList();
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        loading = false;
        error = 'failed';
      });
    }
  }

  void _filter() {
    searchDebounce?.cancel();
    searchDebounce=Timer(const Duration(milliseconds:130),(){
      if(!mounted)return;
      final q=search.text.toLowerCase().trim();
      setState(()=>visible=q.isEmpty?all:all.where((item)=>item.name.toLowerCase().contains(q)).toList());
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: widget.embedded ? null : AppBar(title: Text(widget.category.name)),
      body: NeonBackground(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(14),
              child: TextField(
                controller: search,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: t(widget.lang, 'search'),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
              ),
            ),
            Expanded(
              child: loading
                  ? const Center(child: CircularProgressIndicator())
                  : error != null
                      ? Center(child: FilledButton(onPressed: _load, child: Text(t(widget.lang, 'retry'))))
                      : _grid(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _grid() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final columns = w >= 1000
            ? 8
            : w >= 700
                ? 6
                : w >= 500
                    ? 4
                    : 3;

        return GridView.builder(cacheExtent:160,
          padding: const EdgeInsets.all(12),
          itemCount: visible.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 10,
            mainAxisSpacing: 14,
            childAspectRatio: .56,
          ),
          itemBuilder: (_, i) {
            final s = visible[i];
            return PosterCard(
              key: ValueKey(s.id), title: s.name,
              image: s.cover,
              alternatives: s.artworkAlternatives,
              loadCandidates: () => XtreamService.detailsPosters(widget.account,s.id,series: true),
              rating: s.rating,
              icon: Icons.video_library_rounded,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => SeriesDetailsPage(
                      lang: widget.lang,
                      account: widget.account,
                      series: s,
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}

class PosterPlaceholder extends StatelessWidget {
  final String title;
  final IconData icon;
  const PosterPlaceholder({super.key, required this.title, required this.icon});
  @override Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(gradient: LinearGradient(
      begin: Alignment.topLeft, end: Alignment.bottomRight,
      colors: [Color(0xFF43367B), Color(0xFF11182C), Color(0xFF132D42)])),
    padding: const EdgeInsets.all(10),
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Icon(icon, size: 30, color: const Color(0xFFB4ABFF)),
      const SizedBox(height: 8),
      Text(title, maxLines: 3, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Colors.white)),
    ]),
  );
}

/// Try the advertised image first; when absent/broken, try the optional
/// provider details endpoint and keep a useful placeholder while loading.
class ProviderArtworkImage extends StatefulWidget {
  final String image;
  final List<String> alternatives;
  final Future<String> Function()? loadImage;
  final Future<List<String>> Function()? loadCandidates, loadBackup;
  final Widget fallback;
  final BoxFit fit;
  final bool posterOnly;
  final int cacheWidth;
  const ProviderArtworkImage({super.key, required this.image, required this.fallback,
    this.alternatives = const [], this.loadImage, this.loadCandidates, this.loadBackup,this.fit=BoxFit.cover,this.posterOnly=false,this.cacheWidth=320});
  @override State<ProviderArtworkImage> createState() => _ProviderArtworkImageState();
}
class _ProviderArtworkImageState extends State<ProviderArtworkImage> {
  Future<List<String>>? pending, backup;
  @override void didUpdateWidget(covariant ProviderArtworkImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.image != widget.image || oldWidget.posterOnly!=widget.posterOnly || !listEquals(oldWidget.alternatives, widget.alternatives)) {
      pending = null; backup = null;
    }
  }
  List<String> _valid(Iterable<String> images, Set<String> seen) =>
    images.where((image)=>webUri(image) != null && !seen.contains(image) && (!widget.posterOnly||possiblePosterUrl(image))).toSet().take(widget.posterOnly?4:8).toList();
  Widget _tryImages(List<String> images, int index, Widget Function() otherwise) {
    if(index >= images.length) return otherwise();
    return NetworkArtwork(key:ValueKey(images[index]),url:images[index],fit:widget.fit,posterOnly:widget.posterOnly,cacheWidth:widget.cacheWidth,
      loading:widget.fallback,otherwise:()=>_tryImages(images,index+1,otherwise));
  }
  Widget _backup(Set<String> seen) {
    if(widget.loadBackup==null) return widget.fallback;
    backup ??= widget.loadBackup!();
    return FutureBuilder<List<String>>(future:backup,builder:(context,snapshot) =>
      _tryImages(_valid(snapshot.data??[],seen),0,()=>widget.fallback));
  }
  Widget _details(Set<String> seen) {
    if (widget.loadCandidates == null && widget.loadImage == null) return _backup(seen);
    pending ??= widget.loadCandidates != null ? widget.loadCandidates!() :
      widget.loadImage!().then((image)=>[image]);
    return FutureBuilder<List<String>>(future:pending,builder:(context,snapshot) {
      if(snapshot.connectionState != ConnectionState.done) return widget.fallback;
      final images = _valid(snapshot.data??[],seen);
      return _tryImages(images,0,()=>_backup({...seen,...images}));
    });
  }
  @override Widget build(BuildContext context) {
    final images = _valid([widget.image,...widget.alternatives],{});
    return _tryImages(images,0,()=>_details(images.toSet()));
  }
}

class PosterCard extends StatelessWidget {
  final String title;
  final String image;
  final String rating;
  final IconData icon;
  final VoidCallback onTap;
  final Future<String> Function()? loadImage;
  final List<String> alternatives;
  final Future<List<String>> Function()? loadCandidates, loadBackup;

  const PosterCard({
    super.key,
    required this.title,
    required this.image,
    required this.rating,
    required this.icon,
    required this.onTap,
    this.loadImage, this.alternatives = const [], this.loadCandidates, this.loadBackup,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(15),
              child: Container(
                width: double.infinity,
                color: Colors.white.withOpacity(.06),
                child: ProviderArtworkImage(image:image,alternatives:alternatives,loadImage:loadImage,loadCandidates:loadCandidates,loadBackup:loadBackup,posterOnly:true,
                  fallback:PosterPlaceholder(title:title, icon:icon)),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (rating.isNotEmpty)
            Row(
              children: [
                const Icon(
                  Icons.star_rounded,
                  size: 14,
                  color: Colors.amber,
                ),
                const SizedBox(width: 3),
                Text(
                  rating,
                  style: const TextStyle(fontSize: 11),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class SeriesDetailsPage extends StatefulWidget {
  final String lang;
  final XtreamAccount account;
  final SeriesItem series;

  const SeriesDetailsPage({
    super.key,
    required this.lang,
    required this.account,
    required this.series,
  });

  @override
  State<SeriesDetailsPage> createState() => _SeriesDetailsPageState();
}

class _SeriesDetailsPageState extends State<SeriesDetailsPage> {
  bool loading = true;
  String? error;
  Map<String, dynamic> info = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await XtreamService.seriesInfo(
        widget.account,
        widget.series.id,
      );
      if (!mounted) return;
      setState(() {
        info = data;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        loading = false;
        error = 'failed';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.series.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: NeonBackground(
        child: loading
            ? const Center(child: CircularProgressIndicator())
            : error != null
                ? Center(child: Text(t(widget.lang, 'failed')))
                : _content(),
      ),
    );
  }

  Widget _content() {
    final raw = info['episodes'];
    if (raw is! Map) {
      return Center(child: Text(t(widget.lang, 'noContent')));
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(15),
              child: SizedBox(
                width: 115,
                height: 170,
                child: ProviderArtworkImage(image:widget.series.cover,posterOnly:true,
                    alternatives:widget.series.artworkAlternatives,
                    loadCandidates:()=>XtreamService.detailsPosters(widget.account,widget.series.id,series:true),
                    fallback:const Icon(Icons.video_library_rounded)),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.series.name,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (widget.series.plot.isNotEmpty)
                    Text(
                      widget.series.plot,
                      maxLines: 7,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withOpacity(.7),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),
        ...raw.entries.map((season) {
          final episodes = season.value;
          if (episodes is! List) return const SizedBox();

          return ExpansionTile(
            initiallyExpanded: season.key.toString() == '1',
            title: Text(
              '${t(widget.lang, 'season')} ${season.key}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            children: episodes.whereType<Map>().map<Widget>((item) {
              final e = Map<String, dynamic>.from(item);
              final id = e['id']?.toString() ?? '';
              final title = e['title']?.toString() ?? 'Episode';
              final ext = e['container_extension']?.toString() ?? 'mp4';
              final num = e['episode_num']?.toString() ?? '';

              return ListTile(
                leading: CircleAvatar(
                  child: Text(num.isEmpty ? '▶' : num),
                ),
                title: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: const Icon(Icons.play_arrow_rounded),
                onTap: id.isEmpty
                    ? null
                    : () {
                        final url =
                            '${widget.account.cleanServer}/series/${Uri.encodeComponent(widget.account.username)}/${Uri.encodeComponent(widget.account.password)}/$id.$ext';
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => VodPlayerPage(
                      lang: widget.lang,
                              title: title,
                              url: url,
                            ),
                          ),
                        );
                      },
              );
            }).toList(),
          );
        }),
      ],
    );
  }
}

class RadioPage extends StatefulWidget {
  final String lang;
  const RadioPage({super.key, required this.lang});

  @override
  State<RadioPage> createState() => _RadioPageState();
}

class _RadioPageState extends State<RadioPage> {
  bool loading = true;
  bool failed = false;
  XtreamAccount? account;
  List<CategoryItem> categories = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() { loading = true; failed = false; });
    try {
    account = await XtreamService.loadAccount();
    if (account != null) {
      final all = await XtreamService.categories(
        account!,
        'get_live_categories',
      );
      categories = all.where((c) {
        final n = c.name.toLowerCase();
        return n.contains('radio') ||
            n.contains('music') ||
            n.contains('quran') ||
            n.contains('coran');
      }).toList();
    }

    if (!mounted) return;
    setState(() => loading = false);
    } catch (_) {
      if (mounted) setState(() { loading = false; failed = true; });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (failed) return Center(child: FilledButton(onPressed: _load, child: Text(t(widget.lang, 'retry'))));
    if (account == null) return LocalMediaPage(lang: widget.lang, kind: MediaKind.radio);
    if (categories.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(30),
          child: Text(
            t(widget.lang, 'noRadio'),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return CategoryGrid(
      lang: widget.lang,
      title: t(widget.lang, 'categories'),
      categories: categories,
      onTap: (cat) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => LiveCategoryPage(
              lang: widget.lang,
              title: cat.name,
              account: account,
              categoryId: cat.id,
              localChannels: null,
            ),
          ),
        );
      },
    );
  }
}

class PlayerPage extends StatefulWidget {
  final String lang;
  final List<Channel> channels;
  final int initialIndex;

  const PlayerPage({
    super.key,
    required this.lang,
    required this.channels,
    required this.initialIndex,
  });

  @override
  State<PlayerPage> createState() => _PlayerPageState();
}

class _PlayerPageState extends State<PlayerPage> {
  late int index;
  VideoPlayerController? controller;
  bool loading = true;
  bool fullscreen = false;
  bool showControls = true;
  String? error;
  Timer? timer;

  Channel get current => widget.channels[index];

  @override
  void initState() {
    super.initState();
    index = widget.initialIndex;
    _play();
  }

  @override
  void dispose() {
    timer?.cancel();
    controller?.dispose();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    super.dispose();
  }

  void _armTimer() {
    timer?.cancel();
    timer = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => showControls = false);
    });
  }

  Future<void> _play() async {
    timer?.cancel();
    final old = controller;
    controller = null;
    if (!mounted) return;
    setState(() { loading = true; error = null; showControls = true; });
    await old?.dispose();
    if (!mounted) return;
    for (final url in [current.url, if (current.alternateUrl != null) current.alternateUrl!]) {
      final uri = webUri(url);
      if (uri == null) continue;
      final c = VideoPlayerController.networkUrl(uri,
         httpHeaders: const {'User-Agent': 'AVOOZA-Player/3.0'});
      controller = c;
      try {
        await c.initialize().timeout(const Duration(seconds: 20));
        if (!mounted || controller != c) return;
        await c.play();
        if (!mounted || controller != c) return;
        setState(() => loading = false);
        _armTimer();
        return;
      } catch (_) {
        if (!mounted || controller != c) return;
        controller = null;
        await c.dispose();
        if (!mounted) return;
      }
    }
    if (mounted) setState(() { loading = false; error = 'failed'; });
  }

  Future<void> _change(int i) async {
    if (loading || i < 0 || i >= widget.channels.length) return;
    setState(() => index = i);
    await _play();
  }

  Future<void> _toggleFullscreen() async {
    fullscreen = !fullscreen;
    setState(() {});

    if (fullscreen) {
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
      await SystemChrome.setEnabledSystemUIMode(
        SystemUiMode.immersiveSticky,
      );
    } else {
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
      ]);
      await SystemChrome.setEnabledSystemUIMode(
        SystemUiMode.edgeToEdge,
      );
    }
  }

  void _picker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF0B1024),
      isScrollControlled: true,
      builder: (_) => SafeArea(
        child: SizedBox(
          height: MediaQuery.of(context).size.height * .75,
          child: ListView.builder(
            itemCount: widget.channels.length,
            itemBuilder: (_, i) {
              final c = widget.channels[i];
              return ListTile(
                leading: ChannelLogo(channel: c, size: 42),
                title: Text(c.name),
                trailing: i == index
                    ? const Icon(Icons.play_circle_fill)
                    : const Icon(Icons.play_arrow_rounded),
                onTap: () {
                  Navigator.pop(context);
                  _change(i);
                },
              );
            },
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final landscape =
        MediaQuery.of(context).orientation == Orientation.landscape;

    if (fullscreen || landscape) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: _player(full: true),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          current.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            onPressed: _picker,
            icon: const Icon(Icons.format_list_bulleted_rounded),
          ),
        ],
      ),
      body: NeonBackground(
        child: Column(
          children: [
            Expanded(child: _player(full: false)),
            Container(
              margin: const EdgeInsets.all(14),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(.28),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Row(
                children: [
                  IconButton.filledTonal(
                    onPressed:
                        index > 0 ? () => _change(index - 1) : null,
                    icon: const Icon(Icons.skip_previous_rounded),
                  ),
                  Expanded(
                    child: TextButton(
                      onPressed: _picker,
                      child: Text(
                        current.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  IconButton.filledTonal(
                    onPressed: index < widget.channels.length - 1
                        ? () => _change(index + 1)
                        : null,
                    icon: const Icon(Icons.skip_next_rounded),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _player({required bool full}) {
    if (loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (error != null) {
      return Center(
        child: FilledButton.icon(
          onPressed: _play,
          icon: const Icon(Icons.refresh),
          label: Text(t(widget.lang, 'retry')),
        ),
      );
    }

    final c = controller!;
    final body = ValueListenableBuilder<VideoPlayerValue>(
      valueListenable: c,
      builder: (context, value, child) {
        if (value.hasError) return Center(child: FilledButton(
          onPressed: _play, child: Text(t(widget.lang, 'retry'))));
        return GestureDetector(
      onTap: () {
        setState(() => showControls = !showControls);
        if (showControls) _armTimer();
      },
      onDoubleTap: _toggleFullscreen,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Container(
            color: Colors.black,
            alignment: Alignment.center,
            child: AspectRatio(
              aspectRatio:
                  c.value.aspectRatio <= 0 ? 16 / 9 : c.value.aspectRatio,
              child: VideoPlayer(c),
            ),
          ),
          if (showControls)
            Stack(
              children: [
                Center(
                  child: IconButton.filled(
                    iconSize: 42,
                    onPressed: () {
                      if (c.value.isPlaying) {
                        c.pause();
                      } else {
                        c.play();
                      }
                      setState(() {});
                      _armTimer();
                    },
                    icon: Icon(
                      c.value.isPlaying
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                    ),
                  ),
                ),
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 16,
                  child: Row(
                    children: [
                      IconButton.filledTonal(
                        onPressed: index > 0
                            ? () => _change(index - 1)
                            : null,
                        icon: const Icon(Icons.skip_previous_rounded),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filledTonal(
                        onPressed: _picker,
                        icon: const Icon(Icons.list_rounded),
                      ),
                      const Spacer(),
                      IconButton.filledTonal(
                        onPressed: index < widget.channels.length - 1
                            ? () => _change(index + 1)
                            : null,
                        icon: const Icon(Icons.skip_next_rounded),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filled(
                        onPressed: _toggleFullscreen,
                        icon: Icon(
                          fullscreen
                              ? Icons.fullscreen_exit_rounded
                              : Icons.fullscreen_rounded,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
    );
      },
    );

    if (full) return body;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: AspectRatio(
          aspectRatio: 16 / 9,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: body,
          ),
        ),
      ),
    );
  }
}

class VodPlayerPage extends StatefulWidget {
  final String lang;
  final String title;
  final String url;

  const VodPlayerPage({
    super.key,
    required this.title,
    required this.url,
    required this.lang,
  });

  @override
  State<VodPlayerPage> createState() => _VodPlayerPageState();
}

class _VodPlayerPageState extends State<VodPlayerPage> {
  VideoPlayerController? controller;
  bool loading = true;
  String? error;
  bool fullscreen = false;

  @override
  void initState() {
    super.initState();
    _play();
  }

  Future<void> _play() async {
    if (!mounted) return;
    final old = controller;
    controller = null;
    setState(() { loading = true; error = null; });
    await old?.dispose();
    if (!mounted) return;
    final uri = webUri(widget.url);
    if (uri == null) {
      setState(() { loading = false; error = 'failed'; });
      return;
    }
    final c = VideoPlayerController.networkUrl(uri,
        httpHeaders: const {'User-Agent': 'AVOOZA-Player/3.0'});
    controller = c;
    try {
      await c.initialize().timeout(const Duration(seconds: 30));
      if (!mounted || controller != c) return;
      await c.play();
      if (!mounted || controller != c) return;
      setState(() => loading = false);
    } catch (_) {
      if (!mounted || controller != c) return;
      controller = null;
      await c.dispose();
      if (mounted) setState(() { loading = false; error = 'failed'; });
    }
  }

  @override
  void dispose() {
    controller?.dispose();
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  Future<void> _toggleFullscreen() async {
    fullscreen = !fullscreen;
    setState(() {});
    if (fullscreen) {
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
      await SystemChrome.setEnabledSystemUIMode(
        SystemUiMode.immersiveSticky,
      );
    } else {
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
      ]);
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
  }

  @override
  Widget build(BuildContext context) {
    final landscape =
        MediaQuery.of(context).orientation == Orientation.landscape;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: fullscreen || landscape
          ? null
          : AppBar(
              backgroundColor: Colors.black,
              title: Text(
                widget.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : error != null
              ? Center(child: FilledButton(onPressed: _play, child: Text(t(widget.lang, 'retry'))))
              : ValueListenableBuilder<VideoPlayerValue>(
                valueListenable: controller!,
                builder: (context, value, child) {
                  if (value.hasError) return Center(child: FilledButton(
                    onPressed: _play, child: Text(t(widget.lang, 'retry'))));
                  return GestureDetector(
                  onDoubleTap: _toggleFullscreen,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Center(
                        child: AspectRatio(
                          aspectRatio:
                              controller!.value.aspectRatio <= 0
                                  ? 16 / 9
                                  : controller!.value.aspectRatio,
                          child: VideoPlayer(controller!),
                        ),
                      ),
                      Center(
                        child: IconButton.filled(
                          iconSize: 44,
                          onPressed: () {
                            if (controller!.value.isPlaying) {
                              controller!.pause();
                            } else {
                              controller!.play();
                            }
                            setState(() {});
                          },
                          icon: Icon(
                            controller!.value.isPlaying
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                          ),
                        ),
                      ),
                      Positioned(
                        left: 12, right: 12, bottom: 12,
                        child: SafeArea(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              VideoProgressIndicator(controller!, allowScrubbing: true,
                                padding: const EdgeInsets.symmetric(vertical: 12)),
                              Row(children: [
                                IconButton.filledTonal(
                                  onPressed: () {
                                    final c = controller!;
                                    final next = c.value.position - const Duration(seconds: 10);
                                    c.seekTo(next.isNegative ? Duration.zero : next);
                                  }, icon: const Icon(Icons.replay_10)),
                                const Spacer(),
                                IconButton.filledTonal(
                                  onPressed: () {
                                    final c = controller!;
                                    final next = c.value.position + const Duration(seconds: 10);
                                    c.seekTo(next > c.value.duration ? c.value.duration : next);
                                  }, icon: const Icon(Icons.forward_10)),
                                IconButton.filled(
                                  onPressed: _toggleFullscreen,
                                  icon: Icon(fullscreen ? Icons.fullscreen_exit_rounded : Icons.fullscreen_rounded)),
                              ]),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                );
                },
              ),
    );
  }
}

/// On-device diagnostic. Never exposes or shares URLs, tokens or passwords.
class ArtworkDiagnosticsPage extends StatefulWidget {
  final String lang;
  const ArtworkDiagnosticsPage({super.key,required this.lang});
  @override State<ArtworkDiagnosticsPage> createState()=>_ArtworkDiagnosticsPageState();
}
class _ArtworkDiagnosticsPageState extends State<ArtworkDiagnosticsPage> {
  late Future<List<(String,String)>> result;
  bool channels=false;
  String t4(String en,String ar,String fr,String nl)=>setupText(widget.lang,en,ar,fr,nl);
  @override void initState(){super.initState();result=check(false);}
  Future<List<(String,String)>> check(bool live) async {
    final List<HomeMovie> items;
    if(live){
      final account=await XtreamService.loadAccount();
      final List<Channel> data;
      if(account!=null){
        data=await XtreamService.liveStreams(account);
      }else{
        final source=await SourceStore.get('m3u_url');
        data=source.isEmpty?[]:(await PlaylistCache.get(source))
          .where((e)=>e.kind==MediaKind.live).map((e)=>Channel.fromPlaylist(e,webUri(source))).toList();
      }
      items=data.take(3).map((c)=>HomeMovie(c.name,c.logo,c.url,
        artworkAlternatives:c.logoAlternatives,loadBackup:c.loadLogo)).toList();
    }else{
      items=(await HomeCatalogue.load()).movies.take(3).toList();
    }
    return Future.wait(items.map((item)async{
      final seen=<String>{};
      final errors=<String>[];
      String? success;
      for(final stage in ['Catalogue','Details','M3U / API']){
        final List<String> urls;
        if(stage=='Catalogue'){
          urls=[item.poster,...item.artworkAlternatives];
        }else{
          final load=stage=='Details'?item.loadPoster:item.loadBackup;
          if(load==null)continue;
          try{urls=await load().timeout(const Duration(seconds:35));}
          catch(_){continue;}
        }
        for(final url in urls.where((u)=>webUri(u)!=null).take(3)){
          if(!seen.add(url))continue;
          final status=await ArtworkLoader.probe(url);
          if(status.startsWith('OK')){success='$stage: $status';break;}
          errors.add('$stage: $status');
        }
        if(success!=null)break;
      }
      return (item.title,success??(errors.isEmpty
        ?t4('No artwork URL returned','لا يوجد رابط صورة من المصدر','Aucune URL d’image fournie','Geen afbeeldings-URL geleverd')
        :errors.join(' · ')));
    }));
  }
  void select(bool live){setState((){channels=live;result=check(live);});}
  @override Widget build(BuildContext context)=>Scaffold(
    appBar:AppBar(title:Text(t4('Artwork diagnostics','فحص البوسترات والشعارات','Diagnostic des images','Afbeeldingen testen')),
      actions:[IconButton(onPressed:()=>select(channels),icon:const Icon(Icons.refresh),tooltip:t4('Retry','إعادة المحاولة','Réessayer','Opnieuw'))]),
    body:NeonBackground(child:Column(children:[
      Padding(padding:const EdgeInsets.all(12),child:Wrap(spacing:8,children:[
        ChoiceChip(label:Text(t4('Films','الأفلام','Films','Films')),selected:!channels,onSelected:(_)=>select(false)),
        ChoiceChip(label:Text(t4('Channel logos','شعارات القنوات','Logos des chaînes','Kanaallogo’s')),selected:channels,onSelected:(_)=>select(true)),
      ])),
      Expanded(child:FutureBuilder<List<(String,String)>>(future:result,builder:(context,snapshot){
        if(snapshot.connectionState!=ConnectionState.done)return Center(child:Column(mainAxisSize:MainAxisSize.min,children:[
          const CircularProgressIndicator(),const SizedBox(height:16),Text(t4('Testing up to three images…','فحص ثلاث صور…','Test de trois images…','Drie afbeeldingen testen…'))
        ]));
        if(snapshot.hasError)return Center(child:Text(t4('Source unavailable.','المصدر غير متاح.','Source indisponible.','Bron niet beschikbaar.')));
        final rows=snapshot.data??[];
        return ListView(padding:const EdgeInsets.all(16),children:[
          Text(t4('No account details or URLs are shown.','لا تُعرض بيانات الحساب أو الروابط.',
            'Aucun identifiant ni URL affichés.','Geen accountgegevens of URL’s getoond.'),style:const TextStyle(color:Colors.white70)),
          const SizedBox(height:10),
          if(rows.isEmpty)Text(t4('No items found.','لا توجد عناصر.','Aucun élément trouvé.','Geen items gevonden.')),
          for(final row in rows)Card(child:ListTile(
            leading:Icon(row.$2.contains(': OK')?Icons.check_circle:Icons.image_not_supported,
              color:row.$2.contains(': OK')?Colors.greenAccent:Colors.amber),
            title:Text(row.$1),subtitle:Text(row.$2))),
        ]);
      })),
    ])),
  );
}

class SettingsPage extends StatefulWidget {
  final String lang;
  final ValueChanged<String> onLangChanged;
  final String? initialSource;

  const SettingsPage({
    super.key,
    required this.lang,
    required this.onLangChanged,
    this.initialSource,
  });

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late String lang;

  @override
  void initState() {
    super.initState();
    lang = widget.lang;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.initialSource == 'm3u') _m3uDialog();
      if (widget.initialSource == 'xtream') _xtreamDialog();
    });
  }

  Future<void> _m3uDialog() async {
    var value = await SourceStore.get('m3u_url');
    if (!mounted) return;
    final selected = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(t(lang, 'addM3u')),
        content: TextFormField(
          initialValue: value,
          onChanged: (text) => value = text,
          keyboardType: TextInputType.url,
          decoration: const InputDecoration(labelText: 'M3U URL',
            border: OutlineInputBorder()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext),
            child: Text(t(lang, 'cancel'))),
          FilledButton(onPressed: () {
            if (webUri(value) == null) {
              ScaffoldMessenger.of(this.context).showSnackBar(
                SnackBar(content: Text(t(lang, 'invalid'))));
              return;
            }
            Navigator.pop(dialogContext, value.trim());
          }, child: Text(t(lang, 'save'))),
        ],
      ),
    );
    if (!mounted || selected == null) return;
    try {
      await SourceStore.put('m3u_url', selected);
      await SourceStore.clearXtream();
      PlaylistCache.clear(); XtreamService.clearArtworkCache();
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t(lang, 'failed'))));
    }
  }

  Future<void> _xtreamDialog() async {
    var server = await SourceStore.get('xtream_server');
    var user = await SourceStore.get('xtream_username');
    var pass = await SourceStore.get('xtream_password');

    if (!mounted) return;

    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Xtream Codes'),
        content: SingleChildScrollView(
          child: Column(
            children: [
              TextFormField(
                initialValue: server, onChanged: (v) => server = v,
                decoration: InputDecoration(
                  labelText: t(lang, 'server'),
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                initialValue: user, onChanged: (v) => user = v,
                decoration: InputDecoration(
                  labelText: t(lang, 'username'),
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                initialValue: pass, onChanged: (v) => pass = v,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: t(lang, 'password'),
                  border: const OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(t(lang, 'cancel')),
          ),
          FilledButton(
            onPressed: () async {
              var s = server.trim();
              final u = user.trim();
              final pw = pass.trim();
              if (s.isEmpty || u.isEmpty || pw.isEmpty) return;

              if (!s.startsWith('http://') && !s.startsWith('https://')) {
                s = 'https://$s';
              }
              while (s.endsWith('/')) {
                s = s.substring(0, s.length - 1);
              }

              final uri = webUri(s);
              if (uri == null) {
                ScaffoldMessenger.of(this.context).showSnackBar(SnackBar(content: Text(t(lang, 'invalid'))));
                return;
              }
              final test = XtreamAccount(
                server: s,
                username: u,
                password: pw,
              );

              try {
                final data = await XtreamService.getJson(
                  test.api(''),
                );

                bool ok = false;
                if (data is Map && data['user_info'] is Map) {
                  ok = Map<String, dynamic>.from(data['user_info'])['auth']
                          ?.toString() ==
                      '1';
                }

                if (!ok) throw Exception('Invalid account');

                await SourceStore.put('xtream_server', s);
                await SourceStore.put('xtream_username', u);
                await SourceStore.put('xtream_password', pw);
                await SourceStore.remove('m3u_url');
                PlaylistCache.clear(); XtreamService.clearArtworkCache();

                if (!mounted) return;
                Navigator.pop(context);
                ScaffoldMessenger.of(this.context).showSnackBar(
                  SnackBar(content: Text(t(lang, 'connected'))),
                );
              } catch (e) {
                if (!mounted) return;
                ScaffoldMessenger.of(this.context).showSnackBar(
                  SnackBar(content: Text(t(lang, 'failed'))),
                );
              }
            },
            child: Text(t(lang, 'save')),
          ),
        ],
      ),
    );

  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(t(lang, 'settings'))),
      body: NeonBackground(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            DropdownButtonFormField<String>(
              value: lang,
              items: const [
                DropdownMenuItem(value: 'en', child: Text('English')),
                DropdownMenuItem(value: 'ar', child: Text('العربية')),
                DropdownMenuItem(value: 'fr', child: Text('Français')),
                DropdownMenuItem(value: 'nl', child: Text('Nederlands')),
                DropdownMenuItem(value: 'de', child: Text('Deutsch')),
                DropdownMenuItem(value: 'es', child: Text('Español')),
                DropdownMenuItem(value: 'it', child: Text('Italiano')),
                DropdownMenuItem(value: 'zh', child: Text('简体中文')),
                DropdownMenuItem(value: 'hi', child: Text('हिन्दी')),

              ],
              onChanged: (v) {
                if (v == null) return;
                setState(() => lang = v);
                widget.onLangChanged(v);
              },
              decoration: InputDecoration(
                labelText: t(lang, 'language'),
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 18),
            ListTile(
              tileColor: Colors.white.withOpacity(.06),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              leading: const CircleAvatar(
                child: Icon(Icons.playlist_play_rounded),
              ),
              title: Text(t(lang, 'addM3u')),
              trailing: const Icon(Icons.chevron_right),
              onTap: _m3uDialog,
            ),
            const SizedBox(height: 10),
            ListTile(
              tileColor: Colors.white.withOpacity(.06),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              leading: const CircleAvatar(
                child: Icon(Icons.dns_rounded),
              ),
              title: const Text('Xtream Codes'),
              subtitle: const Text('Server + Username + Password'),
              trailing: const Icon(Icons.chevron_right),
              onTap: _xtreamDialog,
            ),
            const SizedBox(height: 10),
            ListTile(
              tileColor: Colors.white.withOpacity(.05),
              leading: const Icon(Icons.delete_forever_rounded),
              title: Text(t(lang, 'removeM3u')),
              onTap: () async {
                await SourceStore.remove('m3u_url');
                PlaylistCache.clear(); XtreamService.clearArtworkCache();
              },
            ),
            const SizedBox(height: 10),
            ListTile(
              tileColor: Colors.white.withOpacity(.05),
              leading: const Icon(Icons.person_remove_alt_1_rounded),
              title: Text(t(lang, 'removeXtream')),
              onTap: () async {
                await SourceStore.clearXtream();
                PlaylistCache.clear(); XtreamService.clearArtworkCache();
              },
            ),
            const SizedBox(height: 10),
            ListTile(
              tileColor: Colors.white.withOpacity(.05),
              leading: const Icon(Icons.image_search_rounded),
              title: Text(setupText(lang,'Artwork diagnostics','فحص البوسترات والشعارات','Diagnostic des images','Afbeeldingen testen')),
              onTap:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>ArtworkDiagnosticsPage(lang:lang))),
            ),
            const SizedBox(height:10),
            ListTile(
              tileColor: Colors.white.withOpacity(.05),
              leading: const Icon(Icons.workspace_premium),
              title: const Text('AVOOZA PRO'),
              subtitle: Text(lang == 'ar' ? 'إدارة الاشتراك' : lang == 'fr' ? 'Gérer l’abonnement' : lang == 'nl' ? 'Abonnement beheren' : 'Manage subscription'),
              onTap:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>ProDetailsPage(lang:lang))),
            ),
            ListTile(
              tileColor: Colors.white.withOpacity(.05),
              leading: const Icon(Icons.info_outline_rounded),
              title: Text(t(lang, 'about')),
              subtitle: const Text('Version 5.3 • PRO'),
            ),
          ],
        ),
      ),
    );
  }
}

