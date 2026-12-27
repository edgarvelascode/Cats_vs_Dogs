// Keeps a copy of somebody's progress under a code, for a new phone. Whoever
// has the code has the progress, so codes are long and guessing is slow.
//
//   POST /backup  { do: "new", data }              -> { code, rev }
//   POST /backup  { do: "save", code, rev, data }  -> { rev }
//   POST /backup  { do: "take", code }             -> { rev, data }
//
// Every copy has a number that changes when another phone takes it. The old
// phone can then no longer save over it.

import { DurableObject } from "cloudflare:workers";

const LETTERS = "ABCDEFGHJKMNPQRSTUVWXYZ23456789";
const LENGTH = 12;
const MAX_SIZE = 64 * 1024;
const KEEP_DAYS = 400;
const TRIES_AN_HOUR = 60;
const HOUR = 3600000;

const answer = (body, status = 200) => Response.json(body, { status });

export class Backup extends DurableObject {
	async count() {
		const seen = (await this.ctx.storage.get("tries")) ?? 0;
		if (seen === 0) await this.ctx.storage.setAlarm(Date.now() + HOUR);
		await this.ctx.storage.put("tries", seen + 1);
		return seen < TRIES_AN_HOUR;
	}

	async create(data) {
		if (await this.ctx.storage.get("copy")) return null;
		return this.keep({ rev: 1, data });
	}

	async save(rev, data) {
		const copy = await this.ctx.storage.get("copy");
		if (!copy) return { error: "unknown" };
		if (copy.rev !== rev) return { error: "moved" };
		return this.keep({ rev, data });
	}

	async take() {
		const copy = await this.ctx.storage.get("copy");
		if (!copy) return { error: "unknown" };
		await this.keep({ ...copy, rev: copy.rev + 1 });
		return { rev: copy.rev + 1, data: copy.data };
	}

	async remove() {
		await this.ctx.storage.deleteAll();
		await this.ctx.storage.deleteAlarm();
	}

	async keep(copy) {
		await this.ctx.storage.put("copy", copy);
		await this.ctx.storage.setAlarm(Date.now() + KEEP_DAYS * 24 * HOUR);
		return { rev: copy.rev };
	}

	async alarm() {
		await this.ctx.storage.deleteAll();
	}
}

export const theBackup = (env, name) => env.BACKUPS.get(env.BACKUPS.idFromName(name));

export const backup = async (request, env) => {
	if (request.method !== "POST") return answer({ error: "how" }, 405);
	const text = await request.text();
	if (text.length > MAX_SIZE) return answer({ error: "size" }, 413);
	let said;
	try {
		said = JSON.parse(text);
	} catch {
		return answer({ error: "what" }, 400);
	}
	const find = (name) => theBackup(env, name);
	const from = request.headers.get("CF-Connecting-IP") ?? "nobody";
	if (!(await find(`from ${from}`).count())) return answer({ error: "slow" }, 429);
	const hasData = said?.data !== null && typeof said?.data === "object";
	if (said?.do === "new" && hasData) {
		for (let i = 0; i < 5; i++) {
			// 31 letters and digits don't fit evenly into a byte, so some are skipped.
			let code = "";
			while (code.length < LENGTH) {
				for (const byte of crypto.getRandomValues(new Uint8Array(24))) {
					if (byte < 248 && code.length < LENGTH) code += LETTERS[byte % 31];
				}
			}
			const made = await find(`code ${code}`).create(said.data);
			if (made) return answer({ code, ...made });
		}
		return answer({ error: "slow" }, 503);
	}
	const code = String(said?.code ?? "");
	if (code.length !== LENGTH || [...code].some((letter) => !LETTERS.includes(letter))) return answer({ error: "unknown" }, 404);
	const result =
		said.do === "save" && hasData ? await find(`code ${code}`).save(Number(said.rev), said.data)
		: said.do === "take" ? await find(`code ${code}`).take()
		: { error: "what" };
	return answer(result, result.error ? { unknown: 404, moved: 409 }[result.error] ?? 400 : 200);
};
