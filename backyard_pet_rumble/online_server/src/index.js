// Brings two players together and passes their button presses back and forth.
// It knows nothing about the rules. While a match lasts, it keeps two random
// keys, so a player whose connection breaks can get back in. All it stores for
// longer is a username and the number of rounds won, for the leaderboard.
//
// A room with a code stays open for an hour, also while its host is out of the
// game to send the code to a friend. The host comes back with the "me" from
// before. A friend who comes early waits inside until the host is back.
//
//   /host/12345?v=1.4.0&me=...          opens room 12345 and waits
//   /join/12345?v=1.4.0&me=...          joins it
//   /back/12345?v=1.4.0&side=0&key=...  comes back after a broken connection
//   /show/m...?v=1.14.0&me=...          shows a fight against the computer in a cup
//   /watch/m...?v=1.14.0&from=0         watches a fight in a cup, see tape.js
//   /find?v=1.4.0&by=touch              waits for anybody else who is looking
//   /cup/12345                          a Friends cup, see cup.js
//   /tag/m...                           a tag team fight in a cup, see tag.js
//   ...&cup=12345                       the cup that a room belongs to, see voice.js
//   /i/12345, /i/c12345                 an invitation, as a page for people
//   /get                                a page to download the Android app
//   /play/                              the game itself, in a browser
//   /privacy, /delete, /forget          what is stored, and how to delete it
//   /backup, /report, /reports, /board  see backup.js, reports.js and board.js
//
// "who" is the random id of the player's game, and "no" are the ids that the
// player has blocked. "proof" is a secret that goes with "who".
//
// What the server says is JSON with an "s". Everything else comes from the
// other player.

import { DurableObject } from "cloudflare:workers";
import { Backup, backup } from "./backup.js";
import { Board, board, player, theBoard } from "./board.js";
import { Cup } from "./cup.js";
import { Reports, isBanned, report, reports } from "./reports.js";
import { deletion, forget, privacy } from "./privacy.js";
import { tagged } from "./tag.js";
import { ALIVE, isId, refuse, say } from "./talk.js";
import { Tape } from "./tape.js";
import { VOICE, hasVoice, homeOf, voiced } from "./voice.js";

export { Backup, Board, Cup, Reports };

const MAX_MESSAGE = 1024;
const MAX_MESSAGES_A_SECOND = 150;
const WAIT_MINUTES = 10;
const ROOM_MINUTES = 60;
const MATCH_MINUTES = 60;
// How long a place stays free for somebody whose connection broke.
const HOLD_SECONDS = 25;
// How long to hold out for a rival who plays with the same kind of controls.
const PICKY_SECONDS = 8;
// How many blocked players somebody can bring along.
const MOST_BLOCKED = 40;
// The answer to a "knock". A phone that is doing something else doesn't give it.
const HERE = '"here"';
// How a game tells who has won a round, and the least time between two rounds.
const ROUND = '"t":"round"';
const ROUND_SECONDS = 5;
// How a game in a cup tells who fights whom, for the sidelines.
const SHOW = '"t":"show"';
const MOST_WATCHERS = 12;

export class Room extends DurableObject {
	constructor(ctx, env) {
		super(ctx, env);
		ctx.setWebSocketAutoResponse(new WebSocketRequestResponsePair(ALIVE, ALIVE));
	}

	async fetch(request) {
		const url = new URL(request.url);
		if (url.pathname.startsWith("/tag/")) return this.joinTag(url.searchParams);
		if (url.pathname.startsWith("/back/")) return this.comeBack(url.searchParams, homeOf(request));
		if (url.pathname.startsWith("/watch/")) return this.watch(Number(url.searchParams.get("from")) || 0);
		if (url.pathname.startsWith("/show/")) return this.perform(url.searchParams.get("me") ?? "");
		const isHost = url.pathname.startsWith("/host/");
		const version = url.searchParams.get("v");
		const inside = this.ctx.getWebSockets().filter((socket) => !socket.deserializeAttachment()?.isWatcher);
		const match = await this.ctx.storage.get("match");
		const room = await this.ctx.storage.get("room");
		const me = url.searchParams.get("me") ?? "";
		const person = {
			...whoIs(url.searchParams), code: url.pathname.split("/")[2], cup: url.searchParams.get("cup")?.slice(0, 5) ?? "", home: homeOf(request),
		};
		if (room || (isHost && me)) return this.enter(isHost, me, version, room, match, person);
		if (isHost && (inside.length > 0 || match)) return refuse("taken");
		if (!isHost && inside.length === 0) return refuse("no_room");
		if (inside.length > 1 || match) return refuse("full");
		if (!isHost && inside[0].deserializeAttachment().version !== version) return refuse("version");

		const { 0: client, 1: server } = new WebSocketPair();
		this.ctx.acceptWebSocket(server);
		server.serializeAttachment({ side: isHost ? 0 : 1, version, ...person });
		if (isHost) {
			say(server, { s: "waiting" });
			await this.ctx.storage.setAlarm(Date.now() + WAIT_MINUTES * 60000);
		} else {
			// Older games don't know how to come back.
			await this.begin(inside[0], server, url.searchParams.get("back"));
		}
		return new Response(null, { status: 101, webSocket: client });
	}

