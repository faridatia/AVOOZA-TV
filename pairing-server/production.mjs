import {readFile} from 'node:fs/promises';
import {createPairingServer} from './server.mjs';
import {createTrialStore} from './trial.mjs';
import {playVerifier} from './integrity.mjs';
const env=process.env;
process.umask(0o077);
if(env.TRIAL_DEV_ALLOW_UNATTESTED || !env.SUPPORT_EMAIL?.match(/^[\w.+-]+@[\w.-]+\.[a-z]+$/i))throw Error('Check support address and trial configuration');
const publicOrigin='https://player.avooza.com';
const trialStore=createTrialStore({path:env.TRIAL_DB_PATH,secret:env.TRIAL_HASH_KEY});
const verifyTrialDevice=playVerifier({pkg:env.PLAY_PACKAGE,certificate:env.PLAY_CERT_SHA256,minVersion:Number(env.PLAY_MIN_VERSION),
  accessToken:async()=> (await readFile(env.PLAY_TOKEN_FILE,'utf8')).trim()});
const server=createPairingServer({publicOrigin,trialStore,verifyTrialDevice});
server.maxConnections=512;
server.on('close',()=>trialStore.close());
server.listen(8787,'127.0.0.1');
process.on('SIGTERM',()=>server.close());
