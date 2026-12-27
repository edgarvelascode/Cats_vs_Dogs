// A Friends cup over the internet, for 2 to 8 people. The computer fills up the
// empty places. The room knows who plays whom and who won. There is one fight
// at a time, and everybody else watches it. The fights themselves happen in
// rooms, also those against the computer. See Room and tape.js.
//
//   /cup/12345?v=1.9.0&me=...&host=1    opens the cup, or comes back to it
//   /cup/12345?v=1.9.0&me=...           joins it, or comes back to it
//
// After every change, everybody gets the whole cup.

import { DurableObject } from "cloudflare:workers";
import { ALIVE, isId, refuse, say, tidy } from "./talk.js";

const MOST_PEOPLE = 8;
const MOST_CONNECTIONS = 12;
const MAX_MESSAGE = 1024;
const MAX_MESSAGES = 400;
const OPEN_MINUTES = 60;
// Somebody who is out of the game for this long gives up a fight.
const AWAY_SECONDS = 60;
// Somebody who was away already gets this long once it's their turn.
const CALL_SECONDS = 30;
// No fight goes on for longer than this.
const FIGHT_MINUTES = 12;
// Games before this version have all the fights of a round at once, and those
// against the computer without a room.
const ONE_BY_ONE = [1, 13];
// Computers sit down last, so that people meet as late as possible.
const SEATS = { 4: [0, 2, 1, 3], 8: [0, 4, 2, 6, 1, 5, 3, 7] };

const shuffled = (list) => {
	const result = [...list];
	for (let i = result.length - 1; i > 0; i--) {
		const at = Math.floor(Math.random() * (i + 1));
		[result[i], result[at]] = [result[at], result[i]];
	}
	return result;
};

const isOneByOne = (version) => {
	const [major, minor] = String(version).split(".").map(Number);
	return major > ONE_BY_ONE[0] || (major === ONE_BY_ONE[0] && minor >= ONE_BY_ONE[1]);
};

export class Cup extends DurableObject {
	constructor(ctx, env) {
		super(ctx, env);
		ctx.setWebSocketAutoResponse(new WebSocketRequestResponsePair(ALIVE, ALIVE));
	}

	async fetch(request) {
		const params = new URL(request.url).searchParams;
		const version = params.get("v");
		const me = params.get("me") ?? "";
		if (!/^[0-9a-f]{32}$/.test(me)) return new Response("Who?", { status: 400 });
		let cup = await this.ctx.storage.get("cup");
		if (params.get("host")) {
			if (cup && cup.people[0].me !== me) return refuse("taken");
			cup ??= { version, phase: "lobby", level: 1, teams: 0, people: [], entrants: [], rounds: [], fights: {}, ends: 0 };
		}
		if (!cup) return refuse("no_room");
		if (cup.version !== version) return refuse("version");
		let index = cup.people.findIndex((person) => person.me === me);
		if (index >= 0 && cup.people[index].hasLeft) return refuse("left");
		if (index < 0) {
			if (cup.phase !== "lobby") return refuse("started");
			if (cup.people.length >= MOST_PEOPLE) return refuse("full");
			index = cup.people.length;
			cup.people.push({ me, name: "", pet: "", look: [0, 0], team: 0, awaySince: 0, hasLeft: false });
			if (cup.teams) this.seat(cup, index);
		}
		for (const socket of this.sockets()) {
			if (this.who(socket) !== me) continue;
			// This may be a connection that died without a sound.
			socket.serializeAttachment({ isReplaced: true });
			socket.close(1000, "replaced");
		}
		if (this.sockets().length >= MOST_CONNECTIONS) return refuse("full");
		const { 0: client, 1: server } = new WebSocketPair();
		this.ctx.acceptWebSocket(server);
		server.serializeAttachment({ me, messages: 0 });
		cup.people[index].awaySince = 0;
		cup.ends = Date.now() + OPEN_MINUTES * 60000;
		await this.keep(cup);
		return new Response(null, { status: 101, webSocket: client });
	}

