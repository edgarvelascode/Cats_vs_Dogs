// Brings two players together and passes their button presses back and forth.
// It knows nothing about the rules, and it stores nothing about anybody. While
// a match lasts, it keeps two random keys, so a player whose connection breaks
// can get back in.
//
//   /host/12345?v=1.4.0                 opens room 12345 and waits
//   /join/12345?v=1.4.0                 joins it
//   /back/12345?v=1.4.0&side=0&key=...  comes back after a broken connection
//   /find?v=1.4.0&by=touch              waits for anybody else who is looking
//
// What the server says is JSON with an "s". Everything else comes from the
// other player.

import { DurableObject } from "cloudflare:workers";

const MAX_MESSAGE = 1024;
const MAX_MESSAGES_A_SECOND = 150;
const WAIT_MINUTES = 10;
const MATCH_MINUTES = 60;
// How long a place stays free for somebody whose connection broke.
const HOLD_SECONDS = 25;
// How long to hold out for a rival who plays with the same kind of controls.
const PICKY_SECONDS = 8;
// Sent by a waiting game now and then, and answered without waking anybody.
const ALIVE = '"alive"';

const say = (socket, message) => {
	try {
		socket.send(JSON.stringify(message));
	} catch {
		// Already gone.
	}
};

// A refusal has to travel over a socket, or the game couldn't read it.
const refuse = (reason) => {
	const { 0: client, 1: server } = new WebSocketPair();
	server.accept();
	say(server, { s: reason });
	server.close(1000, reason);
	return new Response(null, { status: 101, webSocket: client });
};

export class Room extends DurableObject {
	constructor(ctx, env) {
		super(ctx, env);
		ctx.setWebSocketAutoResponse(new WebSocketRequestResponsePair(ALIVE, ALIVE));
	}

	async fetch(request) {
		const url = new URL(request.url);
		if (url.pathname.startsWith("/back/")) return this.comeBack(url.searchParams);
		const isHost = url.pathname.startsWith("/host/");
		const version = url.searchParams.get("v");
		const inside = this.ctx.getWebSockets();
		const match = await this.ctx.storage.get("match");
		if (isHost && (inside.length > 0 || match)) return refuse("taken");
		if (!isHost && inside.length === 0) return refuse("no_room");
		if (inside.length > 1 || match) return refuse("full");
		if (!isHost && inside[0].deserializeAttachment().version !== version) return refuse("version");

		const { 0: client, 1: server } = new WebSocketPair();
		this.ctx.acceptWebSocket(server);
		server.serializeAttachment({ side: isHost ? 0 : 1, version });
		if (isHost) {
			say(server, { s: "waiting" });
			await this.ctx.storage.setAlarm(Date.now() + WAIT_MINUTES * 60000);
		} else {
			const keys = [crypto.randomUUID(), crypto.randomUUID()];
			const ends = Date.now() + MATCH_MINUTES * 60000;
			// Older games don't know how to come back.
			if (url.searchParams.get("back")) await this.ctx.storage.put("match", { keys, ends });
			await this.ctx.storage.setAlarm(ends);
			say(inside[0], { s: "go", side: 0, key: keys[0] });
			say(server, { s: "go", side: 1, key: keys[1] });
		}
		return new Response(null, { status: 101, webSocket: client });
	}

	async comeBack(params) {
		const match = await this.ctx.storage.get("match");
		const side = Number(params.get("side"));
		if (!match || match.keys[side] !== params.get("key")) return refuse("no_room");
		// The old connection may not have noticed yet that it is dead.
		for (const socket of this.sockets()) {
			const about = socket.deserializeAttachment();
			if (about.side !== side) continue;
			socket.serializeAttachment({ ...about, isReplaced: true });
			socket.close(1000, "replaced");
		}
		const { 0: client, 1: server } = new WebSocketPair();
		this.ctx.acceptWebSocket(server);
		server.serializeAttachment({ side, version: params.get("v") });
		const inside = this.sockets();
		if (inside.length === 2) {
			await this.ctx.storage.setAlarm(match.ends);
			for (const socket of inside) say(socket, { s: "back" });
		}
		return new Response(null, { status: 101, webSocket: client });
	}

	// Everybody who is really here.
	sockets() {
		return this.ctx
			.getWebSockets()
			.filter((socket) => socket.readyState === WebSocket.OPEN && !socket.deserializeAttachment()?.isReplaced);
	}

	async webSocketMessage(socket, message) {
		if (socket.deserializeAttachment()?.isReplaced) return;
		const size = typeof message === "string" ? message.length : message.byteLength;
		if (size > MAX_MESSAGE || this.isTooFast(socket)) {
			socket.close(1008, "too much");
			await this.sayGoodbye(socket);
			return;
		}
		// Nobody gets to speak for the server.
		if (typeof message === "string" && message.includes('"s"')) return;
		for (const other of this.sockets()) {
			if (other === socket) continue;
			try {
				other.send(message);
			} catch {
				// Already gone.
			}
		}
	}

