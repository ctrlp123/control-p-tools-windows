const { contextBridge, ipcRenderer: r } = require('electron');
contextBridge.exposeInMainWorld('controlp', {
  version: 1, read: p => r.invoke('read', p), write: (p, d) => r.invoke('write', p, d), pick: () => r.invoke('pick'), where: n => r.invoke('where', n), openPay: u => r.send('pay', u), quit: () => r.send('quit'),
  files: f => { r.on('files', (e, verb, l) => f(verb, l)); r.send('ready'); }, closing: f => { r.on('closing', () => f()); r.send('asks'); }
});
