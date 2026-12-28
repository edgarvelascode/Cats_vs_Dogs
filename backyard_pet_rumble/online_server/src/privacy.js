// What the game keeps about a player, in plain words, and how to get rid of it.
// Google Play wants both as pages that anybody can open.
//
//   GET  /privacy                      the privacy policy, English and Spanish
//   GET  /delete                       how to have everything deleted
//   POST /forget { me, proof, code }   what the game's own button asks for
//
// If this changes, or anything about what the server stores, change the other,
// the date below and the Data safety form in the Play Console.

import { theBoard } from "./board.js";
import { theBackup } from "./backup.js";
import { theReports } from "./reports.js";
import { isId } from "./talk.js";

const CHANGED = ["December 27, 2026", "27 de diciembre de 2026"];

export const forget = async (request, env) => {
	if (request.method !== "POST") return Response.json({ error: "how" }, { status: 405 });
	const text = await request.text();
	let said;
	try {
		said = text.length < 512 ? JSON.parse(text) : null;
	} catch {
		// Answered below.
	}
	if (!isId(said?.me) || !isId(said.proof)) return Response.json({ error: "what" }, { status: 400 });
	// Somebody could try out backup codes here, too.
	const from = request.headers.get("CF-Connecting-IP") ?? "nobody";
	if (!(await theBackup(env, `from ${from}`).count())) return Response.json({ error: "slow" }, { status: 429 });
	// Only the game that made the id up knows the proof.
	if (!(await theBoard(env).forget(said.me, said.proof))) return Response.json({ error: "key" }, { status: 403 });
	await theReports(env).forgetWriter(said.me);
	if (/^[A-Z0-9]{12}$/.test(said.code ?? "")) await theBackup(env, `code ${said.code}`).remove();
	return Response.json({});
};

