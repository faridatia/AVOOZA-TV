import {test} from 'node:test';
import assert from 'node:assert/strict';
import {once} from 'node:events';
import {mkdtemp,rm} from 'node:fs/promises';
import {tmpdir} from 'node:os';
import {join} from 'node:path';
import {createTrialStore,TRIAL_SECONDS} from './trial.mjs';
import {createPairingServer} from './server.mjs';

test('15-day trial starts only on request, never resets and survives database restart',async()=>{
  const dir=await mkdtemp(join(tmpdir(),'avooza-trial-'));
  const path=join(dir,'trials.sqlite'),secret='ab'.repeat(32),device='12'.repeat(32);
  let now=Date.now(),store=createTrialStore({path,secret,clock:()=>now});
  try {
    assert.deepEqual(store.check(device),{status:'not_started',remaining_seconds:0});
    assert.equal(store.check(device,true).remaining_seconds,TRIAL_SECONDS);
    now+=7*86400000;
    assert.equal(store.check(device,true).remaining_seconds,8*86400);
    store.close();
    store=createTrialStore({path,secret,clock:()=>now});
    assert.equal(store.check(device,true).remaining_seconds,8*86400);
    now+=8*86400000;
    assert.deepEqual(store.check(device,true),{status:'expired',remaining_seconds:0});
    assert.equal(store.check('34'.repeat(32),true).remaining_seconds,TRIAL_SECONDS);
    assert.throws(()=>store.check('A2-3T-BE-5Z',true));
  } finally {store.close();await rm(dir,{recursive:true,force:true});}
});

test('API denies unverified devices and never starts trial on status',async()=>{
  const store=createTrialStore({path:':memory:',secret:'cd'.repeat(32)});
  const server=createPairingServer({trialStore:store,verifyTrialDevice:async input=>input.proof==='test-proof'});
  server.listen(0,'127.0.0.1');await once(server,'listening');
  const base='http://127.0.0.1:'+server.address().port;
  const post=async(route,input)=>{const r=await fetch(base+route,{method:'POST',
    headers:{'Content-Type':'application/json'},body:JSON.stringify(input)});
    return {status:r.status,body:await r.json()};};
  const device='ef'.repeat(32);
  try{
    assert.equal((await post('/v1/trial/start',{device})).status,403);
    assert.equal((await post('/v1/trial/start',{device:'invalid',proof:'test-proof'})).status,400);
    assert.equal((await post('/v1/trial/status',{device,proof:'test-proof'})).body.status,'not_started');
    assert.equal((await post('/v1/trial/start',{device,proof:'test-proof'})).body.status,'active');
    assert.equal((await post('/v1/trial/status',{device,proof:'test-proof'})).body.status,'active');
  }finally{server.close();await once(server,'close');store.close();}
});
