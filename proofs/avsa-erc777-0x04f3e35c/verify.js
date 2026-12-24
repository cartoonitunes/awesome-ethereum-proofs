#!/usr/bin/env node
// Reproducible verification for every contract in this folder.
//
//   node verify.js            exit 0 = every target matched
//
// Reads manifest.json, downloads the pinned soljson build from binaries.soliditylang.org, checks its
// SHA-256, compiles the source and compares runtime and creation code with the on-chain hex stored here.
// Based on proofs/gsa-token-0x55e12fcc/verify.js.
'use strict';
const fs = require('fs');
const os = require('os');
const path = require('path');
const https = require('https');
const crypto = require('crypto');
const { execFileSync } = require('child_process');

const HERE = __dirname;
const CACHE = path.join(os.tmpdir(), 'soljson-cache');
const manifest = JSON.parse(fs.readFileSync(path.join(HERE, 'manifest.json'), 'utf8'));

const readHex = (f) => fs.readFileSync(path.join(HERE, f), 'utf8').trim().replace(/^0x/, '').toLowerCase();
const sha256 = (data) => crypto.createHash('sha256').update(data).digest('hex');
const shaHex = (hex) => sha256(Buffer.from(hex, 'hex'));

function download(url, dest) {
  return new Promise((resolve, reject) => {
    https.get(url, (res) => {
      if (res.statusCode !== 200) return reject(new Error('HTTP ' + res.statusCode + ' for ' + url));
      const f = fs.createWriteStream(dest);
      res.pipe(f);
      f.on('finish', () => f.close(resolve));
    }).on('error', reject);
  });
}

// One fresh process per compile. Old soljson builds only know the compileJSON entry points.
const CHILD = `
const m = require(process.argv[2]);
const source = require('fs').readFileSync(process.argv[3], 'utf8');
const name = process.argv[4], optimize = process.argv[5] === '1' ? 1 : 0;
const out = JSON.parse(m.cwrap('compileJSON', 'string', ['string', 'number'])(source, optimize));
const c = (out.contracts || {})[name] || (out.contracts || {})[':' + name];
if (!c) { console.error(out.errors || 'contract not found: ' + name); process.exit(2); }
process.stdout.write(JSON.stringify({ runtime: c.runtimeBytecode.toLowerCase(), creation: c.bytecode.toLowerCase() }));
`;

// solc 0.4.7 and later end the code with a hash of the source text, comments included. It never runs, and
// nobody can rebuild it without the author's file. Where the manifest says so, those 32 bytes are blanked.
const blank = (hex) => hex.replace(/(a165627a7a72305820)[0-9a-f]{64}(0029)/g, '$1' + '0'.repeat(64) + '$2');

(async () => {
  fs.mkdirSync(CACHE, { recursive: true });
  const child = path.join(CACHE, '_compile_child.cjs');
  fs.writeFileSync(child, CHILD);

  let failed = 0;
  for (const t of manifest.targets) {
    const soljson = path.join(CACHE, t.soljson);
    if (!fs.existsSync(soljson)) await download('https://binaries.soliditylang.org/bin/' + encodeURIComponent(t.soljson), soljson);
    if (sha256(fs.readFileSync(soljson)) !== t.soljsonSha256) throw new Error('wrong SHA-256: ' + soljson);

    const got = JSON.parse(execFileSync(process.execPath,
      [child, soljson, path.join(HERE, t.source), t.contract, t.optimize ? '1' : '0'],
      { encoding: 'utf8', maxBuffer: 1 << 28 }));
    const norm = t.sourceHashDiffers ? blank : (hex) => hex;
    const runtime = readHex(t.runtimeFile);
    const input = readHex(t.creationFile);
    const end = input.length - t.ctorArgBytes * 2;
    const creation = input.slice(0, end), args = input.slice(end);

    const rOk = norm(got.runtime) === norm(runtime);
    const cOk = norm(got.creation) === norm(creation);
    if (!rOk || !cOk) failed++;

    console.log(`${rOk && cOk ? 'OK  ' : 'FAIL'} ${t.address}  ${t.contract}`);
    console.log(`     compiler   ${t.soljson.replace('.js', '')}  optimizer ${t.optimize ? 'ON' : 'OFF'}`);
    console.log(`     runtime    ${rOk ? 'match' : 'NO MATCH'}  ${runtime.length / 2} bytes  sha256 ${shaHex(runtime)}`);
    console.log(`     creation   ${cOk ? 'match' : 'NO MATCH'}  ${creation.length / 2} bytes  sha256 ${shaHex(creation)}` +
      (args ? `  then ${args.length / 2} bytes of constructor arguments` : ''));
    if (t.sourceHashDiffers) console.log('     not compared: the 32-byte hash of the source text in the metadata at the end of the code');
  }
  console.log(`\n${manifest.targets.length - failed} verified, ${failed} failed`);
  process.exit(failed ? 1 : 0);
})().catch((e) => { console.error(e); process.exit(1); });
