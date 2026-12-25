import {createHash} from 'node:crypto';

// Play Integrity Standard requests have Google-managed replay protection.
// Bind the verdict to the operation, device hash and pairing alias as well.
export function playVerifier({pkg,certificate,minVersion,accessToken,clock=Date.now,request=fetch}) {
  if(!/^[a-zA-Z0-9_.]+$/.test(pkg)||!pkg.includes('.')||!/^[A-Za-z0-9_-]{43}$/.test(certificate)||!Number.isSafeInteger(minVersion)||minVersion<1)throw Error('Play identity missing');
  return async(input,path)=>{
    if(typeof input.integrity!=='string'||input.integrity.length<32)return false;
    try{
      const response=await request('https://playintegrity.googleapis.com/v1/'+pkg+':decodeIntegrityToken',{
        method:'POST',redirect:'error',signal:AbortSignal.timeout(6000),
        headers:{Authorization:'Bearer '+await accessToken(),'Content-Type':'application/json'},
        body:JSON.stringify({integrity_token:input.integrity})
      });
      if(!response.ok)return false;
      const {requestDetails:r,appIntegrity:a,deviceIntegrity:d,accountDetails:u}=(await response.json()).tokenPayloadExternal;
      const hash=createHash('sha256').update([path,input.device,input.device_id??''].join('|')).digest('base64url');
      return r.requestPackageName===pkg && r.requestHash===hash && Math.abs(clock()-Number(r.timestampMillis))<120000 &&
        a.appRecognitionVerdict==='PLAY_RECOGNIZED' && a.packageName===pkg && Number(a.versionCode)>=minVersion &&
        Array.isArray(a.certificateSha256Digest) && a.certificateSha256Digest.some(c=>c.replace(/=+$/,'')===certificate) &&
        d.deviceRecognitionVerdict.includes('MEETS_DEVICE_INTEGRITY') && u.appLicensingVerdict==='LICENSED';
    }catch{return false}
  };
}
