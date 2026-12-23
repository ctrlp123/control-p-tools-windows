const { contextBridge, ipcRenderer: r } = require('electron');
contextBridge.exposeInMainWorld('controlp', {
  version: 4, update: f => r.on('update', () => f()), restart: () => r.send('restart'), reload: () => r.send('reload'), isDefault: () => r.invoke('isDefault'), makeDefault: () => r.send('makeDefault'), many: n => r.invoke('many', n), read: p => r.invoke('read', p), write: (p, d) => r.invoke('write', p, d), pick: () => r.invoke('pick'), where: n => r.invoke('where', n), folders: () => r.invoke('folders'), folder: at => r.invoke('folder', at), into: (dir, name, d, over) => r.invoke('into', dir, name, d, over), openPay: u => r.send('pay', u), quit: () => r.send('quit'),
  files: f => { r.on('files', (e, verb, l) => f(verb, l)); r.send('ready'); }, closing: f => { r.on('closing', () => f()); r.send('asks'); }
});