	async begin(host, guest, canComeBack) {
		const keys = [crypto.randomUUID(), crypto.randomUUID()];
		const ends = Date.now() + MATCH_MINUTES * 60000;
		const people = [host, guest].map((socket) => socket.deserializeAttachment()).map(({ who, proof }) => ({ who, proof }));
		// Friends can talk, if they both want to.
		const voice = canComeBack && hasVoice(this.env) && (await this.areFriends(host)) ? { room: crypto.randomUUID(), on: [false, false] } : undefined;
		if (canComeBack) await this.ctx.storage.put("match", { keys, ends, people, voice });
		await this.ctx.storage.setAlarm(ends);
		const about = voice ? { voice: true, near: this.areNear() } : {};
		say(host, { s: "go", side: 0, key: keys[0], ...about });
		say(guest, { s: "go", side: 1, key: keys[1], ...about });
	}

	// Lets somebody into a room that waits for its host, for the first time or
	// again. The match begins once both show that they are looking.
	async enter(isHost, me, version, room, match, person) {
		const side = isHost ? 0 : 1;
		const inside = this.sockets();
		if (isHost && (match || (room ? room.host !== me : inside.length > 0))) return refuse("taken");
		if (!isHost && room.version !== version) return refuse("version");
		const before = inside.filter((socket) => socket.deserializeAttachment().side === side);
		if (before.some((socket) => socket.deserializeAttachment().me !== me)) return refuse("full");
		for (const socket of before) {
			// This may be a connection that died without a sound.
			socket.serializeAttachment({ ...socket.deserializeAttachment(), isReplaced: true });
			socket.close(1000, "replaced");
		}
		if (isHost) {
			await this.ctx.storage.put("room", { host: me, version });
			await this.ctx.storage.setAlarm(Date.now() + ROOM_MINUTES * 60000);
		}
		const { 0: client, 1: server } = new WebSocketPair();
		this.ctx.acceptWebSocket(server);
		server.serializeAttachment({ side, me, version, isHere: true, ...person });
		say(server, { s: isHost ? "waiting" : "knocking" });
		for (const other of this.sockets()) {
			const about = other.deserializeAttachment();
			if (about.side === side) continue;
			other.serializeAttachment({ ...about, isHere: false });
			say(other, { s: "knock" });
		}
		return new Response(null, { status: 101, webSocket: client });
	}

	async answer(socket) {
		socket.serializeAttachment({ ...socket.deserializeAttachment(), isHere: true });
		const here = this.sockets().filter((other) => other.deserializeAttachment().isHere);
		const host = here.find((other) => other.deserializeAttachment().side === 0);
		const guest = here.find((other) => other.deserializeAttachment().side === 1);
		if (!host || !guest) return;
		await this.ctx.storage.delete("room");
		await this.begin(host, guest, true);
	}

	async comeBack(params, home) {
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
		server.serializeAttachment({ side, version: params.get("v"), home });
		const inside = this.sockets();
		if (inside.length === 2) {
			await this.ctx.storage.setAlarm(match.ends);
			for (const socket of this.everybody()) say(socket, { s: "back" });
			if (match.voice) await this.tellVoice(match);
		}
		return new Response(null, { status: 101, webSocket: client });
	}

