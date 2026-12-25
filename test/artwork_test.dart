import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import '../lib/artwork.dart';

void main(){
  test('SVG is detected despite missing MIME type and redirect is followed',()async{
    final seen=<Uri>[];
    final client=MockClient((request)async{
      seen.add(request.url);
      expect(request.headers['Accept'],contains('image/svg+xml'));
      if(request.url.path=='/logo')return http.Response('',302,headers:{'location':'https://cdn.example.test/logo.svg'});
      return http.Response('<svg xmlns="http://www.w3.org/2000/svg" width="10" height="10"><rect width="10" height="10"/></svg>',200);
    });
    final result=await ArtworkLoader.fetch('https://example.test/logo',client);
    expect(result.svg,isTrue);
    expect(seen.map((u)=>u.host),['example.test','cdn.example.test']);
    client.close();
  });
  test('HTTPS never downgrades and failure does not expose URL',()async{
    final client=MockClient((request)async=>http.Response('',302,headers:{'location':'http://example.test/logo.png'}));
    await expectLater(ArtworkLoader.fetch('https://example.test/logo?token=secret',client),
      throwsA(isA<ArtworkFailure>().having((e)=>e.status,'status','Unsafe image redirect')));
    client.close();
  });
  test('HTML response is distinguished from image and HTTP status is sanitized',()async{
    final client=MockClient((request)async=>request.url.path=='/html'
      ?http.Response('<html>login</html>',200,headers:{'content-type':'text/html'})
      :http.Response('',403));
    await expectLater(ArtworkLoader.fetch('http://example.test/html',client),throwsA(isA<ArtworkFailure>()
      .having((e)=>e.status,'status','Server returned HTML, not image')));
    await expectLater(ArtworkLoader.fetch('http://example.test/denied?token=secret',client),throwsA(isA<ArtworkFailure>()
      .having((e)=>e.status,'status','HTTP 403')));
    expect(ArtworkLoader.isSvg(Uint8List.fromList(utf8.encode('<html><svg></svg></html>'))),isFalse);
    client.close();
  });

  test('portrait film art is accepted and landscape/square/tiny logos are rejected',(){
    expect(isPosterDimensions(300,450),isTrue);
    expect(isPosterDimensions(600,900),isTrue);
    expect(isPosterDimensions(300,300),isFalse);
    expect(isPosterDimensions(600,300),isFalse);
    expect(isPosterDimensions(40,60),isFalse);
  });
}

