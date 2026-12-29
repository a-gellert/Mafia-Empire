#!/usr/bin/env node
// Рисует интерфейс: SVG в невидимом браузере -> art/ui/ui/*.png, art/ui/ui.atlas, src/ui/slices.lua
//   node tools/gen_ui.js [--only=часть_имени]
const fs = require('fs'), path = require('path'), os = require('os');
const { spawn, spawnSync } = require('child_process');
const ROOT = path.resolve(__dirname, '..');
const ONLY = (process.argv.find(a => a.startsWith('--only=')) || '').slice(7);
const SPRITES = [];
const add = (name, w, h, html, slice) => SPRITES.push({ dir: 'ui', name, w, h, html, slice });
const svg = (w, h, body) => `<svg width="${w}" height="${h}" viewBox="0 0 ${w} ${h}">${body}</svg>`;
const lg = (id, ...st) => `<linearGradient id="${id}" x1="0" y1="0" x2="0" y2="1">${st.map(([o, c, a]) => `<stop offset="${o}" stop-color="${c}"${a !== undefined ? ` stop-opacity="${a}"` : ''}/>`).join('')}</linearGradient>`;
const INK = '#17111c', GOLD = '#f0b83a', CREAM = '#f6e9cc';
// прямоугольник со срезанными углами: основной мотив интерфейса
const cut = (x, y, w, h, c, attr) => `<path d="M${x + c} ${y}H${x + w - c}L${x + w} ${y + c}V${y + h - c}L${x + w - c} ${y + h}H${x + c}L${x} ${y + h - c}V${y + c}Z" ${attr}/>`;
const rr = (x, y, w, h, r, attr) => `<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${r}" ${attr}/>`;

