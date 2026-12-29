'use strict';
// electron-builder has no option for its own portable launcher script, so ours is copied over it before a build.
const fs = require('node:fs');
const path = require('node:path');
const target = path.join(path.dirname(require.resolve('app-builder-lib/package.json')), 'templates', 'nsis', 'portable.nsi');
fs.copyFileSync(path.join(__dirname, 'portable.nsi'), target);