	// Whether a fight of this cup takes place there. Friends may talk, see voice.js.
	async hasRoom(room) {
		const cup = await this.ctx.storage.get("cup");
		return Object.values(cup?.fights ?? {}).some((fight) => fight.room && fight.room === room);
	}

	who(socket) {
		return socket.deserializeAttachment()?.me;
	}

	sockets() {
		return this.ctx
			.getWebSockets()
			.filter((socket) => socket.readyState === WebSocket.OPEN && !socket.deserializeAttachment()?.isReplaced);
	}

	async webSocketMessage(socket, message) {
		const about = socket.deserializeAttachment();
		if (about?.isReplaced) return;
		about.messages++;
		socket.serializeAttachment(about);
		if (typeof message !== "string" || message.length > MAX_MESSAGE || about.messages > MAX_MESSAGES) {
			socket.close(1008, "too much");
			return;
		}
		let said;
		try {
			said = JSON.parse(message);
		} catch {
			return;
		}
		const cup = await this.ctx.storage.get("cup");
		const index = cup?.people.findIndex((person) => person.me === about.me) ?? -1;
		if (index < 0) return;
		const isHost = index === 0;
		switch (said?.t) {
			case "me":
				this.introduce(cup.people[index], said, cup.phase === "lobby");
				break;
			case "level":
				if (!isHost || cup.phase !== "lobby") return;
				cup.level = Math.min(2, Math.max(0, Math.floor(Number(said.level)) || 0));
				break;
			case "teams":
				if (!isHost || cup.phase !== "lobby") return;
				cup.teams = [0, 2, 4].includes(said.n) ? said.n : 0;
				if (cup.teams) cup.people.forEach((_, i) => this.seat(cup, i));
				break;
			case "move":
				// Over to the next team with a free place.
				if (!cup.teams || cup.phase !== "lobby") return;
				for (let step = 1; step < cup.teams; step++) {
					const team = (cup.people[index].team + step) % cup.teams;
					if (cup.people.filter((person) => person.team === team).length < 2) {
						cup.people[index].team = team;
						break;
					}
				}
				break;
			case "start":
				if (!isHost || cup.phase !== "lobby" || !this.start(cup, said)) return;
				break;
			case "won":
				if (!this.settle(cup, index, said)) return;
				break;
			case "again":
				if (!isHost || cup.phase !== "done") return;
				Object.assign(cup, { phase: "lobby", entrants: [], rounds: [], fights: {} });
				cup.people = cup.people.filter((person) => !person.hasLeft);
				break;
			case "bye":
				await this.leave(cup, index, socket);
				return;
			default:
				return;
		}
		await this.keep(cup);
	}

	introduce(person, said, isEarly) {
		person.name = tidy(said.name, 12);
		if (isId(said.id)) person.id = said.id;
		if (!isEarly) return;
		person.pet = tidy(said.pet, 16);
		const look = Array.isArray(said.look) ? said.look : [];
		person.look = [0, 1].map((i) => Math.min(999, Math.max(0, Math.floor(Number(look[i])) || 0)));
	}

	// Puts somebody into the first team with a free place, among those before
	// them. More people than two teams hold make it four.
	seat(cup, index) {
		if (index >= 4) cup.teams = 4;
		const others = cup.people.slice(0, index);
		let team = 0;
		while (others.filter((person) => person.team === team).length >= 2) team++;
		cup.people[index].team = team;
	}

	// Two pets to a team. The computer fills the empty places.
	startTeams(cup, bots) {
		const spare = [...bots];
		const teams = [...Array(cup.teams).keys()].map((team) => {
			const two = cup.people
				.map((person, index) => ({ person: index, pet: person.pet, look: person.look, team: person.team }))
				.filter((one) => one.pet && one.team === team)
				.map(({ person, pet, look }) => ({ person, pet, look }));
			while (two.length < 2 && spare.length) two.push({ person: -1, pet: spare.shift(), look: [0, 0] });
			return two;
		});
		if (teams.some((two) => two.length < 2) || !cup.people.some((person) => person.pet)) return false;
		const isBot = (two) => two.every((one) => one.person < 0);
		const everybody = [...shuffled(teams.filter((two) => !isBot(two))), ...teams.filter(isBot)].map(([first, partner]) => ({
			...first,
			partner,
		}));
		cup.entrants = [];
		(cup.teams === 4 ? SEATS[4] : [0, 1]).forEach((seat, i) => (cup.entrants[seat] = everybody[i]));
		this.begin(cup);
		return true;
	}

