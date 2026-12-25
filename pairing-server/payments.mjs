import {createHmac,randomUUID,timingSafeEqual} from 'node:crypto';
import {DatabaseSync} from 'node:sqlite';

// Server-only integration. Call checkout only with an authenticated opaque account ID.
export function sandbox({path,key,secret,clock=Date.now,request=fetch}) {
  if(!key?.startsWith('sk_test_') || !secret?.startsWith('whsec_')) throw Error('sandbox credentials required');
  const db=new DatabaseSync(path);
  db.exec(`CREATE TABLE IF NOT EXISTS orders(
    id TEXT PRIMARY KEY, account TEXT NOT NULL, plan TEXT NOT NULL, amount INTEGER NOT NULL,
    session TEXT UNIQUE, event TEXT UNIQUE, expires INTEGER)`);
  const status=account=>db.prepare('SELECT max(expires) AS until FROM orders WHERE account=? AND expires>?').get(account,Math.floor(clock()/1000)).until;
  async function checkout(account,plan) {
    const amount=plan==='annual'?500:plan==='lifetime'?1000:0;
    if(!amount || !/^[a-f0-9]{64}$/.test(account)) throw Error('invalid order');
    const id=randomUUID();
    db.prepare('INSERT INTO orders(id,account,plan,amount) VALUES(?,?,?,?)').run(id,account,plan,amount);
    const r=await request('https://api.stripe.com/v1/checkout/sessions',{
      method:'POST',redirect:'error',headers:{Authorization:'Bearer '+key,'Idempotency-Key':id},
      body:new URLSearchParams({mode:'payment',client_reference_id:id,success_url:'https://player.avooza.com/',
        'line_items[0][quantity]':'1','line_items[0][price_data][currency]':'eur',
        'line_items[0][price_data][unit_amount]':String(amount),
        'line_items[0][price_data][product_data][name]':'AVOOZA PRO '+plan})
    });
    const data=await r.json();
    if(!r.ok || data.livemode!==false || !data.id?.startsWith('cs_test_') || new URL(data.url).origin!=='https://checkout.stripe.com') throw Error('checkout unavailable');
    db.prepare('UPDATE orders SET session=? WHERE id=?').run(data.id,id);
    return data.url;
  }
  function receive(raw,signature='') {
    const parts=signature.split(','), t=parts.find(x=>x.startsWith('t='))?.slice(2);
    const now=Math.floor(clock()/1000);
    const mac=createHmac('sha256',secret).update(t+'.').update(raw).digest();
    if(!/^\d+$/.test(t) || Math.abs(now-Number(t))>300 ||
      !parts.some(x=>/^v1=[a-f0-9]{64}$/.test(x)&&timingSafeEqual(mac,Buffer.from(x.slice(3),'hex')))) throw Error('signature');
    const event=JSON.parse(raw);
    if(event.livemode!==false || !event.id || event.type!=='checkout.session.completed') throw Error('event');
    const s=event.data.object;
    db.exec('BEGIN IMMEDIATE');
    try {
      const row=db.prepare('SELECT * FROM orders WHERE id=? AND session=?').get(s.client_reference_id,s.id);
      if(!row || s.mode!=='payment'||s.payment_status!=='paid'||s.currency!=='eur'||s.amount_total!==row.amount) throw Error('order');
      if(!row.event) db.prepare('UPDATE orders SET event=?,expires=? WHERE id=?').run(event.id,
        row.plan==='lifetime'?253402300799:Math.max(now,status(row.account)??0)+365*86400,row.id);
      db.exec('COMMIT');
    } catch(e) { db.exec('ROLLBACK');throw e; }
  }
  return {checkout,receive,status,close:()=>db.close()};
}
