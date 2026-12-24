import {test} from 'node:test';
import assert from 'node:assert/strict';
import {once} from 'node:events';
import {createPairingServer} from './server.mjs';

test('single-use authenticated pairing, expiry, cancellation and source validation', async () => {
  let now=Date.now();
  const server=createPairingServer({clock:()=>now,publicOrigin:'https://test.invalid'});
  server.listen(0,'127.0.0.1');
  await once(server,'listening');
  const base='http://127.0.0.1:'+server.address().port;
  const post=async(path,data={},token='',origin='') => {
    const res=await fetch(base+path,{method:'POST',headers:{'Content-Type':'application/json',
      ...(token?{Authorization:'Bearer '+token}:{}),...(origin?{Origin:origin}:{})},body:JSON.stringify(data)});
    return {code:res.status,value:await res.json(),cache:res.headers.get('cache-control')};
  };
  try {
    const start=await post('/v1/pair/start');
    assert.equal(start.code,201); assert.equal(start.cache,'no-store');
    const {code,poll_token}=start.value;
    assert.equal(code.length,24); assert.equal(poll_token.length,64);
    assert.equal((await post('/v1/pair/status')).code,401);
    assert.equal((await post('/v1/pair/status',{},poll_token)).value.status,'waiting');
    const source={type:'m3u',url:'https://example.test/playlist.m3u?token=sample'};
    assert.equal((await post('/v1/pair/claim',{code,source},'','https://evil.invalid')).code,403);
    assert.equal((await post('/v1/pair/claim',{code,source:{type:'m3u',url:'file:///etc/passwd'}})).code,400);
    assert.equal((await post('/v1/pair/claim',{code,source},'','https://test.invalid')).code,202);
    assert.equal((await post('/v1/pair/claim',{code,source})).code,404);
    assert.deepEqual((await post('/v1/pair/status',{},poll_token)).value,{status:'ready',source});
    assert.equal((await post('/v1/pair/status',{},poll_token)).code,404);
    const second=(await post('/v1/pair/start')).value;
    assert.equal((await post('/v1/pair/cancel',{},second.poll_token)).code,200);
    assert.equal((await post('/v1/pair/claim',{code:second.code,source})).code,404);
    const third=(await post('/v1/pair/start')).value;
    now+=301000;
    assert.equal((await post('/v1/pair/status',{},third.poll_token)).code,404);
    assert.equal((await post('/v1/pair/claim',{code:third.code,source})).code,404);
    const page=await fetch(base+'/pair'); assert.equal(page.status,200);
    assert.match(await page.text(),/Connect your player/);
    const fourth=(await post('/v1/pair/start')).value;
    assert.equal((await post('/v1/pair/claim',{code:fourth.code,source:{type:'xtream',server:'https://example.test',username:'u',password:'p'}})).code,202);
    assert.equal((await post('/v1/pair/status',{},fourth.poll_token)).value.source.type,'xtream');
  } finally {server.close();await once(server,'close');}
});
