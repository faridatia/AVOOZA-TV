import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import '../lib/catalogue_cache.dart';

void main(){
  test('concurrent catalogue requests share a future and repeat navigation uses cache',()async{
    var calls=0;
    var now=DateTime(2026,12,24);
    final cache=CatalogueCache(clock:()=>now,ttl:const Duration(minutes:5));
    final wait=Completer<(Object?,int)>();
    Future<(Object?,int)> fetch(){calls++;return wait.future;}
    final a=cache.get('live',fetch),b=cache.get('live',fetch);
    expect(identical(a,b),isTrue);
    wait.complete((['France'],100));
    expect(await a,['France']);
    expect(await cache.get('live',fetch),['France']);
    expect(calls,1);
    now=now.add(const Duration(minutes:6));
    expect(await cache.get('live',()async{calls++;return (['Belgium'],100);}),['Belgium']);
    expect(calls,2);
  });
  test('errors are not cached and clearing source invalidates catalogue',()async{
    final cache=CatalogueCache();
    await expectLater(cache.get('movies',()async=>throw StateError('unavailable')),throwsStateError);
    expect(await cache.get('movies',()async=>('first',10)),'first');
    cache.clear();
    expect(await cache.get('movies',()async=>('second',10)),'second');
  });
  test('oversized response is returned but not retained',()async{
    final cache=CatalogueCache(maxBytes:10);
    var calls=0;
    Future<(Object?,int)> fetch()async{calls++;return ('data',20);}
    expect(await cache.get('large',fetch),'data');
    expect(await cache.get('large',fetch),'data');
    expect(calls,2);
  });
}