// ------------------------------------------------------------------ панели
const deco = (x, y, sx, sy) => `<g transform="translate(${x} ${y}) scale(${sx} ${sy})"><path d="M0 30V12L12 0H30M0 38V22M38 0H22M9 30V17L17 9H30" fill="none" stroke="${GOLD}" stroke-width="2.6"/></g>`;
add('panel', 160, 160, svg(160, 160, `<defs>${lg('g', [0, '#3a2838'], [1, '#241826'])}</defs>${cut(0, 0, 160, 160, 18, `fill="${INK}"`)}${cut(5, 5, 150, 150, 15, `fill="${GOLD}"`)}${cut(8, 8, 144, 144, 14, 'fill="url(#g)"')}${deco(16, 16, 1, 1)}${deco(144, 16, -1, 1)}${deco(16, 144, 1, -1)}${deco(144, 144, -1, -1)}`), 58);
add('card', 96, 96, svg(96, 96, `<defs>${lg('g', [0, '#4a3446'], [1, '#33233a'])}</defs>${cut(0, 0, 96, 96, 13, `fill="${INK}"`)}${cut(3, 3, 90, 90, 12, 'fill="#8a6a4c"')}${cut(5.5, 5.5, 85, 85, 11, 'fill="url(#g)"')}`), 24);
add('card_on', 96, 96, svg(96, 96, `<defs>${lg('g', [0, '#6a4a38'], [1, '#4a2f2c'])}</defs>${cut(0, 0, 96, 96, 13, `fill="${INK}"`)}${cut(3, 3, 90, 90, 12, `fill="${GOLD}"`)}${cut(7, 7, 82, 82, 10, 'fill="url(#g)"')}`), 24);
add('plate', 96, 72, svg(96, 72, `${cut(0, 0, 96, 72, 14, `fill="${INK}" opacity=".78"`)}${cut(4, 4, 88, 64, 12, `fill="none" stroke="${GOLD}" stroke-opacity=".75" stroke-width="2.4"`)}`), 24);
add('paper', 96, 96, svg(96, 96, `<defs>${lg('g', [0, '#fbf1d8'], [1, '#e6d2a8'])}</defs>${cut(0, 0, 96, 96, 13, `fill="${INK}"`)}${cut(4, 4, 88, 88, 11, 'fill="url(#g)"')}${cut(9, 9, 78, 78, 9, 'fill="none" stroke="#a8875a" stroke-width="1.8"')}`), 26);
function button(a, b, side, rim) {
  const w = 128, h = 112, d = 10;
  return svg(w, h, `<defs>${lg('g', [0, a], [1, b])}</defs>${cut(0, 0, w, h, 20, `fill="${INK}"`)}${cut(4, 6, w - 8, h - 10, 17, `fill="${side}"`)}${cut(4, 4, w - 8, h - 8 - d, 17, `fill="${rim}"`)}${cut(8, 8, w - 16, h - 16 - d, 15, 'fill="url(#g)"')}${cut(14, 14, w - 28, h - 28 - d, 12, `fill="none" stroke="${rim}" stroke-opacity=".55" stroke-width="2"`)}`);
}
add('btn_main', 128, 112, button('#f8cc5c', '#df9524', '#8a4f10', '#ffe9a8'), 34);
add('btn_dark', 128, 112, button('#6b4c62', '#4a3248', '#2a1a2a', '#a88a86'), 34);
add('btn_red', 128, 112, button('#e2604a', '#b02f30', '#651420', '#ffb89a'), 34);
add('btn_green', 128, 112, button('#7fb858', '#4a8638', '#264a1e', '#d4f0a8'), 34);
add('btn_off', 128, 112, button('#7a7078', '#5c525c', '#3a323c', '#a098a0'), 34);
// ------------------------------------------------------------------ полосы и простые фигуры (белые красит игра)
add('bar_bg', 48, 32, svg(48, 32, `${cut(0, 0, 48, 32, 8, `fill="${INK}"`)}`), 12);
add('bar', 40, 24, svg(40, 24, `<defs>${lg('g', [0, '#ffffff'], [.5, '#f0f0f0'], [.52, '#d4d4d4'], [1, '#bcbcbc'])}</defs>${cut(0, 0, 40, 24, 5, 'fill="url(#g)"')}`), 8);
add('white', 16, 16, `<div style="width:16px;height:16px;background:#fff"></div>`, 4);
add('round', 96, 96, svg(96, 96, '<circle cx="48" cy="48" r="47" fill="#fff"/>'));
add('soft', 64, 64, svg(64, 64, cut(0, 0, 64, 64, 12, 'fill="#fff"')), 20);
add('ring', 160, 160, svg(160, 160, '<circle cx="80" cy="80" r="72" fill="none" stroke="#fff" stroke-width="10"/>'));
add('glow', 128, 128, `<div style="width:128px;height:128px;background:radial-gradient(circle,rgba(255,255,255,.95),rgba(255,255,255,.35) 35%,rgba(255,255,255,0) 70%)"></div>`);
add('pin', 112, 112, svg(112, 112, `<circle cx="56" cy="56" r="54" fill="${INK}" opacity=".9"/><circle cx="56" cy="56" r="49" fill="#fff"/><circle cx="56" cy="56" r="39" fill="${INK}"/>`));
add('pip', 32, 32, svg(32, 32, `<path d="M16 1L31 16L16 31L1 16Z" fill="${INK}"/><path d="M16 5L27 16L16 27L5 16Z" fill="#fff"/>`));
add('pointer', 64, 72, svg(64, 72, `<path d="M32 4L60 62L32 48L4 62Z" fill="#fff" stroke="${INK}" stroke-width="7" stroke-linejoin="round" paint-order="stroke"/>`));
add('fan', 256, 128, svg(256, 128, Array.from({ length: 9 }, (_, i) => { const a = Math.PI * (i + .15) / 9, b = Math.PI * (i + .85) / 9; const p = q => `${128 - 126 * Math.cos(q)} ${127 - 126 * Math.sin(q)}`; return `<path d="M128 127L${p(a)}L${p(b)}Z" fill="#fff" opacity="${i % 2 ? .55 : .9}"/>`; }).join('')));
// ------------------------------------------------------------------ управление касанием
const pad = (d, a, b, extra) => svg(d, d, `<defs>${lg('g', [0, a, .95], [1, b, .95])}</defs><circle cx="${d / 2}" cy="${d / 2}" r="${d / 2 - 1}" fill="${INK}" opacity=".7"/><circle cx="${d / 2}" cy="${d / 2}" r="${d / 2 - 6}" fill="${GOLD}"/><circle cx="${d / 2}" cy="${d / 2}" r="${d / 2 - 11}" fill="url(#g)"/>${extra || ''}`);
add('pad_ring', 260, 260, svg(260, 260, `<circle cx="130" cy="130" r="127" fill="${INK}" opacity=".32"/><circle cx="130" cy="130" r="123" fill="none" stroke="${CREAM}" stroke-opacity=".65" stroke-width="5"/>${[0, 90, 180, 270].map(a => `<path transform="rotate(${a} 130 130)" d="M130 16L146 38H114Z" fill="${CREAM}" opacity=".75"/>`).join('')}`));
add('pad_cap', 120, 120, pad(120, '#fff4d8', '#d8b878'));
add('pad_red', 208, 208, pad(208, '#d8503f', '#8e2028'));
add('pad_dark', 160, 160, pad(160, '#5c4256', '#3a2638'));
// ------------------------------------------------------------------ значки: кремовые с чернильной обводкой
const sign = (name, body) => add('i_' + name, 96, 96, svg(96, 96, `<g stroke="${INK}" stroke-width="13" stroke-linejoin="round" stroke-linecap="round" fill="${INK}">${body}</g><g fill="#fff">${body}</g>`));
const line = (name, d, w = 10) => add('i_' + name, 96, 96, svg(96, 96, `<g fill="none" stroke-linejoin="round" stroke-linecap="round"><path d="${d}" stroke="${INK}" stroke-width="${w + 12}"/><path d="${d}" stroke="#fff" stroke-width="${w}"/></g>`));
// вырезы внутри значка — чернилами поверх
const deep = (name, body, over) => add('i_' + name, 96, 96, svg(96, 96, `<g stroke="${INK}" stroke-width="13" stroke-linejoin="round" stroke-linecap="round" fill="${INK}">${body}</g><g fill="#fff">${body}</g><g fill="${INK}" stroke="none">${over}</g>`));
const st = (d, w = 6) => `<path d="${d}" fill="none" stroke="${INK}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round"/>`;
const gear = Array.from({ length: 16 }, (_, i) => { const a = (i - .5) * Math.PI / 8, r = i % 2 ? 26 : 37; return [a + .08, a + Math.PI / 8 - .08].map(q => `${48 + r * Math.cos(q)} ${48 + r * Math.sin(q)}`).join('L'); }).join('L');
const starPath = (cx, cy, R, r, n = 5) => 'M' + Array.from({ length: n * 2 }, (_, i) => { const a = -Math.PI / 2 + i * Math.PI / n, q = i % 2 ? r : R; return `${(cx + q * Math.cos(a)).toFixed(1)} ${(cy + q * Math.sin(a)).toFixed(1)}`; }).join('L') + 'Z';
deep('gear', `<path d="M${gear}Z"/>`, '<circle cx="48" cy="48" r="12"/>');
line('close', 'M26 26L70 70M70 26L26 70');
line('check', 'M20 50L40 70L76 28');
line('plus', 'M48 22V74M22 48H74');
line('minus', 'M22 48H74');
deep('money', '<circle cx="48" cy="48" r="38"/>', st('M62 34C58 26 36 25 35 37S62 46 62 59S36 71 33 61M48 20V76', 7));
sign('up', '<path d="M48 14L82 50H62V82H34V50H14Z"/>');
sign('home', '<path d="M48 12L88 46H76V82H56V58H40V82H20V46H8Z"/>');
sign('flag', '<path d="M18 10H28V88H18ZM32 14H84L70 33L84 52H32Z"/>');
sign('star', `<path d="${starPath(48, 50, 40, 17)}"/>`);
deep('badge', '<path d="M48 8L60 18L78 16L80 36L90 50L78 62C76 74 62 82 48 90C34 82 20 74 18 62L6 50L16 36L18 16L36 18Z"/>', `<path d="${starPath(48, 50, 22, 9)}"/>`);
sign('shield', '<path d="M48 8L82 20V46C82 66 68 80 48 90C28 80 14 66 14 46V20Z"/>');
sign('heart', '<path d="M48 84C20 64 10 50 10 34A19 19 0 0 1 48 28A19 19 0 0 1 86 34C86 50 76 64 48 84Z"/>');
deep('letter', '<path d="M8 22H88V76H8Z"/>', st('M12 26L48 54L84 26', 6));
deep('alert', '<path d="M48 8L92 84H4Z"/>', '<path d="M43 34H53L51 62H45Z"/><circle cx="48" cy="71" r="5"/>');
deep('lock', '<path d="M20 44H76V84H20Z"/><path d="M30 46V32A18 18 0 0 1 66 32V46H55V33A7 7 0 0 0 41 33V46Z"/>', '<circle cx="48" cy="60" r="6"/><path d="M45 62H51V74H45Z"/>');
deep('map', '<path d="M8 22L34 12L62 22L88 12V74L62 84L34 74L8 84Z"/>', st('M34 14V72M62 24V82', 5));
// шляпа и плечи: люди банды
sign('crew', '<path d="M30 28L34 12H62L66 28L80 32V38H16V32Z"/><path d="M30 42H66C66 58 58 64 48 64S30 58 30 42Z"/><path d="M10 88C12 72 26 66 38 66L48 76L58 66C70 66 84 72 86 88Z"/>');
sign('boss', '<path d="M28 28L34 8H62L68 28L88 33V40H8V33Z"/><path d="M28 44H68C68 62 58 68 48 68S28 62 28 44Z"/><path d="M8 90C10 74 26 70 40 70L48 80L56 70C70 70 86 74 88 90Z"/>');
sign('car', '<path d="M8 58L14 44L28 42L36 24H66L74 42L88 48V66H8Z"/><circle cx="26" cy="68" r="12"/><circle cx="70" cy="68" r="12"/>');
sign('sound', '<path d="M12 36H28L50 18V78L28 60H12Z"/><path d="M60 34C70 42 70 54 60 62L66 70C82 58 82 38 66 26Z"/>');
sign('music', '<path d="M34 18L80 10V64A12 12 0 1 1 69 53V30L45 34V74A12 12 0 1 1 34 63Z"/>');
line('shake', 'M14 34L22 48L14 62M82 34L74 48L82 62M36 24H60V72H36Z', 7);
deep('lang', '<circle cx="48" cy="48" r="38"/>', st('M10 48H86M48 10C26 34 26 62 48 86M48 10C70 34 70 62 48 86', 5));
sign('retry', '<path d="M72 14V40H46L56 30A22 22 0 1 0 69 56H81A34 34 0 1 1 64 22Z"/>');
sign('volley', '<path d="M8 40H60V30L88 48L60 66V56H8ZM20 14H52V22H20ZM20 74H52V82H20Z"/>');
sign('sun', `<circle cx="48" cy="48" r="17"/>${Array.from({ length: 8 }, (_, i) => `<path transform="rotate(${i * 45} 48 48)" d="M43 7H53L51 21H45Z"/>`).join('')}`);
sign('moon', '<path d="M56 10A39 39 0 1 0 87 60A33 33 0 0 1 56 10Z"/>');
deep('news', '<path d="M8 16H74V32H88V74A10 10 0 0 1 78 84H18A10 10 0 0 1 8 74Z"/>', '<path d="M18 26H64V40H18ZM18 48H38V72H18ZM44 48H64V54H44ZM44 60H64V66H44Z"/><path d="M73 36H78V74H73Z"/>');
sign('exit', '<path d="M12 12H52V26H26V70H52V84H12ZM50 40H64V26L90 48L64 70V56H50Z"/>');
sign('enter', '<path d="M84 12H44V26H70V70H44V84H84ZM8 40H36V26L62 48L36 70V56H8Z"/>');
sign('fist', '<path d="M20 30H32V22H44V18H56V22H68V28H78V58L68 72V86H34V72L20 58Z"/>');
sign('hand', '<path d="M8 40L30 26L48 34L66 26L88 40L80 66L52 82L16 66Z"/>');
// оружие
sign('pistol', '<path d="M8 28H88V46H52L48 58H36L30 82H12L20 48L8 44Z"/>');
sign('tommy', '<path d="M4 34H92V42H66V60H56V42H46C46 50 42 54 36 54L32 74H20L26 50H18L4 58ZM40 66A12 12 0 1 0 64 66A12 12 0 1 0 40 66Z"/>');
sign('shotgun', '<path d="M34 30H92V42H34L30 48L8 74L4 62L22 38Z"/><path d="M48 46H72V54H48Z"/>');
sign('bat', '<path d="M76 8C84 6 92 12 90 22L46 64L30 74L34 80L24 90L8 74L18 64L24 68L34 52Z"/>');
// заведения
deep('kiosk', '<path d="M12 14H84V82H12Z"/>', '<path d="M20 22H76V32H20ZM20 40H44V60H20ZM52 40H76V45H52ZM52 50H76V55H52ZM20 66H76V71H20Z"/>');
sign('barber', '<circle cx="24" cy="74" r="13"/><circle cx="72" cy="74" r="13"/><path d="M28 64L62 6L70 12L46 56L68 62L62 70L42 62L34 72Z"/><path d="M68 64L34 6L26 12L56 62Z"/>');
sign('bar', '<path d="M10 14H86L54 52V76H72V86H24V76H42V52Z"/>');
sign('garage', '<path d="M62 8A24 24 0 0 0 42 40L8 74L22 88L56 54A24 24 0 0 0 88 34L74 44L58 38L52 22Z"/>');
sign('restaurant', '<path d="M20 8H26V30H31V8H37V30H42V8H48V36C48 44 42 48 39 48V88H29V48C26 48 20 44 20 36ZM76 8V88H66V56H56C56 32 62 14 76 8Z"/>');
deep('warehouse', '<path d="M12 18H84V84H12Z"/>', st('M20 26L76 76M76 26L20 76M20 26H76V76H20Z', 6));
sign('casino', '<path d="M48 6C60 28 88 38 88 58A18 18 0 0 1 55 66L62 90H34L41 66A18 18 0 0 1 8 58C8 38 36 28 48 6Z"/>');
sign('hotel', '<path d="M6 18H18V52H90V84H78V70H18V84H6Z"/><circle cx="32" cy="38" r="10"/><path d="M46 28H78C86 28 90 34 90 46H46Z"/>');
sign('port', '<path d="M42 32A13 13 0 1 1 54 32V38H70V48H54V76C64 74 72 68 74 58L66 60L80 42L92 62L84 60C80 78 66 90 48 90S16 78 12 60L4 62L16 42L30 60L22 58C24 68 32 74 42 76V48H26V38H42Z"/>');
// машины сбоку
const wheels = (a, b, r) => `<circle cx="${a}" cy="78" r="${r}"/><circle cx="${b}" cy="78" r="${r}"/>`;
const side = (name, body, a, b, r) => add('v_' + name, 192, 104, svg(192, 104, `<g stroke="${INK}" stroke-width="11" stroke-linejoin="round" fill="${INK}">${body}${wheels(a, b, r)}</g><g fill="#fff">${body}</g><g fill="${INK}">${wheels(a, b, r + 3)}</g><g fill="#fff">${wheels(a, b, r - 4)}</g><g fill="${INK}">${wheels(a, b, 4)}</g>`));
side('jalopy', '<path d="M20 72V50L62 46L68 20H128L132 46H156V72Z"/>', 48, 134, 17);
side('sedan', '<path d="M12 72C12 54 30 48 62 46L76 18H138L156 46C172 48 180 58 180 72Z"/>', 48, 146, 17);
side('van', '<path d="M12 72V52L42 46L52 14H178V72Z"/>', 46, 148, 17);
side('roadster', '<path d="M8 72C8 56 36 48 92 48L106 32L114 36L110 48C156 46 178 54 184 72Z"/>', 46, 148, 18);
side('limo', '<path d="M6 72C6 54 24 50 56 47L70 20H156L170 47C184 50 188 60 188 72Z"/>', 40, 156, 17);
// ------------------------------------------------------------------ название
add('logo', 620, 200, `<div style="width:620px;height:200px">${svg(620, 200, `<defs>${lg('y', [0, '#fff0b8'], [.5, '#f0b83a'], [1, '#c87818'])}</defs><g font-family="Oswald" text-anchor="middle"><text x="310" y="104" font-size="104" fill="url(#y)" stroke="${INK}" stroke-width="16" stroke-linejoin="round" paint-order="stroke" textLength="420" lengthAdjust="spacingAndGlyphs">MAFIA</text><path d="M20 122H600M20 130H600" stroke="${INK}" stroke-width="10"/><path d="M24 122H596M60 130H560" stroke="${GOLD}" stroke-width="3"/><text x="310" y="186" font-size="56" fill="${CREAM}" stroke="${INK}" stroke-width="12" stroke-linejoin="round" paint-order="stroke" textLength="400" lengthAdjust="spacing">EMPIRE</text></g>`)}</div>`);

