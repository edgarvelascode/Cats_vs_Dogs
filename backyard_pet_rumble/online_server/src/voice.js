import { say } from "./talk.js";

// Voice chat between friends. The sound doesn't come through here: it goes
// through LiveKit (https://livekit.io), and this only hands out the passes.
//
// There is voice in rooms with a code and in Friends cups, never between
// strangers from /find. Nobody gets a pass until both players have asked for
// one, and a new match gets a new voice room. Nothing is recorded.
//
// Settings of the server, all three or there is no voice:
//   LIVEKIT_URL     wss://....livekit.cloud
//   LIVEKIT_KEY     the API key
//   LIVEKIT_SECRET  its secret (wrangler secret put LIVEKIT_SECRET)

// Only for getting in. Whoever is in may stay.
const PASS_SECONDS = 600;
// How a game tells that its player wants to talk, or doesn't anymore.
export const VOICE = '"t":"voice"';

export const hasVoice = (env) => Boolean(env.LIVEKIT_URL && env.LIVEKIT_KEY && env.LIVEKIT_SECRET);

const base64 = (bytes) => btoa(String.fromCharCode(...bytes)).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
const encode = (value) => base64(new TextEncoder().encode(JSON.stringify(value)));

export const voicePass = async (env, room, side) => {
	const now = Math.floor(Date.now() / 1000);
	const claims = {
		iss: env.LIVEKIT_KEY,
		sub: `side${side}`,
		nbf: now - 10,
		exp: now + PASS_SECONDS,
		video: { room, roomJoin: true, canPublish: true, canPublishSources: ["microphone"], canSubscribe: true, canPublishData: false },
		roomConfig: { maxParticipants: 2, emptyTimeout: 60, departureTimeout: 20 },
	};
	const text = `${encode({ alg: "HS256", typ: "JWT" })}.${encode(claims)}`;
	const bytes = (what) => new TextEncoder().encode(what);
	const key = await crypto.subtle.importKey("raw", bytes(env.LIVEKIT_SECRET), { name: "HMAC", hash: "SHA-256" }, false, ["sign"]);
	return `${text}.${base64(new Uint8Array(await crypto.subtle.sign("HMAC", key, bytes(text))))}`;
};

// Where somebody plays, to tell whether two are at the same place. A home has
// one IPv4 address, or one /64 of IPv6 addresses. It is kept only as long as
// the connection.
export const homeOf = (request) => {
	const address = request.headers.get("CF-Connecting-IP") ?? "";
	if (!address.includes(":")) return address;
	const [start, end] = address.toLowerCase().split("::");
	const groups = start.split(":");
	if (end !== undefined) {
		const rest = end ? end.split(":") : [];
		while (groups.length + rest.length < 8) groups.push("0");
		groups.push(...rest);
	}
	return groups.slice(0, 4).map((group) => parseInt(group || "0", 16).toString(16)).join(":");
};

// Part of Room, see index.js.
export const voiced = {
	// Whether these two know each other: one gave the other the code of this
	// room or of the cup that the room belongs to.
	async areFriends(host) {
		const { code, cup } = host.deserializeAttachment();
		if (/^\d{5}$/.test(code)) return true;
		if (!/^\d{5}$/.test(cup)) return false;
		return this.env.CUPS.get(this.env.CUPS.idFromName(cup)).hasRoom(code);
	},

	areNear() {
		const homes = this.sockets().map((socket) => socket.deserializeAttachment()?.home);
		return homes.length === 2 && Boolean(homes[0]) && homes[0] === homes[1];
	},

	async hearVoice(side, message) {
		const match = await this.ctx.storage.get("match");
		if (!match?.voice) return;
		let said;
		try {
			said = JSON.parse(message);
		} catch {
			return;
		}
		match.voice.on[side] = said.on === true;
		await this.ctx.storage.put("match", match);
		await this.tellVoice(match);
	},

	// Tells both who wants to talk, with a pass for each if both do.
	async tellVoice(match) {
		const { room, on } = match.voice;
		for (const socket of this.sockets()) {
			const { side } = socket.deserializeAttachment();
			const pass = on[0] && on[1] ? { url: this.env.LIVEKIT_URL, pass: await voicePass(this.env, room, side) } : {};
			say(socket, { s: "voice", on, ...pass });
		}
	},
};
