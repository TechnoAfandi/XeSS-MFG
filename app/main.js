'use strict';
// XeSS MFG by Techno Afandi. The window only shows things: every file change is made by files/installer.ps1,
// reached through files/bridge.ps1 (one JSON message per line).
const { app, BrowserWindow, ipcMain, dialog, shell, Menu } = require('electron');
const { spawn } = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const readline = require('node:readline');

const SITE = 'https://technoafandi.com/';
const FILES = app.isPackaged ? path.join(process.resourcesPath, 'files') : path.join(__dirname, '..', 'files');
const POWERSHELL = path.join(process.env.SystemRoot || 'C:\\Windows', 'System32', 'WindowsPowerShell', 'v1.0', 'powershell.exe');

// On some PCs the separate GPU process cannot start (driver, overlay, security software) and Chromium then
// closes the whole app without a message. This window does not need the GPU, so draw it without one.
// Both lines are needed: without in-process-gpu the app still closes on those PCs.
app.disableHardwareAcceleration();
app.commandLine.appendSwitch('in-process-gpu');

// Startup log, for PCs where the app does not work. The launcher (build/portable.nsi) shows its path.
const LOG = path.join(os.tmpdir(), 'XeSS-MFG-log.txt');
function log(text, fresh) {
  try { fs.writeFileSync(LOG, `${new Date().toISOString()} ${text}\r\n`, { flag: fresh ? 'w' : 'a' }); } catch { /* no log then */ }
}
function report(text) {
  log(text);
  dialog.showErrorBox('XeSS MFG by Techno Afandi', `${text}\n\nPlease send this file to Techno Afandi:\n${LOG}`);
}
process.on('uncaughtException', (e) => {
  report(`Unexpected error: ${e.stack || e}`);
  if (!win) app.exit(0); // already reported
});

let win = null;
let engine = null;
let pending = null; // the request being worked on: { resolve, cmd }

function send(message) {
  if (win && !win.isDestroyed()) win.webContents.send('engine', message);
}

function startEngine() {
  // Security software can make spawn throw. The caller reports it.
  const child = spawn(POWERSHELL,
    ['-NoProfile', '-NonInteractive', '-ExecutionPolicy', 'Bypass', '-File', path.join(FILES, 'bridge.ps1')],
    { windowsHide: true, stdio: ['pipe', 'pipe', 'pipe'] });
  engine = child;
  let errors = '';
  child.stderr.on('data', (d) => { errors = (errors + d).slice(-2000); });
  child.stdin.on('error', () => {}); // reported by 'close' below
  readline.createInterface({ input: child.stdout }).on('line', (line) => {
    let m;
    try { m = JSON.parse(line); } catch { return; }
    if (m.t === 'done') finish(m);
    else if (m.t === 'fatal') finish({ ok: false, error: m.text });
    else if (m.t !== 'ready') send(m);
  });
  const gone = (why) => {
    if (engine !== child) return;
    engine = null; // started again by the next request
    log(`Engine stopped. ${why || errors}`);
    finish({ ok: false, error: `The installer engine stopped. ${why || errors}`.trim() });
  };
  child.on('error', (e) => gone(e.message));
  child.on('close', () => gone(''));
}

function finish(result) {
  if (!pending) return;
  const { resolve } = pending;
  pending = null;
  resolve(result);
}

function request(message) {
  if (pending) return Promise.resolve({ ok: false, error: 'Still busy with the last step.' });
  if (!engine) {
    try { startEngine(); } catch (e) {
      log(`Engine not started: ${e.message}`);
      return Promise.resolve({ ok: false, error: `Windows PowerShell could not be started, it may be blocked by security software. ${e.message}` });
    }
  }
  return new Promise((resolve) => {
    pending = { resolve, cmd: message.cmd };
    engine.stdin.write(JSON.stringify(message) + '\n');
  });
}

