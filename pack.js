// makes the installer with the newer NSIS 3.12. Its own starter (makensis.cmd) breaks the quoted names on Windows, so makensis.exe is started directly.
const fs = require('fs'), path = require('path'), { execFileSync } = require('child_process');
const lib = path.join(__dirname, 'node_modules', 'app-builder-lib', 'out', 'toolsets', 'windows.js');
require(lib).getNsisElevatePath('1.2.1').then(elevate => {   // downloads the engine and checks it
  const dir = path.join(path.dirname(elevate), 'windows');
  fs.copyFileSync(elevate, path.join(dir, 'elevate.exe'));
  console.log('installer engine: ' + dir);
  if (process.argv[2] === 'check') return;
  execFileSync(process.execPath, [path.join(__dirname, 'node_modules', 'electron-builder', 'cli.js'), '--win', '--x64', '--publish', 'never'], { stdio: 'inherit', env: { ...process.env, ELECTRON_BUILDER_NSIS_DIR: dir } });
}).catch(e => { console.error(e.message); process.exit(1); });
