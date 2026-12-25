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

test('checkout is bound to authenticated sandbox account and only signed webhook changes status',async()=>{
  const {createPairingServer}=await import('./server.mjs');
  const secret='whsec_testing';
  let order;
  const payments=sandbox({key:'sk_test_example',secret,path:':memory:',request:async(_,opts)=>{
    order=opts.body.get('client_reference_id');
    assert.equal(opts.body.get('line_items[0][price_data][unit_amount]'),'1000');
    return Response.json({livemode:false,id:'cs_test_id',url:'https://checkout.stripe.com/test'});
  }});
  const server=createPairingServer({payments,authenticateSandbox:async auth=>auth==='Bearer A'?'a'.repeat(64):auth==='Bearer B'?'b'.repeat(64):null});
  try{
    await new Promise(resolve=>server.listen(0,'127.0.0.1',resolve));
    const post=(route,body='{}',auth='Bearer A',sig='')=>fetch('http://127.0.0.1:'+server.address().port+'/v1/payments/'+route,{
      method:'POST',headers:{Authorization:auth,'Content-Type':'application/json','Stripe-Signature':sig},body});
    assert.equal((await post('checkout','{}','')).status,401);
    assert.equal((await post('checkout',JSON.stringify({plan:'lifetime',account:'b'.repeat(64)}))).status,201);
    const status=async auth=>(await (await post('status','{}',auth)).json()).expires;
    assert.equal(await status(),null);
    const raw=JSON.stringify({livemode:false,id:'evt_123',type:'checkout.session.completed',data:{object:{
      id:'cs_test_id',client_reference_id:order,payment_status:'paid',currency:'eur',amount_total:1000,mode:'payment'}}});
    const t=Math.floor(Date.now()/1000);
    const signature='t='+t+',v1='+createHmac('sha256',secret).update(t+'.'+raw).digest('hex');
    assert.equal((await post('webhook',raw+' ','',signature)).status,400);
    assert.equal(await status(),null);
    assert.equal((await post('webhook',raw,'',signature)).status,200);
    assert.equal(await status(),253402300799);
    assert.equal(await status('Bearer B'),null);
  }finally{server.close();payments.close()}
});
