import test from 'node:test';
import assert from 'node:assert/strict';
import {createHash} from 'node:crypto';
import {playVerifier} from './integrity.mjs';
test('Play verification requires correct device, route, license, certificate and fresh verdict',async()=>{
  const pkg='com.example.test',certificate='a'.repeat(43),input={device:'b'.repeat(64),integrity:'x'.repeat(64)};
  const route='/v1/trial/status';
  const payload={
    requestDetails:{requestPackageName:pkg,timestampMillis:Date.now(),requestHash:createHash('sha256').update(route+'|'+input.device+'|').digest('base64url')},
    appIntegrity:{appRecognitionVerdict:'PLAY_RECOGNIZED',packageName:pkg,versionCode:54,certificateSha256Digest:[certificate]},
    deviceIntegrity:{deviceRecognitionVerdict:['MEETS_DEVICE_INTEGRITY']},accountDetails:{appLicensingVerdict:'LICENSED'}};
  const verify=playVerifier({pkg,certificate,minVersion:54,accessToken:async()=>'test',request:async()=>Response.json({tokenPayloadExternal:payload})});
  assert(await verify(input,route));
  assert(!await verify(input,'/v1/trial/start'));
  assert(!await verify({...input,device:'c'.repeat(64)},route));
  payload.accountDetails.appLicensingVerdict='UNLICENSED';
  assert(!await verify(input,route));
  payload.accountDetails.appLicensingVerdict='LICENSED';
  payload.appIntegrity.certificateSha256Digest=[];
  assert(!await verify(input,route));
  payload.appIntegrity.certificateSha256Digest=[certificate];
  payload.requestDetails.timestampMillis-=180000;
  assert(!await verify(input,route));
});
