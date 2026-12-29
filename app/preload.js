'use strict';
const { contextBridge, ipcRenderer, webUtils } = require('electron');

contextBridge.exposeInMainWorld('api', {
  open: (path) => ipcRenderer.invoke('open', path),
  select: (index) => ipcRenderer.invoke('select', index),
  install: (options) => ipcRenderer.invoke('install', options),
  uninstall: () => ipcRenderer.invoke('uninstall'),
  answer: (key) => ipcRenderer.send('answer', key),
  pick: (kind) => ipcRenderer.invoke('pick', kind),
  site: () => ipcRenderer.send('site'),
  folder: (dir) => ipcRenderer.send('folder', dir),
  admin: () => ipcRenderer.invoke('admin'),
  pathOf: (file) => webUtils.getPathForFile(file),
  onEngine: (fn) => ipcRenderer.on('engine', (_e, message) => fn(message)),
});