	isTooFast(socket) {
		this.counts ??= new Map();
		const second = Math.floor(Date.now() / 1000);
		const count = this.counts.get(socket);
		if (!count || count.second !== second) {
			this.counts.set(socket, { second, messages: 1 });
			return false;
		}
		return ++count.messages > MAX_MESSAGES_A_SECOND;
	}

	async webSocketClose(socket, code) {
		await this.lose(socket, code === 1000);
	}

	async webSocketError(socket) {
		await this.lose(socket, false);
	}

	// Somebody hung up, or the connection broke. In that case the place stays
	// free for a while.
	async lose(socket, onPurpose) {
		if (socket.deserializeAttachment()?.isReplaced) return;
		if (onPurpose || !(await this.ctx.storage.get("match"))) {
			await this.sayGoodbye(socket);
			return;
		}
		this.counts?.delete(socket);
		for (const other of this.sockets()) if (other !== socket) say(other, { s: "away" });
		await this.ctx.storage.setAlarm(Date.now() + HOLD_SECONDS * 1000);
	}

	async sayGoodbye(socket) {
		this.counts?.delete(socket);
		for (const other of this.sockets()) {
			if (other === socket) continue;
			say(other, { s: "left" });
			try {
				other.close(1000, "left");
			} catch {
				// Already gone.
			}
		}
		await this.ctx.storage.deleteAll();
	}

	// Nobody came, somebody forgot to hang up, or somebody didn't make it back.
	async alarm() {
		const match = await this.ctx.storage.get("match");
		const reason = match && Date.now() < match.ends - 1000 ? "left" : "timeout";
		for (const socket of this.sockets()) {
			say(socket, { s: reason });
			socket.close(1000, reason);
		}
		await this.ctx.storage.deleteAll();
	}
}

export class Lobby extends DurableObject {
	constructor(ctx, env) {
		super(ctx, env);
		ctx.setWebSocketAutoResponse(new WebSocketRequestResponsePair(ALIVE, ALIVE));
	}

	async fetch(request) {
		const params = new URL(request.url).searchParams;
		const { 0: client, 1: server } = new WebSocketPair();
		this.ctx.acceptWebSocket(server);
		server.serializeAttachment({ version: params.get("v"), by: params.get("by"), since: Date.now() });
		say(server, { s: "waiting" });
		await this.pairUp();
		return new Response(null, { status: 101, webSocket: client });
	}

	async alarm() {
		await this.pairUp();
	}

	// Thumbs meet thumbs and keys meet keys. After a while, anybody will do.
	async pairUp() {
		const waiting = this.ctx
			.getWebSockets()
			.filter((socket) => socket.readyState === WebSocket.OPEN)
			.map((socket) => ({ socket, ...socket.deserializeAttachment() }))
			.filter((player) => !player.isMatched)
			.sort((a, b) => a.since - b.since);
		const isPatient = (player) => Date.now() - player.since < PICKY_SECONDS * 1000;
		let isWorthAnotherLook = false;
		while (waiting.length > 0) {
			const first = waiting.shift();
			const others = waiting.filter((player) => player.version === first.version);
			const alike = others.find((player) => player.by === first.by || !player.by || !first.by);
			const rival = alike ?? (isPatient(first) ? undefined : others[0]);
			if (!rival) {
				isWorthAnotherLook ||= others.length > 0;
				continue;
			}
			waiting.splice(waiting.indexOf(rival), 1);
			// Both go to a room that nobody can type in by accident.
			const code = "m" + crypto.randomUUID().replaceAll("-", "").slice(0, 16);
			for (const player of [first, rival]) {
				say(player.socket, { s: "room", code, host: player === first });
				// The games hang up themselves, once they have read this.
				player.socket.serializeAttachment({ isMatched: true });
			}
		}
		if (isWorthAnotherLook) await this.ctx.storage.setAlarm(Date.now() + 1000);
	}

	webSocketMessage(socket) {
		socket.close(1008, "nothing to say here");
	}

	webSocketClose() {}

	webSocketError() {}
}

export default {
	async fetch(request, env) {
		const url = new URL(request.url);
		const version = url.searchParams.get("v") ?? "";
		const [, what, code = ""] = url.pathname.split("/");
		if (request.headers.get("Upgrade") !== "websocket") {
			return new Response("Backyard Pet Rumble is ready for online fights.\n");
		}
		if (!/^[\w.]{1,16}$/.test(version)) return new Response("Which version?", { status: 400 });
		if (what === "find") return env.LOBBY.get(env.LOBBY.idFromName("everybody")).fetch(request);
		if (["host", "join", "back"].includes(what) && /^(\d{5}|m[0-9a-f]{16})$/.test(code)) {
			return env.ROOMS.get(env.ROOMS.idFromName(code)).fetch(request);
		}
		return new Response("Not found", { status: 404 });
	},
};
