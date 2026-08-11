// PENDULUM — pendolo ancorato al mean del cluster.
// L'ancora (il mean del cluster selezionato, in coord. plotter [0,1]) è il punto
// da cui il punto del pendolo parte e a cui torna; l'arco resta dentro il quadrato (bounds) del cluster.
//
// outlet 0 = [x, y] in [0,1], posizione del punto del pendolo
// outlet 1 = theta in radianti [-1, 1], per pendolo_jsui.js
//
// messaggi: bang (un passo), run 0/1 (ferma/avvia il metro interno), interval ms (tempo del
// metro), anchor x y, bounds xmin xmax ymin ymax, lista coordinate di 2 (anchor) e 4 (bounds),
// reset, gravita/lunghezza/attrito/passo.


inlets  = 1;
outlets = 2;

// stato del pendolo
let theta = 0.0;   // angolo dal basso dell'arco; 0 = punto del pendolo sull'ancora
let omega = 0.0;   // velocità angolare

// parametri fisici (modificano la velocità dell'oscillazione)
let g  = 9.81;     // gravità
let L  = 1.0;      // "lunghezza": più corta = oscilla più veloce
let b  = 0.0;      // attrito: 0 = oscilla all'infinito, >0 = si ferma sull'ancora
let dt = 0.01;     // passo di integrazione

// ancora e quadrato del cluster (coord. plotter [0,1])
let anchor_x = 0.5;
let anchor_y = 0.5;
let x_min = 0.0;
let x_max = 1.0;
let y_min = 0.0;
let y_max = 1.0;

// geometria dell'arco, ricalcolata dalla function riconfigura()
let L_geo     = 0.45;   // raggio dell'arco sul plotter
let sy        = 1;      // verso di apertura: +1 verso y_max, -1 verso y_min
let theta_amp = 1.0;    // ampiezza dell'oscillazione
let omega0    = 0.0;    // spinta iniziale dal basso

// limiti di taratura
const theta_max = 1.3963; // ampiezza massima (80°)
const theta_min = 0.05;   // ampiezza minima: il punto del pendolo si muove sempre un po'
const margine   = 0.99;    // quanto del range quadrato usare, lasciando un margine dai bordi


// all'inizializzazione della patch: calcola la geometria e parte dall'ancora
function loadbang() {
	riconfigura();
}

// un passo di simulazione (Eulero semi-implicito) ed emetti la posizione
function bang() {
	let domega = -(g / L) * Math.sin(theta) - b * omega;
	omega = omega + domega * dt;
	theta = theta + omega * dt;
	emit();
}

// ---- metro interno: un Task richiama bang() a intervalli regolari ----
// sostituisce il metro esterno; run 0/1 lo ferma/avvia, interval aggiorna il tempo in ms.
let stepTask = new Task(bang);
stepTask.interval = 20;

// avvia (v != 0) o ferma (v = 0) il metro interno
function run(v) {
	if (v != 0) stepTask.repeat();
	else        stepTask.cancel();
}

// tempo del metro interno, in millisecondi
function interval(v) {
	stepTask.interval = v;
}

// ricalcola la geometria dell'arco da ancora + range quadrato, poi riparti dall'ancora
function riconfigura() {
	// spazio sopra e sotto l'ancora
	let room_up   = y_max - anchor_y;
	let room_down = anchor_y - y_min;

	// l'arco si apre dal lato verticale con più spazio
	let vroom;
	if (room_up >= room_down) { sy =  1; vroom = room_up;   }
	else                      { sy = -1; vroom = room_down; }
	if (vroom < 1e-9) vroom = 1e-9; // evita la divisione per zero 

	// spazio orizzontale disponibile (il lato più stretto)
	let hroom = Math.min(anchor_x - x_min, x_max - anchor_x);
	if (hroom < 0) hroom = 0;

	// raggio dell'arco, con un margine dai bordi
	L_geo = margine * vroom;

	// ampiezza: al massimo la corsa sfiora i lati del box, comunque sotto theta_max
	let sin_amp = hroom / vroom;
	let s_max   = Math.sin(theta_max);
	if (sin_amp > s_max) sin_amp = s_max;
	theta_amp = Math.asin(sin_amp);
	if (theta_amp < theta_min) theta_amp = theta_min;

	// spinta dal basso che porta l'oscillazione fino a theta_amp
	omega0 = Math.sqrt(2 * (g / L) * (1 - Math.cos(theta_amp)));

	riparti();
}
riconfigura.local = 1;

// rimetti il punto del pendolo sull'ancora e dagli la spinta iniziale
function riparti() {
	theta = 0.0;
	omega = omega0;
	emit();
}
riparti.local = 1;

// reset dal patch
function reset() {
	riparti();
}

// ancora = mean del cluster selezionato ("anchor x y")
function anchor(ax, ay) {
	anchor_x = ax;
	anchor_y = ay;
	riconfigura();
}

// range del cluster ("bounds xmin xmax ymin ymax")
function bounds(xmin, xmax, ymin, ymax) {
	x_min = xmin;
	x_max = xmax;
	y_min = ymin;
	y_max = ymax;
	riconfigura();
}

// liste in input dall'esterno [r anchor] / [r bounds]: 2 valori = ancora, 4 = range
function list(...a) {
	if (a.length === 2) anchor(a[0], a[1]);
	else if (a.length === 4) bounds(a[0], a[1], a[2], a[3]);
}

//parametri fisici del pendolo
function gravita  (v) { g  = v; }
function lunghezza(v) { L  = v; }
function attrito  (v) { b  = v; }
function passo    (v) { dt = v; }

// tieni v dentro [lo, hi]
function clamp(v, lo, hi) {
	return v < lo ? lo : (v > hi ? hi : v);
}
clamp.local = 1;

// trasforma theta nella posizione del bob e mandala fuori
function emit() {
	let x = anchor_x + L_geo * Math.sin(theta);
	let y = anchor_y + sy * L_geo * (1 - Math.cos(theta));

	// resta dentro il box del cluster
	x = clamp(x, x_min, x_max);
	y = clamp(y, y_min, y_max);

	outlet(1, theta);
	outlet(0, x, y);
}
emit.local = 1;
