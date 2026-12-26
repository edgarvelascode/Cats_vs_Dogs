// A tag team fight in a Friends cup, with up to four people. Every one of them
// has a seat: 0 and 1 are the pets that start on the left and on the right, 2
// and 3 their partners. The server keeps what every seat has pressed and passes
// it on. All games work out the same fight from that, so this knows nothing
// about the rules. Buttons travel as in tape.js, with the seat for a side.
//
//   /tag/m...?v=1.16.0&me=...&seat=0&people=0,1,3
//
// A seat whose player leaves or doesn't come back is "gone" from a certain
// frame on. From there, every game lets the computer play that pet.

import { refuse, say } from "./talk.js";
import { Tape } from "./tape.js";

const SEATS = 4;
const HOLD_SECONDS = 25;
// How long the others wait for somebody who never shows up.
const START_SECONDS = 45;
const OPEN_MINUTES = 30;

export const tagged = {
	async joinTag(params) {
		const version = params.get("v");
		const me = params.get("me") ?? "";
		const seat = Number(params.get("seat"));
		const people = [...new Set((params.get("people") ?? "").split(",").map(Number))]
			.filter((one) => Number.isInteger(one) && one >= 0 && one < SEATS)
			.sort();
		if (!/^[0-9a-f]{32}$/.test(me) || !people.includes(seat)) return new Response("Who?", { status: 400 });
		let tag = await this.ctx.storage.get("tag");
		tag ??= { version, people, owners: {}, ready: {}, go: null, gone: {}, away: {}, startBy: 0, ends: 0 };
		if (tag.version !== version) return refuse("version");
		if (!tag.people.includes(seat) || (tag.owners[seat] && tag.owners[seat] !== me)) return refuse("taken");
		if (seat in tag.gone) return refuse("left");
		for (const socket of this.seated()) {
			if (socket.deserializeAttachment().seat !== seat) continue;
			// This may be a connection that died without a sound.
			socket.serializeAttachment({ isReplaced: true });
			socket.close(1000, "replaced");
		}
		tag.owners[seat] = me;
		delete tag.away[seat];
		tag.ends = Date.now() + OPEN_MINUTES * 60000;
		tag.startBy ||= Date.now() + START_SECONDS * 1000;
		await this.ctx.storage.put("tag", tag);
		const { 0: client, 1: server } = new WebSocketPair();
		this.ctx.acceptWebSocket(server);
		server.serializeAttachment({ isTag: true, seat, since: Date.now() });
		const tape = await this.getTagTape();
		say(server, { s: "tag", have: tape.inputs[seat].length });
		if (tag.go) {
			say(server, this.goWords(tag));
			const from = Math.max(0, Math.floor(Number(params.get("from")) || 0));
			for (const message of tape.messages(from)) server.send(message);
		}
		await this.setTagAlarm(tag);
		return new Response(null, { status: 101, webSocket: client });
	},

	seated() {
		return this.everybody().filter((socket) => socket.deserializeAttachment()?.isTag);
	},

	async getTagTape() {
		return (this.tape ??= await Tape.load(this.ctx.storage, SEATS));
	},

	goWords(tag) {
		return { s: "go", ...tag.go, people: tag.people, gone: tag.gone };
	},

	sayToSeats(words, but) {
		for (const socket of this.seated()) if (socket !== but) say(socket, words);
	},

	async tagMessage(socket, message) {
		const { seat, since } = socket.deserializeAttachment();
		const tag = await this.ctx.storage.get("tag");
		if (!tag || seat in tag.gone) return;
		if (typeof message !== "string") {
			if (!tag.go || new DataView(message).getUint8(0) !== seat) return;
			const tape = await this.getTagTape();
			if (!(await tape.add(message))) return;
			for (const other of this.seated()) {
				if (other === socket) continue;
				try {
					other.send(message);
				} catch {
					// Already gone.
				}
			}
			return;
		}
		let said;
		try {
			said = JSON.parse(message);
		} catch {
			return;
		}
		switch (said?.t) {
			case "ready":
				if (tag.go || tag.ready[seat]) return;
				tag.ready[seat] = { rtt: Math.min(2000, Date.now() - since), yard: said.yard === true };
				if (tag.people.every((one) => tag.ready[one] || one in tag.gone)) await this.startTag(tag);
				break;
			case "check":
				// The games compare notes, to notice when they drift apart.
				this.sayToSeats({ s: "check", frame: Number(said.frame), digest: Number(said.digest) }, socket);
				return;
			case "bye":
				socket.serializeAttachment({ isReplaced: true });
				socket.close(1000, "bye");
				await this.drop(tag, seat);
				break;
			default:
				return;
		}
		await this.ctx.storage.put("tag", tag);
		await this.setTagAlarm(tag);
	},

	// What is pressed counts a few frames later, enough to get from one player
	// through here to another.
	async startTag(tag) {
		const slowest = Object.values(tag.ready).map((one) => one.rtt).sort((a, b) => b - a);
		const way = ((slowest[0] ?? 100) + (slowest[1] ?? slowest[0] ?? 100)) / 2;
		const delay = Math.min(14, Math.max(4, Math.ceil(way / 16.7) + 2));
		const yard = Object.values(tag.ready).every((one) => one.yard);
		tag.go = { seed: Math.floor(Math.random() * 1000000), delay, yard };
		for (const seat of Object.keys(tag.gone)) tag.gone[seat] = delay;
		const tape = await this.getTagTape();
		await tape.begin(JSON.stringify({ delay }));
		this.sayToSeats(this.goWords(tag));
	},

	async drop(tag, seat) {
		if (seat in tag.gone) return;
		const tape = await this.getTagTape();
		tag.gone[seat] = tag.go ? tape.inputs[seat].length : 0;
		delete tag.away[seat];
		if (tag.go) {
			await tape.saveAll();
			this.sayToSeats({ s: "gone", seat: Number(seat), at: tag.gone[seat] });
		} else if (tag.people.every((one) => tag.ready[one] || one in tag.gone) && Object.keys(tag.ready).length) {
			await this.startTag(tag);
		}
	},

	// The connection broke. The seat stays free for a while.
	async tagLose(socket) {
		const about = socket.deserializeAttachment();
		if (about.isReplaced) return;
		socket.serializeAttachment({ isReplaced: true });
		const tag = await this.ctx.storage.get("tag");
		if (!tag || about.seat in tag.gone) return;
		tag.away[about.seat] = Date.now();
		if (this.tape) await this.tape.saveAll();
		await this.ctx.storage.put("tag", tag);
		await this.setTagAlarm(tag);
	},

	async setTagAlarm(tag) {
		const times = [tag.ends, ...Object.values(tag.away).map((since) => since + HOLD_SECONDS * 1000)];
		if (!tag.go && tag.startBy > Date.now()) times.push(tag.startBy);
		await this.ctx.storage.setAlarm(Math.max(Date.now() + 500, Math.min(...times)));
	},

	async tagAlarm(tag) {
		const now = Date.now();
		if (now >= tag.ends - 500 && this.seated().length === 0) {
			this.tape = undefined;
			await this.ctx.storage.deleteAll();
			return;
		}
		if (now >= tag.ends - 500) tag.ends = now + OPEN_MINUTES * 60000;
		for (const [seat, since] of Object.entries(tag.away)) {
			if (now - since >= HOLD_SECONDS * 1000 - 500) await this.drop(tag, Number(seat));
		}
		if (!tag.go && now >= tag.startBy - 500 && Object.keys(tag.ready).length) {
			for (const seat of tag.people) if (!tag.ready[seat]) await this.drop(tag, seat);
		}
		await this.ctx.storage.put("tag", tag);
		await this.setTagAlarm(tag);
	},
};
