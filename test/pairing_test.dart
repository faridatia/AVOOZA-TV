import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import '../lib/pairing.dart';
import '../lib/startup.dart' show DeviceIdentity;

void main() {
  test('only HTTPS trusted origin, no credentials or suffix path', () {
    expect(pairingOrigin('http://example.test'), isNull);
    expect(pairingOrigin('https://user:pass@example.test'), isNull);
    expect(pairingOrigin('https://example.test/path'), isNull);
    expect(pairingOrigin('https://example.test?token=x'), isNull);
    expect(pairingOrigin('https://example.test/'), isNotNull);
  });
  test('session QR only contains temporary code; poll uses separate bearer', () async {
    const code='01234567', device='A2-3T-BE-5Z';
    final token = List.filled(64,'b').join();
    final client = MockClient((req) async {
      if (req.url.path == '/v1/pair/start') {
        expect(jsonDecode(req.body)['device_id'],device);
        return http.Response(jsonEncode({'code':code, 'poll_token':token, 'expires_in':300}),201);
      }
      expect(req.headers['authorization'], 'Bearer $token');
      return http.Response(jsonEncode({'status':'ready','source':{
        'type':'m3u','url':'https://example.test/playlist?token=sample'}}),200);
    });
    final api = PairingApi(Uri.parse('https://link.example.test'), client:client);
    addTearDown(api.close);
    final session = await api.start(deviceId:device);
    expect(session.qr(api.base).toString(), 'https://link.example.test/pair#device=$device&code=$code');
    expect(session.qr(api.base).toString(), isNot(contains(token)));
    final received = await api.poll(session);
    expect(received?.type, 'm3u');
    expect(received?.host,'example.test');
  });
  test('rejects invalid source and xtream credentials embedded in URL', () {
    expect(() => LinkedSource.fromJson({'type':'m3u','url':'file:///etc/passwd'}),throwsFormatException);
    expect(() => LinkedSource.fromJson({'type':'xtream','server':'https://a:b@example.test','username':'u','password':'p'}),throwsFormatException);
  });

  test('public device ID uses four alphanumeric pairs and is not the secret', () {
    expect(DeviceIdentity.validPublicId('A2-3T-BE-5Z'),isTrue);
    expect(DeviceIdentity.validPublicId('AV-123456789'),isFalse);
    for(var i=0;i<20;i++) { expect(DeviceIdentity.validPublicId(DeviceIdentity.generatePublicId()),isTrue); }
  });
  test('rejects a nonnumeric or short pairing code', () async {
    final client=MockClient((_) async => http.Response(jsonEncode({
      'code':'A1234567','poll_token':List.filled(64,'a').join(),'expires_in':300}),201));
    final api=PairingApi(Uri.parse('https://link.example.test'),client:client);
    addTearDown(api.close);
    await expectLater(api.start(deviceId:'A2-3T-BE-5Z'),throwsFormatException);
  });
  test('pair start reports missing API rather than an expired code', () async {
    final api=PairingApi(Uri.parse('https://link.example.test'),client:MockClient((_)async=>http.Response('',404)));
    addTearDown(api.close);
    await expectLater(api.start(deviceId:'A2-3T-BE-5Z'),throwsA(isA<PairingFailure>().having((e)=>e.kind,'kind','endpoint')));
  });
  test('pairing rejects redirects and shows a sanitized certificate failure', () async {
    final redirect=PairingApi(Uri.parse('https://link.example.test'),client:MockClient((req)async{
      expect(req.followRedirects,isFalse);
      return http.Response('',302,headers:{'location':'http://example.test/'});
    }));
    addTearDown(redirect.close);
    await expectLater(redirect.start(deviceId:'A2-3T-BE-5Z'),throwsA(isA<PairingFailure>().having((e)=>e.kind,'kind','redirect')));
    final tls=PairingApi(Uri.parse('https://link.example.test'),client:MockClient((_)async=>throw http.ClientException('certificate verify failed: private URL')));
    addTearDown(tls.close);
    await expectLater(tls.start(deviceId:'A2-3T-BE-5Z'),throwsA(isA<PairingFailure>().having((e)=>e.toString(),'safe status','tls')));
  });

}
