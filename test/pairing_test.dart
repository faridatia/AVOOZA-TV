import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import '../lib/pairing.dart';

void main() {
  test('only HTTPS trusted origin, no credentials or suffix path', () {
    expect(pairingOrigin('http://example.test'), isNull);
    expect(pairingOrigin('https://user:pass@example.test'), isNull);
    expect(pairingOrigin('https://example.test/path'), isNull);
    expect(pairingOrigin('https://example.test?token=x'), isNull);
    expect(pairingOrigin('https://example.test/'), isNotNull);
  });
  test('session QR only contains temporary code; poll uses separate bearer', () async {
    final code = List.filled(24,'A').join(), token = List.filled(64,'b').join();
    final client = MockClient((req) async {
      if (req.url.path == '/v1/pair/start') return http.Response(jsonEncode({
        'code':code, 'poll_token':token, 'expires_in':300}),201);
      expect(req.headers['authorization'], 'Bearer $token');
      return http.Response(jsonEncode({'status':'ready','source':{
        'type':'m3u','url':'https://example.test/playlist?token=sample'}}),200);
    });
    final api = PairingApi(Uri.parse('https://link.example.test'), client:client);
    addTearDown(api.close);
    final session = await api.start();
    expect(session.qr(api.base).toString(), 'https://link.example.test/pair#code=$code');
    expect(session.qr(api.base).toString(), isNot(contains(token)));
    final received = await api.poll(session);
    expect(received?.type, 'm3u');
    expect(received?.host,'example.test');
  });
  test('rejects invalid source and xtream credentials embedded in URL', () {
    expect(() => LinkedSource.fromJson({'type':'m3u','url':'file:///etc/passwd'}),throwsFormatException);
    expect(() => LinkedSource.fromJson({'type':'xtream','server':'https://a:b@example.test','username':'u','password':'p'}),throwsFormatException);
  });
}
