import {resolve4,resolve6} from 'node:dns/promises';
import assert from 'node:assert/strict';
async function get(url) {
  const res=await fetch(url,{redirect:'error',signal:AbortSignal.timeout(10000)});
  assert.equal(res.status,200);
  return res;
}
const origin='https://player.avooza.com';
const checks={
  DNS:()=>Promise.any([resolve4('player.avooza.com'),resolve6('player.avooza.com')]),
  health:async()=>assert.deepEqual(await (await get(origin+'/healthz')).json(),{service:'avooza-player-pairing',api_version:1}),
  pairing:async()=>{
    const r=await get(origin+'/pair');
    assert.match(r.headers.get('strict-transport-security')||'',/max-age=[1-9]/);
    assert.match(r.headers.get('content-security-policy')||'',/frame-ancestors 'none'/);
    assert.match(await r.text(),/id="pair"/);
  },
  website:async()=>assert.match(await (await get(origin)).text(),/AVOOZA PLAYER/),
  link:async()=>assert.match(await (await get('https://www.avooza.com/')).text(),/href=["']https:\/\/player\.avooza\.com\/?["']/i)
};
await Promise.all(Object.entries(checks).map(async([name,check])=>{
  try{await check();console.log(name,'OK')}
  catch(e){process.exitCode=1;console.error(name,'FAILED',e.cause?.code||e.code||e.name)}
}));
