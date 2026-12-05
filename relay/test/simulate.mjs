// Simulates the hub's routing with mocks (no Cloudflare needed): node test/simulate.mjs
import assert from 'node:assert';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

class Sock {
  constructor() { this.sent = []; this.closed = null; this.att = null; }
  send(m) { this.sent.push(JSON.parse(m)); }
  close(c, r) { this.closed = [c, r]; }
  serializeAttachment(a) { this.att = a; }
  deserializeAttachment() { return this.att; }
}
globalThis.WebSocketPair = function () { return [new Sock(), new Sock()]; };
globalThis.Response = class { constructor(body, init = {}) { this.status = init.status || 200; this.webSocket = init.webSocket; } };

const all = [];
const ctx = {
  acceptWebSocket(ws) { all.push(ws); },
  getWebSockets() { return all.filter((w) => !w.closed); },
};
const here = path.dirname(fileURLToPath(import.meta.url));
const src = fs.readFileSync(path.join(here, '../src/index.js'), 'utf8').replace(
  'import { DurableObject } from "cloudflare:workers";',
  'class DurableObject { constructor(ctx, env) { this.ctx = ctx; this.env = env; } }');
const tmp = path.join(os.tmpdir(), 'typejet-relay-under-test.mjs');
fs.writeFileSync(tmp, src);
const mod = await import(pathToFileURL(tmp).href);
const room = new mod.Room(ctx, {});
const req = (q) => ({ url: 'https://x.dev/r/ABCDEF' + q });

// joining a room that does not exist
let r = await room.fetch(req('')); assert.equal(r.status, 404);
// create
r = await room.fetch(req('?create=1')); assert.equal(r.status, 101);
const a = all[0];
assert.equal(a.sent[0].k, 'hello'); assert.equal(a.sent[0].host, a.att.id); assert.deepEqual(a.sent[0].peers, []);
// code taken
r = await room.fetch(req('?create=1')); assert.equal(r.status, 409);
// join
r = await room.fetch(req('')); assert.equal(r.status, 101);
const b = all[1];
assert.equal(b.sent[0].host, a.att.id); assert.deepEqual(b.sent[0].peers, [a.att.id]);
assert.deepEqual(a.sent.at(-1), { k: 'join', id: b.att.id });
// broadcast
await room.webSocketMessage(a, JSON.stringify({ k: 'bc', d: { t: 'hi' } }));
assert.deepEqual(b.sent.at(-1), { k: 'msg', from: a.att.id, d: { t: 'hi' } });
assert.equal(a.sent.filter((m) => m.k === 'msg').length, 0);
// direct
r = await room.fetch(req('')); const c = all[2];
await room.webSocketMessage(b, JSON.stringify({ k: 'to', to: c.att.id, d: { t: 'x' } }));
assert.deepEqual(c.sent.at(-1), { k: 'msg', from: b.att.id, d: { t: 'x' } });
assert.equal(a.sent.filter((m) => m.k === 'msg' && m.d.t === 'x').length, 0);
// oversize and junk are ignored
const before = b.sent.length;
await room.webSocketMessage(a, 'x'.repeat(5000)); await room.webSocketMessage(a, 'not json');
assert.equal(b.sent.length, before);
// full room
for (let i = 0; i < 3; i++) { r = await room.fetch(req('')); assert.equal(r.status, 101); }
r = await room.fetch(req('')); assert.equal(r.status, 429);
// host leaves -> next oldest becomes host
a.closed = [1000, 'x'];
await room.webSocketClose(a, 1000, '', true);
assert.ok(b.sent.some((m) => m.k === 'leave' && m.id === a.att.id));
assert.ok(b.sent.some((m) => m.k === 'host' && m.id === b.att.id));
assert.equal(b.att.host, true);
console.log('hub logic OK');
