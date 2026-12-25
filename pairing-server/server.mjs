import http from 'node:http';
import { createHash, randomBytes, randomInt } from 'node:crypto';
import { readFile } from 'node:fs/promises';
import { fileURLToPath } from 'node:url';

import { createTrialStore, validTrialDevice } from './trial.mjs';

const sha = value => createHash('sha256').update(value).digest('hex');
const validCode = value => typeof value === 'string' && /^[0-9]{8}$/.test(value);
const validDevice = value => typeof value === 'string' && /^[A-Z0-9]{2}(?:-[A-Z0-9]{2}){3}$/.test(value);
const codeKey = (device,code) => sha(device + ':' + code);
const tokenPattern = /^[a-f0-9]{64}$/;
function safeUrl(input) {
  if (typeof input !== 'string' || input.length > 8192) return null;
  try {
    const url = new URL(input);
    return ['https:', 'http:'].includes(url.protocol) && url.host && !url.username && !url.password && !url.hash ? url : null;
  } catch { return null; }
}
function source(input) {
  if (!input || typeof input !== 'object') return null;
  if (input.type === 'm3u' && safeUrl(input.url)) return {type:'m3u', url:input.url};
  const server = safeUrl(input.server);
  if (input.type === 'xtream' && server && !server.search &&
      typeof input.username === 'string' && input.username.length > 0 && input.username.length <= 512 &&
      typeof input.password === 'string' && input.password.length > 0 && input.password.length <= 512) {
    return {type:'xtream', server:input.server, username:input.username, password:input.password};
  }
  return null;
}
async function body(req) {
  if (req.headers['content-type']?.split(';')[0] !== 'application/json') throw new Error('content_type');
  let size = 0, chunks = [];
  for await (const chunk of req) {
    size += chunk.length;
    if (size > 16_384) throw new Error('too_large');
    chunks.push(chunk);
  }
  return JSON.parse(Buffer.concat(chunks).toString('utf8'));
}

