import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:http/http.dart' as http;
import 'playlist.dart' show webUri;

class ArtworkFailure implements Exception {
  final String status;
  const ArtworkFailure(this.status);
  @override String toString()=>status; // no URL or credentials
}
class ArtworkData {
  final Uint8List bytes;
  final bool svg;
  ArtworkData(this.bytes,this.svg);
  Future<bool>? _posterCheck;
  Future<bool> get isPoster => _posterCheck ??= _checkPoster();
  Future<bool> _checkPoster() async {
    if(svg)return false;
    ui.ImmutableBuffer? buffer;
    ui.ImageDescriptor? descriptor;
    try {
      buffer=await ui.ImmutableBuffer.fromUint8List(bytes);
      descriptor=await ui.ImageDescriptor.encoded(buffer);
      return isPosterDimensions(descriptor.width,descriptor.height);
    } catch (_) { return false; }
    finally { descriptor?.dispose(); buffer?.dispose(); }
  }
}

/// Portrait artwork only; square and landscape broadcaster marks are rejected.
bool isPosterDimensions(int width,int height) => width>=80 && height>=120 &&
  width/height>=.42 && width/height<=.88;

/// Shared, bounded, in-memory image cache. No credentials in headers and no
/// automatic HTTPS downgrade. Follow only the redirect URL supplied by server.
class ArtworkLoader {
  static const _limit=5*1024*1024;
  static const _budget=32*1024*1024;
  static final _cache=LinkedHashMap<String,ArtworkData>();
  static final _pending=<String,Future<ArtworkData>>{};
  static final _failures=LinkedHashMap<String,DateTime>();
  static final _waiters=<Completer<void>>[];
  static int _active=0,_bytes=0,_generation=0;
  static const headers={'User-Agent':'AVOOZA-Player/2.1',
    'Accept':'image/avif,image/webp,image/svg+xml,image/png,image/jpeg,image/*,*/*;q=0.8'};

  static void clear(){
    _generation++;_cache.clear();_pending.clear();_failures.clear();_bytes=0;
  }
  static Future<ArtworkData> load(String url) {
    final existing=_cache.remove(url);
    if(existing!=null){_cache[url]=existing;return Future.value(existing);}
    final failed=_failures[url];
    if(failed!=null){
      if(DateTime.now().difference(failed)<const Duration(minutes:2))return Future.error(const ArtworkFailure('Image temporarily unavailable'));
      _failures.remove(url);
    }
    if(_pending.containsKey(url))return _pending[url]!;
    if(_pending.length>=48)return Future.error(const ArtworkFailure('Image queue busy'));
    final generation=_generation;
    final future=_queued(url,generation);
    _pending[url]=future;
    future.then((data){
      if(generation!=_generation)return;
      if(identical(_pending[url],future))_pending.remove(url);
      if(data.bytes.length<=_budget){
        while(_cache.isNotEmpty && (_bytes+data.bytes.length>_budget || _cache.length>=160)){
          _bytes-=_cache.remove(_cache.keys.first)!.bytes.length;
        }
        _cache[url]=data;_bytes+=data.bytes.length;
      }
    },onError:(Object error,StackTrace stack){
      if(identical(_pending[url],future)){
        _pending.remove(url);
        if(generation==_generation){
          if(_failures.length>=200)_failures.remove(_failures.keys.first);
          _failures[url]=DateTime.now();
        }
      }
    });
    return future;
  }
  static Future<ArtworkData> _queued(String url,int generation) async {
    if(_active>=4){
      final ready=Completer<void>();_waiters.add(ready);await ready.future;
    }else{_active++;}
    final client=http.Client();
    try{
      if(generation!=_generation)throw const ArtworkFailure('Source changed');
      return await fetch(url,client);
    }finally{
      client.close();
      if(_waiters.isEmpty){_active--;}else{_waiters.removeAt(0).complete();}
    }
  }

  /// Detect vector images even when the provider forgets the MIME type.
  static bool isSvg(Uint8List bytes) {
    final head=utf8.decode(bytes.take(4096).toList(),allowMalformed:true).trimLeft();
    return !RegExp(r'<html\b',caseSensitive:false).hasMatch(head) &&
      RegExp(r'<svg(?:\s|>)',caseSensitive:false).hasMatch(head);
  }

