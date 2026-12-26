// What the people on the sidelines of a fight get to see: a note on who fights
// whom, and every button pressed so far. Their games work out the rest. Whoever
// comes late or comes back gets it from the start.
//
// Buttons travel as [side, 0, first frame (4 bytes), 2 bytes for every frame].

// Frames that are stored together, and how many fit into one message.
const PAGE = 1000;
const MOST = 400;
// No fight is longer than this many frames.
const LIMIT = 60 * 60 * 15;
// Messages with buttons that may come before the note on who fights whom.
const EARLY = 60;

export class Tape {
	constructor(storage, sides = 2) {
		this.storage = storage;
		this.sides = [...Array(sides).keys()];
		this.show = "";
		this.inputs = this.sides.map(() => []);
		this.early = [];
	}

	static async load(storage, sides = 2) {
		const tape = new Tape(storage, sides);
		tape.show = (await storage.get("show")) ?? "";
		tape.wait();
		for (const side of tape.sides) {
			const pages = await storage.list({ prefix: `tape-${side}-` });
			if (pages.size === 0) continue;
			tape.inputs[side] = [];
			for (const page of pages.values()) for (const input of page) tape.inputs[side].push(input);
		}
		return tape;
	}

	// What is pressed counts a few frames later, and nobody sends the frames
	// before that. The watching games know this too.
	wait() {
		let delay = 0;
		try {
			delay = Math.min(20, Math.max(0, Math.floor(Number(JSON.parse(this.show).delay)) || 0));
		} catch {
			// No fight yet.
		}
		this.inputs = this.sides.map(() => Array(delay).fill(1));
	}

	async begin(show) {
		if (this.show) return;
		this.show = show;
		this.wait();
		await this.storage.put("show", show);
	}

	// The guest's game may start before the host has told who fights whom.
	keep(message) {
		if (this.early.length < EARLY) this.early.push(message);
	}

	// Takes a message with buttons, starting with the side. Says whether there
	// was anything new in it.
	async add(message) {
		const view = new DataView(message);
		const side = view.byteLength > 6 ? view.getUint8(0) : -1;
		if (!this.sides.includes(side) || view.getUint8(1) !== 0) return false;
		const list = this.inputs[side];
		const from = view.getUint32(2, true);
		const before = list.length;
		if (from > before || before > LIMIT) return false;
		for (let i = before - from; 7 + i * 2 < view.byteLength; i++) list.push(view.getUint16(6 + i * 2, true));
		for (let page = Math.floor(before / PAGE); page < Math.floor(list.length / PAGE); page++) await this.save(side, page);
		return list.length > before;
	}

	async save(side, page) {
		const name = `tape-${side}-${String(page).padStart(3, "0")}`;
		await this.storage.put(name, this.inputs[side].slice(page * PAGE, (page + 1) * PAGE));
	}

	// Call when it may get quiet, because a quiet room can lose its memory.
	async saveAll() {
		for (const side of this.sides) await this.save(side, Math.floor(this.inputs[side].length / PAGE));
	}

	// How many frames are known of both sides.
	get length() {
		return Math.min(...this.inputs.map((list) => list.length));
	}

	// Everything after the first `from` frames, as messages.
	*messages(from) {
		for (const side of this.sides) {
			for (let start = from; start < this.inputs[side].length; start += MOST) {
				const some = this.inputs[side].slice(start, start + MOST);
				const view = new DataView(new ArrayBuffer(6 + some.length * 2));
				view.setUint8(0, side);
				view.setUint32(2, start, true);
				some.forEach((input, i) => view.setUint16(6 + i * 2, input, true));
				yield view.buffer;
			}
		}
	}
}
