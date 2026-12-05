// TypeJet room hub for Cloudflare Workers (Durable Objects, free plan).
//
// One Durable Object per room code. It only forwards small JSON frames
// between the players in the room and never looks inside them.
//
//   wss://<worker>/r/<CODE>?create=1   first player; fails if the code is taken
//   wss://<worker>/r/<CODE>            joins an existing room
//
// relay -> player: {k:"hello",id,host,peers:[ids]} {k:"join",id} {k:"leave",id}
//                  {k:"host",id} {k:"msg",from,d}
// player -> relay: {k:"bc",d} (to everyone else) {k:"to",to,d} {k:"ping"}

import { DurableObject } from "cloudflare:workers";

const ROOM_RE = /^\/r\/([A-HJ-NP-Z2-9]{6})$/;
const MAX_PLAYERS = 6;
const MAX_FRAME = 4096;

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    if (url.pathname === "/" || url.pathname === "/health") {
      return new Response("TypeJet relay OK", { headers: { "content-type": "text/plain" } });
    }
    const m = ROOM_RE.exec(url.pathname);
    if (!m) return new Response("not found", { status: 404 });
    if (request.headers.get("Upgrade") !== "websocket") {
      return new Response("websocket expected", { status: 426 });
    }
    return env.ROOMS.get(env.ROOMS.idFromName(m[1])).fetch(request);
  },
};

export class Room extends DurableObject {
  _others(except) {
    return this.ctx.getWebSockets().filter((w) => w !== except);
  }

  _send(ws, obj) {
    try {
      ws.send(JSON.stringify(obj));
    } catch (_) {}
  }

  _idOf(ws) {
    return (ws.deserializeAttachment() || {}).id;
  }

  _hostId() {
    for (const w of this.ctx.getWebSockets()) {
      const a = w.deserializeAttachment() || {};
      if (a.host) return a.id;
    }
    return null;
  }

  async fetch(request) {
    const url = new URL(request.url);
    const create = url.searchParams.get("create") === "1";
    const live = this.ctx.getWebSockets();

    if (create && live.length > 0) return new Response("code taken", { status: 409 });
    if (!create && live.length === 0) return new Response("no such room", { status: 404 });
    if (live.length >= MAX_PLAYERS) return new Response("room full", { status: 429 });

    const pair = new WebSocketPair();
    const client = pair[0];
    const server = pair[1];
    const id = crypto.randomUUID().replace(/-/g, "").slice(0, 8);
    const host = live.length === 0;
    this.ctx.acceptWebSocket(server);
    server.serializeAttachment({ id, host });

    const peers = live.map((w) => this._idOf(w));
    this._send(server, { k: "hello", id, host: host ? id : this._hostId(), peers });
    for (const w of live) this._send(w, { k: "join", id });
    return new Response(null, { status: 101, webSocket: client });
  }

  async webSocketMessage(ws, message) {
    if (typeof message !== "string" || message.length > MAX_FRAME) return;
    let o;
    try {
      o = JSON.parse(message);
    } catch (_) {
      return;
    }
    const from = this._idOf(ws);
    if (o.k === "bc" && o.d && typeof o.d === "object") {
      for (const w of this._others(ws)) this._send(w, { k: "msg", from, d: o.d });
    } else if (o.k === "to" && typeof o.to === "string" && o.d && typeof o.d === "object") {
      for (const w of this._others(ws)) {
        if (this._idOf(w) === o.to) this._send(w, { k: "msg", from, d: o.d });
      }
    }
    // {k:"ping"} only keeps the socket warm.
  }

  async webSocketClose(ws, code, reason, wasClean) {
    const a = ws.deserializeAttachment() || {};
    try {
      ws.close(code === 1005 || code === 1006 ? 1000 : code, "bye");
    } catch (_) {}
    const rest = this._others(ws).filter((w) => !!w.deserializeAttachment());
    for (const w of rest) this._send(w, { k: "leave", id: a.id });
    if (a.host && rest.length > 0) {
      const next = rest[0];
      const na = next.deserializeAttachment() || {};
      next.serializeAttachment({ id: na.id, host: true });
      for (const w of rest) this._send(w, { k: "host", id: na.id });
    }
  }

  async webSocketError(ws, error) {
    await this.webSocketClose(ws, 1011, "error", false);
  }
}
