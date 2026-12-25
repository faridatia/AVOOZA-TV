import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'pairing.dart' show pairingOrigin;

class TrialStatus {
  static const totalSeconds = 15 * 24 * 60 * 60;
  final String status;
  final int remainingSeconds;
  const TrialStatus(this.status,this.remainingSeconds);
  bool get active => status == 'active' && remainingSeconds > 0;
  factory TrialStatus.parse(Object? payload) {
    if (payload is! Map) throw const FormatException('invalid trial response');
    final status=payload['status'], seconds=payload['remaining_seconds'];
    if (status is! String || !['active','expired','not_started'].contains(status) ||
        seconds is! int || seconds < 0 || seconds > totalSeconds ||
        (status == 'active') != (seconds > 0)) {
      throw const FormatException('invalid trial status');
    }
    return TrialStatus(status,seconds);
  }
}

/// Explicit consent is remembered, but access is never stored locally.
class TrialApi {
  static const _channel = MethodChannel('com.avooza.player/trial');
  static const _storage = FlutterSecureStorage();
  static const _consentKey = 'avooza_trial_consent_v1';
  final Uri origin;
  final http.Client _client;
  TrialApi(this.origin,{http.Client? client}):_client=client??http.Client() {
    if(pairingOrigin(origin.toString())==null) throw ArgumentError('HTTPS origin required');
  }
  Future<bool> hasConsent() async => await _storage.read(key:_consentKey)=='yes';
  Future<Map<String,String>> assertion(String route,{String alias=''}) async {
    final device=await _channel.invokeMethod<String>('deviceHash');
    if(device==null || !RegExp(r'^[a-f0-9]{64}$').hasMatch(device)) {
      throw const FormatException('invalid device');
    }
    const project=int.fromEnvironment('AVOOZA_PLAY_PROJECT');
    if(project==0) return {'device':device};
    final proof=await _channel.invokeMethod<String>('integrity',{
      'project':project,'binding':'$route|$device|$alias'
    }).timeout(const Duration(seconds:15));
    if(proof==null) throw const FormatException('missing verification');
    return {'device':device,'integrity':proof};
  }
  Future<TrialStatus> check({bool start=false}) async {
    if(start) await _storage.write(key:_consentKey,value:'yes');
    if(!await hasConsent()) return const TrialStatus('not_started',0);
    final route=start?'/v1/trial/start':'/v1/trial/status';
    final req=http.Request('POST',origin.resolve(route))..followRedirects=false;
    req.headers.addAll({'Content-Type':'application/json','Accept':'application/json'});
    req.body=jsonEncode(await assertion(route));
    final res=await _client.send(req).timeout(const Duration(seconds:12));
    final result=await http.Response.fromStream(res).timeout(const Duration(seconds:12));
    if(result.statusCode!=200) throw const FormatException('trial unavailable');
    return TrialStatus.parse(jsonDecode(result.body));
  }
  void close()=>_client.close();
}
