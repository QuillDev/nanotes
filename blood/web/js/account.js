// Signing in, passkeys and the list of devices, over the server's own API.
const bytes = text => Uint8Array.from(atob(text.replace(/-/g, '+').replace(/_/g, '/')), c => c.charCodeAt(0))
const text = buffer => btoa(Array.from(new Uint8Array(buffer), b => String.fromCharCode(b)).join('')).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '')
const withBytes = list => (list ?? []).map(item => ({ ...item, id: bytes(item.id) }))

async function call(method, path, body) {
  const r = await fetch(`/api${path}`, { method, headers: body === undefined ? {} : { 'content-type': 'application/json' }, body: body === undefined ? undefined : JSON.stringify(body), cache: 'no-store' })
  const said = await r.json().catch(() => ({}))
  if (!r.ok) throw Error(said.error || `The server answered ${r.status}`)
  return said
}

function route() {
  const [, kind, value] = /^#\/(passkey|pair)\/([^/]+)$/.exec(location.hash) ?? []
  return { setup: kind === 'passkey' ? decodeURIComponent(value) : '', code: kind === 'pair' ? decodeURIComponent(value) : '' }
}

/** `tell` gets the whole state on every change. `mayLeave` asks before unsent notes are lost. `leaving` runs just before the page starts over. */
export function createAccount(tell, mayLeave, leaving) {
  const now = { signedIn: false, devices: [], message: '', error: '', token: '' }
  const show = () => tell({ ...now, ...route() })
  async function load() {
    const methods = await call('GET', '/login/methods')
    const r = await fetch('/api/devices', { cache: 'no-store' })
    if (!r.ok && r.status !== 401) throw Error(`The server answered ${r.status}`)
    const devices = r.ok ? (await r.json()).devices : []
    Object.assign(now, methods, { signedIn: r.ok, devices: devices.map(d => ({ id: d.id, name: d.name, used: d.lastUsedAt ? `Last synced ${new Date(d.lastUsedAt).toLocaleString()}` : 'Never synced' })) })
  }
  const home = () => { if (location.hash) history.replaceState(null, '', location.pathname) }
  const does = {
    async password(password) { await call('POST', '/login', { password }) },
    async passkey() {
      const { publicKey: k, challengeId } = await call('POST', '/passkeys/login/options')
      const c = await navigator.credentials.get({ publicKey: { ...k, challenge: bytes(k.challenge), allowCredentials: withBytes(k.allowCredentials) } })
      const r = c.response
      await call('POST', '/passkeys/login', { challengeId, credential: { id: text(c.rawId), clientDataJSON: text(r.clientDataJSON), authenticatorData: text(r.authenticatorData), signature: text(r.signature) } })
    },
    async register(setup) {
      const { publicKey: k, challengeId } = await call('POST', '/passkeys/register/options', { setup })
      const c = await navigator.credentials.create({ publicKey: { ...k, challenge: bytes(k.challenge), user: { ...k.user, id: bytes(k.user.id) }, excludeCredentials: withBytes(k.excludeCredentials) } })
      await call('POST', '/passkeys/register', { challengeId, credential: { id: text(c.rawId), clientDataJSON: text(c.response.clientDataJSON), attestationObject: text(c.response.attestationObject) } })
      home()
    },
    async approve(code) { await call('POST', '/device/approve', { code }); home() },
    async home() { home() },
    async create(name) { const { token } = await call('POST', '/devices', { name }); Object.assign(now, { token, message: 'Copy this token now. It is shown once.' }) },
    async 'setup-link'() { const { url } = await call('POST', '/passkeys/setup-link'); Object.assign(now, { token: url, message: 'Open this link once to add a passkey.' }) },
    async copy(value) { await navigator.clipboard.writeText(value); now.message = 'Copied.' },
    async rename(value) { const [id, name] = value.split('\n'); await call('PATCH', `/devices/${encodeURIComponent(id)}`, { name }) },
    async revoke(id) { await call('DELETE', `/devices/${encodeURIComponent(id)}`) },
    async 'sign-out'() { if (!mayLeave()) return; await call('POST', '/logout'); leaving(); location.reload() },
  }
  async function refresh() { try { await load() } catch (e) { now.error = e.message } show() }
  addEventListener('hashchange', show)
  return {
    refresh,
    async run(what, value) {
      now.error = ''; now.message = ''
      if (what !== 'copy') now.token = ''
      try { await does[what](value) } catch (e) { now.error = e.message }
      await refresh()
    },
  }
}
