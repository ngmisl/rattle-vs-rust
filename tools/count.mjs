// Counts o200k_base tokens, bytes and lines of each file given. Usage: node count.mjs LABEL=FILE[,FILE..] ...
import { readFileSync } from 'node:fs';
import { encode } from 'gpt-tokenizer/encoding/o200k_base';

// Leaves out license headers, so that only the program's own text counts.
const strip = (text) => text.replace(/^(\/\/|--|#) (Copyright|SPDX-License-Identifier)[^\n]*\n/gm, '');

for (const argument of process.argv.slice(2)) {
  const [label, files] = argument.split('=');
  let tokens = 0, bytes = 0, lines = 0, characters = 0;
  for (const file of files.split(',')) {
    const text = strip(readFileSync(file, 'utf8'));
    tokens += encode(text).length;
    bytes += Buffer.byteLength(text);
    characters += [...text].length;
    lines += text.split('\n').length - 1;
  }
  console.log([label, tokens, lines, characters, bytes].join('\t'));
}
