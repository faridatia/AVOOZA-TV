import test from 'node:test';
import assert from 'node:assert/strict';
import {createHmac} from 'node:crypto';
import {sandbox} from './payments.mjs';

test('test mode only, signed exact order, idempotent entitlement and expiry',async()=>{
  let now=1800000000,ref;
  const secret='whsec_fixture',account='f'.repeat(64);
  assert.throws(()=>sandbox({key:'sk_live_invalid',secret}));
  const store=sandbox({key:'sk_test_example',secret,path:':memory:',clock:()=>now*1000,
    request:async(_,opts)=>{
      ref=opts.body.get('client_reference_id');
      return Response.json({livemode:false,id:'cs_test_fake',url:'https://checkout.stripe.com/test'});
    }});
  await store.checkout(account,'annual');
  const event={id:'evt_fixture',type:'checkout.session.completed',livemode:false,data:{object:{
    mode:'payment',id:'cs_test_fake',client_reference_id:ref,payment_status:'paid',currency:'eur',amount_total:500}}};
  function send(e,t=now){
    const raw=JSON.stringify(e);
    store.receive(raw,'t='+t+',v1='+createHmac('sha256',secret).update(t+'.'+raw).digest('hex'));
  }
  assert.throws(()=>store.receive('{}','bad'));
  assert.throws(()=>send(event,now-301));
  assert.throws(()=>send({...event,livemode:true}));
  event.data.object.amount_total=1;
  assert.throws(()=>send(event));
  assert.equal(store.status(account),null);
  event.data.object.amount_total=500;
  send(event);send(event);
  assert.equal(store.status(account),now+31536000);
  now+=31536000;
  assert.equal(store.status(account),null);
  store.close();
});