	// Somebody on the sidelines, who may come early, late or again. They get
	// everything from frame `from` on.
	async watch(from) {
		if (this.watchers().length >= MOST_WATCHERS) return refuse("full");
		const tape = await this.getTape();
		const { 0: client, 1: server } = new WebSocketPair();
		this.ctx.acceptWebSocket(server);
		server.serializeAttachment({ isWatcher: true });
		say(server, { s: "watching" });
		if (tape.show) server.send(tape.show);
		for (const message of tape.messages(Math.max(0, Math.floor(from)))) server.send(message);
		return new Response(null, { status: 101, webSocket: client });
	}

	// A player against the computer. The fight takes place on that phone alone,
	// which sends the buttons of both sides. After a broken connection it goes on
	// from the last frame that made it here.
	async perform(me) {
		const owner = await this.ctx.storage.get("owner");
		if (!/^[0-9a-f]{32}$/.test(me) || (owner && owner !== me) || (await this.ctx.storage.get("room"))) return refuse("taken");
		const tape = await this.getTape();
		for (const socket of this.sockets()) {
			socket.serializeAttachment({ ...socket.deserializeAttachment(), isReplaced: true });
			socket.close(1000, "replaced");
		}
		if (!owner) {
			await this.ctx.storage.put("owner", me);
			await this.ctx.storage.setAlarm(Date.now() + ROOM_MINUTES * 60000);
		}
		const { 0: client, 1: server } = new WebSocketPair();
		this.ctx.acceptWebSocket(server);
		server.serializeAttachment({ isAlone: true });
		say(server, { s: "show", have: tape.length });
		for (const watcher of this.watchers()) say(watcher, { s: "back" });
		return new Response(null, { status: 101, webSocket: client });
	}

	async getTape() {
		return (this.tape ??= await Tape.load(this.ctx.storage));
	}

	// Remembers what matters to the sidelines, and passes it on to them.
	async film(message, side) {
		const tape = await this.getTape();
		if (typeof message === "string") {
			if (tape.show || !message.includes(SHOW) || message.includes('"s"')) return;
			await tape.begin(message);
		} else {
			if (side !== undefined) {
				const marked = new Uint8Array(message.byteLength + 1);
				marked[0] = side;
				marked.set(new Uint8Array(message), 1);
				message = marked.buffer;
			}
			if (!tape.show) return tape.keep(message);
			if (!(await tape.add(message))) return;
		}
		this.showAll(message);
		if (typeof message !== "string") return;
		for (const early of tape.early.splice(0)) if (await tape.add(early)) this.showAll(early);
	}

	showAll(message) {
		for (const watcher of this.watchers()) {
			try {
				watcher.send(message);
			} catch {
				// Already gone.
			}
		}
	}

	// Both players, or as many as are really here.
	sockets() {
		return this.everybody().filter((socket) => !socket.deserializeAttachment()?.isWatcher);
	}

	watchers() {
		return this.everybody().filter((socket) => socket.deserializeAttachment()?.isWatcher);
	}

	everybody() {
		return this.ctx
			.getWebSockets()
			.filter((socket) => socket.readyState === WebSocket.OPEN && !socket.deserializeAttachment()?.isReplaced);
	}

