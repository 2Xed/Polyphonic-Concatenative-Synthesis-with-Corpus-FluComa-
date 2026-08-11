// pendolo_jsui.js — visualizzatore del pendolo.
// parte grafica ripresa da visualizer.js (sfondo scuro, nodo neon, scia, angoli HUD)
// e riadattata a un singolo pendolo. oggetto v8ui.
//
// riceve theta (rad) dall'outlet 1 di pendolo.js come singolo float (msg_float):
// theta = 0 -> peso dritto sotto il pivot; cresce -> il peso sale verso i lati.

mgraphics.init();
mgraphics.relative_coords = 0;
mgraphics.autofill = 0;

let myWidth  = 200;
let myHeight = 200;

let theta = 0.0;        // angolo corrente (rad)
let trail = [];         // storico dei theta recenti, per la scia
const TRAIL_LEN = 40;   // quanti passi tiene la scia

// colori (estetica di visualizer.js)
const BG      = [0.04, 0.05, 0.07];   // sfondo scuro
const COL_ROD = [0.90, 0.95, 1.00];   // asta, azzurro freddo
const COL_BOB = [1.00, 0.80, 0.30];   // peso e scia, ambra neon

function msg_float(v) {
	theta = v;
	trail.push(v);
	if (trail.length > TRAIL_LEN) trail.shift();
	mgraphics.redraw();
}

function onresize(w, h) {
	myWidth  = w;
	myHeight = h;
	mgraphics.redraw();
}

// pivot (punto fisso in alto) e lunghezza dell'asta sullo schermo
function pivot() {
	return { x: myWidth * 0.5, y: myHeight * 0.18, len: myHeight * 0.66 };
}

// posizione sullo schermo del peso per un dato angolo
function bobAt(pv, th) {
	return { x: pv.x + pv.len * Math.sin(th), y: pv.y + pv.len * Math.cos(th) };
}

function paint() {
	const w = myWidth;
	const h = myHeight;

	// sfondo
	mgraphics.set_source_rgba(BG[0], BG[1], BG[2], 1);
	mgraphics.rectangle(0, 0, w, h);
	mgraphics.fill();

	// marcatori agli angoli (HUD, senza etichetta)
	drawCorners(w, h);

	const pv  = pivot();
	const bob = bobAt(pv, theta);

	// asta dal pivot al peso
	drawLine(pv.x, pv.y, bob.x, bob.y, COL_ROD, 0.6, 2.0);

	// scia neon del peso
	drawTrail(pv);

	// pivot (piccolo) e peso (grande)
	drawNeonNode(pv.x, pv.y, 2, [1, 1, 1]);
	drawNeonNode(bob.x, bob.y, Math.max(6, h * 0.04), COL_BOB);
}

// quattro angoli a "L"
function drawCorners(w, h) {
	const m = 10, s = 12;
	mgraphics.set_line_width(1);
	mgraphics.set_source_rgba(1, 1, 1, 0.2);
	mgraphics.move_to(m, m + s);         mgraphics.line_to(m, m);         mgraphics.line_to(m + s, m);
	mgraphics.move_to(w - m, m + s);     mgraphics.line_to(w - m, m);     mgraphics.line_to(w - m - s, m);
	mgraphics.move_to(m, h - m - s);     mgraphics.line_to(m, h - m);     mgraphics.line_to(m + s, h - m);
	mgraphics.move_to(w - m, h - m - s); mgraphics.line_to(w - m, h - m); mgraphics.line_to(w - m - s, h - m);
	mgraphics.stroke();
}

// un segmento
function drawLine(x1, y1, x2, y2, c, alpha, width) {
	mgraphics.set_source_rgba(c[0], c[1], c[2], alpha);
	mgraphics.set_line_width(width);
	mgraphics.move_to(x1, y1);
	mgraphics.line_to(x2, y2);
	mgraphics.stroke();
}

// nodo neon: alone esterno + nucleo bianco (da visualizer.js)
function drawNeonNode(x, y, r, c) {
	mgraphics.set_source_rgba(c[0], c[1], c[2], 0.15);
	mgraphics.ellipse(x - r * 3, y - r * 3, r * 6, r * 6);
	mgraphics.fill();
	mgraphics.set_source_rgba(c[0], c[1], c[2], 0.5);
	mgraphics.ellipse(x - r, y - r, r * 2, r * 2);
	mgraphics.fill();
	mgraphics.set_source_rgba(1, 1, 1, 0.9);
	mgraphics.ellipse(x - r * 0.3, y - r * 0.3, r * 0.6, r * 0.6);
	mgraphics.fill();
}

// scia: collega le posizioni passate del peso, sfumando (da visualizer.js)
function drawTrail(pv) {
	for (let i = 1; i < trail.length; i++) {
		const a = bobAt(pv, trail[i - 1]);
		const b = bobAt(pv, trail[i]);
		const k = i / trail.length;
		mgraphics.set_source_rgba(COL_BOB[0], COL_BOB[1], COL_BOB[2], k * 0.6);
		mgraphics.set_line_width(k * 3.5);
		mgraphics.move_to(a.x, a.y);
		mgraphics.line_to(b.x, b.y);
		mgraphics.stroke();
	}
}