// ------------------------------------------------------------------ браузер
const BROWSER = ['C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe', 'C:/Program Files/Google/Chrome/Application/chrome.exe'].find(p => fs.existsSync(p));
const LOCK = path.join(os.tmpdir(), 'scrap_pit_smoke.lock');
for (let t0 = Date.now(); ;) {
  try { fs.writeFileSync(LOCK, String(process.pid), { flag: 'wx' }); break; } catch {}
  let alive = false; try { process.kill(Number(fs.readFileSync(LOCK, 'utf8')), 0); alive = true; } catch {}
  if (!alive) { try { fs.unlinkSync(LOCK); } catch {} continue; }
  if (Date.now() - t0 > 300000) { console.error('браузер занят'); process.exit(1); }
  Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, 400);
}
process.on('exit', () => { try { if (fs.readFileSync(LOCK, 'utf8') === String(process.pid)) fs.unlinkSync(LOCK); } catch {} });
(async () => {
  const port = 9800 + Math.floor(Math.random() * 100), prof = fs.mkdtempSync(path.join(os.tmpdir(), 'mafia_ui_'));
  const proc = spawn(BROWSER, ['--headless=new', '--disable-gpu', `--remote-debugging-port=${port}`, `--user-data-dir=${prof}`, '--window-size=900,700', '--no-first-run', 'about:blank'], { stdio: 'ignore' });
  const sleep = ms => new Promise(r => setTimeout(r, ms));
  let page; for (let i = 0; i < 60 && !page; i++) { await sleep(200); try { page = (await (await fetch(`http://127.0.0.1:${port}/json`)).json()).find(t => t.type === 'page'); } catch {} }
  const ws = new WebSocket(page.webSocketDebuggerUrl); await new Promise(r => ws.onopen = r);
  let id = 0; const wait = new Map();
  ws.onmessage = m => { const d = JSON.parse(m.data); if (wait.has(d.id)) { wait.get(d.id)(d.result); wait.delete(d.id); } };
  const cdp = (method, params = {}) => new Promise(r => { wait.set(++id, r); ws.send(JSON.stringify({ id, method, params })); });
  await cdp('Page.enable'); await cdp('Emulation.setDefaultBackgroundColorOverride', { color: { r: 0, g: 0, b: 0, a: 0 } });
  const font = fs.readFileSync(path.join(ROOT, 'art', 'fonts', 'Oswald-Bold.ttf')).toString('base64');
  const frame = (await cdp('Page.getFrameTree')).frameTree.frame.id;
  const css = `<style>@font-face{font-family:Oswald;src:url(data:font/ttf;base64,${font})}*{margin:0;padding:0}body{background:transparent;overflow:hidden}svg{display:block}</style>`;
  await cdp('Page.setDocumentContent', { frameId: frame, html: css + '<div style="font-family:Oswald">.</div>' });
  await cdp('Runtime.evaluate', { expression: 'document.fonts.load("20px Oswald").then(()=>1)', awaitPromise: true });
  let n = 0;
  for (const s of SPRITES) {
    if (ONLY && !s.name.includes(ONLY)) continue;
    await cdp('Runtime.evaluate', { expression: `document.body.innerHTML=${JSON.stringify(s.html)}` });
    const r = await cdp('Page.captureScreenshot', { format: 'png', clip: { x: 0, y: 0, width: s.w, height: s.h, scale: 1 } });
    fs.mkdirSync(path.join(ROOT, 'art', 'ui', s.dir), { recursive: true });
    fs.writeFileSync(path.join(ROOT, 'art', 'ui', s.dir, s.name + '.png'), Buffer.from(r.data, 'base64')); n++;
  }
  // лист для осмотра
  const sheet = `<div style="background:#7a8c86;display:flex;flex-wrap:wrap;width:1500px;gap:8px;padding:8px">${SPRITES.map(s => s.html).join('')}</div>`;
  const out = (process.argv.find(a => a.startsWith('--sheet=')) || '').slice(8);
  if (out) {
    await cdp('Runtime.evaluate', { expression: `document.body.style.overflow='visible';document.body.innerHTML=${JSON.stringify(sheet)}` });
    const r = await cdp('Page.captureScreenshot', { format: 'png', captureBeyondViewport: true, clip: { x: 0, y: 0, width: 1516, height: 1500, scale: .8 } });
    fs.writeFileSync(out, Buffer.from(r.data, 'base64'));
  }
  ws.close(); spawnSync('taskkill', ['/pid', String(proc.pid), '/T', '/F'], { stdio: 'ignore' });
  await sleep(300); try { fs.rmSync(prof, { recursive: true, force: true }); } catch {}
  fs.writeFileSync(path.join(ROOT, 'art', 'ui', 'ui.atlas'), SPRITES.map(s => `images {\n  image: "/art/ui/ui/${s.name}.png"\n}\n`).join('') + 'margin: 0\nextrude_borders: 2\ninner_padding: 1\n');
  const sl = SPRITES.filter(s => s.slice).map(s => `\t${s.name} = ${s.slice},`).join('\n');
  fs.writeFileSync(path.join(ROOT, 'src', 'ui', 'slices.lua'), `-- создан tools/gen_ui.js: края картинок, которые тянутся\nreturn {\n${sl}\n}\n`);
  console.log(`${n} картинок`); process.exit(0);
})();
