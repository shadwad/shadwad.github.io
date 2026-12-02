#!/usr/bin/env node
'use strict';

// Execute the compiled Elm CssBuild worker and print its JSON stylesheet map to stdout.
const fs = require('node:fs');

const bundle = process.argv[2];
if (!bundle) {
  process.stderr.write('usage: css.cjs BUNDLE_JS\n');
  process.exit(1);
}

const scope = {};
new Function(fs.readFileSync(bundle, 'utf8')).call(scope);
const app = scope.Elm.CssBuild.init();
app.ports.emit.subscribe((styles) => {
  process.stdout.write(JSON.stringify(styles), () => process.exit(0));
});