  static Future<ArtworkData> fetch(String url,http.Client client) async {
    final initial=webUri(url);
    if(initial==null)throw const ArtworkFailure('Invalid image URL');
    var uri=initial;
    final clock=Stopwatch()..start();
    try{
      for(var attempt=0;attempt<5;attempt++){
        final req=http.Request('GET',uri)..followRedirects=false..headers.addAll(headers);
        final response=await client.send(req).timeout(const Duration(seconds:8));
        if([301,302,303,307,308].contains(response.statusCode)){
          final location=response.headers['location'];
          await response.stream.listen((_){}).cancel();
          final next=location==null?null:webUri(uri.resolve(location).toString());
          if(next==null || (uri.scheme=='https' && next.scheme!='https'))throw const ArtworkFailure('Unsafe image redirect');
          uri=next;continue;
        }
        if(response.statusCode!=200){
          await response.stream.listen((_){}).cancel();
          throw ArtworkFailure('HTTP ${response.statusCode}');
        }
        if((response.contentLength??0)>_limit){
          await response.stream.listen((_){}).cancel();throw const ArtworkFailure('Image too large');
        }
        final data=BytesBuilder(copy:false);
        await for(final chunk in response.stream.timeout(const Duration(seconds:8))){
          data.add(chunk);
          if(data.length>_limit)throw const ArtworkFailure('Image too large');
          if(clock.elapsed>const Duration(seconds:16))throw const ArtworkFailure('Timeout');
        }
        final bytes=data.takeBytes();
        if(bytes.isEmpty)throw const ArtworkFailure('Empty image');
        final svg=isSvg(bytes);
        if(!svg && (response.headers['content-type']??'').toLowerCase().contains('text/html')){
          throw const ArtworkFailure('Server returned HTML, not image');
        }
        return ArtworkData(bytes,svg);
      }
      throw const ArtworkFailure('Too many image redirects');
    } on ArtworkFailure {rethrow;}
      on TimeoutException {throw const ArtworkFailure('Timeout');}
      catch(e){
        final name=e.runtimeType.toString();
        throw ArtworkFailure(name.contains('Handshake')||name.contains('Certificate')?'TLS / certificate':'Network error');
      }
  }

  static Future<String> probe(String url) async {
    try{
      final data=await load(url);
      if(data.svg){
        final picture=await vg.loadPicture(SvgBytesLoader(data.bytes),null);
        picture.picture.dispose();
      }else{
        final codec=await ui.instantiateImageCodec(data.bytes,targetWidth:320);
        try{final frame=await codec.getNextFrame();frame.image.dispose();}finally{codec.dispose();}
      }
      return data.svg?'OK (SVG)':'OK';
    } on ArtworkFailure catch(e){return e.status;}
      catch(_){return 'Image format / decode error';}
  }
}

class NetworkArtwork extends StatefulWidget {
  final String url;
  final BoxFit fit;
  final bool posterOnly;
  final int cacheWidth;
  final Widget Function() otherwise;
  final Widget? loading;
  const NetworkArtwork({super.key,required this.url,required this.fit,required this.otherwise,this.posterOnly=false,this.cacheWidth=320,this.loading});
  @override State<NetworkArtwork> createState()=>_NetworkArtworkState();
}
class _NetworkArtworkState extends State<NetworkArtwork> {
  late Future<ArtworkData> pending;
  Future<ArtworkData> _load() async {
    final data=await ArtworkLoader.load(widget.url);
    if(widget.posterOnly && !await data.isPoster)throw const ArtworkFailure('Not portrait film artwork');
    return data;
  }
  @override void initState(){super.initState();pending=_load();}
  @override void didUpdateWidget(covariant NetworkArtwork oldWidget){
    super.didUpdateWidget(oldWidget);
    if(oldWidget.url!=widget.url || oldWidget.posterOnly!=widget.posterOnly)pending=_load();
  }
  @override Widget build(BuildContext context)=>FutureBuilder<ArtworkData>(future:pending,builder:(context,snapshot){
    if(snapshot.connectionState!=ConnectionState.done)return widget.loading??const SizedBox.expand();
    final data=snapshot.data;
    if(data==null)return widget.otherwise();
    if(data.svg)return SvgPicture.memory(data.bytes,fit:widget.fit,
      errorBuilder:(_,__,___)=>widget.otherwise());
    return Image.memory(data.bytes,fit:widget.fit,cacheWidth:widget.cacheWidth,gaplessPlayback:false,
      errorBuilder:(_,__,___)=>widget.otherwise());
  });
}

