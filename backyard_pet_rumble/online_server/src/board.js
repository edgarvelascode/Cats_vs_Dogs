// The leaderboard: who has won the most rounds online. A round counts once both
// players' games have told their room the same winner. See Room in index.js.
//
//   POST /board  { me }  -> { top: [{ name, rounds, isMe }], me: { place, name, rounds } }
//
// Every game has a secret key next to its public id, so nobody can play under
// somebody else's id. The ids themselves stay here.

import { DurableObject } from "cloudflare:workers";
import { isId, tidy } from "./talk.js";

const SHOWN = 50;
// Two friends can't push each other up all day.
const ROUNDS_A_DAY_EACH_OTHER = 20;
const DAY = 86400000;

export class Board extends DurableObject {
	constructor(ctx, env) {
		super(ctx, env);
		this.sql = ctx.storage.sql;
		this.sql.exec(`
			CREATE TABLE IF NOT EXISTS players (id TEXT PRIMARY KEY, key TEXT, name TEXT, rounds INTEGER DEFAULT 0, last INTEGER DEFAULT 0, hidden INTEGER DEFAULT 0);
			CREATE INDEX IF NOT EXISTS best ON players (hidden, rounds DESC, last);
			CREATE TABLE IF NOT EXISTS pairs (day INTEGER, two TEXT, rounds INTEGER, PRIMARY KEY (day, two));
		`);
	}

	// Each of the two is { id, key, name }.
	async won(winner, loser) {
		const now = Date.now();
		const day = Math.floor(now / DAY);
		if (winner.id === loser.id || !this.isReally(winner) || !this.isReally(loser)) return false;
		const two = [winner.id, loser.id].sort().join(" ");
		this.sql.exec("DELETE FROM pairs WHERE day < ?", day);
		const { rounds } = this.sql
			.exec("INSERT INTO pairs VALUES (?, ?, 1) ON CONFLICT DO UPDATE SET rounds = rounds + 1 RETURNING rounds", day, two)
			.one();
		if (rounds > ROUNDS_A_DAY_EACH_OTHER) return false;
		this.sql.exec("UPDATE players SET rounds = rounds + 1, last = ? WHERE id = ?", now, winner.id);
		return true;
	}

	// Takes the player down, or up to date. The first key that comes with an id
	// is the right one.
	isReally({ id, key, name }) {
		const known = this.sql.exec("SELECT key FROM players WHERE id = ?", id).toArray()[0];
		if (known && known.key !== key) return false;
		this.sql.exec("INSERT INTO players (id, key, name) VALUES (?, ?, ?) ON CONFLICT DO UPDATE SET name = excluded.name", id, key, name);
		return true;
	}

	// Takes a player off the list for good. Says no to somebody else's key.
	async forget(id, key) {
		const known = this.sql.exec("SELECT key FROM players WHERE id = ?", id).toArray()[0];
		if (!known) return true;
		if (known.key !== key) return false;
		this.sql.exec("DELETE FROM players WHERE id = ?", id);
		this.sql.exec("DELETE FROM pairs WHERE two LIKE ?", `%${id}%`);
		return true;
	}

	async hide(id, isHidden) {
		this.sql.exec("UPDATE players SET hidden = ? WHERE id = ?", isHidden ? 1 : 0, id);
	}

	// Whoever got to a number of rounds first stays ahead.
	async read(me) {
		const top = this.sql
			.exec("SELECT id, name, rounds FROM players WHERE hidden = 0 AND rounds > 0 ORDER BY rounds DESC, last LIMIT ?", SHOWN)
			.toArray()
			.map(({ id, name, rounds }) => ({ name, rounds, isMe: id === me }));
		const mine = this.sql.exec("SELECT name, rounds, last FROM players WHERE id = ? AND hidden = 0 AND rounds > 0", me).toArray()[0];
		if (!mine) return { top, me: null };
		const { ahead } = this.sql
			.exec(
				"SELECT COUNT(*) AS ahead FROM players WHERE hidden = 0 AND (rounds > ? OR (rounds = ? AND last < ?))",
				mine.rounds, mine.rounds, mine.last,
			)
			.one();
		return { top, me: { place: ahead + 1, name: mine.name, rounds: mine.rounds } };
	}
}

export const theBoard = (env) => env.BOARD.get(env.BOARD.idFromName("everybody"));

// What a game says about its player, or null when that can't be right.
export const player = (id, key, name) => (isId(id) && isId(key) ? { id, key, name: tidy(name, 12) } : null);

export const board = async (request, env) => {
	if (request.method !== "POST") return Response.json({ error: "how" }, { status: 405 });
	const text = await request.text();
	let me;
	try {
		me = text.length < 256 ? JSON.parse(text)?.me : null;
	} catch {
		// Then it's nobody in particular.
	}
	return Response.json(await theBoard(env).read(isId(me) ? me : ""));
};