export function createPairingServer({clock = Date.now, ttlMs = 5 * 60 * 1000, publicOrigin = '', maxSessions = 5000, trialStore = null, verifyTrialDevice = null} = {}) {
  const sessions = new Map(), codes = new Map(), rates = new Map();
  const common = {
    'Cache-Control':'no-store', 'Pragma':'no-cache', 'X-Content-Type-Options':'nosniff',
    'Referrer-Policy':'no-referrer', 'X-Frame-Options':'DENY',
    'Content-Security-Policy':"default-src 'none'; script-src 'self'; style-src 'self'; connect-src 'self'; form-action 'self'; base-uri 'none'; frame-ancestors 'none'",
  };
  function json(res, status, value) {
    res.writeHead(status, {...common, 'Content-Type':'application/json; charset=utf-8'});
    res.end(JSON.stringify(value));
  }
  function remove(key, session) { sessions.delete(key); if(codes.get(session.codeHash)===key)codes.delete(session.codeHash); }
  function prune() {
    const now = clock();
    for (const [key, session] of sessions) if (session.expires <= now) remove(key, session);
    for (const [key, rate] of rates) if (rate.until <= now) rates.delete(key);
  }
  function limited(req, action, limit) {
    const key = String(req.socket.remoteAddress) + ':' + action;
    let rate = rates.get(key);
    if (!rate) {
      if (rates.size >= 10000) return true;
      rate = {count:0, until:clock()+60_000}; rates.set(key, rate);
    }
    return ++rate.count > limit;
  }
  const server = http.createServer({requestTimeout:12_000, headersTimeout:8_000, maxHeaderSize:8192}, async (req, res) => {
    prune();
    const path = req.url?.split('?')[0];
    try {
      if (req.method === 'GET' && path === '/healthz') return json(res,200,{service:'avooza-player-pairing',api_version:1});
      if (req.method === 'GET' && ['/pair','/pair.js','/pair.css'].includes(path)) {
        const name = path === '/pair' ? 'pair.html' : path.slice(1);
        const data = await readFile(new URL(name, import.meta.url));
        res.writeHead(200,{...common,'Content-Type':name.endsWith('.html')?'text/html; charset=utf-8':name.endsWith('.js')?'text/javascript; charset=utf-8':'text/css; charset=utf-8'});
        return res.end(data);
      }
      if (req.method !== 'POST') return json(res, 404, {error:'not_found'});
      if (req.headers.origin && req.headers.origin !== publicOrigin) return json(res, 403, {error:'origin'});
      if (path === '/v1/trial/start' || path === '/v1/trial/status') {
        if (!trialStore || !verifyTrialDevice) return json(res,503,{error:'trial_unavailable'});
        if (limited(req,'trial',60)) return json(res,429,{error:'limited'});
        const input = await body(req);
        if (!validTrialDevice(input?.device)) return json(res,400,{error:'invalid_device'});
        if (limited(req,'trial-device:'+input.device,10)) return json(res,429,{error:'limited'});
        // Development accepts the device hash only with an explicitly configured verifier.
        // Production must use a replay-resistant server-verified device/account assertion.
        if (!await verifyTrialDevice(input, path)) return json(res,403,{error:'unverified_device'});
        return json(res,200,trialStore.check(input.device,path.endsWith('/start')));
      }
      if (path === '/v1/pair/start') {
        if (limited(req,'start',20) || sessions.size >= maxSessions) return json(res,429,{error:'limited'});
        const input = await body(req);
        const device = typeof input?.device_id === 'string' ? input.device_id.trim().toUpperCase() : '';
        if (!validDevice(device)) return json(res,400,{error:'invalid_device'});
        if (limited(req,'start-device:'+device,5)) return json(res,429,{error:'limited'});
        let code, codeHash;
        for (let i=0;i<10;i++) {
          code=randomInt(100_000_000).toString().padStart(8,'0');
          codeHash=codeKey(device,code);
          if (!codes.has(codeHash)) break;
          codeHash=null;
        }
        if (!codeHash) return json(res,429,{error:'limited'});
        const poll = randomBytes(32).toString('hex');
        const key = sha(poll);
        sessions.set(key, {codeHash, expires:clock()+ttlMs, source:null});
        codes.set(codeHash,key);
        return json(res,201,{code,poll_token:poll,expires_in:Math.floor(ttlMs/1000)});
      }
      if (path === '/v1/pair/claim') {
        if (limited(req,'claim',30)) return json(res,429,{error:'limited'});
        const input = await body(req);
        const code = typeof input?.code === 'string' ? input.code.trim():'';
        const device = typeof input?.device_id === 'string' ? input.device_id.trim().toUpperCase():'';
        const value = source(input?.source);
        if (!validCode(code) || !validDevice(device) || !value) return json(res,400,{error:'invalid'});
        if (limited(req,'claim-device:'+device,8)) return json(res,429,{error:'limited'});
        const key = codes.get(codeKey(device,code));
        const session = key && sessions.get(key);
        if (!session || session.source || session.expires <= clock()) return json(res,404,{error:'unavailable'});
        session.source = value;
        codes.delete(session.codeHash); // cannot overwrite an accepted delivery
        return json(res,202,{status:'pending_device_confirmation'});
      }
      if (path === '/v1/pair/status' || path === '/v1/pair/cancel') {
        if (limited(req,'poll',120)) return json(res,429,{error:'limited'});
        const bearer = req.headers.authorization?.match(/^Bearer (.+)$/)?.[1];
        if (!bearer || !tokenPattern.test(bearer)) return json(res,401,{error:'unauthorized'});
        const key = sha(bearer), session = sessions.get(key);
        if (!session || session.expires <= clock()) return json(res,404,{error:'expired'});
        if (path === '/v1/pair/cancel') { remove(key,session);return json(res,200,{status:'cancelled'}); }
        if (!session.source) return json(res,200,{status:'waiting'});
        const source = session.source;
        remove(key, session); // one delivery; no permanent credential storage
        return json(res,200,{status:'ready',source});
      }
      return json(res,404,{error:'not_found'});
    } catch { return json(res,400,{error:'invalid_request'}); } // never log bodies or tokens
  });
  const timer = setInterval(prune,30_000);
  timer.unref();
  server.on('close', () => {clearInterval(timer); sessions.clear(); codes.clear();});
  return server;
}

// Local development only. Deploy behind HTTPS and a hardened production service.
if (process.argv[1] && fileURLToPath(import.meta.url) === process.argv[1]) {
  const port = Number(process.env.PORT ?? 8787);
  const publicOrigin = process.env.PUBLIC_ORIGIN ?? `http://127.0.0.1:${port}`;
  // Explicit local testing mode only: no production attestation is configured.
  const allowDevTrial = process.env.TRIAL_DEV_ALLOW_UNATTESTED === '1';
  const trialStore = allowDevTrial ? createTrialStore({path:process.env.TRIAL_DB_PATH,secret:process.env.TRIAL_HASH_KEY}) : null;
  const server = createPairingServer({publicOrigin,trialStore,verifyTrialDevice:allowDevTrial ? async () => true : null});
  server.on('close',()=>trialStore?.close());
  server.listen(port,'127.0.0.1',() => console.log(`AVOOZA pairing development server: ${publicOrigin}`));
}