const escape = (text) => text.replace(/[&<>"]/g, (sign) => `&#${sign.charCodeAt(0)};`);

const page = (title, body) => `<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>${title}</title>
<style>
body { margin: 0 auto; max-width: 42rem; padding: 1.5rem; font: 1.05rem/1.6 system-ui, sans-serif; color: #2b2230; background: #fff6e3; }
h1 { line-height: 1.2; }
h2 { margin: 2rem 0 .5rem; font-size: 1.2rem; }
hr { margin: 3rem 0; border: 0; border-top: 3px solid #2b2230; }
a { color: #a32b28; }
li { margin: .4rem 0; }
</style>
</head>
<body>
${body}
</body>
</html>
`;

// The address is a setting of the server, because this repository is public.
const mail = (env) => (env.CONTACT ? `<a href="mailto:${escape(env.CONTACT)}">${escape(env.CONTACT)}</a>` : null);

export const privacy = (env) =>
	page(
		"Privacy policy: Backyard Pet Rumble",
		`<p><a href="#es">Español</a></p>
<main>
<h1>Backyard Pet Rumble: privacy policy</h1>
<p>Last changed on ${CHANGED[0]}. This covers the game on Android, iPhone, Windows and in the browser.</p>
<p><strong>In short:</strong> you can play without an account. There are no ads, no trackers and no purchases. We never ask for your real name, email, phone number, location, contacts or photos. Only what you do online reaches our server, and you can delete it.</p>
<h2>What stays on your device</h2>
<p>Your wins, outfits, settings, blocked players and record against others. It leaves your device only if you make a backup code.</p>
<h2>What our server stores when you play online</h2>
<ul>
<li><strong>A username you make up.</strong> The players you meet and the leaderboard show it, so please don't use your real name.</li>
<li><strong>A random ID and a random key</strong> that the game makes up. They tell players with the same name apart. They don't come from your phone and aren't used for anything else.</li>
<li><strong>The rounds you have won online</strong> and when you won the last one, for the leaderboard.</li>
<li><strong>Reports.</strong> If you report a player, or somebody reports you, we store both random IDs, the reported name, the reason and the date. Whoever is banned stays on a list with the random ID and name.</li>
<li><strong>Your backup,</strong> only if you make a backup code. It is a copy of your progress, with your username and the names of players you have met.</li>
</ul>
<h2>What only passes through</h2>
<p>During an online fight, the server passes on your username, random ID, pet, outfit, button presses and emotes. For a fight in a Friends cup it keeps the button presses for a short time, so that others in the cup can watch. There is no written chat: players can only send emotes from a fixed list.</p>
<p>Like every internet service, the server sees your IP address while you are connected. We count tries per address for one hour, so that nobody can guess backup codes. We don't save the address with your other data. When two friends play, the server also compares their addresses, to leave voice off if they seem to be in the same place. It forgets them when the connection ends. We don't work out where you are.</p>
<h2>Voice chat</h2>
<p>Friends who play with a room code or in a Friends cup can talk to each other. Players matched by Find a rival can't. Voice is off until both friends have agreed to its rules and turned it on. Only then does the game ask for the microphone. You can mute it, turn it off or say no, and play on without it.</p>
<p>While both have voice on, your voice goes live to your friend through a service called <a href="https://livekit.com/legal/privacy-policy">LiveKit</a>, which also sees your IP address. We don't record it, listen to it, store it or turn it into text. If you report what somebody said, we only learn that it was about voice, not the words.</p>
<h2>Who else gets it</h2>
<p>We don't sell your data or share it for ads. The server runs at <a href="https://www.cloudflare.com/privacypolicy/">Cloudflare</a>, which handles the data for us, and LiveKit passes on the sound of voice chat for us. If you install the game from Google Play, Google may send us crash reports without your name, depending on your phone's settings. All connections of the published game are encrypted.</p>
<h2>How long we keep it</h2>
<ul>
<li>Username, random ID and wins: until you delete them.</li>
<li>Backup: until you delete it, or 400 days after the game last saved to it.</li>
<li>Online rooms and cups: until they are over, usually within an hour or two.</li>
<li>Your voice: not at all.</li>
<li>Reports about you and bans: as long as we need them to keep online play fair. They stay when you delete your data, or a ban would mean nothing.</li>
</ul>
<h2>How to delete your data</h2>
<p>In the game, open Settings, then Privacy, then "Delete my online data". It works right away. Without the game, see <a href="/delete">how to ask us</a>.</p>
<h2>Children</h2>
<p>The game isn't made for children under 13, and we don't knowingly collect their data. Voice chat is only for players who are 13 or older. If you think a child has given us some data, tell us and we'll delete it.</p>
<h2>Questions</h2>
<p>${mail(env) ? `Write to ${mail(env)}.` : "Write to the developer address on the game's Google Play page."} If this policy changes, the new one will be on this page.</p>
</main>
<hr>
<section id="es" lang="es">
<h1>Backyard Pet Rumble: política de privacidad</h1>
<p>Último cambio: ${CHANGED[1]}. Vale para el juego en Android, iPhone, Windows y el navegador.</p>
<p><strong>En resumen:</strong> puedes jugar sin cuenta. No hay anuncios, rastreadores ni compras. Nunca te pedimos tu nombre real, correo, teléfono, ubicación, contactos ni fotos. Solo llega a nuestro servidor lo que haces en línea, y puedes borrarlo.</p>
<h2>Lo que se queda en tu dispositivo</h2>
<p>Tus victorias, atuendos, ajustes, jugadores bloqueados y tu historial contra otros. Solo sale de tu dispositivo si creas un código de respaldo.</p>
<h2>Lo que guarda nuestro servidor cuando juegas en línea</h2>
<ul>
<li><strong>Un nombre de usuario que tú inventas.</strong> Lo ven tus rivales y sale en la clasificación, así que no uses tu nombre real.</li>
<li><strong>Un ID y una clave al azar</strong> que crea el juego. Sirven para distinguir a jugadores con el mismo nombre. No salen de tu teléfono y no se usan para nada más.</li>
<li><strong>Las rondas que has ganado en línea</strong> y cuándo ganaste la última, para la clasificación.</li>
<li><strong>Reportes.</strong> Si reportas a alguien o alguien te reporta, guardamos los dos ID al azar, el nombre reportado, el motivo y la fecha. Los jugadores suspendidos quedan en una lista con su ID al azar y su nombre.</li>
<li><strong>Tu respaldo,</strong> solo si creas un código de respaldo. Es una copia de tu progreso, con tu nombre de usuario y los nombres de los jugadores que has conocido.</li>
</ul>
<h2>Lo que solo pasa por el servidor</h2>
<p>Durante una pelea en línea, el servidor transmite tu nombre de usuario, ID al azar, mascota, atuendo, botones y gestos. En una Copa de amigos guarda los botones por poco tiempo, para que los demás de la copa puedan mirar. No hay chat escrito: solo se pueden mandar gestos de una lista fija.</p>
<p>Como cualquier servicio de internet, el servidor ve tu dirección IP mientras estás conectado. Contamos los intentos por dirección durante una hora, para que nadie pueda adivinar códigos de respaldo. No guardamos la dirección con tus demás datos. Cuando juegan dos amigos, el servidor también compara sus direcciones, para dejar la voz apagada si parecen estar en el mismo lugar. Las olvida cuando termina la conexión. No averiguamos dónde estás.</p>
<h2>Chat de voz</h2>
<p>Los amigos que juegan con un código de sala o en una Copa de amigos pueden hablar entre ellos. Con los rivales de Buscar rival no se puede. La voz está apagada hasta que los dos aceptan sus reglas y la activan. Solo entonces el juego pide usar el micrófono. Puedes silenciarlo, apagar la voz o decir que no, y seguir jugando sin ella.</p>
<p>Mientras los dos tienen la voz activada, tu voz llega en vivo a tu amigo por un servicio llamado <a href="https://livekit.com/legal/privacy-policy">LiveKit</a>, que también ve tu dirección IP. No la grabamos, no la escuchamos, no la guardamos ni la convertimos en texto. Si reportas lo que dijo alguien, solo sabemos que fue por la voz, no las palabras.</p>
<h2>Quién más los recibe</h2>
<p>No vendemos tus datos ni los compartimos para anuncios. El servidor funciona en <a href="https://www.cloudflare.com/privacypolicy/">Cloudflare</a>, que maneja los datos por nosotros, y LiveKit transmite por nosotros el sonido del chat de voz. Si instalas el juego desde Google Play, Google puede enviarnos informes de fallos sin tu nombre, según los ajustes de tu teléfono. Todas las conexiones del juego publicado están cifradas.</p>
<h2>Cuánto tiempo los guardamos</h2>
<ul>
<li>Nombre de usuario, ID al azar y victorias: hasta que los borres.</li>
<li>Respaldo: hasta que lo borres, o 400 días después de que el juego lo guardó por última vez.</li>
<li>Salas y copas en línea: hasta que terminan, normalmente en una o dos horas.</li>
<li>Tu voz: no la guardamos.</li>
<li>Reportes sobre ti y suspensiones: mientras hagan falta para que el juego en línea sea justo. Se quedan aunque borres tus datos, o una suspensión no serviría de nada.</li>
</ul>
<h2>Cómo borrar tus datos</h2>
<p>En el juego, abre Ajustes, luego Privacidad y luego «Borrar mis datos en línea». Se borran al momento. Si ya no tienes el juego, mira <a href="/delete#es">cómo pedírnoslo</a>.</p>
<h2>Menores</h2>
<p>El juego no está hecho para menores de 13 años y no recogemos sus datos a sabiendas. El chat de voz es solo para jugadores de 13 años o más. Si crees que un menor nos ha dado algún dato, avísanos y lo borraremos.</p>
<h2>Preguntas</h2>
<p>${mail(env) ? `Escribe a ${mail(env)}.` : "Escribe a la dirección del desarrollador en la página del juego en Google Play."} Si esta política cambia, la nueva estará en esta página.</p>
</section>`,
	);

export const deletion = (env) =>
	page(
		"Delete your data: Backyard Pet Rumble",
		`<p><a href="#es">Español</a></p>
<main>
<h1>Backyard Pet Rumble: delete your online data</h1>
<h2>In the game</h2>
<p>Open Settings, then Privacy, then "Delete my online data", and press it again to confirm. It works right away.</p>
<h2>Without the game</h2>
<p>${mail(env) ? `Write to ${mail(env)}` : "Write to the developer address on the game's Google Play page"} with your username and, if you have one, your backup code. We may ask when you last played and about how many rounds you had won, so that nobody can delete somebody else's data. We answer within 30 days.</p>
<h2>What is deleted</h2>
<p>Your username, random ID, place on the leaderboard, the reports you wrote, and the backup if the game or your message has its code. Reports about you and bans stay, to keep online play fair. What is only on your device goes away when you uninstall the game.</p>
</main>
<hr>
<section id="es" lang="es">
<h1>Backyard Pet Rumble: borra tus datos en línea</h1>
<h2>En el juego</h2>
<p>Abre Ajustes, luego Privacidad, luego «Borrar mis datos en línea» y púlsalo otra vez para confirmar. Se borran al momento.</p>
<h2>Sin el juego</h2>
<p>${mail(env) ? `Escribe a ${mail(env)}` : "Escribe a la dirección del desarrollador en la página del juego en Google Play"} con tu nombre de usuario y, si lo tienes, tu código de respaldo. Quizá te preguntemos cuándo jugaste por última vez y cuántas rondas habías ganado más o menos, para que nadie borre los datos de otra persona. Respondemos en 30 días como máximo.</p>
<h2>Qué se borra</h2>
<p>Tu nombre de usuario, tu ID al azar, tu lugar en la clasificación, los reportes que escribiste y el respaldo, si el juego o tu mensaje tiene el código. Los reportes sobre ti y las suspensiones se quedan, para que el juego en línea sea justo. Lo que está solo en tu dispositivo desaparece al desinstalar el juego.</p>
</section>`,
	);
