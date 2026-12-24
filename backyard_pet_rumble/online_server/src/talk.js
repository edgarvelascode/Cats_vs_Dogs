// Small things that every kind of room needs.

// Sent by a waiting game now and then, and answered without waking anybody.
export const ALIVE = '"alive"';

export const say = (socket, message) => {
	try {
		socket.send(JSON.stringify(message));
	} catch {
		// Already gone.
	}
};

// A refusal has to travel over a socket, or the game couldn't read it.
export const refuse = (reason) => {
	const { 0: client, 1: server } = new WebSocketPair();
	server.accept();
	say(server, { s: reason });
	server.close(1000, reason);
	return new Response(null, { status: 101, webSocket: client });
};

// Players are told apart by a random id that their game made up.
export const isId = (id) => typeof id === "string" && /^[0-9a-f]{16}$/.test(id);

export const tidy = (text, most) =>
	String(text ?? "")
		.replace(/[^\p{Script=Latin}0-9 _.'-]/gu, "")
		.slice(0, most);