	async webSocketMessage(socket, message) {
		const { isReplaced, isWatcher, isAlone, isTag, side } = socket.deserializeAttachment() ?? {};
		if (isReplaced) return;
		if (isWatcher) {
			// They only look.
			socket.close(1008, "too much");
			return;
		}
		const size = typeof message === "string" ? message.length : message.byteLength;
		if (size > MAX_MESSAGE || this.isTooFast(socket)) {
			socket.close(1008, "too much");
			await (isTag ? this.tagLose(socket) : this.sayGoodbye(socket));
			return;
		}
		if (isTag) return this.tagMessage(socket, message);
		if (isAlone) return this.film(message);
		if (await this.ctx.storage.get("room")) {
			if (message === HERE) await this.answer(socket);
			return;
		}
		if (typeof message === "string" && message.includes(ROUND)) {
			await this.countRound(side, message);
			return;
		}
		if (typeof message === "string" && message.includes(VOICE)) {
			await this.hearVoice(side, message);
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
		await this.film(message, side);
	}

	// Both games play the same fight, so both have to name the same winner. "match"
	// and "round" only ever go up, and nothing counts twice.
	async countRound(side, message) {
		const match = await this.ctx.storage.get("match");
		let said;
		try {
			said = JSON.parse(message);
		} catch {
			return;
		}
		const number = Number(said.match) * 100 + Number(said.round);
		if (!match || !Number.isSafeInteger(number) || ![0, 1].includes(said.winner)) return;
		const score = (await this.ctx.storage.get("score")) ?? { number: 0, when: 0, claims: [null, null] };
		if (number <= score.number) return;
		score.claims[side] = { number, winner: said.winner, name: String(said.name).slice(0, 40) };
		const [left, right] = score.claims;
		const isSettled = left && right && left.number === right.number;
		const isReal = isSettled && left.winner === right.winner && Date.now() - score.when > ROUND_SECONDS * 1000;
		if (isSettled) {
			score.number = number;
			if (isReal) score.when = Date.now();
			score.claims = [null, null];
		}
		await this.ctx.storage.put("score", score);
		if (!isReal) return;
		const [a, b] = [left, right].map((claim, i) => player(match.people?.[i]?.who, match.people?.[i]?.proof, claim.name));
		if (a && b) await theBoard(this.env).won(...(left.winner === 0 ? [a, b] : [b, a]));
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
		const { isReplaced, isWatcher, isTag } = socket.deserializeAttachment() ?? {};
		if (isReplaced || isWatcher) return;
		if (isTag) return this.tagLose(socket);
		// Only the host can close a room before the match.
		const isGuest = socket.deserializeAttachment()?.side === 1;
		if ((await this.ctx.storage.get("room")) && (isGuest || !onPurpose)) {
			this.counts?.delete(socket);
			return;
		}
		if (onPurpose || !((await this.ctx.storage.get("match")) || (await this.ctx.storage.get("owner")))) {
			await this.sayGoodbye(socket);
			return;
		}
		this.counts?.delete(socket);
		for (const other of this.everybody()) if (other !== socket) say(other, { s: "away" });
		if (this.tape?.show) await this.tape.saveAll();
		// The cup decides how long to wait for somebody who fights the computer.
		if (await this.ctx.storage.get("owner")) return;
		await this.ctx.storage.setAlarm(Date.now() + HOLD_SECONDS * 1000);
	}

	async sayGoodbye(socket) {
		this.counts?.delete(socket);
		this.tape = undefined;
		for (const other of this.everybody()) {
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
		const tag = await this.ctx.storage.get("tag");
		if (tag) return this.tagAlarm(tag);
		const match = await this.ctx.storage.get("match");
		const reason = match && Date.now() < match.ends - 1000 ? "left" : "timeout";
		this.tape = undefined;
		for (const socket of this.everybody()) {
			say(socket, { s: reason });
			socket.close(1000, reason);
		}
		await this.ctx.storage.deleteAll();
	}
}

Object.assign(Room.prototype, tagged, voiced);

const whoIs = (params) => ({ who: params.get("who")?.slice(0, 16), proof: params.get("proof")?.slice(0, 16) });

export class Lobby extends DurableObject {
	constructor(ctx, env) {
		super(ctx, env);
		ctx.setWebSocketAutoResponse(new WebSocketRequestResponsePair(ALIVE, ALIVE));
	}

	async fetch(request) {
		const params = new URL(request.url).searchParams;
		const { 0: client, 1: server } = new WebSocketPair();
		this.ctx.acceptWebSocket(server);
		const blocked = (params.get("no") ?? "").split(",").filter(isId).slice(0, MOST_BLOCKED);
		server.serializeAttachment({
			version: params.get("v"), by: params.get("by"), who: params.get("who")?.slice(0, 16), blocked, since: Date.now(),
		});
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
			const others = waiting.filter(
				(player) =>
					player.version === first.version && !player.blocked?.includes(first.who) && !first.blocked?.includes(player.who),
			);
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

// The app that may open invitations by itself, and the key it is signed with.
const APP = "com.backyardpetrumble.game";
const SIGNED_WITH =
	"78:8C:4F:4B:A5:30:DA:FB:4A:AC:C4:10:A8:2F:26:64:A6:47:7B:61:3B:D4:3F:9D:FF:0A:C6:15:A0:8F:B7:D6";
const VOUCH = [
	{
		relation: ["delegate_permission/common.handle_all_urls"],
		target: { namespace: "android_app", package_name: APP, sha256_cert_fingerprints: [SIGNED_WITH] },
	},
];

const page = (title, about, body) => `<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="robots" content="noindex">
<meta property="og:title" content="${title}">
<meta property="og:description" content="${about}">
<title>${title}</title>
<style>
body { margin: 0; min-height: 100vh; display: grid; place-items: center; text-align: center; color: #fff6e3; background: linear-gradient(#2c1a5a, #6a3585 70%, #8f4a80); font: 700 1.15rem/1.45 system-ui, sans-serif; }
main { padding: 1.5rem; max-width: 26rem; }
h1 { font-size: 2.1rem; line-height: 1.15; margin: 0 0 1rem; color: #f6b52c; text-shadow: 0 3px 0 #2b2230; }
.code { font-size: 3.4rem; letter-spacing: .3em; padding: .2em 0 .2em .3em; margin: 1rem 0; color: #c43d3a; background: #fff6e3; border: 5px solid #2b2230; border-radius: 22px; }
a { display: block; font-size: 1.5rem; padding: .7em; color: #fff; background: #c43d3a; border: 4px solid #2b2230; border-radius: 18px; text-decoration: none; }
a.second { font-size: 1.15rem; color: #2b2230; background: #f6b52c; }
ol { text-align: left; padding-left: 1.4em; }
li { margin: .5em 0; }
</style>
</head>
<body>
<main>
${body}
</main>
</body>
</html>
`;

// Shows when the game isn't installed, or when the phone asks the browser first.
// Codes for a Friends cup start with a "c".
const invitation = (code, hasApp, canPlay, isAndroid) => {
	const isCup = code.startsWith("c");
	const digits = code.replace("c", "");
	return page(
		isCup ? "Join my cup in Backyard Pet Rumble!" : "Fight me in Backyard Pet Rumble!",
		`${isCup ? "Join my cup" : "Join my room"}: ${digits}`,
		`<h1>${isCup ? "You're invited to a Friends cup!" : "A friend wants to fight you!"}</h1>
${isAndroid || !canPlay ? `<a href="intent://join/${code}#Intent;scheme=petrumble;package=${APP};end">Open the game</a>` : `<a href="/play/?join=${code}">Play in the browser</a>`}
<p class="code">${digits}</p>
<p>If the button does nothing, open Backyard Pet Rumble, pick ${isCup ? "Friends cup, then Join a cup," : "Online, then Join a room,"} and type in this code.</p>
<p lang="es"><small>Si el botón no hace nada, abre Backyard Pet Rumble, elige ${isCup ? "Copa de amigos, luego Unirse a una copa," : "En línea, luego Unirse a una sala,"} y escribe este código.</small></p>
${isAndroid && canPlay ? `<p>Or play without installing anything:</p>\n<a class="second" href="/play/?join=${code}">Play in the browser</a>` : ""}
${hasApp ? '<p>Don\'t have the game yet?</p>\n<a class="second" href="/get">Get it for Android</a>' : "<p>Don't have the game yet? Ask your friend to send it to you.</p>"}`,
	);
};

const download = (size) =>
	page(
		"Get Backyard Pet Rumble",
		"Grumpy pets, one ring. Free test version for Android.",
		`<h1>Backyard Pet Rumble</h1>
<p>Grumpy pets, one ring. This is a free test version for Android phones.</p>
<a href="/${FILE}">Download (${Math.round(size / 1e6)} MB)</a>
<ol>
<li>Open the file once it has downloaded.</li>
<li>If your phone asks, allow your browser to install apps. It asks because this version isn't in the Play Store yet.</li>
<li>Tap Install, and have fun!</li>
</ol>
<p>Already have it? Installing it again gets you the newest version, and you keep your wins.</p>
<p lang="es"><small>Es una versión de prueba gratis para Android. Descárgala, abre el archivo y toca Instalar. Si ya la tienes, conservas tus victorias.</small></p>`,
	);

const FILE = "BackyardPetRumble.apk";
const html = (text) => new Response(text, { headers: { "Content-Type": "text/html; charset=utf-8" } });

// The game in a browser, as made by tools/make_play_page.py. Without it, there
// is no such page.
const canPlay = async (env, base) => (await env.ASSETS?.fetch(new URL("/play/manifest.json", base)))?.ok ?? false;

const play = async (request, env, url) => {
	if (url.pathname === "/play") return Response.redirect(new URL(`/play/${url.search}`, url), 302);
	const isEngine = url.pathname.endsWith(".wasm");
	const file = await env.ASSETS?.fetch(new Request(new URL(url.pathname + (isEngine ? ".gz" : ""), url), request));
	if (!file || file.status >= 400) return new Response("Not found", { status: 404 });
	const headers = new Headers(file.headers);
	// Everything big is in a folder that never changes.
	headers.set("Cache-Control", /^\/play\/[0-9a-f]{12}\//.test(url.pathname) ? "public, max-age=31536000, immutable" : "no-cache");
	if (!isEngine) return new Response(file.body, { status: file.status, headers });
	headers.set("Content-Type", "application/wasm");
	headers.set("Content-Encoding", "gzip");
	return new Response(file.body, { status: file.status, headers, encodeBody: "manual" });
};

// The app is too big for one file here, so it is stored in parts. Which ones is
// in parts.json. Without the app, there is nothing to download.
const getParts = async (env, base) => {
	const list = await env.ASSETS?.fetch(new URL("/parts.json", base));
	return list?.ok ? list.json() : null;
};

const sendApp = async (request, env, ctx, app) => {
	const headers = {
		"Content-Type": "application/vnd.android.package-archive",
		"Content-Disposition": `attachment; filename="${FILE}"`,
		"Content-Length": String(app.size),
		"Cache-Control": "no-cache",
	};
	if (request.method === "HEAD") return new Response(null, { headers });
	const { readable, writable } = new FixedLengthStream(app.size);
	const fill = async () => {
		for (const part of app.parts) {
			const piece = await env.ASSETS.fetch(new URL(`/${part}`, request.url));
			await piece.body.pipeTo(writable, { preventClose: true });
		}
		await writable.close();
	};
	// Somebody who stops the download is no reason for an error.
	ctx.waitUntil(fill().catch(() => {}));
	return new Response(readable, { headers });
};

export default {
	async fetch(request, env, ctx) {
		const url = new URL(request.url);
		const version = url.searchParams.get("v") ?? "";
		const [, what, code = ""] = url.pathname.split("/");
		if (url.pathname === "/.well-known/assetlinks.json") return Response.json(VOUCH);
		if (what === "i" && /^c?\d{5}$/.test(code)) {
			const isAndroid = /Android/.test(request.headers.get("User-Agent") ?? "");
			return html(invitation(code, await getParts(env, url), await canPlay(env, url), isAndroid));
		}
		if (what === "play") return play(request, env, url);
		if (what === "privacy") return html(privacy(env));
		if (what === "delete") return html(deletion(env));
		if (what === "forget") return forget(request, env);
		if (what === "backup") return backup(request, env);
		if (what === "report") return report(request, env);
		if (what === "reports") return reports(request, env);
		if (what === "board") return board(request, env);
		if (what === "get" || what === FILE) {
			const app = await getParts(env, url);
			if (!app) return new Response("Not found", { status: 404 });
			return what === FILE ? sendApp(request, env, ctx, app) : html(download(app.size));
		}
		if (request.headers.get("Upgrade") !== "websocket") {
			return new Response("Backyard Pet Rumble is ready for online fights.\n");
		}
		if (!/^[\w.]{1,16}$/.test(version)) return new Response("Which version?", { status: 400 });
		// Somebody in the middle of a match may finish it.
		if (what !== "back" && (await isBanned(env, url.searchParams.get("who")))) return refuse("banned");
		if (what === "cup" && /^\d{5}$/.test(code)) return env.CUPS.get(env.CUPS.idFromName(code)).fetch(request);
		if (what === "find") return env.LOBBY.get(env.LOBBY.idFromName("everybody")).fetch(request);
		if (what === "tag" && /^m[0-9a-f]{16}$/.test(code)) {
			// Not the room that shows the fight, which goes by the plain code.
			return env.ROOMS.get(env.ROOMS.idFromName(`tag-${code}`)).fetch(request);
		}
		if (["show", "watch"].includes(what) && /^m[0-9a-f]{16}$/.test(code)) {
			return env.ROOMS.get(env.ROOMS.idFromName(code)).fetch(request);
		}
		if (["host", "join", "back"].includes(what) && /^(\d{5}|m[0-9a-f]{16})$/.test(code)) {
			return env.ROOMS.get(env.ROOMS.idFromName(code)).fetch(request);
		}
		return new Response("Not found", { status: 404 });
	},
};
