// What players report about each other, and who may not play online for a
// while. The page at /reports shows it to whoever has the key.
//
//   POST /report   { by, about, name, why }   from the game
//   GET  /reports                             the page
//   POST /reports  { key, ban, unban }        what the page asks for

import { DurableObject } from "cloudflare:workers";
import { theBoard } from "./board.js";
import { isId, tidy } from "./talk.js";

const REASONS = ["name", "unfair", "voice"];
const MOST_REPORTS = 500;
const REPORTS_A_DAY = 10;
const DAY = 86400000;
// The key itself is nowhere in the code. This is its SHA-256.
const KEY_HASH = "ceb18d14daccd9deca517c032a88af45b6367fd6bed89e259fbd55c46d7809fe";

const hash = async (text) =>
	[...new Uint8Array(await crypto.subtle.digest("SHA-256", new TextEncoder().encode(text)))]
		.map((byte) => byte.toString(16).padStart(2, "0"))
		.join("");

export class Reports extends DurableObject {
	async isBanned(id) {
		return (await this.ctx.storage.get(`ban ${id}`)) !== undefined;
	}

	// One report per person, player and reason. A new one replaces the old one.
	async add({ by, about, name, why }) {
		const all = await this.ctx.storage.list({ prefix: "report " });
		const key = `report ${about} ${by} ${why}`;
		const today = [...all.values()].filter((report) => report.by === by && Date.now() - report.when < DAY);
		if (!all.has(key) && (all.size >= MOST_REPORTS || today.length >= REPORTS_A_DAY)) return false;
		await this.ctx.storage.put(key, { by, about, name, why, when: Date.now() });
		return true;
	}

	async ban(id, name) {
		await this.ctx.storage.put(`ban ${id}`, { name, when: Date.now() });
	}

	// Also throws the reports about this player away.
	async clear(id) {
		await this.ctx.storage.delete(`ban ${id}`);
		const all = await this.ctx.storage.list({ prefix: `report ${id} ` });
		for (const key of all.keys()) await this.ctx.storage.delete(key);
	}

	// Forgets who wrote a report by dropping it. What others say about them stays.
	async forgetWriter(id) {
		const all = await this.ctx.storage.list({ prefix: "report " });
		for (const [key, { by }] of all) if (by === id) await this.ctx.storage.delete(key);
	}

	async everything() {
		const players = {};
		const about = (id) => (players[id] ??= { id, names: [], name: 0, unfair: 0, voice: 0, last: 0, isBanned: false });
		for (const report of (await this.ctx.storage.list({ prefix: "report " })).values()) {
			const player = about(report.about);
			if (!player.names.includes(report.name)) player.names.push(report.name);
			player[report.why]++;
			player.last = Math.max(player.last, report.when);
		}
		for (const [key, { name, when }] of await this.ctx.storage.list({ prefix: "ban " })) {
			const player = about(key.slice(4));
			player.isBanned = true;
			if (!player.names.length) player.names.push(name);
			player.last ||= when;
		}
		return Object.values(players).sort((a, b) => b.last - a.last);
	}
}

export const theReports = (env) => env.REPORTS.get(env.REPORTS.idFromName("everybody"));

export const isBanned = async (env, id) => isId(id) && (await theReports(env).isBanned(id));

const read = async (request) => {
	const text = await request.text();
	try {
		return text.length < 2048 ? JSON.parse(text) : null;
	} catch {
		return null;
	}
};

export const report = async (request, env) => {
	const said = request.method === "POST" ? await read(request) : null;
	if (!isId(said?.by) || !isId(said.about) || said.by === said.about || !REASONS.includes(said.why)) {
		return Response.json({ error: "what" }, { status: 400 });
	}
	const { by, about, why } = said;
	const isNew = await theReports(env).add({ by, about, why, name: tidy(said.name, 12) });
	return Response.json(isNew ? {} : { error: "slow" }, { status: isNew ? 200 : 429 });
};

export const reports = async (request, env) => {
	if (request.method !== "POST") return new Response(PAGE, { headers: { "Content-Type": "text/html; charset=utf-8" } });
	const said = await read(request);
	if ((await hash(String(said?.key))) !== KEY_HASH) return Response.json({ error: "key" }, { status: 403 });
	// Whoever is banned is off the leaderboard, too.
	if (isId(said.ban)) {
		await theReports(env).ban(said.ban, tidy(said.name, 12));
		await theBoard(env).hide(said.ban, true);
	}
	if (isId(said.unban)) {
		await theReports(env).clear(said.unban);
		await theBoard(env).hide(said.unban, false);
	}
	return Response.json(await theReports(env).everything());
};

// The key is behind the # in the address, which browsers keep to themselves.
const PAGE = `<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="robots" content="noindex">
<meta name="referrer" content="no-referrer">
<title>Reported players</title>
<style>
body { margin: 0 auto; max-width: 40rem; padding: 1.5rem; font: 1.05rem/1.5 system-ui, sans-serif; color: #2b2230; background: #fff6e3; }
h1 { margin-top: 0; }
article { display: flex; flex-wrap: wrap; gap: .5rem 1rem; align-items: center; padding: 1rem 0; border-top: 2px solid #2b223033; }
div { flex: 1 1 14rem; }
strong { font-size: 1.25rem; }
button { font: inherit; font-weight: 700; padding: .6em 1em; border: 3px solid #2b2230; border-radius: 12px; background: #f6b52c; }
button.ban { color: #fff; background: #c43d3a; }
</style>
</head>
<body>
<h1>Reported players</h1>
<p id="note">Loading...</p>
<main id="list"></main>
<script>
const note = document.getElementById("note"), list = document.getElementById("list");
const ask = async (more) => {
	const reply = await fetch("/reports", { method: "POST", body: JSON.stringify({ key: location.hash.slice(1), ...more }) });
	if (!reply.ok) { note.textContent = "This link doesn't have the right key."; return; }
	const players = await reply.json();
	note.textContent = players.length ? "A banned player can't fight online until you lift the ban." : "Nobody has been reported.";
	list.replaceChildren(...players.map((player) => {
		const row = document.createElement("article"), about = document.createElement("div"), name = document.createElement("strong");
		name.textContent = player.names.join(", ") || "No name";
		about.append(name, document.createElement("br"), player.name + " about the name, " + player.unfair + " about unfair play, " + player.voice + " about what they said" + (player.isBanned ? ". Banned." : "."));
		row.append(about);
		const add = (text, what, kind) => {
			const button = document.createElement("button");
			button.textContent = text;
			button.className = kind;
			button.onclick = () => ask(what);
			row.append(button);
		};
		if (!player.isBanned) add("Ban", { ban: player.id, name: player.names[0] }, "ban");
		add(player.isBanned ? "Lift the ban" : "It's fine", { unban: player.id }, "");
		return row;
	}));
};
ask({});
</script>
</body>
</html>
`;
