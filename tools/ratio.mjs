// For each crate folder given, sums o200k_base tokens of its code, its specs and its proofs.
import { readFileSync, readdirSync, statSync } from 'node:fs';
import { join } from 'node:path';
import { encode } from 'gpt-tokenizer/encoding/o200k_base';

const strip = (text) => text.replace(/^(\/\/|--|#) (Copyright|SPDX-License-Identifier)[^\n]*\n/gm, '');

function files(folder, pattern) {
  let found = [];
  let names;
  try { names = readdirSync(folder); } catch { return found; }
  for (const name of names) {
    const path = join(folder, name);
    if (statSync(path).isDirectory()) found = found.concat(files(path, pattern));
    else if (pattern.test(name)) found.push(path);
  }
  return found;
}

const tokens = (paths) => paths.reduce((sum, path) => sum + encode(strip(readFileSync(path, 'utf8'))).length, 0);

console.log(['crate', 'code', 'specs', 'proofs', '(specs+proofs)/code'].join('\t'));
for (const crate of process.argv.slice(2)) {
  const code = tokens(files(join(crate, 'src'), /\.(rt|rs)$/));
  const specs = tokens(files(join(crate, 'specs'), /\.antt$/));
  const proofs = tokens(files(join(crate, 'proofs'), /\.antt$/).concat(files(join(crate, 'lemmas'), /\.antt$/)));
  console.log([crate, code, specs, proofs, code ? ((specs + proofs) / code).toFixed(1) + 'x' : '-'].join('\t'));
}
