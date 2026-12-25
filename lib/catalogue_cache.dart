import 'dart:collection';

/// Coalesces concurrent requests and keeps recently opened catalogues in memory.
/// Keys may contain the user's provider credentials: never persist or log them.
class CatalogueCache {
  final Duration ttl;
  final int maxBytes,maxEntries;
  final DateTime Function() clock;
  final _entries=LinkedHashMap<String,_CachedCatalogue>();
  int _weight=0;
  CatalogueCache({this.ttl=const Duration(minutes:15),this.maxBytes=24*1024*1024,
    this.maxEntries=24,DateTime Function()? clock}):clock=clock??DateTime.now;
  void clear(){_entries.clear();_weight=0;}
  void _remove(String key){
    final item=_entries.remove(key);if(item!=null)_weight-=item.weight;
  }
  Future<Object?> get(String key,Future<(Object?,int)> Function() fetch){
    final old=_entries[key];
    if(old!=null&&(!old.complete||clock().difference(old.created)<ttl)){
      _entries.remove(key);_entries[key]=old;return old.future;
    }
    _remove(key);
    // Do not discard an active request merely to cache another one.
    while(_entries.length>=maxEntries){
      final victim=_entries.keys.where((k)=>_entries[k]!.complete).firstOrNull;
      if(victim==null)return fetch().then((x)=>x.$1);
      _remove(victim);
    }
    late final _CachedCatalogue entry;
    final future=Future.sync(fetch).then((value){
      if(identical(_entries[key],entry)){
        entry.complete=true;
        if(value.$2>maxBytes){_remove(key);}
        else{
          entry.weight=value.$2;_weight+=entry.weight;
          while(_weight>maxBytes){
            final victim=_entries.keys.where((k)=>k!=key&&_entries[k]!.complete).firstOrNull;
            if(victim==null){_remove(key);break;}
            _remove(victim);
          }
        }
      }
      return value.$1;
    },onError:(Object error,StackTrace stack){
      if(identical(_entries[key],entry))_remove(key);
      Error.throwWithStackTrace(error,stack);
    });
    entry=_CachedCatalogue(clock(),future);
    _entries[key]=entry;
    return future;
  }
}
class _CachedCatalogue {
  final DateTime created;
  final Future<Object?> future;
  int weight=0;
  bool complete=false;
  _CachedCatalogue(this.created,this.future);
}

