import { DatabaseSync } from 'node:sqlite';
import { createHmac } from 'node:crypto';

export const TRIAL_SECONDS = 15 * 24 * 60 * 60;
export const validTrialDevice = x => typeof x === 'string' && /^[a-f0-9]{64}$/.test(x);

// Only the HMAC of an app-scoped device hash and the first start time are stored.
// Database file and secret must be persistent, backed up and protected together.
export function createTrialStore({path, secret, clock=Date.now}) {
  if (typeof path !== 'string' || !path ||
      typeof secret !== 'string' || !/^[a-f0-9]{64}$/i.test(secret)) {
    throw new Error('trial storage requires a path and 256-bit secret');
  }
  const db = new DatabaseSync(path);
  db.exec('PRAGMA busy_timeout=5000; PRAGMA journal_mode=WAL; CREATE TABLE IF NOT EXISTS trials(device TEXT PRIMARY KEY, started INTEGER NOT NULL)');
  const lookup = db.prepare('SELECT started FROM trials WHERE device=?');
  const insert = db.prepare('INSERT OR IGNORE INTO trials(device,started) VALUES(?,?)');
  function check(device, start=false) {
    if (!validTrialDevice(device)) throw new Error('invalid device');
    const key = createHmac('sha256',Buffer.from(secret,'hex')).update(device).digest('hex');
    const now = Math.floor(clock()/1000);
    if(start) insert.run(key,now);
    const entry = lookup.get(key);
    if (!entry) return {status:'not_started',remaining_seconds:0};
    const remaining = Math.max(0,Math.min(TRIAL_SECONDS,entry.started+TRIAL_SECONDS-now));
    return {status:remaining>0?'active':'expired',remaining_seconds:remaining};
  }
  return {check,close:()=>db.close()};
}