	begin(cup) {
		cup.rounds = [cup.entrants.map((_, i) => i)];
		for (let left = cup.entrants.length / 2; left >= 1; left /= 2) cup.rounds.push(Array(left).fill(-1));
		cup.fights = {};
		cup.phase = "on";
	}

	// The people who play for this entrant.
	membersOf(cup, entrant) {
		const { person, partner } = cup.entrants[entrant];
		return [person, partner?.person ?? -1].filter((one) => one >= 0).map((one) => cup.people[one]);
	}

	// `bots` are the pets that the computer may play.
	start(cup, said) {
		const people = cup.people.map((person, index) => ({ person, index })).filter(({ person }) => person.pet);
		const size = people.length > 4 || said.size === 8 ? 8 : 4;
		const bots = Array.isArray(said.bots) ? said.bots.map((pet) => tidy(pet, 16)).filter(Boolean) : [];
		if (cup.teams) return this.startTeams(cup, bots);
		if (people.length < 1 || people.length + bots.length < size) return false;
		const everybody = [
			...shuffled(people).map(({ person, index }) => ({ person: index, pet: person.pet, look: person.look })),
			...bots.map((pet) => ({ person: -1, pet, look: [0, 0] })),
		];
		cup.entrants = [];
		SEATS[size].forEach((seat, i) => (cup.entrants[seat] = everybody[i]));
		this.begin(cup);
		return true;
	}

	// The two in a fight, as numbers of entrants, or nothing if that isn't clear.
	pair(cup, round, at) {
		const two = cup.rounds[round]?.slice(at * 2, at * 2 + 2) ?? [];
		return two.length === 2 && !two.includes(-1) ? two : null;
	}

	// The game of either player tells how a fight went. `side` is 0 or 1.
	settle(cup, index, said) {
		const [round, at, side] = [said.round, said.at, said.side].map(Number);
		if (cup.phase !== "on" || cup.rounds[round + 1]?.[at] !== -1 || ![0, 1].includes(side)) return false;
		if (isOneByOne(cup.version) && cup.now !== `${round}-${at}`) return false;
		const two = this.pair(cup, round, at);
		if (!two?.some((entrant) => this.membersOf(cup, entrant).includes(cup.people[index]))) return false;
		cup.rounds[round + 1][at] = two[side];
		return true;
	}

	// Whatever can be decided without a fight, and a room for the next fight.
	goOn(cup) {
		cup.now = "";
		if (cup.phase !== "on") return;
		const now = Date.now();
		const takesTurns = isOneByOne(cup.version);
		for (let round = 0; round + 1 < cup.rounds.length; round++) {
			for (let at = 0; at < cup.rounds[round + 1].length; at++) {
				if (cup.rounds[round + 1][at] !== -1) continue;
				const two = this.pair(cup, round, at);
				if (!two) continue;
				// The people of both sides. A side without any is the computer's.
				const sides = two.map((entrant) => this.membersOf(cup, entrant));
				const isBot = sides.map((people) => people.length === 0);
				const key = `${round}-${at}`;
				const hasLeft = sides.map((people) => people.every((person) => person.hasLeft));
				// Everybody else waits for their turn. There is no hurry for them to
				// be here, and nothing to see when two computers meet.
				if (takesTurns && cup.now && !(hasLeft[0] && hasLeft[1])) continue;
				const called = takesTurns ? (cup.fights[key]?.since ?? now) : 0;
				const isOut = sides.map((people) =>
					people.every(
						(person) =>
							person.hasLeft ||
							(person.awaySince > 0 && now - person.awaySince >= AWAY_SECONDS * 1000 && now - called >= CALL_SECONDS * 1000),
					),
				);
				const fight = (cup.fights[key] ??= {
					room: takesTurns || (!isBot[0] && !isBot[1]) ? "m" + crypto.randomUUID().replaceAll("-", "").slice(0, 16) : "",
					since: now,
				});
				const isLate = now - fight.since > FIGHT_MINUTES * 60000;
				// A computer gets a walkover against somebody who is gone. Two
				// computers toss a coin, and so do two who never finish.
				if (isBot[0] !== isBot[1]) {
					if (isLate || (isOut[0] && isOut[1])) cup.rounds[round + 1][at] = two[isBot[0] ? 0 : 1];
				} else if (isOut[0] && isOut[1]) cup.rounds[round + 1][at] = two[Math.random() < 0.5 ? 0 : 1];
				else if (isOut[0] || isOut[1]) cup.rounds[round + 1][at] = two[isOut[0] ? 1 : 0];
				else if (isLate) cup.rounds[round + 1][at] = two[Math.random() < 0.5 ? 0 : 1];
				if (cup.rounds[round + 1][at] === -1) cup.now = key;
			}
		}
		if (cup.rounds.at(-1)[0] !== -1) cup.phase = "done";
	}

