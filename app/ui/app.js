'use strict';
const $ = (id) => document.getElementById(id);

const UPSCALERS = [
  { key: 'dlss', name: 'DLSS', text: 'Best on RTX cards', no: 'Needs an NVIDIA RTX card' },
  { key: 'fsr31', name: 'FSR 4.1', text: 'Works on all recent cards', no: '' },
  { key: 'xess', name: 'XeSS', text: 'Uses the XeSS file of the game', no: 'This game has no XeSS file' },
];
const INPUTS = [
  { key: 'dlssg', name: 'DLSS frame gen', on: 'Turn on DLSS frame generation in the game.' },
  { key: 'fsrfg', name: 'FSR 3.1', on: 'Turn on FSR frame generation in the game.' },
  { key: 'fsrfg30', name: 'FSR 3.0', on: 'Turn on FSR frame generation in the game.' },
  { key: 'upscaler', name: 'Upscaler only', on: 'For games without frame generation. Experimental, the HUD may flicker.' },
];
const named = (list, key) => (list.find((x) => x.key === key) || { name: 'None found' }).name;

const state = { games: [], path: '', game: null, frames: 4, upscaler: null, input: null, busy: false };
let logTarget = $('checks');
let steps = [];

function el(tag, props = {}, ...children) {
  const e = Object.assign(document.createElement(tag), props);
  e.append(...children);
  return e;
}

/* ---------------- views ---------------- */
function show(view) {
  for (const v of ['game', 'settings', 'install']) $(`view-${v}`).hidden = v !== view;
  document.querySelectorAll('.step').forEach((b) => {
    if (b.dataset.view === view) b.setAttribute('aria-current', 'step'); else b.removeAttribute('aria-current');
  });
  if (view === 'install') renderSummary();
}

function refresh() {
  document.body.classList.toggle('busy', state.busy);
  const ready = Boolean(state.game) && !state.busy;
  if (!state.busy) $('drop').classList.toggle('empty', $('found').hidden && $('recent').hidden);
  document.querySelectorAll('.step').forEach((b) => { b.disabled = state.busy || (b.dataset.view !== 'game' && !state.game); });
  document.querySelectorAll('[data-go], #pick-folder, #pick-exe, .item').forEach((b) => { b.disabled = state.busy; });
  $('to-settings').disabled = !ready;
  $('install').disabled = !ready;
  $('open-folder').disabled = !ready;
  $('uninstall').disabled = !ready || !state.game.canUninstall;
  $('install').textContent = `${state.game && state.game.installed ? 'Reinstall' : 'Install'} ${state.frames}x`;
}

/* ---------------- engine ---------------- */
function addLog(kind, text) {
  if (kind === 'step') { steps.push(text); return; }
  const li = el('li', { className: kind, textContent: text });
  logTarget.append(li);
  li.scrollIntoView({ block: 'nearest' });
}

// First-time download of the pack files: one bar that fills, then turns green
let bar = null;
function showProgress(m) {
  if (!bar) {
    bar = el('li', { className: 'dl' });
    const track = el('div', { className: 'dl-track' });
    track.append(el('div', { className: 'dl-fill' }));
    bar.append(track, el('span', { className: 'dl-text' }));
    logTarget.append(bar);
  }
  const pct = m.total ? Math.floor((100 * m.done) / m.total) : 0;
  const mb = (b) => (b / 1048576).toFixed(1);
  bar.querySelector('.dl-fill').style.width = `${pct}%`;
  bar.querySelector('.dl-text').textContent = `${pct}%    ${mb(m.done)} of ${mb(m.total)} MB    ${mb(m.speed)} MB/s`;
  bar.scrollIntoView({ block: 'nearest' });
  if (m.final) { bar.classList.add('dl-done'); bar = null; }
}

window.api.onEngine((m) => {
  if (m.t === 'log') addLog(m.kind, m.text);
  if (m.t === 'progress') showProgress(m);
  if (m.t === 'ask') ask(m);
});

// The engine words its questions for a console. These are the titles for the ones without a question.
function askTitle(m) {
  const first = m.options[0].Text;
  if (/^Check again/.test(first)) return 'Close the game first';
  if (/^Back up/.test(first)) return 'Move these files to a backup?';
  if (/^Keep it/.test(first)) return 'Another mod already uses dxgi.dll';
  if (/^Put them back/.test(first)) return 'Put your old files back?';
  return m.question.replace(/^Warnings above:.*?\.\s*/, '') || 'How should it continue?';
}

