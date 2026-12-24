const form = document.querySelector('#pair');
const kind = document.querySelector('#kind');
const status = document.querySelector('#status');
const submit = document.querySelector('#submit');
const field = name => document.getElementById(name);
const fragment = new URLSearchParams(location.hash.slice(1));
const codeFromFragment = fragment.get('code'), deviceFromFragment=fragment.get('device');
if (codeFromFragment && /^[0-9]{8}$/.test(codeFromFragment)) field('code').value = codeFromFragment;
if (deviceFromFragment && /^[A-Za-z0-9]{2}(?:-[A-Za-z0-9]{2}){3}$/.test(deviceFromFragment)) field('device').value = deviceFromFragment.toUpperCase();
history.replaceState(null, '', location.pathname); // no token in browser history or referrer
function update() {
  const xtream = kind.value === 'xtream';
  field('m3u').hidden = xtream;
  field('url').disabled = xtream;
  field('url').required = !xtream;
  field('xtream').hidden = !xtream;
  for (const id of ['server','username','password']) {
    field(id).disabled = !xtream; field(id).required = xtream;
  }
}
kind.addEventListener('change', update);
update();
form.addEventListener('submit',async e => {
  e.preventDefault();
  submit.disabled = true;
  status.textContent = 'Sending…';
  const source = kind.value === 'm3u' ? {type:'m3u',url:field('url').value.trim()} :
    {type:'xtream',server:field('server').value.trim(),username:field('username').value,password:field('password').value};
  try {
    const response = await fetch('/v1/pair/claim',{method:'POST',headers:{'Content-Type':'application/json'},
      body:JSON.stringify({device_id:field('device').value.trim().toUpperCase(),code:field('code').value,source}),cache:'no-store',credentials:'omit'});
    if (!response.ok) throw Error();
    form.reset(); update(); status.textContent = 'Sent. Confirm the new playlist on your device.';
  } catch {
    status.textContent = 'Could not send. Check the code or request a new one on your player.';
  } finally {submit.disabled = false;}
});
