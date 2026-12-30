// Starts the app in the page the sync server sends, and carries its requests, live connection and pictures.
import { createWindow } from '../../build/web/native.js'
import { createAccount } from './account.js'
import { formatTrap } from '../../build/web/trap.js'

const KEEP = 'nanotes:settings', NAME = 'nanotes:clientName', FONTS = ['Inter-Regular', 'Inter-Medium', 'Inter-SemiBold', 'Inter-MediumItalic']
const MOST_W = 1600, MOST_H = 720
const encoder = new TextEncoder(), decoder = new TextDecoder()
const root = document.getElementById('root')
root.innerHTML = '<canvas></canvas><textarea tabindex="-1" inputmode="none" aria-label="Keyboard input" autocomplete="off" autocapitalize="off" spellcheck="false"></textarea><p hidden></p>'
const canvas = root.querySelector('canvas'), typed = root.querySelector('textarea'), note = root.querySelector('p')
const kept = key => { try { return localStorage.getItem(key) ?? '' } catch { return '' } }
const keep = (key, value) => { try { localStorage.setItem(key, value) } catch { /* Private windows may refuse. */ } }
let page, id = 0n
function onError(cause) { const error = page ? formatTrap(page.wasm, cause) : cause; console.error(error); canvas.hidden = true; note.textContent = `nanotes stopped: ${error.message}. Reload to start again.`; note.hidden = false }

const view = (p, n) => new Uint8Array(page.wasm.memory.buffer, p >>> 0, n >>> 0), words = (p, n) => decoder.decode(view(p, n))
/** Copies each of `parts` in, calls `go` with where they are, then lets them go. */
function pass(parts, go) {
  const all = parts.map(part => typeof part === 'string' ? encoder.encode(part) : part), places = []
  for (const data of all) { const p = page.wasm.blood_alloc(data.length || 1, 16) >>> 0; places.push(p); view(p, data.length).set(data) }
  const result = go(...all.flatMap((data, i) => [places[i], data.length]))
  // A trap retires the instance. Even freeing the inputs would trap again.
  if (!page.signal.aborted) places.forEach((p, i) => page.wasm.blood_free(p, all[i].length || 1))
  return result
}
/** Hands something to the app between its turns. */
const give = (parts, go) => queueMicrotask(() => {
  if (!page || page.signal.aborted) return
  try { pass(parts, go); page.wake() } catch (error) { page.fail(error) }
})

// Notes live only in this page until the server has them.
let isLeaving = false
function hasUnsent() {
  if (!id || isLeaving) return false
  if (page.signal.aborted) return true
  // Takes in the last keys first.
  try { page.wasm.nanotes_turn(id); return page.signal.aborted || page.wasm.nanotes_unsent(id) === 1 } catch (error) { page.fail(error); return true }
}
addEventListener('beforeunload', e => { if (hasUnsent()) e.preventDefault() })

const account = createAccount(state => give([JSON.stringify(state)], (p, n) => page.wasm.nanotes_tell(id, p, n)), () => !hasUnsent() || confirm('Some changes have not reached the server. Sign out and lose them?'), () => {
  isLeaving = true
  try { const s = JSON.parse(kept(KEEP)); delete s.notePath; keep(KEEP, JSON.stringify(s)) } catch { /* Nothing kept. */ }
})

let socket = null, call = 0
function dial(turn, url) {
  const mine = ++call
  let wait = 250
  socket?.close()
  function open() {
    if (mine !== call) return
    const s = socket = new WebSocket(url)
    let heard = performance.now(), asked = 0
    const beat = setInterval(() => {
      const at = performance.now()
      if (asked > heard && at - asked > 5000) s.close()
      else if (asked <= heard && at - heard > 20000 && s.readyState === 1) { asked = at; s.send('{"type":"ping"}') }
    }, 1000)
    s.onmessage = e => { heard = performance.now(); wait = 250; if (mine === call) give([e.data], (p, n) => page.wasm.nanotes_heard(id, turn, p, n)) }
    s.onclose = e => {
      clearInterval(beat)
      if (mine !== call) return
      give([], () => page.wasm.nanotes_down(id, turn))
      if (e.code === 4401) return void account.refresh()
      setTimeout(open, wait); wait = Math.min(wait * 1.8, 10000)
    }
  }
  open()
}

let line = Promise.resolve()
async function send(errand, turn, url, body) {
  let status = 0, said = ''
  try {
    const r = await fetch(url, { method: errand ? 'POST' : 'GET', headers: body ? { 'content-type': 'application/json' } : {}, body: body || undefined, cache: 'no-store', signal: AbortSignal.timeout(20000) })
    said = await r.text(); status = r.status
  } catch { /* 0 says no answer came. */ }
  if (status === 401) void account.refresh()
  give([said], (p, n) => page.wasm.nanotes_answer(id, errand, turn, status, p, n))
}

async function picture(source) {
  if (!/^https?:/.test(source)) return
  try {
    const art = await createImageBitmap(await (await fetch(source, { credentials: 'omit' })).blob())
    const scale = Math.min(1, MOST_W / art.width, MOST_H / art.height), w = Math.max(1, Math.round(art.width * scale)), h = Math.max(1, Math.round(art.height * scale))
    const c = new OffscreenCanvas(w, h).getContext('2d')
    c.drawImage(art, 0, 0, w, h)
    give([source, new Uint8Array(c.getImageData(0, 0, w, h).data.buffer)], (p, n, q, m) => page.wasm.nanotes_pictured(id, p, n, art.width, art.height, w, h, q, m))
  } catch { /* A site that doesn't share its pictures with pages. */ }
}

const imports = {
  nanotes_now: () => performance.now(), nanotes_wall: () => Date.now(), nanotes_zone: ms => -new Date(ms).getTimezoneOffset() * 60,
  nanotes_random: (p, n) => { crypto.getRandomValues(view(p, n)) },
  nanotes_ask: (errand, turn, up, un, bp, bn) => { const url = words(up, un), body = words(bp, bn); line = line.then(() => send(errand, turn, url, body)) },
  nanotes_dial: (turn, p, n) => dial(turn, words(p, n)),
  nanotes_say: (p, n) => { if (socket?.readyState === 1) socket.send(words(p, n)) },
  nanotes_hang: () => { call++; socket?.close(); socket = null },
  nanotes_open_link: (p, n) => { const url = words(p, n); if (/^https?:/.test(url)) open(url, '_blank', 'noopener,noreferrer') },
  nanotes_picture: (p, n) => { void picture(words(p, n)) },
  nanotes_tab: (wp, wn, p, n) => { const what = words(wp, wn), value = words(p, n); queueMicrotask(() => void account.run(what, value)) },
  nanotes_keep: (p, n) => keep(KEEP, words(p, n)),
}

async function start() {
  const { app, fonts } = await import('nanotes:assets')
  const ready = Promise.all(FONTS.map(async name => document.fonts.add(await new FontFace(name, `url(${fonts[name]})`).load())))
  page = await createWindow({ canvas, typed, file: app, imports, ready, onError })
  if (page.signal.aborted) return
  page.signal.addEventListener('abort', imports.nanotes_hang, { once: true })
  id = pass([location.origin, kept(KEEP) || '{}', kept(NAME) || (/android|iphone|ipad/i.test(navigator.userAgent) ? 'Mobile' : 'Web')], (...at) => page.wasm.nanotes_open(...at))
  if (!id) throw Error('the window could not open')
  page.run(() => page.wasm.nanotes_turn(id))
  if (!page.signal.aborted) await account.refresh()
}
start().catch(error => page ? page.fail(error) : onError(error))