function ask(m) {
  const box = $('ask');
  $('ask-title').textContent = askTitle(m);
  $('ask-notes').hidden = !m.notes.length;
  $('ask-notes').replaceChildren(...m.notes.map((n) => el('li', { textContent: n })));
  let answered = false;
  const answer = (key) => { if (answered) return; answered = true; box.close(); window.api.answer(key); };
  $('ask-buttons').replaceChildren(...m.options.map((o) => {
    const b = el('button', { className: o.Key === m.default ? 'btn main' : 'btn', textContent: o.Text, autofocus: o.Key === m.default });
    b.addEventListener('click', () => answer(o.Key));
    return b;
  }));
  box.oncancel = (e) => { e.preventDefault(); answer(''); }; // Esc = cancel
  box.showModal();
}

async function run(target, work) {
  if (state.busy) return null;
  state.busy = true;
  logTarget = target;
  target.replaceChildren();
  steps = [];
  refresh();
  try { return await work(); } catch (e) { return { ok: false, error: e.message }; } finally { state.busy = false; refresh(); }
}

/* ---------------- 1. game ---------------- */
function readRecent() {
  try { const r = JSON.parse(localStorage.getItem('recent')); return Array.isArray(r) ? r : []; } catch { return []; }
}
function remember(path, name) {
  const list = [{ path, name }, ...readRecent().filter((r) => r.path !== path)].slice(0, 5);
  localStorage.setItem('recent', JSON.stringify(list));
}
function renderRecent() {
  const list = readRecent();
  $('recent').hidden = !list.length || state.games.length > 0;
  $('recent-list').replaceChildren(...list.map((r) => {
    const b = el('button', { className: 'item' }, r.name, el('span', { textContent: r.path }));
    b.addEventListener('click', () => openPath(r.path));
    return b;
  }));
}

function setGame(game) {
  state.game = game;
  if (!game) return;
  const was = game.installed;
  state.frames = was ? was.frames : 4;
  state.upscaler = was && game.upscalers.includes(was.upscaler) ? was.upscaler : game.upscaler;
  state.input = (was && was.input) || game.input || 'upscaler';
  document.querySelectorAll('.game-name').forEach((h) => { h.textContent = game.name; });
  $('game-status').textContent = was ? `Installed for ${was.exe}` : 'Not installed yet';
  remember(state.path, game.name);
  renderSettings();
}

function renderExes() {
  $('exe-list').replaceChildren(...state.games.map((g, i) => {
    const facts = [g.launcher && 'Launcher', g.backup && 'Backup copy', g.api === 'unknown' ? 'No graphics found' : g.api, `${g.mb.toLocaleString('en')} MB`];
    const b = el('button', { className: 'item' }, g.rel, el('span', { textContent: facts.filter(Boolean).join(', ') }));
    b.setAttribute('role', 'radio');
    b.setAttribute('aria-checked', String(Boolean(state.game) && state.game.index === i));
    b.addEventListener('click', () => selectExe(i));
    return b;
  }));
}

async function openPath(path) {
  if (!path || state.busy) return;
  setGame(null);
  state.games = [];
  $('recent').hidden = true;
  $('found').hidden = true;
  $('drop-title').textContent = 'Searching...';
  $('drop-text').textContent = path;
  $('game-status').textContent = '';
  show('game');
  const r = await run($('checks'), () => window.api.open(path));
  if (!r) return;
  if (!r.ok) {
    $('drop-title').textContent = 'No game found';
    $('drop-text').textContent = r.error;
    renderRecent();
    refresh();
    return;
  }
  state.path = r.data.path;
  state.games = r.data.games;
  setGame(r.data.game);
  $('found').hidden = false;
  if (r.data.game) {
    $('drop-title').textContent = r.data.game.name;
    $('exe-hint').textContent = state.games.length > 1 ? 'Found for you. Not the right one? Pick another.' : 'Found for you.';
  } else {
    $('drop-title').textContent = 'Which exe runs the game?';
    $('exe-hint').textContent = `${r.data.rivals} of these could be the real one.`;
    addLog('info', 'Start the game and open Task Manager. The exe using the most GPU is the right one.');
    addLog('info', 'Close the game again, then pick that exe here.');
  }
  renderExes();
  refresh();
}

async function selectExe(i) {
  const r = await run($('checks'), () => window.api.select(i));
  if (!r) return;
  if (!r.ok) { addLog('bad', r.error); return; }
  setGame(r.data);
  $('drop-title').textContent = r.data.name;
  renderExes();
  refresh();
}

/* ---------------- 2. settings ---------------- */
function option(item, current, enabled, text, choose) {
  const b = el('button', { className: 'option', disabled: !enabled }, el('b', { textContent: item.name }));
  if (text) b.append(el('span', { textContent: text }));
  b.setAttribute('role', 'radio');
  b.setAttribute('aria-checked', String(item.key === current));
  b.addEventListener('click', () => { choose(item.key); renderSettings(); });
  return b;
}