ipcMain.handle('open', (_e, p) => request({ cmd: 'open', path: String(p) }));
ipcMain.handle('select', (_e, i) => request({ cmd: 'select', index: Number(i) }));
ipcMain.handle('install', (_e, o) => request({
  cmd: 'install', frames: Number(o.frames), upscaler: String(o.upscaler), input: o.input ? String(o.input) : '',
}));
ipcMain.handle('uninstall', () => request({ cmd: 'uninstall' }));
ipcMain.on('answer', (_e, a) => { if (pending && engine) engine.stdin.write(JSON.stringify({ answer: String(a) }) + '\n'); });
ipcMain.handle('pick', async (_e, kind) => {
  const r = await dialog.showOpenDialog(win, kind === 'exe'
    ? { title: 'Choose the game exe', properties: ['openFile'], filters: [{ name: 'Game exe', extensions: ['exe'] }] }
    : { title: 'Choose the main game folder', properties: ['openDirectory'] });
  return r.canceled ? null : r.filePaths[0];
});
ipcMain.on('site', () => shell.openExternal(SITE));
ipcMain.on('folder', (_e, dir) => { if (path.isAbsolute(String(dir))) shell.showItemInFolder(path.join(String(dir), 'OptiScaler.ini')); });
ipcMain.handle('admin', () => new Promise((resolve) => {
  // The single exe unpacks itself, so the file the user started has to be started again
  const exe = process.env.PORTABLE_EXECUTABLE_FILE || process.execPath;
  const child = spawn(POWERSHELL, ['-NoProfile', '-Command', 'Start-Process -FilePath $env:XMFG_SELF -Verb RunAs'],
    { windowsHide: true, env: { ...process.env, XMFG_SELF: exe } });
  child.on('close', (code) => { resolve(code === 0); if (code === 0) app.quit(); });
  child.on('error', () => resolve(false));
}));

function createWindow() {
  win = new BrowserWindow({
    width: 1120, height: 760, minWidth: 940, minHeight: 660, show: false,
    title: 'XeSS MFG by Techno Afandi', backgroundColor: '#2E3230',
    icon: app.isPackaged ? undefined : path.join(__dirname, 'build', 'icon.png'),
    titleBarStyle: 'hidden', titleBarOverlay: { color: '#2E3230', symbolColor: '#FFFFFF', height: 36 },
    webPreferences: { preload: path.join(__dirname, 'preload.js'), contextIsolation: true, sandbox: true, nodeIntegration: false },
  });
  win.once('ready-to-show', () => { log('Window ready'); win.show(); });
  // Never stay invisible: a hidden app would also block every later start
  setTimeout(() => { if (win && !win.isDestroyed() && !win.isVisible()) { log('Window was slow, shown anyway'); win.show(); } }, 6000);
  win.webContents.on('render-process-gone', (_e, d) => {
    report(`The window stopped working (${d.reason}, code ${d.exitCode}).`);
    if (!pending) app.exit(0);
  });
  win.webContents.on('did-fail-load', (_e, code, text) => report(`The window could not be loaded (${text}, ${code}).`));
  win.webContents.setWindowOpenHandler(() => ({ action: 'deny' }));
  win.webContents.on('will-navigate', (e) => e.preventDefault());
  // Closing halfway through copying would leave a half installed game
  win.on('close', (e) => {
    if (!pending || !['install', 'uninstall'].includes(pending.cmd)) return;
    e.preventDefault();
    send({ t: 'log', kind: 'warn', text: 'Please wait until this step is finished, then close the window.' });
  });
  win.loadFile(path.join(__dirname, 'ui', 'index.html'));
}

if (!app.requestSingleInstanceLock()) app.quit();
else {
  app.on('second-instance', () => { if (win) { if (win.isMinimized()) win.restore(); win.focus(); } });
  log(`XeSS MFG ${app.getVersion()}, Windows ${os.release()} ${os.arch()}, ${os.cpus()[0]?.model.trim()}, ${Math.round(os.totalmem() / 2 ** 30)} GB`, true);
  app.on('child-process-gone', (_e, d) => log(`Process gone: ${d.type} ${d.name || ''} ${d.reason} ${d.exitCode}`));
  Menu.setApplicationMenu(null);
  app.whenReady().then(() => {
    log('App ready');
    createWindow();
    try { startEngine(); } catch (e) { log(`Engine not started: ${e.message}`); } // tried again, and reported, by the first request
  });
  app.on('window-all-closed', () => app.quit());
  app.on('quit', () => { if (engine) engine.stdin.end(); });
}