	async keep(cup) {
		this.goOn(cup);
		await this.ctx.storage.put("cup", cup);
		for (const socket of this.sockets()) {
			say(socket, {
				s: "cup",
				phase: cup.phase,
				level: cup.level,
				teams: cup.teams ?? 0,
				you: cup.people.findIndex((person) => person.me === this.who(socket)),
				// Nobody gets to see what lets somebody else back in.
				people: cup.people.map(({ name, id, pet, look, team, awaySince, hasLeft }) => ({
					name, id, pet, look, team, here: awaySince === 0 && !hasLeft, hasLeft,
				})),
				entrants: cup.entrants,
				rounds: cup.rounds,
				now: cup.now,
				rooms: Object.fromEntries(Object.entries(cup.fights).map(([key, fight]) => [key, fight.room])),
			});
		}
		const isWaiting = cup.phase === "on" && cup.people.some((person) => person.awaySince > 0 && !person.hasLeft);
		const next = isWaiting ? 10000 : cup.phase === "on" ? 60000 : cup.ends - Date.now();
		await this.ctx.storage.setAlarm(Date.now() + Math.max(1000, Math.min(next, cup.ends - Date.now())));
	}

	async leave(cup, index, socket) {
		socket.serializeAttachment({ isReplaced: true });
		socket.close(1000, "bye");
		if (cup.phase === "lobby") {
			if (index === 0) return this.close("closed");
			cup.people.splice(index, 1);
		} else {
			cup.people[index].hasLeft = true;
			if (cup.people.every((person) => person.hasLeft)) return this.close("closed");
			if (cup.phase === "done" && index === 0) return this.close("closed");
		}
		await this.keep(cup);
	}

	async close(reason) {
		for (const socket of this.sockets()) {
			say(socket, { s: reason });
			socket.close(1000, reason);
		}
		await this.ctx.storage.deleteAll();
	}

	async webSocketClose(socket) {
		await this.lose(socket);
	}

	async webSocketError(socket) {
		await this.lose(socket);
	}

	// The connection broke, or the player is in another app. The place stays.
	async lose(socket) {
		const about = socket.deserializeAttachment();
		if (about?.isReplaced) return;
		socket.serializeAttachment({ isReplaced: true });
		const cup = await this.ctx.storage.get("cup");
		const person = cup?.people.find((one) => one.me === about?.me);
		if (!person) return;
		person.awaySince = Date.now();
		await this.keep(cup);
	}

	async alarm() {
		const cup = await this.ctx.storage.get("cup");
		if (!cup) return;
		if (Date.now() >= cup.ends - 1000 && (cup.phase !== "on" || this.sockets().length === 0)) return this.close("timeout");
		if (Date.now() >= cup.ends - 1000) cup.ends = Date.now() + OPEN_MINUTES * 60000;
		await this.keep(cup);
	}
}
