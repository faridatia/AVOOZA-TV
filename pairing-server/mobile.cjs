const {chromium}=require('playwright');
const assert=require('node:assert/strict');
(async()=>{
  const {createPairingServer}=await import('./server.mjs');
  const {createTrialStore}=await import('./trial.mjs');
  const trialStore=createTrialStore({path:':memory:',secret:'ab'.repeat(32)});
  const device='a'.repeat(64),device_id='AA-BC-12-34';
  trialStore.check(device,true);
  const browser=await chromium.launch(process.env.CHROME?{executablePath:process.env.CHROME}:{});
  const server=createPairingServer({trialStore,verifyTrialDevice:async input=>input.proof==='fixture',publicOrigin:'http://127.0.0.1:18787'});
  try{
    await new Promise(resolve=>server.listen(18787,'127.0.0.1',resolve));
    const base='http://127.0.0.1:18787';
    const page=await browser.newPage();
    const errors=[];
    page.on('pageerror',e=>errors.push(e.message));
    for(const width of [320,390,768,1024,1440]){
      await page.setViewportSize({width,height:844});
      await page.goto(base);
      for(const lang of ['en','ar','nl','fr']){
        await page.selectOption('#lang',lang);
        assert.equal(await page.evaluate(()=>document.documentElement.dir),lang==='ar'?'rtl':'ltr');
        assert(await page.evaluate(()=>document.documentElement.scrollWidth<=innerWidth),lang+width);
        assert(await page.evaluate(()=>[...document.querySelectorAll('[data-t]')].every(x=>x.textContent)));
        if(process.env.SHOTS && lang==='en' && width===1440)await page.screenshot({path:'/tmp/home.png'});
      }
    }
    await page.setViewportSize({width:360,height:800});
    await page.selectOption('#lang','en');
    const post=async(path,data,token)=>fetch(base+'/v1/pair/'+path,{method:'POST',headers:{'Content-Type':'application/json',Authorization:'Bearer '+token},body:JSON.stringify(data)}).then(r=>r.json());
    for(const source of [{type:'m3u',url:'https://example.test/a'},{type:'xtream',server:'https://example.test',username:'a',password:'b'},{type:'remove'}]){
      const {code,poll_token}=await post('start',{device_id,manage:true,device,proof:'fixture'});
      await page.goto(base+'/pair#device='+device_id+'&code='+code);
      await page.waitForFunction(()=>!location.hash,null,{timeout:3500});
      assert(!page.url().includes('#'));
      await page.click('#submit');
      await page.waitForSelector('#kind',{timeout:3000});
      assert.match(await page.textContent('#trial'),/Trial remaining/);
      await page.selectOption('#kind',source.type);
      for(const k in source)if(k!=='type')await page.fill('#'+k,source[k]);
      await page.click('#submit');
      await page.waitForSelector('#status:not(:empty)',{timeout:3000});
      assert.match(await page.textContent('#status'),/Sent/);
      assert.deepEqual((await post('status',{},poll_token)).source,source);
      assert.equal((await post('status',{},poll_token)).error,'expired');
    }
    assert.deepEqual(errors,[]);
    console.log('20 viewport/language layouts and 3 QR deliveries passed');
  }finally{await browser.close();server.close();trialStore.close()}
})().catch(e=>{console.error(e);process.exitCode=1});
