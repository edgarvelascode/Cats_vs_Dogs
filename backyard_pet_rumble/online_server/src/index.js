// Brings two players together and passes their button presses back and forth.
// It knows nothing about the rules, and it stores nothing about anybody.
//
//   /host/12345?v=1.4.0   opens room 12345 and waits
//   /join/12345?v=1.4.0   joins it
//   /find?v=1.4.0         waits for anybody else who is looking for a fight
//
// What the server says is JSON with an "s". Everything else comes from the
// other player.

import { DurableObject } from "cloudflare:workers";

const MAX_MESSAGE = 1024;
const MAX_MESSAGES_A_SECOND = 150;
const WAIT_MINUTES = 10;
const MATCH_MINUTES = 60;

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
	async fetch(request) {
		const url = new URL(request.url);
		const isHost = url.pathname.startsWith("/host/");
		const version = url.searchParams.get("v");
		const inside = this.ctx.getWebSockets();
		if (isHost && inside.length > 0) return refuse("taken");
		if (!isHost && inside.length === 0) return refuse("no_room");
		if (inside.length > 1) return refuse("full");
		if (!isHost && inside[0].deserializeAttachment().version !== version) return refuse("version");

		const { 0: client, 1: server } = new WebSocketPair();
		const side = isHost ? 0 : 1;
		this.ctx.acceptWebSocket(server);
		server.serializeAttachment({ side, version });
		if (isHost) {
			say(server, { s: "waiting" });
			await this.ctx.storage.setAlarm(Date.now() + WAIT_MINUTES * 60000);
		} else {
			say(inside[0], { s: "go", side: 0 });
			say(server, { s: "go", side: 1 });
			await this.ctx.storage.setAlarm(Date.now() + MATCH_MINUTES * 60000);
		}
		return new Response(null, { status: 101, webSocket: client });
	}

	webSocketMessage(socket, message) {
		const size = typeof message === "string" ? message.length : message.byteLength;
		if (size > MAX_MESSAGE || this.isTooFast(socket)) {
			socket.close(1008, "too much");
			this.sayGoodbye(socket);
			return;
		}
		// Nobody gets to speak for the server.
		if (typeof message === "string" && message.includes('"s"')) return;
		for (const other of this.ctx.getWebSockets()) {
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

	webSocketClose(socket) {
		this.sayGoodbye(socket);
	}

	webSocketError(socket) {
		this.sayGoodbye(socket);
	}

	sayGoodbye(socket) {
		this.counts?.delete(socket);
		for (const other of this.ctx.getWebSockets()) {
			if (other === socket) continue;
			say(other, { s: "left" });
			try {
				other.close(1000, "left");
			} catch {
				// Already gone.
			}
		}
	}

	// Nobody came, or somebody forgot to hang up.
	alarm() {
		for (const socket of this.ctx.getWebSockets()) {
			say(socket, { s: "timeout" });
			socket.close(1000, "timeout");
		}
	}
}

export class Lobby extends DurableObject {
	async fetch(request) {
		const version = new URL(request.url).searchParams.get("v");
		const { 0: client, 1: server } = new WebSocketPair();
		const waiting = this.ctx
			.getWebSockets(version)
			.filter((socket) => socket.readyState === WebSocket.OPEN && !socket.deserializeAttachment()?.isMatched);
		this.ctx.acceptWebSocket(server, [version]);
		if (waiting.length === 0) {
			say(server, { s: "waiting" });
		} else {
			// Both go to a room that nobody can type in by accident.
			const code = "m" + crypto.randomUUID().replaceAll("-", "").slice(0, 16);
			say(waiting[0], { s: "room", code, host: true });
			say(server, { s: "room", code, host: false });
			// The games hang up themselves, once they have read this.
			waiting[0].serializeAttachment({ isMatched: true });
			server.serializeAttachment({ isMatched: true });
		}
		return new Response(null, { status: 101, webSocket: client });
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
		if ((what === "host" || what === "join") && /^(\d{5}|m[0-9a-f]{16})$/.test(code)) {
			return env.ROOMS.get(env.ROOMS.idFromName(code)).fetch(request);
		}
		return new Response("Not found", { status: 404 });
	},
};