function renderSettings() {
  const g = state.game;
  document.querySelectorAll('.frame[data-frames]').forEach((b) => {
    const n = Number(b.dataset.frames);
    b.classList.toggle('on', n <= state.frames);
    b.setAttribute('aria-checked', String(n === state.frames));
  });
  $('frames-text').textContent = `${state.frames}x: ${state.frames - 1} generated ${state.frames === 2 ? 'frame' : 'frames'} for every real one.`;

  $('upscalers').replaceChildren(...UPSCALERS.map((u) => {
    const can = g.upscalers.includes(u.key);
    return option(u, state.upscaler, can, can ? u.text : u.no, (k) => { state.upscaler = k; });
  }));
  $('rr-note').hidden = !g.rayReconstruction;
  $('rr-note').textContent = state.upscaler === 'dlss'
    ? 'This game has Ray Reconstruction. While it is on, the upscaler stays on DLSS.'
    : `Turn Ray Reconstruction off in the game, or ${named(UPSCALERS, state.upscaler)} will not be used.`;

  $('inputs').replaceChildren(...INPUTS.map((i) => option(i, state.input, true, i.key === g.inputFound ? 'Found in this game' : '', (k) => { state.input = k; })));
  $('input-text').textContent = INPUTS.find((i) => i.key === state.input).on;
  refresh();
}

/* ---------------- 3. install ---------------- */
function renderSummary() {
  const g = state.game;
  const rows = [
    ['Game exe', g.file], ['Folder', g.dir], ['Frames', `${state.frames}x`],
    ['Upscaler', named(UPSCALERS, state.upscaler)], ['Frames from', named(INPUTS, state.input)],
    ['Status', g.installed ? `Installed, ${g.installed.frames}x` : 'Not installed'],
  ];
  $('summary').replaceChildren(...rows.flatMap(([k, v]) => [el('dt', { textContent: k }), el('dd', { textContent: v })]));
}

async function act(work, onDone) {
  $('done').hidden = true;
  $('failed').hidden = true;
  $('progress').hidden = false;
  const r = await run($('log'), work);
  if (!r) return;
  if (r.ok) {
    setGame(r.data);
    onDone();
    $('done').hidden = false;
  } else {
    $('failed-text').textContent = r.error;
    $('admin').hidden = !/administrator/i.test(r.error);
    $('failed').hidden = false;
  }
  renderSummary();
  refresh();
  $('log').scrollTop = $('log').scrollHeight;
  $('view-install').scrollTop = 0;
}

$('install').addEventListener('click', () => act(
  () => window.api.install({ frames: state.frames, upscaler: state.upscaler, input: state.input }),
  () => {
    $('done-title').textContent = 'Installed. Now in the game or its launcher:';
    $('done-steps').replaceChildren(...steps.map((s) => el('li', { textContent: s })));
    $('done-tip').textContent = 'Press Insert in the game to open the OptiScaler menu.';
  },
));
$('uninstall').addEventListener('click', () => act(
  () => window.api.uninstall(),
  () => {
    $('done-title').textContent = 'Uninstalled';
    $('done-steps').replaceChildren();
    $('done-tip').textContent = 'The files of this pack are gone from the game folder.';
  },
));
$('admin').addEventListener('click', async () => {
  if (!await window.api.admin()) $('failed-text').textContent = 'Windows did not allow the restart. Right-click the app and choose Run as administrator.';
});

/* ---------------- events ---------------- */
document.querySelectorAll('.step').forEach((b) => b.addEventListener('click', () => show(b.dataset.view)));
document.querySelectorAll('[data-go]').forEach((b) => b.addEventListener('click', () => show(b.dataset.go)));
$('to-settings').addEventListener('click', () => show('settings'));
$('to-install').addEventListener('click', () => {
  $('done').hidden = true; $('failed').hidden = true; $('progress').hidden = true;
  show('install');
});
$('pick-folder').addEventListener('click', async () => openPath(await window.api.pick('folder')));
$('pick-exe').addEventListener('click', async () => openPath(await window.api.pick('exe')));
$('open-folder').addEventListener('click', () => window.api.folder(state.game.dir));
$('site').addEventListener('click', () => window.api.site());
document.querySelectorAll('.frame[data-frames]').forEach((b) => b.addEventListener('click', () => {
  state.frames = Number(b.dataset.frames);
  renderSettings();
}));

// A folder can be dropped anywhere in the window
let depth = 0;
const over = (on) => $('drop').classList.toggle('over', on);
addEventListener('dragenter', (e) => { e.preventDefault(); depth++; over(true); });
addEventListener('dragleave', () => { if (--depth <= 0) { depth = 0; over(false); } });
addEventListener('dragover', (e) => e.preventDefault());
addEventListener('drop', (e) => {
  e.preventDefault();
  depth = 0;
  over(false);
  const file = e.dataTransfer.files[0];
  if (file) openPath(window.api.pathOf(file));
});

show('game');
renderRecent();
refresh();
