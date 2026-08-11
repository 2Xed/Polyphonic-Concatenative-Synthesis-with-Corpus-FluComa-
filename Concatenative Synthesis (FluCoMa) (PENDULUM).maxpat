{
    "patcher": {
        "fileversion": 1,
        "appversion": {
            "major": 9,
            "minor": 1,
            "revision": 0,
            "architecture": "x64",
            "modernui": 1
        },
        "classnamespace": "box",
        "rect": [ 34.0, 77.0, 1468.0, 705.0 ],
        "openinpresentation": 1,
        "boxes": [
            {
                "box": {
                    "code": "// PENDULUM — pendolo ancorato al mean del cluster.\r\n// L'ancora (il mean del cluster selezionato, in coord. plotter [0,1]) è il punto\r\n// da cui il punto del pendolo parte e a cui torna; l'arco resta dentro il quadrato (bounds) del cluster.\r\n//\r\n// outlet 0 = [x, y] in [0,1], posizione del punto del pendolo\r\n// outlet 1 = theta in radianti [-1, 1], per pendolo_jsui.js\r\n//\r\n// messaggi: bang (un passo), run 0/1 (ferma/avvia il metro interno), interval ms (tempo del\r\n// metro), anchor x y, bounds xmin xmax ymin ymax, lista coordinate di 2 (anchor) e 4 (bounds),\r\n// reset, gravita/lunghezza/attrito/passo.\r\n\r\n\r\ninlets  = 1;\r\noutlets = 2;\r\n\r\n// stato del pendolo\r\nlet theta = 0.0;   // angolo dal basso dell'arco; 0 = punto del pendolo sull'ancora\r\nlet omega = 0.0;   // velocità angolare\r\n\r\n// parametri fisici (modificano la velocità dell'oscillazione)\r\nlet g  = 9.81;     // gravità\r\nlet L  = 1.0;      // \"lunghezza\": più corta = oscilla più veloce\r\nlet b  = 0.0;      // attrito: 0 = oscilla all'infinito, >0 = si ferma sull'ancora\r\nlet dt = 0.01;     // passo di integrazione\r\n\r\n// ancora e quadrato del cluster (coord. plotter [0,1])\r\nlet anchor_x = 0.5;\r\nlet anchor_y = 0.5;\r\nlet x_min = 0.0;\r\nlet x_max = 1.0;\r\nlet y_min = 0.0;\r\nlet y_max = 1.0;\r\n\r\n// geometria dell'arco, ricalcolata dalla function riconfigura()\r\nlet L_geo     = 0.45;   // raggio dell'arco sul plotter\r\nlet sy        = 1;      // verso di apertura: +1 verso y_max, -1 verso y_min\r\nlet theta_amp = 1.0;    // ampiezza dell'oscillazione\r\nlet omega0    = 0.0;    // spinta iniziale dal basso\r\n\r\n// limiti di taratura\r\nconst theta_max = 1.3963; // ampiezza massima (80°)\r\nconst theta_min = 0.05;   // ampiezza minima: il punto del pendolo si muove sempre un po'\r\nconst margine   = 0.99;    // quanto del range quadrato usare, lasciando un margine dai bordi\r\n\r\n\r\n// all'inizializzazione della patch: calcola la geometria e parte dall'ancora\r\nfunction loadbang() {\r\n\triconfigura();\r\n}\r\n\r\n// un passo di simulazione (Eulero semi-implicito) ed emetti la posizione\r\nfunction bang() {\r\n\tlet domega = -(g / L) * Math.sin(theta) - b * omega;\r\n\tomega = omega + domega * dt;\r\n\ttheta = theta + omega * dt;\r\n\temit();\r\n}\r\n\r\n// ---- metro interno: un Task richiama bang() a intervalli regolari ----\r\n// sostituisce il metro esterno; run 0/1 lo ferma/avvia, interval aggiorna il tempo in ms.\r\nlet stepTask = new Task(bang);\r\nstepTask.interval = 20;\r\n\r\n// avvia (v != 0) o ferma (v = 0) il metro interno\r\nfunction run(v) {\r\n\tif (v != 0) stepTask.repeat();\r\n\telse        stepTask.cancel();\r\n}\r\n\r\n// tempo del metro interno, in millisecondi\r\nfunction interval(v) {\r\n\tstepTask.interval = v;\r\n}\r\n\r\n// ricalcola la geometria dell'arco da ancora + range quadrato, poi riparti dall'ancora\r\nfunction riconfigura() {\r\n\t// spazio sopra e sotto l'ancora\r\n\tlet room_up   = y_max - anchor_y;\r\n\tlet room_down = anchor_y - y_min;\r\n\r\n\t// l'arco si apre dal lato verticale con più spazio\r\n\tlet vroom;\r\n\tif (room_up >= room_down) { sy =  1; vroom = room_up;   }\r\n\telse                      { sy = -1; vroom = room_down; }\r\n\tif (vroom < 1e-9) vroom = 1e-9; // evita la divisione per zero \r\n\r\n\t// spazio orizzontale disponibile (il lato più stretto)\r\n\tlet hroom = Math.min(anchor_x - x_min, x_max - anchor_x);\r\n\tif (hroom < 0) hroom = 0;\r\n\r\n\t// raggio dell'arco, con un margine dai bordi\r\n\tL_geo = margine * vroom;\r\n\r\n\t// ampiezza: al massimo la corsa sfiora i lati del box, comunque sotto theta_max\r\n\tlet sin_amp = hroom / vroom;\r\n\tlet s_max   = Math.sin(theta_max);\r\n\tif (sin_amp > s_max) sin_amp = s_max;\r\n\ttheta_amp = Math.asin(sin_amp);\r\n\tif (theta_amp < theta_min) theta_amp = theta_min;\r\n\r\n\t// spinta dal basso che porta l'oscillazione fino a theta_amp\r\n\tomega0 = Math.sqrt(2 * (g / L) * (1 - Math.cos(theta_amp)));\r\n\r\n\triparti();\r\n}\r\nriconfigura.local = 1;\r\n\r\n// rimetti il punto del pendolo sull'ancora e dagli la spinta iniziale\r\nfunction riparti() {\r\n\ttheta = 0.0;\r\n\tomega = omega0;\r\n\temit();\r\n}\r\nriparti.local = 1;\r\n\r\n// reset dal patch\r\nfunction reset() {\r\n\triparti();\r\n}\r\n\r\n// ancora = mean del cluster selezionato (\"anchor x y\")\r\nfunction anchor(ax, ay) {\r\n\tanchor_x = ax;\r\n\tanchor_y = ay;\r\n\triconfigura();\r\n}\r\n\r\n// range del cluster (\"bounds xmin xmax ymin ymax\")\r\nfunction bounds(xmin, xmax, ymin, ymax) {\r\n\tx_min = xmin;\r\n\tx_max = xmax;\r\n\ty_min = ymin;\r\n\ty_max = ymax;\r\n\triconfigura();\r\n}\r\n\r\n// liste in input dall'esterno [r anchor] / [r bounds]: 2 valori = ancora, 4 = range\r\nfunction list(...a) {\r\n\tif (a.length === 2) anchor(a[0], a[1]);\r\n\telse if (a.length === 4) bounds(a[0], a[1], a[2], a[3]);\r\n}\r\n\r\n//parametri fisici del pendolo\r\nfunction gravita  (v) { g  = v; }\r\nfunction lunghezza(v) { L  = v; }\r\nfunction attrito  (v) { b  = v; }\r\nfunction passo    (v) { dt = v; }\r\n\r\n// tieni v dentro [lo, hi]\r\nfunction clamp(v, lo, hi) {\r\n\treturn v < lo ? lo : (v > hi ? hi : v);\r\n}\r\nclamp.local = 1;\r\n\r\n// trasforma theta nella posizione del bob e mandala fuori\r\nfunction emit() {\r\n\tlet x = anchor_x + L_geo * Math.sin(theta);\r\n\tlet y = anchor_y + sy * L_geo * (1 - Math.cos(theta));\r\n\r\n\t// resta dentro il box del cluster\r\n\tx = clamp(x, x_min, x_max);\r\n\ty = clamp(y, y_min, y_max);\r\n\r\n\toutlet(1, theta);\r\n\toutlet(0, x, y);\r\n}\r\nemit.local = 1;\r\n",
                    "filename": "none",
                    "fontface": 0,
                    "fontname": "<Monospaced>",
                    "fontsize": 12.0,
                    "id": "obj-128",
                    "maxclass": "v8.codebox",
                    "numinlets": 1,
                    "numoutlets": 2,
                    "outlettype": [ "", "" ],
                    "patching_rect": [ 2612.1951842308044, -71.95122122764587, 560.9756231307983, 321.95122718811035 ],
                    "saved_object_attributes": {
                        "parameter_enable": 0
                    }
                }
            },
            {
                "box": {
                    "id": "obj-132",
                    "items": [ "Energy", ",", "High", "Frequency", "Content", ",", "Spectral", "Flux", ",", "Modified", "Kullback-Leibler", ",", "Itakura", "Saito", ",", "Cosine", ",", "Phase", "Deviation", ",", "Weighted", "Phase", "Deviation", ",", "Complex", "Domain", ",", "Rectified", "Complex", "Domain" ],
                    "maxclass": "umenu",
                    "numinlets": 1,
                    "numoutlets": 3,
                    "outlettype": [ "int", "", "" ],
                    "parameter_enable": 0,
                    "patching_rect": [ 506.48781514167786, 39.5, 169.0, 22.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 571.0625, 240.73494839668274, 157.0, 22.0 ]
                }
            },
            {
                "box": {
                    "id": "obj-120",
                    "maxclass": "comment",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 850.0, 121.0, 150.0, 20.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 818.0723193883896, 27.71084439754486, 95.0, 20.0 ],
                    "text": "TOTAL SLICES",
                    "varname": "obj-296"
                }
            },
            {
                "box": {
                    "id": "obj-107",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 3090.829273700714, -291.46342158317566, 80.0, 22.0 ],
                    "text": "loadmess 0.2",
                    "varname": "obj-295"
                }
            },
            {
                "box": {
                    "id": "obj-100",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 3021.317076921463, -321.95122718811035, 80.0, 22.0 ],
                    "text": "loadmess 0.1",
                    "varname": "obj-294"
                }
            },
            {
                "box": {
                    "id": "obj-97",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 2929.853660106659, -348.7804961204529, 73.0, 22.0 ],
                    "text": "loadmess 1.",
                    "varname": "obj-293"
                }
            },
            {
                "box": {
                    "id": "obj-40",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 2864.0, -379.2683017253876, 73.0, 22.0 ],
                    "text": "loadmess 5.",
                    "varname": "obj-292"
                }
            },
            {
                "box": {
                    "id": "obj-38",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 1751.0, 562.0, 77.0, 22.0 ],
                    "text": "loadmess 32",
                    "varname": "obj-291"
                }
            },
            {
                "box": {
                    "id": "obj-33",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 2784.5, -330.48781275749207, 80.0, 22.0 ],
                    "text": "loadmess 20.",
                    "varname": "obj-290"
                }
            },
            {
                "box": {
                    "id": "obj-26",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 2725.0, 426.8292784690857, 70.0, 22.0 ],
                    "text": "loadmess 2",
                    "varname": "obj-289"
                }
            },
            {
                "box": {
                    "id": "obj-439",
                    "maxclass": "comment",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 118.2926857471466, 1108.5366117954254, 150.0, 20.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 733.5738256573677, 281.92772126197815, 168.75, 20.0 ],
                    "text": "OFFTHRESHOLD GATE",
                    "varname": "obj-288"
                }
            },
            {
                "box": {
                    "id": "obj-438",
                    "maxclass": "comment",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 103.65853905677795, 1093.9024651050568, 150.0, 20.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 406.02411139011383, 281.92772126197815, 162.5, 20.0 ],
                    "text": "ONTHRESHOLD GATE",
                    "varname": "obj-287"
                }
            },
            {
                "box": {
                    "id": "obj-432",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 555.2317125797272, 63.5, 84.0, 22.0 ],
                    "text": "loadmess -90.",
                    "varname": "obj-286"
                }
            },
            {
                "box": {
                    "fontsize": 21.49915643623572,
                    "format": 6,
                    "id": "obj-431",
                    "maxclass": "flonum",
                    "numinlets": 1,
                    "numoutlets": 2,
                    "outlettype": [ "", "bang" ],
                    "parameter_enable": 0,
                    "patching_rect": [ 589.0244042873383, 142.68293023109436, 68.0, 33.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 779.6675756573677, 318.8072419166565, 76.5625, 33.0 ],
                    "varname": "obj-285"
                }
            },
            {
                "box": {
                    "fontsize": 21.49915643623572,
                    "format": 6,
                    "id": "obj-429",
                    "maxclass": "flonum",
                    "numinlets": 1,
                    "numoutlets": 2,
                    "outlettype": [ "", "bang" ],
                    "parameter_enable": 0,
                    "patching_rect": [ 544.0, 100.1875, 68.0, 33.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 431.3253171443939, 312.0482043027878, 76.5625, 33.0 ],
                    "varname": "obj-284"
                }
            },
            {
                "box": {
                    "fontsize": 26.281229608419373,
                    "format": 6,
                    "id": "obj-427",
                    "maxclass": "flonum",
                    "numinlets": 1,
                    "numoutlets": 2,
                    "outlettype": [ "", "bang" ],
                    "parameter_enable": 0,
                    "patching_rect": [ 430.48781514167786, 35.36585450172424, 74.0, 39.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 774.6988238096237, 232.23494839668274, 86.50000369548798, 39.0 ],
                    "varname": "obj-283"
                }
            },
            {
                "box": {
                    "id": "obj-425",
                    "maxclass": "comment",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 857.3170936107635, 1413.4146678447723, 150.0, 20.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 742.5828614234924, 208.43374264240265, 143.75, 20.0 ],
                    "text": "NOVELTY THRESHOLD",
                    "varname": "obj-282"
                }
            },
            {
                "box": {
                    "id": "obj-418",
                    "maxclass": "comment",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 32.92683005332947, 1231.7073464393616, 150.0, 20.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 598.0, 208.43374264240265, 103.125, 20.0 ],
                    "text": "METRIC ONSET",
                    "varname": "obj-281"
                }
            },
            {
                "box": {
                    "id": "obj-417",
                    "maxclass": "comment",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 17.073171138763428, 1217.073199748993, 150.0, 20.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 406.02411139011383, 208.43374264240265, 131.25, 20.0 ],
                    "text": "THRESHOLD ONSET",
                    "varname": "obj-280"
                }
            },
            {
                "box": {
                    "id": "obj-415",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 512.5853762626648, -72.69512462615967, 70.0, 22.0 ],
                    "text": "loadmess 1",
                    "varname": "obj-279"
                }
            },
            {
                "box": {
                    "id": "obj-410",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 406.0975706577301, -74.39024567604065, 80.0, 22.0 ],
                    "text": "loadmess 0.5",
                    "varname": "obj-277"
                }
            },
            {
                "box": {
                    "fontsize": 23.87449021004674,
                    "format": 6,
                    "id": "obj-409",
                    "maxclass": "flonum",
                    "numinlets": 1,
                    "numoutlets": 2,
                    "outlettype": [ "", "bang" ],
                    "parameter_enable": 0,
                    "patching_rect": [ 399.95, -19.512195587158203, 72.0, 36.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 428.91567850112915, 233.73494839668274, 81.25, 36.0 ],
                    "varname": "obj-276"
                }
            },
            {
                "box": {
                    "id": "obj-405",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 2241.6707859039307, 28.125, 80.0, 22.0 ],
                    "text": "loadmess 0.1",
                    "varname": "obj-275"
                }
            },
            {
                "box": {
                    "id": "obj-404",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 2109.38, 37.5, 77.0, 22.0 ],
                    "text": "loadmess 15",
                    "varname": "obj-274"
                }
            },
            {
                "box": {
                    "id": "obj-402",
                    "maxclass": "comment",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 1157.317100763321, 1225.6097853183746, 150.0, 20.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 1533.9420446753502, 34.93976032733917, 84.99627959728241, 20.0 ],
                    "text": "LEARNRATE",
                    "varname": "obj-273"
                }
            },
            {
                "box": {
                    "id": "obj-398",
                    "maxclass": "comment",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 1002.4390482902527, 1356.0975933074951, 150.0, 20.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 1387.9518585205078, 34.93976032733917, 65.625, 20.0 ],
                    "text": "MINDIST",
                    "varname": "obj-272"
                }
            },
            {
                "box": {
                    "id": "obj-393",
                    "linecount": 2,
                    "maxclass": "comment",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 948.7805104255676, 1309.7561287879944, 150.0, 34.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 1173.6046972423792, 34.93976032733917, 158.0053033530712, 20.0 ],
                    "text": "NUMNEIGHBOURS UMAP",
                    "varname": "obj-271"
                }
            },
            {
                "box": {
                    "id": "obj-391",
                    "maxclass": "message",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 2342.1875, 127.68675148487091, 73.0, 22.0 ],
                    "text": "learnrate $1",
                    "varname": "obj-270"
                }
            },
            {
                "box": {
                    "fontsize": 25.09997523083586,
                    "format": 6,
                    "id": "obj-388",
                    "maxclass": "flonum",
                    "numinlets": 1,
                    "numoutlets": 2,
                    "outlettype": [ "", "bang" ],
                    "parameter_enable": 0,
                    "patching_rect": [ 2342.1875, 76.5625, 72.0, 37.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 1533.4714344739914, 65.0602433681488, 85.9375, 37.0 ],
                    "varname": "obj-269"
                }
            },
            {
                "box": {
                    "fontsize": 25.09997523083586,
                    "format": 6,
                    "id": "obj-385",
                    "maxclass": "flonum",
                    "numinlets": 1,
                    "numoutlets": 2,
                    "outlettype": [ "", "bang" ],
                    "parameter_enable": 0,
                    "patching_rect": [ 2241.6707859039307, 76.5625, 72.0, 37.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 1374.6988459825516, 65.0602433681488, 85.9375, 37.0 ],
                    "varname": "obj-268"
                }
            },
            {
                "box": {
                    "id": "obj-383",
                    "maxclass": "message",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 2241.6707859039307, 127.68675148487091, 63.0, 22.0 ],
                    "text": "mindist $1",
                    "varname": "obj-267"
                }
            },
            {
                "box": {
                    "fontsize": 25.09997523083586,
                    "id": "obj-381",
                    "maxclass": "number",
                    "numinlets": 1,
                    "numoutlets": 2,
                    "outlettype": [ "", "bang" ],
                    "parameter_enable": 0,
                    "patching_rect": [ 2115.625, 76.5625, 72.0, 37.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 1209.6385989189148, 65.0602433681488, 85.9375, 37.0 ],
                    "varname": "obj-266"
                }
            },
            {
                "box": {
                    "id": "obj-377",
                    "maxclass": "message",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 2115.625, 127.68675148487091, 108.0, 22.0 ],
                    "text": "numneighbours $1",
                    "varname": "obj-265"
                }
            },
            {
                "box": {
                    "id": "obj-371",
                    "maxclass": "comment",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 481.70732855796814, 1257.3171031475067, 150.0, 20.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 853.0120797157288, 119.39156711101532, 75.0, 20.0 ],
                    "text": "TRAINING!",
                    "varname": "obj-264"
                }
            },
            {
                "box": {
                    "id": "obj-369",
                    "linecount": 2,
                    "maxclass": "comment",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 356.0975694656372, 1318.292714357376, 150.0, 34.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 761.4458112716675, 566.2650811672211, 154.6875, 20.0 ],
                    "text": "JOYPAD MODE PLOTTER",
                    "varname": "obj-263"
                }
            },
            {
                "box": {
                    "id": "obj-367",
                    "maxclass": "comment",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 817.0731902122498, 1296.3414943218231, 150.0, 20.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 967.4699152708054, 636.1446018218994, 132.8125, 20.0 ],
                    "text": "NUMBER CLUSTERS",
                    "varname": "obj-262"
                }
            },
            {
                "box": {
                    "id": "obj-365",
                    "maxclass": "comment",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 904.8780703544617, 1218.2927119731903, 150.0, 20.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 1251.8072751760483, 557.8313459157944, 51.5625, 20.0 ],
                    "text": "PASSO",
                    "varname": "obj-261"
                }
            },
            {
                "box": {
                    "id": "obj-363",
                    "maxclass": "comment",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 823.1707513332367, 1224.3902730941772, 150.0, 20.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 1161.4458260536194, 557.8313459157944, 62.38705015182495, 20.0 ],
                    "text": "ATTRITO",
                    "varname": "obj-260"
                }
            },
            {
                "box": {
                    "id": "obj-361",
                    "maxclass": "comment",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 635.365868806839, 1231.7073464393616, 150.0, 20.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 1056.6265450716019, 557.8313459157944, 82.8125, 20.0 ],
                    "text": "LUNGHEZZA",
                    "varname": "obj-259"
                }
            },
            {
                "box": {
                    "id": "obj-360",
                    "maxclass": "comment",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 619.512209892273, 1217.073199748993, 150.0, 20.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 967.4699152708054, 557.8313459157944, 68.75, 20.0 ],
                    "text": "GRAVITA'",
                    "varname": "obj-258"
                }
            },
            {
                "box": {
                    "id": "obj-358",
                    "maxclass": "comment",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 626.8292832374573, 1212.1951508522034, 150.0, 20.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 1212.0482375621796, 404.81929206848145, 128.125, 20.0 ],
                    "text": "INTERVAL METRO",
                    "varname": "obj-257"
                }
            },
            {
                "box": {
                    "id": "obj-356",
                    "maxclass": "comment",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 665.8536744117737, 1329.2683243751526, 150.0, 20.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 1159.0361874103546, 636.1446018218994, 123.4375, 20.0 ],
                    "text": "MEANS SELECTOR",
                    "varname": "obj-256"
                }
            },
            {
                "box": {
                    "id": "obj-354",
                    "linecolor": [ 0.847058823529412, 0.847058823529412, 0.847058823529412, 1.0 ],
                    "maxclass": "live.line",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 607.3170876502991, 1379.2683255672455, 5.0, 100.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 402.4096534252167, 27.71084439754486, 5.0, 324.09639751911163 ],
                    "saved_attribute_attributes": {
                        "linecolor": {
                            "expression": "themecolor.live_control_fg_off"
                        }
                    },
                    "varname": "obj-255"
                }
            },
            {
                "box": {
                    "id": "obj-353",
                    "linecolor": [ 0.847058823529412, 0.847058823529412, 0.847058823529412, 1.0 ],
                    "maxclass": "live.line",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 591.463428735733, 1364.6341788768768, 5.0, 100.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 938.5542515516281, 22.89156711101532, 5.0, 324.09639751911163 ],
                    "saved_attribute_attributes": {
                        "linecolor": {
                            "expression": "themecolor.live_control_fg_off"
                        }
                    },
                    "varname": "obj-254"
                }
            },
            {
                "box": {
                    "id": "obj-352",
                    "linecolor": [ 0.847058823529412, 0.847058823529412, 0.847058823529412, 1.0 ],
                    "maxclass": "live.line",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 578.0487942695618, 1348.7805199623108, 5.0, 100.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 402.4096534252167, 392.5783259868622, 5.0, 324.09639751911163 ],
                    "saved_attribute_attributes": {
                        "linecolor": {
                            "expression": "themecolor.live_control_fg_off"
                        }
                    },
                    "varname": "obj-253"
                }
            },
            {
                "box": {
                    "id": "obj-351",
                    "linecolor": [ 0.847058823529412, 0.847058823529412, 0.847058823529412, 1.0 ],
                    "maxclass": "live.line",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 562.1951353549957, 1334.1463732719421, 5.0, 100.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 938.5542515516281, 405.78314715623856, 5.0, 324.09639751911163 ],
                    "saved_attribute_attributes": {
                        "linecolor": {
                            "expression": "themecolor.live_control_fg_off"
                        }
                    },
                    "varname": "obj-252"
                }
            },
            {
                "box": {
                    "id": "obj-350",
                    "maxclass": "comment",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 850.0000202655792, 1109.7561240196228, 150.0, 20.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 1084.3373894691467, 404.81929206848145, 107.22891962528229, 20.0 ],
                    "text": "RUN PENDULUM",
                    "varname": "obj-251"
                }
            },
            {
                "box": {
                    "id": "obj-348",
                    "maxclass": "comment",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 328.0487883090973, 1379.2683255672455, 150.0, 20.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 945.7831674814224, 404.81929206848145, 120.48193216323853, 20.0 ],
                    "text": "RESET PENDULUM",
                    "varname": "obj-250"
                }
            },
            {
                "box": {
                    "id": "obj-346",
                    "maxclass": "newobj",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "float" ],
                    "patching_rect": [ 2919.0, 275.6097626686096, 29.5, 22.0 ],
                    "text": "f",
                    "varname": "obj-249"
                }
            },
            {
                "box": {
                    "id": "obj-338",
                    "linecount": 2,
                    "maxclass": "comment",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 695.121967792511, 1130.4878318309784, 150.0, 34.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 975.4706748723984, 257.75495129823685, 170.3125, 20.0 ],
                    "text": "NUMNEIGHBOURS KDTREE",
                    "varname": "obj-248"
                }
            },
            {
                "box": {
                    "id": "obj-336",
                    "maxclass": "comment",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 437.8048884868622, 1182.926857471466, 150.0, 20.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 633.7349631786346, 566.2650811672211, 81.9277138710022, 20.0 ],
                    "text": "ms RANDOM",
                    "varname": "obj-247"
                }
            },
            {
                "box": {
                    "id": "obj-334",
                    "linecount": 2,
                    "maxclass": "comment",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 289.0243971347809, 1234.1463708877563, 150.0, 34.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 424.0964012145996, 566.2650811672211, 167.46988570690155, 20.0 ],
                    "text": "ACTIVE RANDOM PLOTTER",
                    "varname": "obj-246"
                }
            },
            {
                "box": {
                    "id": "obj-331",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 2292.3659069538116, 171.0843436717987, 77.0, 22.0 ],
                    "text": "loadmess 50",
                    "varname": "obj-245"
                }
            },
            {
                "box": {
                    "id": "obj-330",
                    "maxclass": "comment",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 521.9512319564819, 1101.219538450241, 150.0, 20.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 813.4883555173874, 432.5301364660263, 50.60241150856018, 20.0 ],
                    "text": "CLEAR",
                    "varname": "obj-244"
                }
            },
            {
                "box": {
                    "id": "obj-329",
                    "maxclass": "comment",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 507.3170852661133, 1086.5853917598724, 150.0, 20.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 676.9156877398491, 432.5301364660263, 43.37349557876587, 20.0 ],
                    "text": "PLAY",
                    "varname": "obj-243"
                }
            },
            {
                "box": {
                    "id": "obj-328",
                    "maxclass": "comment",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 491.46342635154724, 1071.9512450695038, 150.0, 20.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 557.6265062689781, 432.5301364660263, 43.37349557876587, 20.0 ],
                    "text": "STOP",
                    "varname": "obj-242"
                }
            },
            {
                "box": {
                    "id": "obj-326",
                    "maxclass": "comment",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 476.8292796611786, 1057.3170983791351, 150.0, 20.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 428.91567850112915, 432.5301364660263, 61.44578540325165, 20.0 ],
                    "text": "RECORD",
                    "varname": "obj-241"
                }
            },
            {
                "box": {
                    "id": "obj-321",
                    "maxclass": "comment",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 492.68293857574463, 1021.9512438774109, 150.0, 20.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 612.6988182663918, 404.81929206848145, 124.00000369548798, 20.0 ],
                    "text": "RECORD GESTURE",
                    "varname": "obj-240"
                }
            },
            {
                "box": {
                    "id": "obj-319",
                    "linecount": 3,
                    "maxclass": "comment",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 269.5122015476227, 1093.9024651050568, 150.0, 48.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 1251.8072751760483, 151.80723452568054, 310.0, 20.0 ],
                    "text": "ENABLE/DISABLE DESCRIPTORS (then training again)",
                    "varname": "obj-239"
                }
            },
            {
                "box": {
                    "id": "obj-317",
                    "maxclass": "comment",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 206.56627213954926, 183.67470502853394, 150.0, 20.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 42.168676257133484, 257.83133482933044, 18.75, 20.0 ],
                    "text": "R",
                    "varname": "obj-238"
                }
            },
            {
                "box": {
                    "id": "obj-315",
                    "maxclass": "comment",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 191.56627213954926, 168.67470502853394, 150.0, 20.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 42.168676257133484, 179.5180789232254, 18.75, 20.0 ],
                    "text": "L",
                    "varname": "obj-237"
                }
            },
            {
                "box": {
                    "id": "obj-313",
                    "maxclass": "comment",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 212.19512701034546, 1181.7073452472687, 150.0, 20.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 168.67470502853394, 22.89156711101532, 109.63855826854706, 20.0 ],
                    "text": "DROP A FOLDER",
                    "varname": "obj-236"
                }
            },
            {
                "box": {
                    "id": "obj-311",
                    "linecount": 2,
                    "maxclass": "comment",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 1420.4819802045822, 121.68675148487091, 150.0, 34.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 195.4819358587265, 422.8915818929672, 164.0, 20.0 ],
                    "text": "PLAYBACK MONO/STEREO",
                    "varname": "obj-235"
                }
            },
            {
                "box": {
                    "id": "obj-306",
                    "maxclass": "comment",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 685.3658699989319, 1398.7805211544037, 150.0, 20.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 429.0964012145996, 22.0, 90.3614491224289, 20.0 ],
                    "text": "ALGO's SLICE",
                    "varname": "obj-234"
                }
            },
            {
                "box": {
                    "id": "obj-301",
                    "linecount": 2,
                    "maxclass": "comment",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 269.5122015476227, 1048.7805128097534, 150.0, 34.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 625.301227927208, 117.19277286529541, 161.44578909873962, 20.0 ],
                    "text": "STOP/RESUME ANALYSIS!",
                    "varname": "obj-233"
                }
            },
            {
                "box": {
                    "id": "obj-299",
                    "maxclass": "comment",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 269.5122015476227, 1023.1707561016083, 150.0, 20.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 484.3373672962189, 119.27711284160614, 63.85542404651642, 20.0 ],
                    "text": "ANALYZE",
                    "varname": "obj-232"
                }
            },
            {
                "box": {
                    "id": "obj-297",
                    "maxclass": "newobj",
                    "numinlets": 0,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 1759.0362095832825, 601.2048414945602, 95.0, 22.0 ],
                    "text": "r joypad_normal",
                    "varname": "obj-231"
                }
            },
            {
                "box": {
                    "id": "obj-296",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 3420.7317888736725, 329.2683005332947, 97.0, 22.0 ],
                    "text": "s joypad_normal",
                    "varname": "obj-230"
                }
            },
            {
                "box": {
                    "id": "obj-287",
                    "maxclass": "newobj",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "int" ],
                    "patching_rect": [ 3420.7317888736725, 254.87805485725403, 29.5, 22.0 ],
                    "text": "+ 1",
                    "varname": "obj-229"
                }
            },
            {
                "box": {
                    "id": "obj-276",
                    "items": [ "Joypad_", "normal", ",", "Joypad_means" ],
                    "maxclass": "umenu",
                    "numinlets": 1,
                    "numoutlets": 3,
                    "outlettype": [ "int", "", "" ],
                    "parameter_enable": 0,
                    "patching_rect": [ 3420.7317888736725, 212.19512701034546, 100.0, 22.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 779.5181010961533, 593.9759255647659, 118.75, 22.0 ],
                    "varname": "obj-228[2]"
                }
            },
            {
                "box": {
                    "id": "obj-271",
                    "maxclass": "newobj",
                    "numinlets": 2,
                    "numoutlets": 2,
                    "outlettype": [ "", "" ],
                    "patching_rect": [ 3420.7317888736725, 280.48781156539917, 176.317076921463, 22.0 ],
                    "text": "gate 2",
                    "varname": "obj-227[1]"
                }
            },
            {
                "box": {
                    "id": "obj-268",
                    "maxclass": "newobj",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patcher": {
                        "fileversion": 1,
                        "appversion": {
                            "major": 9,
                            "minor": 1,
                            "revision": 0,
                            "architecture": "x64",
                            "modernui": 1
                        },
                        "classnamespace": "box",
                        "rect": [ 59.0, 107.0, 1000.0, 780.0 ],
                        "boxes": [
                            {
                                "box": {
                                    "id": "obj-242",
                                    "maxclass": "newobj",
                                    "numinlets": 1,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 50.0, 100.0, 47.0, 22.0 ],
                                    "text": "defer",
                                    "varname": "gp_defer"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-243",
                                    "maxclass": "newobj",
                                    "numinlets": 1,
                                    "numoutlets": 1,
                                    "outlettype": [ "buffer" ],
                                    "patching_rect": [ 50.0, 145.0, 93.0, 22.0 ],
                                    "text": "fluid.list2buf",
                                    "varname": "gp_l2b"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-245",
                                    "linecount": 2,
                                    "maxclass": "message",
                                    "numinlets": 2,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 50.0, 190.0, 70.0, 36.0 ],
                                    "text": "knearest $2",
                                    "varname": "gp_knn"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-246",
                                    "maxclass": "newobj",
                                    "numinlets": 1,
                                    "numoutlets": 2,
                                    "outlettype": [ "", "" ],
                                    "patching_rect": [ 50.0, 235.0, 278.0, 22.0 ],
                                    "text": "fluid.kdtree~ means.tree @numneighbours 1",
                                    "varname": "gp_tree"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-247",
                                    "maxclass": "newobj",
                                    "numinlets": 2,
                                    "numoutlets": 2,
                                    "outlettype": [ "", "" ],
                                    "patching_rect": [ 50.0, 280.0, 105.0, 22.0 ],
                                    "text": "route knearest",
                                    "varname": "gp_route"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-248",
                                    "maxclass": "newobj",
                                    "numinlets": 1,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 50.0, 325.0, 87.0, 22.0 ],
                                    "text": "fromsymbol",
                                    "varname": "gp_fromsym"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-249",
                                    "maxclass": "newobj",
                                    "numinlets": 1,
                                    "numoutlets": 3,
                                    "outlettype": [ "", "int", "int" ],
                                    "patching_rect": [ 50.0, 370.0, 58.0, 22.0 ],
                                    "text": "change",
                                    "varname": "gp_change"
                                }
                            },
                            {
                                "box": {
                                    "comment": "",
                                    "id": "obj-264",
                                    "index": 1,
                                    "maxclass": "inlet",
                                    "numinlets": 0,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 50.0, 40.0, 30.0, 30.0 ]
                                }
                            },
                            {
                                "box": {
                                    "comment": "",
                                    "id": "obj-266",
                                    "index": 2,
                                    "maxclass": "inlet",
                                    "numinlets": 0,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 85.0, 40.0, 30.0, 30.0 ]
                                }
                            },
                            {
                                "box": {
                                    "comment": "",
                                    "id": "obj-267",
                                    "index": 1,
                                    "maxclass": "outlet",
                                    "numinlets": 1,
                                    "numoutlets": 0,
                                    "patching_rect": [ 50.0, 452.0, 30.0, 30.0 ]
                                }
                            }
                        ],
                        "lines": [
                            {
                                "patchline": {
                                    "destination": [ "obj-243", 0 ],
                                    "source": [ "obj-242", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-245", 0 ],
                                    "source": [ "obj-243", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-246", 0 ],
                                    "source": [ "obj-245", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-247", 0 ],
                                    "source": [ "obj-246", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-248", 0 ],
                                    "source": [ "obj-247", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-249", 0 ],
                                    "source": [ "obj-248", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-267", 0 ],
                                    "source": [ "obj-249", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-242", 0 ],
                                    "source": [ "obj-264", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-246", 0 ],
                                    "source": [ "obj-266", 0 ]
                                }
                            }
                        ]
                    },
                    "patching_rect": [ 3578.0488657951355, 363.41464281082153, 130.0, 22.0 ],
                    "text": "p kdtree lookup means",
                    "varname": "obj-226[1]"
                }
            },
            {
                "box": {
                    "id": "obj-224",
                    "maxclass": "newobj",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "int" ],
                    "patching_rect": [ 3167.0, 770.0, 29.5, 22.0 ],
                    "text": "* 2",
                    "varname": "obj-226"
                }
            },
            {
                "box": {
                    "id": "obj-159",
                    "maxclass": "newobj",
                    "numinlets": 0,
                    "numoutlets": 3,
                    "outlettype": [ "", "", "" ],
                    "patcher": {
                        "fileversion": 1,
                        "appversion": {
                            "major": 9,
                            "minor": 1,
                            "revision": 0,
                            "architecture": "x64",
                            "modernui": 1
                        },
                        "classnamespace": "box",
                        "rect": [ 59.0, 107.0, 1000.0, 780.0 ],
                        "boxes": [
                            {
                                "box": {
                                    "comment": "",
                                    "id": "obj-12",
                                    "index": 3,
                                    "maxclass": "outlet",
                                    "numinlets": 1,
                                    "numoutlets": 0,
                                    "patching_rect": [ 481.0, 301.0, 30.0, 30.0 ]
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-11",
                                    "maxclass": "newobj",
                                    "numinlets": 2,
                                    "numoutlets": 2,
                                    "outlettype": [ "", "" ],
                                    "patching_rect": [ 481.0, 195.0, 102.0, 22.0 ],
                                    "text": "route button_id_1"
                                }
                            },
                            {
                                "box": {
                                    "comment": "",
                                    "id": "obj-9",
                                    "index": 2,
                                    "maxclass": "outlet",
                                    "numinlets": 1,
                                    "numoutlets": 0,
                                    "patching_rect": [ 358.0, 301.0, 30.0, 30.0 ]
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-6",
                                    "maxclass": "newobj",
                                    "numinlets": 2,
                                    "numoutlets": 2,
                                    "outlettype": [ "", "" ],
                                    "patching_rect": [ 358.0, 195.0, 102.0, 22.0 ],
                                    "text": "route button_id_0"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-134",
                                    "maxclass": "newobj",
                                    "numinlets": 2,
                                    "numoutlets": 1,
                                    "outlettype": [ "float" ],
                                    "patching_rect": [ 149.0, 215.0, 31.0, 22.0 ],
                                    "text": "* -1.",
                                    "varname": "obj-7"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-133",
                                    "maxclass": "newobj",
                                    "numinlets": 2,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 50.0, 301.0, 118.0, 22.0 ],
                                    "text": "pack f f",
                                    "varname": "obj-6"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-132",
                                    "maxclass": "newobj",
                                    "numinlets": 6,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 149.0, 243.5, 94.0, 22.0 ],
                                    "text": "scale -1. 1. 0. 1.",
                                    "varname": "obj-5"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-131",
                                    "maxclass": "newobj",
                                    "numinlets": 6,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 50.0, 239.0, 94.0, 22.0 ],
                                    "text": "scale -1. 1. 0. 1.",
                                    "varname": "obj-4"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-126",
                                    "maxclass": "newobj",
                                    "numinlets": 2,
                                    "numoutlets": 2,
                                    "outlettype": [ "", "" ],
                                    "patching_rect": [ 149.0, 171.23080253601074, 90.0, 22.0 ],
                                    "text": "route axis_id_3",
                                    "varname": "obj-3"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-107",
                                    "maxclass": "newobj",
                                    "numinlets": 2,
                                    "numoutlets": 2,
                                    "outlettype": [ "", "" ],
                                    "patching_rect": [ 50.0, 171.23080253601074, 90.0, 22.0 ],
                                    "text": "route axis_id_2",
                                    "varname": "obj-2"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-97",
                                    "maxclass": "newobj",
                                    "numinlets": 1,
                                    "numoutlets": 3,
                                    "outlettype": [ "", "", "" ],
                                    "patching_rect": [ 50.0, 100.0, 59.0, 22.0 ],
                                    "text": "gamepad",
                                    "varname": "obj-1"
                                }
                            },
                            {
                                "box": {
                                    "comment": "",
                                    "id": "obj-155",
                                    "index": 1,
                                    "maxclass": "outlet",
                                    "numinlets": 1,
                                    "numoutlets": 0,
                                    "patching_rect": [ 50.0, 383.0, 30.0, 30.0 ],
                                    "varname": "obj-0"
                                }
                            }
                        ],
                        "lines": [
                            {
                                "patchline": {
                                    "destination": [ "obj-131", 0 ],
                                    "source": [ "obj-107", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-12", 0 ],
                                    "source": [ "obj-11", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-134", 0 ],
                                    "source": [ "obj-126", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-133", 0 ],
                                    "source": [ "obj-131", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-133", 1 ],
                                    "source": [ "obj-132", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-155", 0 ],
                                    "source": [ "obj-133", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-132", 0 ],
                                    "source": [ "obj-134", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-9", 0 ],
                                    "source": [ "obj-6", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-107", 0 ],
                                    "order": 3,
                                    "source": [ "obj-97", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-11", 0 ],
                                    "order": 0,
                                    "source": [ "obj-97", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-126", 0 ],
                                    "order": 2,
                                    "source": [ "obj-97", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-6", 0 ],
                                    "order": 1,
                                    "source": [ "obj-97", 0 ]
                                }
                            }
                        ]
                    },
                    "patching_rect": [ 3578.0488657951355, 223.17073702812195, 71.0, 22.0 ],
                    "text": "p Gamepad",
                    "varname": "obj-225"
                }
            },
            {
                "box": {
                    "id": "obj-71",
                    "maxclass": "newobj",
                    "numinlets": 0,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 2827.0, 421.5, 85.0, 22.0 ],
                    "text": "r bang_cluster",
                    "varname": "obj-224[1]"
                }
            },
            {
                "box": {
                    "id": "obj-25",
                    "maxclass": "message",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 3313.4147131443024, -140.24390578269958, 115.0, 22.0 ],
                    "text": "bounds $1 $2 $3 $4",
                    "varname": "obj-228[1]"
                }
            },
            {
                "box": {
                    "id": "obj-469",
                    "maxclass": "newobj",
                    "numinlets": 0,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 3313.4147131443024, -196.34146809577942, 55.0, 22.0 ],
                    "text": "r bounds",
                    "varname": "obj-224"
                }
            },
            {
                "box": {
                    "id": "obj-455",
                    "maxclass": "message",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 3250.000077486038, -140.24390578269958, 57.0, 22.0 ],
                    "text": "list $1 $2",
                    "varname": "obj-228"
                }
            },
            {
                "box": {
                    "id": "obj-453",
                    "maxclass": "newobj",
                    "numinlets": 0,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 3250.000077486038, -196.34146809577942, 53.0, 22.0 ],
                    "text": "r anchor",
                    "varname": "obj-227"
                }
            },
            {
                "box": {
                    "id": "obj-450",
                    "linecount": 6,
                    "maxclass": "comment",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 3479.268375635147, 969.5122182369232, 150.0, 89.0 ],
                    "text": "decido con il selettore sopra quale specifico mean far uscire, se combacia esce solo il means assegnato, gli altri non escono ",
                    "varname": "obj-222"
                }
            },
            {
                "box": {
                    "id": "obj-448",
                    "maxclass": "comment",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 3346.341543197632, 907.3170948028564, 97.56097793579102, 20.0 ],
                    "text": "numero punto id",
                    "varname": "obj-221"
                }
            },
            {
                "box": {
                    "id": "obj-445",
                    "maxclass": "comment",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 3550.0000846385956, 907.3170948028564, 110.97561240196228, 20.0 ],
                    "text": "numero di mean",
                    "varname": "obj-220"
                }
            },
            {
                "box": {
                    "id": "obj-441",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "outlettype": [ "bang" ],
                    "patching_rect": [ 3297.5610542297363, 609.7561120986938, 22.0, 22.0 ],
                    "text": "t b",
                    "varname": "obj-219[2]"
                }
            },
            {
                "box": {
                    "id": "obj-437",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 2,
                    "outlettype": [ "bang", "bang" ],
                    "patching_rect": [ 3801.0, 750.0000178813934, 32.0, 22.0 ],
                    "text": "t b b",
                    "varname": "obj-218"
                }
            },
            {
                "box": {
                    "id": "obj-436",
                    "maxclass": "newobj",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "bang" ],
                    "patching_rect": [ 3801.0, 647.0, 61.0, 22.0 ],
                    "text": "delay 300",
                    "varname": "obj-217"
                }
            },
            {
                "box": {
                    "id": "obj-412",
                    "maxclass": "newobj",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "int" ],
                    "patching_rect": [ 3166.0, 318.2926905155182, 29.5, 22.0 ],
                    "text": "- 1",
                    "varname": "obj-216"
                }
            },
            {
                "box": {
                    "id": "obj-406",
                    "maxclass": "newobj",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "bang" ],
                    "patching_rect": [ 3697.0, 647.0, 61.0, 22.0 ],
                    "text": "delay 200",
                    "varname": "obj-215"
                }
            },
            {
                "box": {
                    "id": "obj-396",
                    "maxclass": "newobj",
                    "numinlets": 2,
                    "numoutlets": 2,
                    "outlettype": [ "float", "int" ],
                    "patching_rect": [ 4141.46341919899, 1100.0000262260437, 71.0, 22.0 ],
                    "text": "minimum 0.",
                    "varname": "obj-212"
                }
            },
            {
                "box": {
                    "id": "obj-397",
                    "maxclass": "newobj",
                    "numinlets": 2,
                    "numoutlets": 2,
                    "outlettype": [ "float", "int" ],
                    "patching_rect": [ 4237.8048849105835, 1100.0000262260437, 74.0, 22.0 ],
                    "text": "maximum 0.",
                    "varname": "obj-211"
                }
            },
            {
                "box": {
                    "id": "obj-395",
                    "maxclass": "newobj",
                    "numinlets": 2,
                    "numoutlets": 2,
                    "outlettype": [ "", "" ],
                    "patching_rect": [ 4168.0, 1042.0, 156.0, 22.0 ],
                    "text": "zl.group @zlmaxsize 32767",
                    "varname": "obj-210"
                }
            },
            {
                "box": {
                    "id": "obj-390",
                    "maxclass": "newobj",
                    "numinlets": 2,
                    "numoutlets": 2,
                    "outlettype": [ "float", "int" ],
                    "patching_rect": [ 3950.0, 1106.0975873470306, 71.0, 22.0 ],
                    "text": "minimum 0.",
                    "varname": "obj-208[1]"
                }
            },
            {
                "box": {
                    "id": "obj-380",
                    "maxclass": "newobj",
                    "numinlets": 2,
                    "numoutlets": 2,
                    "outlettype": [ "float", "int" ],
                    "patching_rect": [ 4046.3414657115936, 1106.0975873470306, 74.0, 22.0 ],
                    "text": "maximum 0.",
                    "varname": "obj-206"
                }
            },
            {
                "box": {
                    "id": "obj-379",
                    "maxclass": "newobj",
                    "numinlets": 2,
                    "numoutlets": 2,
                    "outlettype": [ "", "" ],
                    "patching_rect": [ 3950.0, 1000.0, 237.0, 22.0 ],
                    "text": "zl.slice 1",
                    "varname": "obj-205"
                }
            },
            {
                "box": {
                    "id": "obj-374",
                    "maxclass": "newobj",
                    "numinlets": 2,
                    "numoutlets": 2,
                    "outlettype": [ "", "" ],
                    "patching_rect": [ 3950.0, 1042.0, 156.0, 22.0 ],
                    "text": "zl.group @zlmaxsize 32767",
                    "varname": "obj-204"
                }
            },
            {
                "box": {
                    "id": "obj-316",
                    "linecount": 11,
                    "maxclass": "comment",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 3923.5, 440.0, 153.0, 158.0 ],
                    "text": "aggiorno il dataset con il bang del training e popolo il coll, mando i punti id in uscita dal labelset per triggerare gli indici compatibili nel coll e traduco i punti id in coordinate nel plottere di conseguenza output solo dei valori x/y di tutti i punti in un singolo cluster",
                    "varname": "obj-219[1]"
                }
            },
            {
                "box": {
                    "id": "obj-309",
                    "maxclass": "newobj",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "bang" ],
                    "patching_rect": [ 4152.0, 706.0, 54.0, 22.0 ],
                    "text": "delay 50",
                    "varname": "obj-205[1]"
                }
            },
            {
                "box": {
                    "id": "obj-304",
                    "maxclass": "newobj",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "bang" ],
                    "patching_rect": [ 3949.5, 668.0, 61.0, 22.0 ],
                    "text": "delay 100",
                    "varname": "obj-209"
                }
            },
            {
                "box": {
                    "id": "obj-303",
                    "maxclass": "newobj",
                    "numinlets": 0,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 3949.5, 617.0, 85.0, 22.0 ],
                    "text": "r bang_cluster",
                    "varname": "obj-208"
                }
            },
            {
                "box": {
                    "id": "obj-302",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 1701.0, 53.0, 87.0, 22.0 ],
                    "text": "s bang_cluster",
                    "varname": "obj-207"
                }
            },
            {
                "box": {
                    "id": "obj-274",
                    "linecount": 4,
                    "maxclass": "comment",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 3479.268375635147, 470.73171854019165, 150.0, 62.0 ],
                    "text": "selettore punti id appartenenti al numero del means+cluster selezionato",
                    "varname": "obj-219"
                }
            },
            {
                "box": {
                    "id": "obj-327",
                    "maxclass": "comment",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 3278.048858642578, 785.3658723831177, 127.0, 20.0 ],
                    "text": "INDICE MEANS x/y",
                    "varname": "obj-187"
                }
            },
            {
                "box": {
                    "id": "obj-323",
                    "linecount": 2,
                    "maxclass": "comment",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 3224.390320777893, 1042.6829516887665, 117.07317352294922, 34.0 ],
                    "text": "valori ancora pendolo xy",
                    "varname": "obj-186"
                }
            },
            {
                "box": {
                    "id": "obj-293",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 2055.1665959358215, 272.30771827697754, 30.0, 22.0 ],
                    "text": "s xy",
                    "varname": "obj-180"
                }
            },
            {
                "box": {
                    "id": "obj-207",
                    "maxclass": "newobj",
                    "numinlets": 2,
                    "numoutlets": 2,
                    "outlettype": [ "", "" ],
                    "patching_rect": [ 3080.0, 854.2650589942932, 38.0, 22.0 ],
                    "text": "zl.reg",
                    "varname": "obj-171"
                }
            },
            {
                "box": {
                    "id": "obj-195",
                    "maxclass": "newobj",
                    "numinlets": 2,
                    "numoutlets": 2,
                    "outlettype": [ "", "" ],
                    "patching_rect": [ 3171.0, 938.0, 55.0, 22.0 ],
                    "text": "zl.slice 2",
                    "varname": "obj-168"
                }
            },
            {
                "box": {
                    "fontsize": 33.331911206804115,
                    "id": "obj-186",
                    "maxclass": "number",
                    "maximum": 7,
                    "minimum": 0,
                    "numinlets": 1,
                    "numoutlets": 2,
                    "outlettype": [ "", "bang" ],
                    "parameter_enable": 0,
                    "patching_rect": [ 3250.000077486038, 478.048791885376, 218.0, 47.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 1165.2861874103546, 671.5843621492386, 110.9375, 47.0 ],
                    "varname": "obj-167"
                }
            },
            {
                "box": {
                    "id": "obj-165",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 2,
                    "outlettype": [ "bang", "int" ],
                    "patching_rect": [ 3160.5, 819.2650589942932, 29.5, 22.0 ],
                    "text": "t b i",
                    "varname": "obj-166"
                }
            },
            {
                "box": {
                    "id": "obj-163",
                    "maxclass": "newobj",
                    "numinlets": 2,
                    "numoutlets": 2,
                    "outlettype": [ "", "" ],
                    "patching_rect": [ 3080.0, 891.0, 110.0, 22.0 ],
                    "text": "zl.slice",
                    "varname": "obj-165[1]"
                }
            },
            {
                "box": {
                    "id": "obj-151",
                    "maxclass": "newobj",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "int" ],
                    "patching_rect": [ 3112.0, 781.2771054506302, 29.5, 22.0 ],
                    "text": "* 2",
                    "varname": "obj-164[1]"
                }
            },
            {
                "box": {
                    "id": "obj-150",
                    "maxclass": "newobj",
                    "numinlets": 2,
                    "numoutlets": 2,
                    "outlettype": [ "", "" ],
                    "patching_rect": [ 3080.0, 819.2650589942932, 51.0, 22.0 ],
                    "text": "zl.group",
                    "varname": "obj-163[1]"
                }
            },
            {
                "box": {
                    "id": "obj-112",
                    "maxclass": "newobj",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "bang" ],
                    "patching_rect": [ 2919.0, 623.0, 61.0, 22.0 ],
                    "text": "delay 600",
                    "varname": "obj-162"
                }
            },
            {
                "box": {
                    "border": 0,
                    "filename": "fluid.plotter",
                    "id": "obj-241",
                    "maxclass": "jsui",
                    "numinlets": 2,
                    "numoutlets": 2,
                    "outlettype": [ "", "" ],
                    "parameter_enable": 0,
                    "patching_rect": [ 1854.1665959358215, 325.0, 213.0, 213.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 954.1269248723984, 38.43976402282715, 213.0, 213.0 ],
                    "varname": "obj-161"
                }
            },
            {
                "box": {
                    "id": "obj-238",
                    "maxclass": "newobj",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "bang" ],
                    "patching_rect": [ 2759.0, 623.0, 61.0, 22.0 ],
                    "text": "delay 200",
                    "varname": "obj-160"
                }
            },
            {
                "box": {
                    "id": "obj-237",
                    "maxclass": "newobj",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "bang" ],
                    "patching_rect": [ 2839.0, 623.0, 61.0, 22.0 ],
                    "text": "delay 400",
                    "varname": "obj-159[1]"
                }
            },
            {
                "box": {
                    "id": "obj-236",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 3,
                    "outlettype": [ "bang", "bang", "bang" ],
                    "patching_rect": [ 2759.0, 580.0, 179.0, 22.0 ],
                    "text": "t b b b",
                    "varname": "obj-158"
                }
            },
            {
                "box": {
                    "fontsize": 34.51453083716221,
                    "id": "obj-235",
                    "maxclass": "number",
                    "numinlets": 1,
                    "numoutlets": 2,
                    "outlettype": [ "", "bang" ],
                    "parameter_enable": 0,
                    "patching_rect": [ 2759.0, 474.0, 90.0, 48.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 978.3132891654968, 671.0843621492386, 110.9375, 48.0 ],
                    "varname": "obj-157[1]"
                }
            },
            {
                "box": {
                    "id": "obj-233",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 2759.0, 530.0, 121.0, 22.0 ],
                    "text": "prepend numclusters",
                    "varname": "obj-156[1]"
                }
            },
            {
                "box": {
                    "id": "obj-169",
                    "maxclass": "button",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "outlettype": [ "bang" ],
                    "parameter_enable": 0,
                    "patching_rect": [ 2919.0, 742.0, 24.0, 24.0 ],
                    "varname": "obj-155[1]"
                }
            },
            {
                "box": {
                    "id": "obj-170",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 2,
                    "outlettype": [ "", "" ],
                    "patcher": {
                        "fileversion": 1,
                        "appversion": {
                            "major": 9,
                            "minor": 1,
                            "revision": 0,
                            "architecture": "x64",
                            "modernui": 1
                        },
                        "classnamespace": "box",
                        "rect": [ 134.0, 134.0, 781.0, 485.0 ],
                        "boxes": [
                            {
                                "box": {
                                    "comment": "",
                                    "id": "obj-9",
                                    "index": 2,
                                    "maxclass": "outlet",
                                    "numinlets": 1,
                                    "numoutlets": 0,
                                    "patching_rect": [ 419.0, 299.0, 30.0, 30.0 ]
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-10",
                                    "maxclass": "newobj",
                                    "numinlets": 1,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 213.0, 216.0, 47.0, 22.0 ],
                                    "text": "dict.iter"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-8",
                                    "maxclass": "newobj",
                                    "numinlets": 1,
                                    "numoutlets": 2,
                                    "outlettype": [ "", "" ],
                                    "patching_rect": [ 213.0, 180.0, 99.0, 22.0 ],
                                    "saved_object_attributes": {
                                        "legacy": 1
                                    },
                                    "text": "dict.unpack data:"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-6",
                                    "maxclass": "newobj",
                                    "numinlets": 2,
                                    "numoutlets": 2,
                                    "outlettype": [ "", "" ],
                                    "patching_rect": [ 213.0, 138.0, 74.0, 22.0 ],
                                    "text": "route dump"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-12",
                                    "maxclass": "message",
                                    "numinlets": 2,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 15.0, 58.0, 41.0, 22.0 ],
                                    "text": "dump"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-7",
                                    "maxclass": "newobj",
                                    "numinlets": 1,
                                    "numoutlets": 2,
                                    "outlettype": [ "", "" ],
                                    "patching_rect": [ 15.0, 98.0, 217.0, 22.0 ],
                                    "text": "fluid.dataset~ audio_slicenorm.means"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-13",
                                    "linecount": 2,
                                    "maxclass": "comment",
                                    "numinlets": 1,
                                    "numoutlets": 0,
                                    "patching_rect": [ 570.0, 386.95454399999994, 150.0, 34.0 ],
                                    "text": "This plots the position of our means as seeds"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-5",
                                    "maxclass": "newobj",
                                    "numinlets": 2,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 213.0, 337.0, 29.5, 22.0 ],
                                    "text": "join"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-4",
                                    "maxclass": "newobj",
                                    "numinlets": 2,
                                    "numoutlets": 2,
                                    "outlettype": [ "", "" ],
                                    "patching_rect": [ 213.0, 292.0, 93.0, 22.0 ],
                                    "text": "combine i mean"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-2",
                                    "maxclass": "newobj",
                                    "numinlets": 2,
                                    "numoutlets": 2,
                                    "outlettype": [ "", "" ],
                                    "patching_rect": [ 213.0, 254.0, 55.0, 22.0 ],
                                    "text": "zl.slice 1"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-32",
                                    "maxclass": "message",
                                    "numinlets": 2,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 430.0, 392.45454399999994, 117.0, 22.0 ],
                                    "text": "pointcolor $1 1 1 1 1"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-31",
                                    "maxclass": "message",
                                    "numinlets": 2,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 331.0, 392.45454399999994, 83.0, 22.0 ],
                                    "text": "pointsize $1 2"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-29",
                                    "maxclass": "message",
                                    "numinlets": 2,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 213.0, 392.45454399999994, 108.0, 22.0 ],
                                    "text": "setpoint $1 $2 $3"
                                }
                            },
                            {
                                "box": {
                                    "comment": "",
                                    "id": "obj-1",
                                    "index": 1,
                                    "maxclass": "inlet",
                                    "numinlets": 0,
                                    "numoutlets": 1,
                                    "outlettype": [ "bang" ],
                                    "patching_rect": [ 15.0, 15.000014999999962, 30.0, 30.0 ]
                                }
                            },
                            {
                                "box": {
                                    "comment": "",
                                    "id": "obj-3",
                                    "index": 1,
                                    "maxclass": "outlet",
                                    "numinlets": 1,
                                    "numoutlets": 0,
                                    "patching_rect": [ 213.0, 441.45454399999994, 30.0, 30.0 ]
                                }
                            }
                        ],
                        "lines": [
                            {
                                "patchline": {
                                    "destination": [ "obj-12", 0 ],
                                    "source": [ "obj-1", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-2", 0 ],
                                    "source": [ "obj-10", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-7", 0 ],
                                    "source": [ "obj-12", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-4", 0 ],
                                    "source": [ "obj-2", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-5", 1 ],
                                    "midpoints": [ 258.5, 287.0, 200.0, 287.0, 200.0, 324.0, 233.0, 324.0 ],
                                    "order": 1,
                                    "source": [ "obj-2", 1 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-9", 0 ],
                                    "order": 0,
                                    "source": [ "obj-2", 1 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-3", 0 ],
                                    "midpoints": [ 222.5, 416.0, 222.5, 416.0 ],
                                    "source": [ "obj-29", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-3", 0 ],
                                    "midpoints": [ 340.5, 428.0, 222.5, 428.0 ],
                                    "source": [ "obj-31", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-3", 0 ],
                                    "midpoints": [ 439.5, 428.0, 222.5, 428.0 ],
                                    "source": [ "obj-32", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-5", 0 ],
                                    "source": [ "obj-4", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-29", 0 ],
                                    "midpoints": [ 222.5, 382.22727199999997, 222.5, 382.22727199999997 ],
                                    "order": 2,
                                    "source": [ "obj-5", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-31", 0 ],
                                    "midpoints": [ 222.5, 382.22727199999997, 340.5, 382.22727199999997 ],
                                    "order": 1,
                                    "source": [ "obj-5", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-32", 0 ],
                                    "midpoints": [ 222.5, 382.22727199999997, 439.5, 382.22727199999997 ],
                                    "order": 0,
                                    "source": [ "obj-5", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-8", 0 ],
                                    "source": [ "obj-6", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-6", 0 ],
                                    "source": [ "obj-7", 1 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-10", 0 ],
                                    "source": [ "obj-8", 0 ]
                                }
                            }
                        ],
                        "styles": [
                            {
                                "name": "max6box",
                                "default": {
                                    "accentcolor": [ 0.8, 0.839216, 0.709804, 1.0 ],
                                    "bgcolor": [ 1.0, 1.0, 1.0, 0.5 ],
                                    "textcolor_inverse": [ 0.0, 0.0, 0.0, 1.0 ]
                                },
                                "parentstyle": "",
                                "multi": 0
                            },
                            {
                                "name": "max6inlet",
                                "default": {
                                    "color": [ 0.423529, 0.372549, 0.27451, 1.0 ]
                                },
                                "parentstyle": "",
                                "multi": 0
                            },
                            {
                                "name": "max6message",
                                "default": {
                                    "bgfillcolor": {
                                        "angle": 270.0,
                                        "autogradient": 0,
                                        "color": [ 0.290196, 0.309804, 0.301961, 1.0 ],
                                        "color1": [ 0.866667, 0.866667, 0.866667, 1.0 ],
                                        "color2": [ 0.788235, 0.788235, 0.788235, 1.0 ],
                                        "proportion": 0.39,
                                        "type": "gradient"
                                    },
                                    "textcolor_inverse": [ 0.0, 0.0, 0.0, 1.0 ]
                                },
                                "parentstyle": "max6box",
                                "multi": 0
                            },
                            {
                                "name": "max6outlet",
                                "default": {
                                    "color": [ 0.0, 0.454902, 0.498039, 1.0 ]
                                },
                                "parentstyle": "",
                                "multi": 0
                            }
                        ]
                    },
                    "patching_rect": [ 2919.0, 784.0, 180.0, 22.0 ],
                    "text": "p \"plot means\"",
                    "varname": "obj-154[1]"
                }
            },
            {
                "box": {
                    "id": "obj-171",
                    "maxclass": "message",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 2839.0, 690.0, 191.0, 22.0 ],
                    "text": "getmeans audio_slicenorm.means",
                    "varname": "obj-153[1]"
                }
            },
            {
                "box": {
                    "id": "obj-176",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patcher": {
                        "fileversion": 1,
                        "appversion": {
                            "major": 9,
                            "minor": 1,
                            "revision": 0,
                            "architecture": "x64",
                            "modernui": 1
                        },
                        "classnamespace": "box",
                        "rect": [ 75.0, 121.0, 280.0, 243.0 ],
                        "boxes": [
                            {
                                "box": {
                                    "id": "obj-18",
                                    "maxclass": "message",
                                    "numinlets": 2,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 15.0, 91.0, 41.0, 22.0 ],
                                    "text": "dump"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-16",
                                    "maxclass": "newobj",
                                    "numinlets": 2,
                                    "numoutlets": 2,
                                    "outlettype": [ "", "" ],
                                    "patching_rect": [ 15.0, 56.0, 91.0, 22.0 ],
                                    "text": "route fitpredict"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-15",
                                    "maxclass": "newobj",
                                    "numinlets": 2,
                                    "numoutlets": 2,
                                    "outlettype": [ "", "" ],
                                    "patching_rect": [ 194.0, 159.5, 74.0, 22.0 ],
                                    "text": "route dump"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-55",
                                    "maxclass": "newobj",
                                    "numinlets": 1,
                                    "numoutlets": 2,
                                    "outlettype": [ "", "" ],
                                    "patching_rect": [ 15.0, 126.0, 198.0, 22.0 ],
                                    "text": "fluid.labelset~ pendulum_labels"
                                }
                            },
                            {
                                "box": {
                                    "comment": "",
                                    "id": "obj-6",
                                    "index": 1,
                                    "maxclass": "inlet",
                                    "numinlets": 0,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 15.0, 12.0, 30.0, 30.0 ]
                                }
                            },
                            {
                                "box": {
                                    "comment": "",
                                    "id": "obj-7",
                                    "index": 1,
                                    "maxclass": "outlet",
                                    "numinlets": 1,
                                    "numoutlets": 0,
                                    "patching_rect": [ 194.0, 196.5, 30.0, 30.0 ]
                                }
                            }
                        ],
                        "lines": [
                            {
                                "patchline": {
                                    "destination": [ "obj-7", 0 ],
                                    "source": [ "obj-15", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-18", 0 ],
                                    "source": [ "obj-16", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-55", 0 ],
                                    "source": [ "obj-18", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-15", 0 ],
                                    "source": [ "obj-55", 1 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-16", 0 ],
                                    "source": [ "obj-6", 0 ]
                                }
                            }
                        ]
                    },
                    "patching_rect": [ 2759.0, 795.0, 104.0, 22.0 ],
                    "text": "p \"assign colors\"",
                    "varname": "obj-152[2]"
                }
            },
            {
                "box": {
                    "id": "obj-177",
                    "maxclass": "message",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 2759.0, 656.0, 271.0, 22.0 ],
                    "text": "clear, fitpredict audio_slicenorm pendulum_labels",
                    "varname": "obj-151[1]"
                }
            },
            {
                "box": {
                    "id": "obj-181",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 2,
                    "outlettype": [ "", "" ],
                    "patching_rect": [ 2759.0, 755.0, 83.0, 22.0 ],
                    "text": "fluid.kmeans~",
                    "varname": "obj-150[1]"
                }
            },
            {
                "box": {
                    "filename": "pendolo_jsui.js",
                    "id": "obj-135",
                    "maxclass": "v8ui",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "parameter_enable": 0,
                    "patching_rect": [ 2919.0, 325.6097638607025, 223.0, 153.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 1349.3976402282715, 450.6024262905121, 353.0120612382889, 241.40964603424072 ],
                    "textfile": {
                        "filename": "pendolo_jsui.js",
                        "flags": 0,
                        "embed": 0,
                        "autowatch": 1
                    },
                    "varname": "obj-152[1]"
                }
            },
            {
                "box": {
                    "fontsize": 35.034881121750594,
                    "format": 6,
                    "id": "obj-129",
                    "maxclass": "flonum",
                    "numinlets": 1,
                    "numoutlets": 2,
                    "outlettype": [ "", "bang" ],
                    "parameter_enable": 0,
                    "patching_rect": [ 2784.5, -296.3414704799652, 134.0, 49.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 1219.2771534919739, 450.6024262905121, 114.21316754817963, 49.0 ],
                    "varname": "obj-149[1]"
                }
            },
            {
                "box": {
                    "id": "obj-127",
                    "maxclass": "button",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "outlettype": [ "bang" ],
                    "parameter_enable": 0,
                    "patching_rect": [ 2612.1951842308044, -230.48781037330627, 24.0, 24.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 967.4699152708054, 431.3253171443939, 67.46988201141357, 67.46988201141357 ],
                    "varname": "obj-148[1]"
                }
            },
            {
                "box": {
                    "id": "obj-121",
                    "maxclass": "message",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 2612.1951842308044, -178.0487847328186, 35.0, 22.0 ],
                    "text": "reset",
                    "varname": "obj-147[1]"
                }
            },
            {
                "box": {
                    "format": 6,
                    "id": "obj-118",
                    "maxclass": "flonum",
                    "numinlets": 1,
                    "numoutlets": 2,
                    "outlettype": [ "", "bang" ],
                    "parameter_enable": 0,
                    "patching_rect": [ 3090.829273700714, -191.46341919898987, 50.0, 22.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 1249.3976365327835, 586.7470096349716, 53.01205015182495, 22.0 ],
                    "varname": "obj-146[1]"
                }
            },
            {
                "box": {
                    "format": 6,
                    "id": "obj-110",
                    "maxclass": "flonum",
                    "numinlets": 1,
                    "numoutlets": 2,
                    "outlettype": [ "", "bang" ],
                    "parameter_enable": 0,
                    "patching_rect": [ 3021.317076921463, -191.46341919898987, 50.0, 22.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 1165.0602840185165, 586.7470096349716, 53.01205015182495, 22.0 ],
                    "varname": "obj-145"
                }
            },
            {
                "box": {
                    "format": 6,
                    "id": "obj-105",
                    "maxclass": "flonum",
                    "numinlets": 1,
                    "numoutlets": 2,
                    "outlettype": [ "", "bang" ],
                    "parameter_enable": 0,
                    "patching_rect": [ 2929.853660106659, -191.46341919898987, 50.0, 22.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 1072.2891962528229, 586.7470096349716, 53.01205015182495, 22.0 ],
                    "varname": "obj-144[1]"
                }
            },
            {
                "box": {
                    "format": 6,
                    "id": "obj-99",
                    "maxclass": "flonum",
                    "numinlets": 1,
                    "numoutlets": 2,
                    "outlettype": [ "", "bang" ],
                    "parameter_enable": 0,
                    "patching_rect": [ 2864.0, -191.46341919898987, 50.0, 22.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 974.6988312005997, 586.7470096349716, 53.01205015182495, 22.0 ],
                    "varname": "obj-143[1]"
                }
            },
            {
                "box": {
                    "id": "obj-95",
                    "maxclass": "message",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 3090.829273700714, -143.90244245529175, 57.0, 22.0 ],
                    "text": "passo $1",
                    "varname": "obj-142[1]"
                }
            },
            {
                "box": {
                    "id": "obj-96",
                    "maxclass": "message",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 3021.317076921463, -143.90244245529175, 55.0, 22.0 ],
                    "text": "attrito $1",
                    "varname": "obj-141"
                }
            },
            {
                "box": {
                    "id": "obj-93",
                    "maxclass": "message",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 2929.853660106659, -143.90244245529175, 80.0, 22.0 ],
                    "text": "lunghezza $1",
                    "varname": "obj-140"
                }
            },
            {
                "box": {
                    "id": "obj-64",
                    "maxclass": "message",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 2864.0, -143.90244245529175, 61.0, 22.0 ],
                    "text": "gravita $1",
                    "varname": "obj-139"
                }
            },
            {
                "box": {
                    "id": "obj-56",
                    "maxclass": "toggle",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "outlettype": [ "int" ],
                    "parameter_enable": 0,
                    "patching_rect": [ 2692.682991027832, -230.48781037330627, 24.0, 24.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 1093.9759440422058, 431.3253171443939, 87.41566556692123, 87.41566556692123 ],
                    "varname": "obj-138"
                }
            },
            {
                "box": {
                    "id": "obj-70",
                    "maxclass": "comment",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 718.0, 12.97561001777649, 78.0, 20.0 ],
                    "text": "Stop training",
                    "varname": "obj-135"
                }
            },
            {
                "box": {
                    "id": "obj-5",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 912.875, 11.97561001777649, 70.0, 22.0 ],
                    "text": "loadmess 1",
                    "varname": "obj-134"
                }
            },
            {
                "box": {
                    "id": "obj-209",
                    "maxclass": "number",
                    "numinlets": 1,
                    "numoutlets": 2,
                    "outlettype": [ "", "bang" ],
                    "parameter_enable": 0,
                    "patching_rect": [ 2579.0, 590.0, 50.0, 22.0 ],
                    "varname": "obj-133"
                }
            },
            {
                "box": {
                    "id": "obj-203",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 2,
                    "outlettype": [ "float", "float" ],
                    "patching_rect": [ 2479.0, 590.0, 69.16666666666652, 22.0 ],
                    "text": "unpack f f",
                    "varname": "obj-132"
                }
            },
            {
                "box": {
                    "id": "obj-199",
                    "maxclass": "button",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "outlettype": [ "bang" ],
                    "parameter_enable": 0,
                    "patching_rect": [ 2429.5, 589.0, 24.0, 24.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 810.4763072133064, 466.2650774717331, 56.62650811672211, 56.62650811672211 ],
                    "varname": "obj-131"
                }
            },
            {
                "box": {
                    "id": "obj-200",
                    "maxclass": "button",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "outlettype": [ "bang" ],
                    "parameter_enable": 0,
                    "patching_rect": [ 2379.6666666666665, 589.0, 24.0, 24.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 670.289181470871, 466.2650774717331, 56.62650811672211, 56.62650811672211 ],
                    "varname": "obj-130"
                }
            },
            {
                "box": {
                    "id": "obj-197",
                    "maxclass": "button",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "outlettype": [ "bang" ],
                    "parameter_enable": 0,
                    "patching_rect": [ 2329.8333333333335, 589.0, 24.0, 24.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 551.0, 466.2650774717331, 56.62650811672211, 56.62650811672211 ],
                    "varname": "obj-129"
                }
            },
            {
                "box": {
                    "id": "obj-194",
                    "maxclass": "button",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "outlettype": [ "bang" ],
                    "parameter_enable": 0,
                    "patching_rect": [ 2280.0, 589.0, 24.0, 24.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 431.3253171443939, 466.2650774717331, 56.62650811672211, 56.62650811672211 ],
                    "varname": "obj-128"
                }
            },
            {
                "box": {
                    "id": "obj-183",
                    "maxclass": "newobj",
                    "numinlets": 7,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patcher": {
                        "fileversion": 1,
                        "appversion": {
                            "major": 9,
                            "minor": 1,
                            "revision": 0,
                            "architecture": "x64",
                            "modernui": 1
                        },
                        "classnamespace": "box",
                        "rect": [ 34.0, 77.0, 1852.0, 921.0 ],
                        "boxes": [
                            {
                                "box": {
                                    "comment": "",
                                    "id": "obj-25",
                                    "index": 7,
                                    "maxclass": "inlet",
                                    "numinlets": 0,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 651.0, 101.0, 30.0, 30.0 ]
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-22",
                                    "maxclass": "newobj",
                                    "numinlets": 2,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 651.0, 149.0, 91.0, 22.0 ],
                                    "text": "gate 1"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-20",
                                    "maxclass": "newobj",
                                    "numinlets": 3,
                                    "numoutlets": 3,
                                    "outlettype": [ "bang", "bang", "" ],
                                    "patching_rect": [ 651.0, 239.0, 44.0, 22.0 ],
                                    "text": "sel 1 0"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-19",
                                    "maxclass": "toggle",
                                    "numinlets": 1,
                                    "numoutlets": 1,
                                    "outlettype": [ "int" ],
                                    "parameter_enable": 0,
                                    "patching_rect": [ 651.0, 204.0, 24.0, 24.0 ]
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-17",
                                    "maxclass": "message",
                                    "numinlets": 2,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 723.0, 54.0, 29.5, 22.0 ],
                                    "text": "poll"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-15",
                                    "maxclass": "newobj",
                                    "numinlets": 1,
                                    "numoutlets": 10,
                                    "outlettype": [ "int", "int", "int", "int", "int", "int", "int", "float", "float", "list" ],
                                    "patching_rect": [ 723.0, 109.0, 113.5, 22.0 ],
                                    "text": "mousestate"
                                }
                            },
                            {
                                "box": {
                                    "comment": "",
                                    "id": "obj-14",
                                    "index": 6,
                                    "maxclass": "inlet",
                                    "numinlets": 0,
                                    "numoutlets": 1,
                                    "outlettype": [ "float" ],
                                    "patching_rect": [ 427.0, 284.0, 30.0, 30.0 ]
                                }
                            },
                            {
                                "box": {
                                    "comment": "",
                                    "id": "obj-13",
                                    "index": 5,
                                    "maxclass": "inlet",
                                    "numinlets": 0,
                                    "numoutlets": 1,
                                    "outlettype": [ "float" ],
                                    "patching_rect": [ 386.0, 284.0, 30.0, 30.0 ]
                                }
                            },
                            {
                                "box": {
                                    "comment": "",
                                    "id": "obj-4",
                                    "index": 4,
                                    "maxclass": "inlet",
                                    "numinlets": 0,
                                    "numoutlets": 1,
                                    "outlettype": [ "bang" ],
                                    "patching_rect": [ 218.0, 284.0, 30.0, 30.0 ]
                                }
                            },
                            {
                                "box": {
                                    "comment": "",
                                    "id": "obj-5",
                                    "index": 3,
                                    "maxclass": "inlet",
                                    "numinlets": 0,
                                    "numoutlets": 1,
                                    "outlettype": [ "bang" ],
                                    "patching_rect": [ 174.0, 284.0, 30.0, 30.0 ]
                                }
                            },
                            {
                                "box": {
                                    "comment": "",
                                    "id": "obj-3",
                                    "index": 2,
                                    "maxclass": "inlet",
                                    "numinlets": 0,
                                    "numoutlets": 1,
                                    "outlettype": [ "bang" ],
                                    "patching_rect": [ 127.0, 284.0, 30.0, 30.0 ]
                                }
                            },
                            {
                                "box": {
                                    "comment": "",
                                    "id": "obj-2",
                                    "index": 1,
                                    "maxclass": "inlet",
                                    "numinlets": 0,
                                    "numoutlets": 1,
                                    "outlettype": [ "bang" ],
                                    "patching_rect": [ 81.0, 284.0, 30.0, 30.0 ]
                                }
                            },
                            {
                                "box": {
                                    "comment": "",
                                    "id": "obj-1",
                                    "index": 1,
                                    "maxclass": "outlet",
                                    "numinlets": 1,
                                    "numoutlets": 0,
                                    "patching_rect": [ 386.0, 521.0, 30.0, 30.0 ]
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-149",
                                    "maxclass": "newobj",
                                    "numinlets": 2,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 81.0, 424.0, 61.0, 22.0 ],
                                    "text": "pipe 1000"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-151",
                                    "maxclass": "message",
                                    "numinlets": 2,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 218.0, 349.0, 35.0, 22.0 ],
                                    "text": "clear"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-152",
                                    "maxclass": "message",
                                    "numinlets": 2,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 174.0, 349.0, 31.0, 22.0 ],
                                    "text": "play"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-160",
                                    "maxclass": "message",
                                    "numinlets": 2,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 127.0, 349.0, 31.0, 22.0 ],
                                    "text": "stop"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-161",
                                    "maxclass": "message",
                                    "numinlets": 2,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 81.0, 349.0, 43.0, 22.0 ],
                                    "text": "record"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-163",
                                    "maxclass": "newobj",
                                    "numinlets": 2,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 386.0, 469.0, 60.0, 22.0 ],
                                    "text": "pak f f"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-181",
                                    "maxclass": "newobj",
                                    "numinlets": 3,
                                    "numoutlets": 3,
                                    "outlettype": [ "", "", "" ],
                                    "patching_rect": [ 345.0, 417.0, 101.0, 22.0 ],
                                    "saved_object_attributes": {
                                        "embed": 0
                                    },
                                    "text": "mtr 2"
                                }
                            }
                        ],
                        "lines": [
                            {
                                "patchline": {
                                    "destination": [ "obj-181", 1 ],
                                    "source": [ "obj-13", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-181", 2 ],
                                    "source": [ "obj-14", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-181", 0 ],
                                    "midpoints": [ 90.5, 477.0, 330.0, 477.0, 330.0, 414.0, 354.5, 414.0 ],
                                    "source": [ "obj-149", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-22", 1 ],
                                    "source": [ "obj-15", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-181", 0 ],
                                    "midpoints": [ 227.5, 402.0, 354.5, 402.0 ],
                                    "source": [ "obj-151", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-181", 0 ],
                                    "midpoints": [ 183.5, 402.0, 354.5, 402.0 ],
                                    "source": [ "obj-152", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-181", 0 ],
                                    "midpoints": [ 136.5, 402.0, 354.5, 402.0 ],
                                    "source": [ "obj-160", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-149", 0 ],
                                    "midpoints": [ 90.5, 402.0 ],
                                    "source": [ "obj-161", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-1", 0 ],
                                    "source": [ "obj-163", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-15", 0 ],
                                    "source": [ "obj-17", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-163", 1 ],
                                    "source": [ "obj-181", 2 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-163", 0 ],
                                    "source": [ "obj-181", 1 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-20", 0 ],
                                    "source": [ "obj-19", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-161", 0 ],
                                    "source": [ "obj-2", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-19", 0 ],
                                    "source": [ "obj-22", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-22", 0 ],
                                    "source": [ "obj-25", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-160", 0 ],
                                    "source": [ "obj-3", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-151", 0 ],
                                    "source": [ "obj-4", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-152", 0 ],
                                    "source": [ "obj-5", 0 ]
                                }
                            }
                        ]
                    },
                    "patching_rect": [ 2280.0, 634.0, 318.0, 22.0 ],
                    "text": "p record gesture",
                    "varname": "obj-127"
                }
            },
            {
                "box": {
                    "id": "obj-143",
                    "maxclass": "newobj",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "bang" ],
                    "patching_rect": [ 2486.9457660019402, 980.0, 37.0, 22.0 ],
                    "text": "delay",
                    "varname": "obj-165"
                }
            },
            {
                "box": {
                    "id": "obj-142",
                    "maxclass": "toggle",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "outlettype": [ "int" ],
                    "parameter_enable": 0,
                    "patching_rect": [ 2285.542253136635, 741.0, 24.0, 24.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 72.28915929794312, 449.3976069688797, 57.191253662109375, 57.191253662109375 ],
                    "varname": "obj-164"
                }
            },
            {
                "box": {
                    "id": "obj-140",
                    "maxclass": "newobj",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 2285.542253136635, 786.0, 42.0, 22.0 ],
                    "text": "gate 1",
                    "varname": "obj-163"
                }
            },
            {
                "box": {
                    "id": "obj-1",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 1698.0, 644.0, 70.0, 22.0 ],
                    "text": "loadmess 0",
                    "varname": "obj-159"
                }
            },
            {
                "box": {
                    "buffername": "audio",
                    "id": "obj-172",
                    "maxclass": "waveform~",
                    "numinlets": 5,
                    "numoutlets": 6,
                    "outlettype": [ "float", "float", "float", "float", "list", "" ],
                    "patching_rect": [ 8.530482113361359, 430.1848164200783, 318.2926905155182, 65.63036715984344 ],
                    "presentation": 1,
                    "presentation_rect": [ 67.46988201141357, 156.62651181221008, 318.2926905155182, 65.63036715984344 ],
                    "varname": "obj-17[1]"
                }
            },
            {
                "box": {
                    "id": "obj-167",
                    "maxclass": "newobj",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "int" ],
                    "patching_rect": [ 1698.0, 742.0, 29.5, 22.0 ],
                    "text": "+ 1",
                    "varname": "obj-157"
                }
            },
            {
                "box": {
                    "id": "obj-166",
                    "items": [ "mono", ",", "stereo" ],
                    "maxclass": "umenu",
                    "numinlets": 1,
                    "numoutlets": 3,
                    "outlettype": [ "int", "", "" ],
                    "parameter_enable": 0,
                    "patching_rect": [ 1698.0, 694.0, 100.0, 22.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 229.2891629934311, 454.0602581501007, 96.38554573059082, 22.0 ],
                    "varname": "obj-156"
                }
            },
            {
                "box": {
                    "bubblesize": 30,
                    "id": "obj-158",
                    "maxclass": "preset",
                    "numinlets": 1,
                    "numoutlets": 5,
                    "outlettype": [ "preset", "int", "preset", "int", "" ],
                    "patching_rect": [ 1698.0, 786.0, 72.0, 37.0 ],
                    "preset_data": [
                        {
                            "number": 1,
                            "data": [ 22, "obj-157", "matrixctrl", "list", 0, 0, 1.0, 0, 1, 0.0, 1, 0, 0.0, 1, 1, 1.0, 2, 0, 0.0, 2, 1, 0.0 ]
                        },
                        {
                            "number": 2,
                            "data": [ 22, "obj-157", "matrixctrl", "list", 0, 0, 1.0, 0, 1, 0.0, 1, 0, 0.0, 1, 1, 0.0, 2, 0, 0.0, 2, 1, 1.0 ]
                        }
                    ],
                    "varname": "obj-155"
                }
            },
            {
                "box": {
                    "columns": 3,
                    "id": "obj-157",
                    "maxclass": "matrixctrl",
                    "numinlets": 1,
                    "numoutlets": 2,
                    "outlettype": [ "list", "list" ],
                    "parameter_enable": 0,
                    "patching_rect": [ 1698.0, 852.0, 65.0, 45.0 ],
                    "rows": 2,
                    "varname": "obj-154"
                }
            },
            {
                "box": {
                    "id": "obj-124",
                    "maxclass": "newobj",
                    "numinlets": 3,
                    "numoutlets": 3,
                    "outlettype": [ "signal", "signal", "" ],
                    "patching_rect": [ 1854.0, 1012.0, 253.0, 22.0 ],
                    "text": "matrix~ 3 2 @ramp 50",
                    "varname": "obj-153"
                }
            },
            {
                "box": {
                    "id": "obj-122",
                    "maxclass": "newobj",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "signal" ],
                    "patching_rect": [ 2088.0, 980.0, 40.0, 22.0 ],
                    "text": "*~ 0.3",
                    "varname": "obj-152"
                }
            },
            {
                "box": {
                    "id": "obj-116",
                    "maxclass": "newobj",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "signal" ],
                    "patching_rect": [ 1854.0, 963.0, 40.0, 22.0 ],
                    "text": "*~ 0.3",
                    "varname": "obj-151"
                }
            },
            {
                "box": {
                    "id": "obj-108",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 1854.0, 804.6154613494873, 25.0, 22.0 ],
                    "text": "iter",
                    "varname": "obj-150"
                }
            },
            {
                "box": {
                    "id": "obj-193",
                    "maxclass": "newobj",
                    "numinlets": 2,
                    "numoutlets": 2,
                    "outlettype": [ "", "" ],
                    "patching_rect": [ 1854.0, 755.384687423706, 69.0, 22.0 ],
                    "text": "zl.scramble",
                    "varname": "obj-149"
                }
            },
            {
                "box": {
                    "id": "obj-188",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 1854.0, 841.2650589942932, 71.0, 22.0 ],
                    "text": "fromsymbol",
                    "varname": "obj-148"
                }
            },
            {
                "box": {
                    "id": "obj-113",
                    "maxclass": "newobj",
                    "numinlets": 2,
                    "numoutlets": 2,
                    "outlettype": [ "", "" ],
                    "patching_rect": [ 1854.0, 715.3846836090088, 38.0, 22.0 ],
                    "text": "zl.reg",
                    "varname": "obj-147"
                }
            },
            {
                "box": {
                    "id": "obj-98",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 1854.0, 887.0, 79.0, 22.0 ],
                    "text": "prepend note",
                    "varname": "obj-146"
                }
            },
            {
                "box": {
                    "id": "obj-91",
                    "maxclass": "newobj",
                    "numinlets": 2,
                    "numoutlets": 7,
                    "outlettype": [ "signal", "signal", "", "", "", "", "" ],
                    "patching_rect": [ 1854.0, 930.0, 247.0, 22.0 ],
                    "text": "poly~ playback_plotter_POLY 32 @parallel 1",
                    "varname": "poly~"
                }
            },
            {
                "box": {
                    "id": "obj-45",
                    "maxclass": "newobj",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "int" ],
                    "patching_rect": [ 360.0, 677.0, 29.5, 22.0 ],
                    "text": "0",
                    "varname": "obj-144"
                }
            },
            {
                "box": {
                    "id": "obj-43",
                    "linecount": 4,
                    "maxclass": "comment",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 636.0, 624.0, 150.0, 62.0 ],
                    "text": "salvare il json dell'analisi per il progetto ambisonic, e renderizzare gli slice singoli",
                    "varname": "obj-143"
                }
            },
            {
                "box": {
                    "id": "obj-21",
                    "maxclass": "message",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 612.0, 511.1848164200783, 34.0, 22.0 ],
                    "text": "write",
                    "varname": "obj-142"
                }
            },
            {
                "box": {
                    "id": "obj-27",
                    "maxclass": "newobj",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "int" ],
                    "patching_rect": [ 190.0, 365.1848164200783, 29.5, 22.0 ],
                    "text": "100",
                    "varname": "obj-117[1]"
                }
            },
            {
                "box": {
                    "id": "obj-164",
                    "maxclass": "newobj",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "bang" ],
                    "patching_rect": [ 646.0, 340.0, 61.0, 22.0 ],
                    "text": "delay 500",
                    "varname": "obj-116[1]"
                }
            },
            {
                "box": {
                    "id": "obj-153",
                    "maxclass": "newobj",
                    "numinlets": 3,
                    "numoutlets": 2,
                    "outlettype": [ "", "bang" ],
                    "patching_rect": [ 406.0, 742.0, 109.0, 22.0 ],
                    "text": "line @floatoutput 1",
                    "varname": "obj-122"
                }
            },
            {
                "box": {
                    "id": "obj-125",
                    "maxclass": "newobj",
                    "numinlets": 2,
                    "numoutlets": 2,
                    "outlettype": [ "", "" ],
                    "patching_rect": [ 360.0, 599.0, 65.0, 22.0 ],
                    "text": "route clear",
                    "varname": "obj-121"
                }
            },
            {
                "box": {
                    "id": "obj-117",
                    "maxclass": "newobj",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 406.0, 700.0, 74.0, 22.0 ],
                    "text": "pack 0. 500.",
                    "varname": "obj-120"
                }
            },
            {
                "box": {
                    "activeslidercolor": [ 1.0, 0.67843137254902, 0.337254901960784, 1.0 ],
                    "appearance": 2,
                    "fontname": "Arial",
                    "fontsize": 12.0,
                    "id": "obj-115",
                    "ignoreclick": 1,
                    "maxclass": "live.numbox",
                    "numinlets": 1,
                    "numoutlets": 2,
                    "outlettype": [ "", "float" ],
                    "parameter_enable": 1,
                    "patching_rect": [ 406.0, 786.0, 240.0, 17.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 424.3902540206909, 168.2926869392395, 477.9335716366768, 17.0 ],
                    "saved_attribute_attributes": {
                        "activeslidercolor": {
                            "expression": "themecolor.live_control_selection"
                        },
                        "valueof": {
                            "parameter_longname": "live.numbox",
                            "parameter_mmax": 100.0,
                            "parameter_modmode": 0,
                            "parameter_shortname": "live.numbox",
                            "parameter_type": 0,
                            "parameter_unitstyle": 5
                        }
                    },
                    "varname": "live.numbox"
                }
            },
            {
                "box": {
                    "id": "obj-85",
                    "maxclass": "newobj",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "int" ],
                    "patching_rect": [ 544.0, 535.0, 29.5, 22.0 ],
                    "text": "- 1",
                    "varname": "obj-118"
                }
            },
            {
                "box": {
                    "id": "obj-83",
                    "maxclass": "newobj",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "bang" ],
                    "patching_rect": [ 544.0, 452.0, 54.0, 22.0 ],
                    "text": "delay 50",
                    "varname": "obj-117"
                }
            },
            {
                "box": {
                    "id": "obj-81",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "outlettype": [ "bang" ],
                    "patching_rect": [ 544.0, 416.0, 22.0, 22.0 ],
                    "text": "t b",
                    "varname": "obj-116"
                }
            },
            {
                "box": {
                    "id": "obj-79",
                    "maxclass": "message",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 544.0, 497.0, 50.0, 22.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 848.0723193883896, 55.42168879508972, 35.0, 22.0 ],
                    "text": "261",
                    "varname": "obj-115"
                }
            },
            {
                "box": {
                    "id": "obj-114",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "outlettype": [ "bang" ],
                    "patching_rect": [ 190.0, 335.1848164200783, 22.0, 22.0 ],
                    "text": "t b",
                    "varname": "obj-101"
                }
            },
            {
                "box": {
                    "id": "obj-104",
                    "maxclass": "newobj",
                    "numinlets": 3,
                    "numoutlets": 2,
                    "outlettype": [ "", "bang" ],
                    "patching_rect": [ 233.0, 399.1848164200783, 40.0, 22.0 ],
                    "text": "line",
                    "varname": "obj-99"
                }
            },
            {
                "box": {
                    "id": "obj-103",
                    "maxclass": "newobj",
                    "numinlets": 3,
                    "numoutlets": 2,
                    "outlettype": [ "", "bang" ],
                    "patching_rect": [ 159.0, 399.1848164200783, 40.0, 22.0 ],
                    "text": "line",
                    "varname": "obj-98"
                }
            },
            {
                "box": {
                    "id": "obj-65",
                    "maxclass": "dict.view",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 1565.5416909456253, 349.23080253601074, 233.9166181087494, 192.0 ],
                    "textcolor": [ 0.995808, 0.800103, 0.399985, 1.0 ],
                    "varname": "obj-68[2]"
                }
            },
            {
                "box": {
                    "id": "obj-51",
                    "maxclass": "live.dial",
                    "numinlets": 1,
                    "numoutlets": 2,
                    "outlettype": [ "", "float" ],
                    "parameter_enable": 1,
                    "patching_rect": [ 2504.9457660019402, 828.2650589942932, 69.33333333333394, 48.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 59.03614675998688, 566.2650811672211, 81.25, 48.0 ],
                    "saved_attribute_attributes": {
                        "valueof": {
                            "parameter_initial": [ 500.0 ],
                            "parameter_initial_enable": 1,
                            "parameter_longname": "live.dial",
                            "parameter_mmax": 5000.0,
                            "parameter_modmode": 3,
                            "parameter_shortname": "loop_between",
                            "parameter_type": 0,
                            "parameter_unitstyle": 2
                        }
                    },
                    "varname": "live.dial"
                }
            },
            {
                "box": {
                    "id": "obj-42",
                    "linecount": 2,
                    "maxclass": "comment",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 2484.4638375341897, 781.2771054506302, 139.0, 34.0 ],
                    "presentation": 1,
                    "presentation_linecount": 2,
                    "presentation_rect": [ 36.14457964897156, 519.277127623558, 139.0, 34.0 ],
                    "text": "playback bang end loop delayed for retrigger",
                    "varname": "obj-94"
                }
            },
            {
                "box": {
                    "id": "obj-49",
                    "maxclass": "comment",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 2591.49153200388, 819.2650589942932, 114.0, 20.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 220.4819358587265, 544.626524746418, 114.0, 20.0 ],
                    "text": "window size lookup",
                    "varname": "obj-92"
                }
            },
            {
                "box": {
                    "id": "obj-46",
                    "maxclass": "comment",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 2264.042253136635, 708.4337611198425, 67.0, 20.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 67.46988201141357, 422.8915818929672, 67.0, 20.0 ],
                    "text": "loop slices",
                    "varname": "obj-91"
                }
            },
            {
                "box": {
                    "id": "obj-18",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 2613.49153200388, 841.2650589942932, 70.0, 22.0 ],
                    "text": "loadmess 4",
                    "varname": "obj-90"
                }
            },
            {
                "box": {
                    "id": "obj-90",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 2,
                    "outlettype": [ "float", "float" ],
                    "patching_rect": [ 2195.3333333333335, 980.0, 94.0, 22.0 ],
                    "text": "unpack f f",
                    "varname": "obj-89"
                }
            },
            {
                "box": {
                    "id": "obj-75",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 2270.3333333333335, 1032.0, 60.0, 22.0 ],
                    "text": "s sel_end",
                    "varname": "obj-86"
                }
            },
            {
                "box": {
                    "id": "obj-68",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 2195.3333333333335, 1032.0, 63.0, 22.0 ],
                    "text": "s sel_start",
                    "varname": "obj-85"
                }
            },
            {
                "box": {
                    "id": "obj-41",
                    "items": [ 128, ",", 256, ",", 512, ",", 1024, ",", 2048, ",", 4096, ",", 8192 ],
                    "maxclass": "umenu",
                    "numinlets": 1,
                    "numoutlets": 3,
                    "outlettype": [ "int", "", "" ],
                    "parameter_enable": 0,
                    "patching_rect": [ 2613.49153200388, 875.0, 100.0, 22.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 227.4819358587265, 579.2650811672211, 100.0, 22.0 ],
                    "varname": "obj-83"
                }
            },
            {
                "box": {
                    "fontsize": 33.67883853821026,
                    "id": "obj-111",
                    "maxclass": "number",
                    "maximum": 32,
                    "minimum": 1,
                    "numinlets": 1,
                    "numoutlets": 2,
                    "outlettype": [ "", "bang" ],
                    "parameter_enable": 0,
                    "patching_rect": [ 1981.0, 608.0, 108.0, 47.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 1013.6389713287354, 287.9518178701401, 93.97590708732605, 47.0 ],
                    "varname": "obj-81[1]"
                }
            },
            {
                "box": {
                    "id": "obj-190",
                    "maxclass": "newobj",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 2235.0, 465.0, 162.0, 22.0 ],
                    "text": "pak f f",
                    "varname": "obj-79[1]"
                }
            },
            {
                "box": {
                    "id": "obj-187",
                    "maxclass": "newobj",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 2378.0, 349.23080253601074, 122.0, 22.0 ],
                    "text": "random @range 0. 1.",
                    "varname": "obj-78[1]"
                }
            },
            {
                "box": {
                    "fontsize": 26.827727734044544,
                    "format": 6,
                    "id": "obj-184",
                    "maxclass": "flonum",
                    "numinlets": 1,
                    "numoutlets": 2,
                    "outlettype": [ "", "bang" ],
                    "parameter_enable": 0,
                    "patching_rect": [ 2292.3659069538116, 221.05999999999995, 78.0, 39.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 631.3253245353699, 604.8192994594574, 87.5, 39.0 ],
                    "varname": "obj-77[1]"
                }
            },
            {
                "box": {
                    "id": "obj-182",
                    "maxclass": "toggle",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "outlettype": [ "int" ],
                    "parameter_enable": 0,
                    "patching_rect": [ 2235.3659069538116, 212.05999999999995, 24.0, 24.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 477.10845136642456, 604.8192994594574, 61.44578540325165, 61.44578540325165 ],
                    "varname": "obj-76[1]"
                }
            },
            {
                "box": {
                    "id": "obj-180",
                    "maxclass": "newobj",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 2235.3659069538116, 349.23080253601074, 122.0, 22.0 ],
                    "text": "random @range 0. 1.",
                    "varname": "obj-75[1]"
                }
            },
            {
                "box": {
                    "id": "obj-178",
                    "maxclass": "newobj",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "bang" ],
                    "patching_rect": [ 2235.3659069538116, 265.05999999999995, 75.60975790023804, 22.0 ],
                    "text": "metro",
                    "varname": "obj-74[1]"
                }
            },
            {
                "box": {
                    "id": "obj-173",
                    "maxclass": "newobj",
                    "numinlets": 0,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 233.0, 365.1848164200783, 58.0, 22.0 ],
                    "text": "r sel_end",
                    "varname": "obj-73[2]"
                }
            },
            {
                "box": {
                    "id": "obj-174",
                    "maxclass": "newobj",
                    "numinlets": 0,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 159.0, 300.1848164200783, 61.0, 22.0 ],
                    "text": "r sel_start",
                    "varname": "obj-72[2]"
                }
            },
            {
                "box": {
                    "id": "obj-35",
                    "maxclass": "newobj",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 1299.460375070572, 213.2530199289322, 42.0, 22.0 ],
                    "text": "gate 1",
                    "varname": "obj-82"
                }
            },
            {
                "box": {
                    "id": "obj-34",
                    "maxclass": "newobj",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 1149.4603714942932, 213.2530199289322, 42.0, 22.0 ],
                    "text": "gate 1",
                    "varname": "obj-81"
                }
            },
            {
                "box": {
                    "id": "obj-31",
                    "maxclass": "newobj",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 1022.6311001777649, 213.2530199289322, 42.0, 22.0 ],
                    "text": "gate 1",
                    "varname": "obj-80"
                }
            },
            {
                "box": {
                    "id": "obj-30",
                    "maxclass": "newobj",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 912.875, 213.2530199289322, 42.0, 22.0 ],
                    "text": "gate 1",
                    "varname": "obj-79"
                }
            },
            {
                "box": {
                    "id": "obj-28",
                    "maxclass": "toggle",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "outlettype": [ "int" ],
                    "parameter_enable": 0,
                    "patching_rect": [ 1300.0, 104.6875, 24.0, 24.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 1579.9134588241577, 228.24097162485123, 46.987953543663025, 46.987953543663025 ],
                    "varname": "obj-78"
                }
            },
            {
                "box": {
                    "id": "obj-23",
                    "maxclass": "toggle",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "outlettype": [ "int" ],
                    "parameter_enable": 0,
                    "patching_rect": [ 1150.0, 100.0, 24.0, 24.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 1462.6506564617157, 228.24097162485123, 46.987953543663025, 46.987953543663025 ],
                    "varname": "obj-77"
                }
            },
            {
                "box": {
                    "id": "obj-15",
                    "maxclass": "toggle",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "outlettype": [ "int" ],
                    "parameter_enable": 0,
                    "patching_rect": [ 1023.4375, 96.875, 24.0, 24.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 1342.1687242984772, 228.24097162485123, 46.987953543663025, 46.987953543663025 ],
                    "varname": "obj-76"
                }
            },
            {
                "box": {
                    "id": "obj-4",
                    "maxclass": "toggle",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "outlettype": [ "int" ],
                    "parameter_enable": 0,
                    "patching_rect": [ 912.875, 96.875, 24.0, 24.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 1215.6626955270767, 228.24097162485123, 46.987953543663025, 46.987953543663025 ],
                    "varname": "obj-75"
                }
            },
            {
                "box": {
                    "id": "obj-106",
                    "maxclass": "message",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 600.2317125797272, 436.14459443092346, 39.0, 22.0 ],
                    "text": "dump",
                    "varname": "obj-74"
                }
            },
            {
                "box": {
                    "id": "obj-102",
                    "maxclass": "newobj",
                    "numinlets": 2,
                    "numoutlets": 2,
                    "outlettype": [ "", "" ],
                    "patching_rect": [ 830.7470133304596, 617.0, 69.0, 22.0 ],
                    "text": "route dump",
                    "varname": "obj-73[1]"
                }
            },
            {
                "box": {
                    "id": "obj-101",
                    "maxclass": "dict.view",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 830.7470133304596, 669.0, 270.0, 192.0 ],
                    "varname": "obj-72[1]"
                }
            },
            {
                "box": {
                    "id": "obj-37",
                    "maxclass": "message",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 1507.3572867427554, 569.0, 101.0, 22.0 ],
                    "text": "fit audio_analysis",
                    "varname": "obj-71[1]"
                }
            },
            {
                "box": {
                    "id": "obj-50",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 2,
                    "outlettype": [ "", "" ],
                    "patching_rect": [ 1507.3572867427554, 608.0, 162.0, 22.0 ],
                    "text": "fluid.kdtree~ audio_slice.tree",
                    "varname": "obj-70[1]"
                }
            },
            {
                "box": {
                    "id": "obj-69",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patcher": {
                        "fileversion": 1,
                        "appversion": {
                            "major": 9,
                            "minor": 1,
                            "revision": 0,
                            "architecture": "x64",
                            "modernui": 1
                        },
                        "classnamespace": "box",
                        "rect": [ 898.0, 393.0, 258.0, 229.0 ],
                        "boxes": [
                            {
                                "box": {
                                    "id": "obj-35",
                                    "maxclass": "message",
                                    "numinlets": 2,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 12.0, 92.0, 41.0, 22.0 ],
                                    "text": "dump"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-32",
                                    "maxclass": "newobj",
                                    "numinlets": 2,
                                    "numoutlets": 2,
                                    "outlettype": [ "", "" ],
                                    "patching_rect": [ 173.0, 179.0, 74.0, 22.0 ],
                                    "text": "route dump"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-28",
                                    "maxclass": "newobj",
                                    "numinlets": 2,
                                    "numoutlets": 2,
                                    "outlettype": [ "", "" ],
                                    "patching_rect": [ 12.0, 58.0, 97.0, 22.0 ],
                                    "text": "route transform"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-27",
                                    "maxclass": "newobj",
                                    "numinlets": 1,
                                    "numoutlets": 2,
                                    "outlettype": [ "", "" ],
                                    "patching_rect": [ 12.0, 141.0, 180.0, 22.0 ],
                                    "text": "fluid.dataset~ audio_slice_query"
                                }
                            },
                            {
                                "box": {
                                    "comment": "",
                                    "id": "obj-21",
                                    "index": 1,
                                    "maxclass": "inlet",
                                    "numinlets": 0,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 12.0, 13.0, 30.0, 30.0 ]
                                }
                            },
                            {
                                "box": {
                                    "comment": "",
                                    "id": "obj-24",
                                    "index": 1,
                                    "maxclass": "outlet",
                                    "numinlets": 1,
                                    "numoutlets": 0,
                                    "patching_rect": [ 173.0, 212.0, 30.0, 30.0 ]
                                }
                            }
                        ],
                        "lines": [
                            {
                                "patchline": {
                                    "destination": [ "obj-28", 0 ],
                                    "source": [ "obj-21", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-32", 0 ],
                                    "source": [ "obj-27", 1 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-35", 0 ],
                                    "source": [ "obj-28", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-24", 0 ],
                                    "source": [ "obj-32", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-27", 0 ],
                                    "source": [ "obj-35", 0 ]
                                }
                            }
                        ]
                    },
                    "patching_rect": [ 1138.0, 617.0, 192.0, 22.0 ],
                    "text": "p dump query dynamic descriptors",
                    "varname": "obj-69[1]"
                }
            },
            {
                "box": {
                    "id": "obj-29",
                    "maxclass": "dict.view",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 1138.0, 669.0, 233.9166181087494, 192.0 ],
                    "textcolor": [ 0.995808, 0.800103, 0.399985, 1.0 ],
                    "varname": "obj-68[1]"
                }
            },
            {
                "box": {
                    "id": "obj-12",
                    "linecount": 9,
                    "maxclass": "comment",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 659.787810087204, 737.0, 150.0, 131.0 ],
                    "text": "Analizzo i 2 buffer che passano verso i 4 descrittori/caratteristiche dei samples e scrivo i punti dentro il dataset che darà questi punti già normalizzati in 2 dimensioni in pasto al plotter",
                    "varname": "obj-67[1]"
                }
            },
            {
                "box": {
                    "id": "obj-20",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 2,
                    "outlettype": [ "", "" ],
                    "patcher": {
                        "fileversion": 1,
                        "appversion": {
                            "major": 9,
                            "minor": 1,
                            "revision": 0,
                            "architecture": "x64",
                            "modernui": 1
                        },
                        "classnamespace": "box",
                        "rect": [ 34.0, 77.0, 1852.0, 921.0 ],
                        "boxes": [
                            {
                                "box": {
                                    "id": "obj-6",
                                    "maxclass": "newobj",
                                    "numinlets": 1,
                                    "numoutlets": 1,
                                    "outlettype": [ "bang" ],
                                    "patching_rect": [ 204.0, 295.0, 58.0, 22.0 ],
                                    "text": "loadbang"
                                }
                            },
                            {
                                "box": {
                                    "comment": "",
                                    "id": "obj-2",
                                    "index": 2,
                                    "maxclass": "outlet",
                                    "numinlets": 1,
                                    "numoutlets": 0,
                                    "patching_rect": [ 105.0, 408.0, 30.0, 30.0 ],
                                    "varname": "obj-13"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-4",
                                    "maxclass": "message",
                                    "numinlets": 2,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 91.0, 353.0, 197.0, 22.0 ],
                                    "text": "bgcolor 0 0 0 1, pointsizescale 0.35",
                                    "varname": "obj-12"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-1",
                                    "maxclass": "newobj",
                                    "numinlets": 2,
                                    "numoutlets": 2,
                                    "outlettype": [ "", "" ],
                                    "patching_rect": [ 17.0, 61.0, 99.0, 22.0 ],
                                    "text": "route fittransform",
                                    "varname": "obj-11"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-5",
                                    "maxclass": "message",
                                    "numinlets": 2,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 276.0, 295.0, 109.0, 22.0 ],
                                    "text": "fit audio_slicenorm",
                                    "varname": "obj-10"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-3",
                                    "maxclass": "newobj",
                                    "numinlets": 1,
                                    "numoutlets": 2,
                                    "outlettype": [ "", "" ],
                                    "patching_rect": [ 276.0, 338.0, 162.0, 22.0 ],
                                    "text": "fluid.kdtree~ audio_slice.tree",
                                    "varname": "obj-9"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-42",
                                    "maxclass": "newobj",
                                    "numinlets": 1,
                                    "numoutlets": 2,
                                    "outlettype": [ "", "" ],
                                    "patching_rect": [ 120.0, 155.5, 171.0, 22.0 ],
                                    "text": "fluid.dataset~ audio_slicenorm",
                                    "varname": "obj-8"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-41",
                                    "maxclass": "newobj",
                                    "numinlets": 2,
                                    "numoutlets": 2,
                                    "outlettype": [ "", "" ],
                                    "patching_rect": [ 17.0, 353.0, 69.0, 22.0 ],
                                    "text": "route dump",
                                    "varname": "obj-7"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-40",
                                    "maxclass": "newobj",
                                    "numinlets": 1,
                                    "numoutlets": 2,
                                    "outlettype": [ "dump", "bang" ],
                                    "patching_rect": [ 17.0, 248.0, 55.0, 22.0 ],
                                    "text": "t dump b",
                                    "varname": "obj-6"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-38",
                                    "maxclass": "newobj",
                                    "numinlets": 2,
                                    "numoutlets": 2,
                                    "outlettype": [ "", "" ],
                                    "patching_rect": [ 17.0, 210.0, 99.0, 22.0 ],
                                    "text": "route fittransform",
                                    "varname": "obj-5"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-35",
                                    "maxclass": "newobj",
                                    "numinlets": 1,
                                    "numoutlets": 2,
                                    "outlettype": [ "", "" ],
                                    "patching_rect": [ 17.0, 295.0, 171.0, 22.0 ],
                                    "text": "fluid.dataset~ audio_slicenorm",
                                    "varname": "obj-4"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-34",
                                    "maxclass": "message",
                                    "numinlets": 2,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 17.0, 109.0, 259.0, 22.0 ],
                                    "text": "fittransform audio_slice_query audio_slicenorm",
                                    "varname": "obj-3"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-33",
                                    "maxclass": "newobj",
                                    "numinlets": 1,
                                    "numoutlets": 2,
                                    "outlettype": [ "", "" ],
                                    "patching_rect": [ 17.0, 155.5, 93.0, 22.0 ],
                                    "text": "fluid.normalize~",
                                    "varname": "obj-2"
                                }
                            },
                            {
                                "box": {
                                    "comment": "",
                                    "id": "obj-43",
                                    "index": 1,
                                    "maxclass": "inlet",
                                    "numinlets": 0,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 17.0, 16.0, 30.0, 30.0 ],
                                    "varname": "obj-1"
                                }
                            },
                            {
                                "box": {
                                    "comment": "",
                                    "id": "obj-44",
                                    "index": 1,
                                    "maxclass": "outlet",
                                    "numinlets": 1,
                                    "numoutlets": 0,
                                    "patching_rect": [ 17.0, 408.0, 30.0, 30.0 ],
                                    "varname": "obj-0"
                                }
                            }
                        ],
                        "lines": [
                            {
                                "patchline": {
                                    "destination": [ "obj-34", 0 ],
                                    "source": [ "obj-1", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-38", 0 ],
                                    "source": [ "obj-33", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-33", 0 ],
                                    "source": [ "obj-34", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-4", 0 ],
                                    "midpoints": [ 178.5, 339.0, 100.5, 339.0 ],
                                    "order": 0,
                                    "source": [ "obj-35", 1 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-41", 0 ],
                                    "midpoints": [ 178.5, 339.0, 26.5, 339.0 ],
                                    "order": 1,
                                    "source": [ "obj-35", 1 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-40", 0 ],
                                    "source": [ "obj-38", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-44", 0 ],
                                    "midpoints": [ 100.5, 390.0, 26.5, 390.0 ],
                                    "source": [ "obj-4", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-35", 0 ],
                                    "midpoints": [ 26.5, 271.0, 26.5, 271.0 ],
                                    "source": [ "obj-40", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-5", 0 ],
                                    "midpoints": [ 62.5, 280.0, 285.5, 280.0 ],
                                    "source": [ "obj-40", 1 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-2", 0 ],
                                    "order": 0,
                                    "source": [ "obj-41", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-44", 0 ],
                                    "order": 1,
                                    "source": [ "obj-41", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-1", 0 ],
                                    "source": [ "obj-43", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-3", 0 ],
                                    "source": [ "obj-5", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-4", 0 ],
                                    "source": [ "obj-6", 0 ]
                                }
                            }
                        ]
                    },
                    "patching_rect": [ 1854.1665959358215, 219.27711653709412, 220.0, 22.0 ],
                    "text": "p \"normalisation, plotting and kdtree\"",
                    "varname": "obj-59"
                }
            },
            {
                "box": {
                    "id": "obj-89",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "outlettype": [ "bang" ],
                    "patching_rect": [ 785.0, 383.0, 58.0, 22.0 ],
                    "text": "loadbang",
                    "varname": "obj-73"
                }
            },
            {
                "box": {
                    "id": "obj-87",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "outlettype": [ "bang" ],
                    "patching_rect": [ 742.2108702659607, 307.6923370361328, 22.0, 22.0 ],
                    "text": "t b",
                    "varname": "obj-72"
                }
            },
            {
                "box": {
                    "id": "obj-59",
                    "maxclass": "message",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 709.9837364554405, 504.0, 50.0, 22.0 ],
                    "text": "260",
                    "varname": "obj-71"
                }
            },
            {
                "box": {
                    "id": "obj-54",
                    "maxclass": "newobj",
                    "numinlets": 2,
                    "numoutlets": 2,
                    "outlettype": [ "", "" ],
                    "patching_rect": [ 741.0, 460.00004386901855, 63.0, 22.0 ],
                    "text": "zl.unique",
                    "varname": "obj-70"
                }
            },
            {
                "box": {
                    "id": "obj-53",
                    "maxclass": "message",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 785.0, 425.0, 74.0, 22.0 ],
                    "text": "addpoint flat",
                    "varname": "obj-69"
                }
            },
            {
                "box": {
                    "id": "obj-19",
                    "maxclass": "message",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 740.9837364554405, 349.23080253601074, 98.75547707080841, 22.0 ],
                    "text": "addpoint 260 flat",
                    "varname": "obj-68"
                }
            },
            {
                "box": {
                    "id": "obj-8",
                    "maxclass": "message",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 646.0, 436.14459443092346, 49.0, 22.0 ],
                    "text": "print $1",
                    "varname": "obj-67"
                }
            },
            {
                "box": {
                    "id": "obj-14",
                    "maxclass": "comment",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 373.22289085388184, 72.28915929794312, 38.55421829223633, 20.0 ],
                    "text": "Slice",
                    "varname": "obj-45"
                }
            },
            {
                "box": {
                    "id": "obj-36",
                    "maxclass": "button",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "outlettype": [ "bang" ],
                    "parameter_enable": 0,
                    "patching_rect": [ 1482.9268646240234, 6.0, 24.0, 24.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 807.2289454936981, 108.29781711101532, 42.1875, 42.1875 ],
                    "varname": "obj-42"
                }
            },
            {
                "box": {
                    "buffername": "audio_slice",
                    "id": "obj-32",
                    "maxclass": "waveform~",
                    "numinlets": 5,
                    "numoutlets": 6,
                    "outlettype": [ "float", "float", "float", "float", "list", "" ],
                    "patching_rect": [ 350.37952250242233, 307.6923370361328, 256.0, 64.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 551.0, 22.0, 255.0, 64.0 ],
                    "varname": "obj-41"
                }
            },
            {
                "box": {
                    "id": "obj-22",
                    "linecount": 4,
                    "maxclass": "comment",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 381.0, 432.0, 149.0, 62.0 ],
                    "text": "Prendo il buffer~ audio e faccio slicing del sample creando un nuovo buffer~ audio_slice",
                    "varname": "obj-39"
                }
            },
            {
                "box": {
                    "id": "obj-16",
                    "linecount": 6,
                    "maxclass": "comment",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 74.0, 511.1848164200783, 153.0, 89.0 ],
                    "text": "Prendo una cartella di samples, concateno consecutivamente ogni singolo sample in un unico buffer~ audio, bang quando ha finito.",
                    "varname": "obj-38"
                }
            },
            {
                "box": {
                    "id": "obj-48",
                    "maxclass": "comment",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 727.7108702659607, 72.69879794120789, 51.0, 20.0 ],
                    "text": "Analyze",
                    "varname": "obj-33"
                }
            },
            {
                "box": {
                    "id": "obj-44",
                    "maxclass": "button",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "outlettype": [ "bang" ],
                    "parameter_enable": 0,
                    "patching_rect": [ 686.7470133304596, 70.28915929794312, 24.0, 24.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 424.0964012145996, 105.29518067836761, 48.19277286529541, 48.19277286529541 ],
                    "varname": "obj-32"
                }
            },
            {
                "box": {
                    "id": "obj-62",
                    "maxclass": "newobj",
                    "numinlets": 2,
                    "numoutlets": 2,
                    "outlettype": [ "", "" ],
                    "patcher": {
                        "fileversion": 1,
                        "appversion": {
                            "major": 9,
                            "minor": 1,
                            "revision": 0,
                            "architecture": "x64",
                            "modernui": 1
                        },
                        "classnamespace": "box",
                        "rect": [ 134.0, 134.0, 1452.0, 689.0 ],
                        "boxes": [
                            {
                                "box": {
                                    "comment": "",
                                    "id": "obj-7",
                                    "index": 2,
                                    "maxclass": "outlet",
                                    "numinlets": 1,
                                    "numoutlets": 0,
                                    "patching_rect": [ 133.0, 300.0, 30.0, 30.0 ],
                                    "varname": "obj-10"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-6",
                                    "maxclass": "newobj",
                                    "numinlets": 2,
                                    "numoutlets": 2,
                                    "outlettype": [ "", "" ],
                                    "patching_rect": [ 133.0, 241.0, 157.0, 22.0 ],
                                    "text": "substitute knearest highlight",
                                    "varname": "obj-9"
                                }
                            },
                            {
                                "box": {
                                    "comment": "",
                                    "id": "obj-5",
                                    "index": 2,
                                    "maxclass": "inlet",
                                    "numinlets": 0,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 212.0, 60.0, 30.0, 30.0 ],
                                    "varname": "obj-8"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-4",
                                    "maxclass": "message",
                                    "numinlets": 2,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 212.0, 121.0, 108.0, 22.0 ],
                                    "text": "numneighbours $1",
                                    "varname": "obj-7"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-1",
                                    "maxclass": "newobj",
                                    "numinlets": 1,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 13.0, 74.0, 36.0, 22.0 ],
                                    "text": "defer",
                                    "varname": "obj-6"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-34",
                                    "maxclass": "message",
                                    "numinlets": 2,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 13.0, 132.0, 71.0, 22.0 ],
                                    "text": "knearest $2",
                                    "varname": "obj-5"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-47",
                                    "maxclass": "newobj",
                                    "numinlets": 1,
                                    "numoutlets": 1,
                                    "outlettype": [ "buffer" ],
                                    "patching_rect": [ 13.0, 101.0, 77.0, 22.0 ],
                                    "text": "fluid.list2buf",
                                    "varname": "obj-4"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-10",
                                    "maxclass": "newobj",
                                    "numinlets": 2,
                                    "numoutlets": 2,
                                    "outlettype": [ "", "" ],
                                    "patching_rect": [ 13.0, 241.0, 85.0, 22.0 ],
                                    "text": "route knearest",
                                    "varname": "obj-3"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-13",
                                    "maxclass": "newobj",
                                    "numinlets": 1,
                                    "numoutlets": 2,
                                    "outlettype": [ "", "" ],
                                    "patching_rect": [ 13.0, 187.0, 270.0, 22.0 ],
                                    "text": "fluid.kdtree~ audio_slice.tree @numneighbours 8",
                                    "varname": "obj-2"
                                }
                            },
                            {
                                "box": {
                                    "comment": "",
                                    "id": "obj-54",
                                    "index": 1,
                                    "maxclass": "inlet",
                                    "numinlets": 0,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 13.0, 36.0, 30.0, 30.0 ],
                                    "varname": "obj-1"
                                }
                            },
                            {
                                "box": {
                                    "comment": "",
                                    "id": "obj-55",
                                    "index": 1,
                                    "maxclass": "outlet",
                                    "numinlets": 1,
                                    "numoutlets": 0,
                                    "patching_rect": [ 13.0, 300.0, 30.0, 30.0 ],
                                    "varname": "obj-0"
                                }
                            }
                        ],
                        "lines": [
                            {
                                "patchline": {
                                    "destination": [ "obj-47", 0 ],
                                    "source": [ "obj-1", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-55", 0 ],
                                    "source": [ "obj-10", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-10", 0 ],
                                    "order": 1,
                                    "source": [ "obj-13", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-6", 0 ],
                                    "order": 0,
                                    "source": [ "obj-13", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-13", 0 ],
                                    "midpoints": [ 22.5, 166.78912400000002, 22.5, 166.78912400000002 ],
                                    "source": [ "obj-34", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-13", 0 ],
                                    "source": [ "obj-4", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-34", 0 ],
                                    "source": [ "obj-47", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-4", 0 ],
                                    "source": [ "obj-5", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-1", 0 ],
                                    "source": [ "obj-54", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-7", 0 ],
                                    "source": [ "obj-6", 0 ]
                                }
                            }
                        ]
                    },
                    "patching_rect": [ 1854.0, 667.0, 146.0, 22.0 ],
                    "text": "p \"kdtree lookup\"",
                    "varname": "obj-28"
                }
            },
            {
                "box": {
                    "id": "obj-63",
                    "local": 1,
                    "maxclass": "ezdac~",
                    "numinlets": 2,
                    "numoutlets": 0,
                    "patching_rect": [ 1853.0, 1112.0, 48.19277286529541, 48.19277286529541 ],
                    "varname": "obj-27"
                }
            },
            {
                "box": {
                    "id": "obj-60",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 2,
                    "outlettype": [ "", "" ],
                    "patching_rect": [ 686.7470133304596, 552.5, 163.0, 22.0 ],
                    "text": "fluid.dataset~ audio_analysis",
                    "varname": "obj-22"
                }
            },
            {
                "box": {
                    "id": "obj-191",
                    "maxclass": "message",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 771.3614749908447, 171.0843436717987, 38.0, 22.0 ],
                    "text": "audio",
                    "varname": "obj-21"
                }
            },
            {
                "box": {
                    "id": "obj-179",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 2,
                    "outlettype": [ "bang", "bang" ],
                    "patching_rect": [ 686.7470133304596, 134.14458334445953, 103.61446166038513, 22.0 ],
                    "text": "t b b",
                    "varname": "obj-20"
                }
            },
            {
                "box": {
                    "id": "obj-175",
                    "maxclass": "message",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 686.7470133304596, 171.0843436717987, 69.0, 22.0 ],
                    "text": "audio_slice",
                    "varname": "obj-19"
                }
            },
            {
                "box": {
                    "bgcolor": [ 0.074509803921569, 0.070588235294118, 0.070588235294118, 1.0 ],
                    "id": "obj-10",
                    "maxclass": "newobj",
                    "numinlets": 2,
                    "numoutlets": 2,
                    "outlettype": [ "", "bang" ],
                    "patcher": {
                        "fileversion": 1,
                        "appversion": {
                            "major": 9,
                            "minor": 1,
                            "revision": 0,
                            "architecture": "x64",
                            "modernui": 1
                        },
                        "classnamespace": "box",
                        "rect": [ 34.0, 77.0, 1852.0, 921.0 ],
                        "boxes": [
                            {
                                "box": {
                                    "id": "obj-72",
                                    "maxclass": "message",
                                    "numinlets": 2,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 649.3976143598557, 995.1807596683502, 29.5, 22.0 ],
                                    "text": "1"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-65",
                                    "maxclass": "newobj",
                                    "numinlets": 0,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 119.13656933074708, 338.55422937870026, 71.0, 22.0 ],
                                    "text": "r stop_point"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-63",
                                    "maxclass": "newobj",
                                    "numinlets": 1,
                                    "numoutlets": 0,
                                    "patching_rect": [ 25.30120575428009, 1098.7952213287354, 73.0, 22.0 ],
                                    "text": "s stop_point"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-56",
                                    "maxclass": "newobj",
                                    "numinlets": 0,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 1278.3133002519608, 600.0000221729279, 111.0, 22.0 ],
                                    "text": "r counter_compose",
                                    "varname": "obj-50[1]"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-42",
                                    "maxclass": "newobj",
                                    "numinlets": 0,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 649.3976143598557, 934.939793586731, 42.0, 22.0 ],
                                    "text": "r clear",
                                    "varname": "obj-44[2]"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-89",
                                    "maxclass": "newobj",
                                    "numinlets": 0,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 179.5180789232254, 732.5301475524902, 111.0, 22.0 ],
                                    "text": "r counter_compose",
                                    "varname": "obj-50"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-88",
                                    "maxclass": "newobj",
                                    "numinlets": 1,
                                    "numoutlets": 0,
                                    "patching_rect": [ 170.71686947345734, 274.69880533218384, 113.0, 22.0 ],
                                    "text": "s counter_compose",
                                    "varname": "obj-49"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-87",
                                    "maxclass": "newobj",
                                    "numinlets": 0,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 232.53012907505035, 128.91566741466522, 77.0, 22.0 ],
                                    "text": "r peek_value",
                                    "varname": "obj-48"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-86",
                                    "maxclass": "newobj",
                                    "numinlets": 1,
                                    "numoutlets": 0,
                                    "patching_rect": [ 867.4699115753174, 463.8554388284683, 79.0, 22.0 ],
                                    "text": "s peek_value",
                                    "varname": "obj-47"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-85",
                                    "maxclass": "newobj",
                                    "numinlets": 0,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 154.2168731689453, 128.91566741466522, 65.0, 22.0 ],
                                    "text": "r compose",
                                    "varname": "obj-46[1]"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-84",
                                    "maxclass": "newobj",
                                    "numinlets": 1,
                                    "numoutlets": 0,
                                    "patching_rect": [ 345.78314530849457, 843.3735251426697, 67.0, 22.0 ],
                                    "text": "s compose",
                                    "varname": "obj-45[1]"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-83",
                                    "maxclass": "newobj",
                                    "numinlets": 0,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 224.09639382362366, 883.1325627565384, 42.0, 22.0 ],
                                    "text": "r clear",
                                    "varname": "obj-44[1]"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-82",
                                    "maxclass": "newobj",
                                    "numinlets": 1,
                                    "numoutlets": 0,
                                    "patching_rect": [ 380.72290563583374, 177.10844027996063, 44.0, 22.0 ],
                                    "text": "s clear",
                                    "varname": "obj-43[1]"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-81",
                                    "maxclass": "newobj",
                                    "numinlets": 2,
                                    "numoutlets": 2,
                                    "outlettype": [ "int", "bang" ],
                                    "patcher": {
                                        "fileversion": 1,
                                        "appversion": {
                                            "major": 9,
                                            "minor": 1,
                                            "revision": 0,
                                            "architecture": "x64",
                                            "modernui": 1
                                        },
                                        "classnamespace": "box",
                                        "rect": [ 34.0, 77.0, 1852.0, 921.0 ],
                                        "boxes": [
                                            {
                                                "box": {
                                                    "id": "obj-3",
                                                    "maxclass": "newobj",
                                                    "numinlets": 2,
                                                    "numoutlets": 1,
                                                    "outlettype": [ "bang" ],
                                                    "patching_rect": [ 141.73494470119476, 630.0, 47.0, 22.0 ],
                                                    "text": "delay 5"
                                                }
                                            },
                                            {
                                                "box": {
                                                    "id": "obj-2",
                                                    "maxclass": "newobj",
                                                    "numinlets": 0,
                                                    "numoutlets": 1,
                                                    "outlettype": [ "" ],
                                                    "patching_rect": [ 311.0, 43.999999765625034, 98.0, 22.0 ],
                                                    "text": "r bang_compose",
                                                    "varname": "obj-20"
                                                }
                                            },
                                            {
                                                "box": {
                                                    "id": "obj-1",
                                                    "maxclass": "newobj",
                                                    "numinlets": 1,
                                                    "numoutlets": 0,
                                                    "patching_rect": [ 141.73494470119476, 663.0, 100.0, 22.0 ],
                                                    "text": "s bang_compose",
                                                    "varname": "obj-19"
                                                }
                                            },
                                            {
                                                "box": {
                                                    "id": "obj-73",
                                                    "maxclass": "newobj",
                                                    "numinlets": 2,
                                                    "numoutlets": 1,
                                                    "outlettype": [ "bang" ],
                                                    "patching_rect": [ 852.6867773532867, 265.4279633760452, 61.0, 22.0 ],
                                                    "text": "delay 300",
                                                    "varname": "obj-70"
                                                }
                                            },
                                            {
                                                "box": {
                                                    "id": "obj-72",
                                                    "maxclass": "newobj",
                                                    "numinlets": 2,
                                                    "numoutlets": 1,
                                                    "outlettype": [ "bang" ],
                                                    "patching_rect": [ 752.4096645116806, 265.4279633760452, 61.0, 22.0 ],
                                                    "text": "delay 250",
                                                    "varname": "obj-69"
                                                }
                                            },
                                            {
                                                "box": {
                                                    "id": "obj-65",
                                                    "maxclass": "newobj",
                                                    "numinlets": 1,
                                                    "numoutlets": 1,
                                                    "outlettype": [ "bang" ],
                                                    "patching_rect": [ 141.73494470119476, 590.0, 22.0, 22.0 ],
                                                    "text": "t b",
                                                    "varname": "obj-64"
                                                }
                                            },
                                            {
                                                "box": {
                                                    "id": "obj-31",
                                                    "maxclass": "newobj",
                                                    "numinlets": 1,
                                                    "numoutlets": 2,
                                                    "outlettype": [ "", "" ],
                                                    "patching_rect": [ 141.73494470119476, 539.0, 106.0, 22.0 ],
                                                    "text": "fluid.bufcompose~",
                                                    "varname": "obj-54"
                                                }
                                            },
                                            {
                                                "box": {
                                                    "id": "obj-9",
                                                    "maxclass": "newobj",
                                                    "numinlets": 1,
                                                    "numoutlets": 2,
                                                    "outlettype": [ "", "" ],
                                                    "patching_rect": [ 657.4096645116806, 199.16290068626404, 114.0, 22.0 ],
                                                    "text": "fluid.bufflatten~",
                                                    "varname": "final_flatten"
                                                }
                                            },
                                            {
                                                "box": {
                                                    "id": "obj-36",
                                                    "maxclass": "newobj",
                                                    "numinlets": 2,
                                                    "numoutlets": 1,
                                                    "outlettype": [ "int" ],
                                                    "patching_rect": [ 50.0, 313.62073624134064, 29.5, 22.0 ],
                                                    "text": "i",
                                                    "varname": "slice_idx_store"
                                                }
                                            },
                                            {
                                                "box": {
                                                    "id": "obj-41",
                                                    "maxclass": "newobj",
                                                    "numinlets": 5,
                                                    "numoutlets": 4,
                                                    "outlettype": [ "int", "", "", "int" ],
                                                    "patching_rect": [ 240.23380584716801, 106.39181292057037, 86.0, 22.0 ],
                                                    "text": "counter 0 4",
                                                    "varname": "compose_counter"
                                                }
                                            },
                                            {
                                                "box": {
                                                    "id": "obj-42",
                                                    "maxclass": "newobj",
                                                    "numinlets": 6,
                                                    "numoutlets": 6,
                                                    "outlettype": [ "bang", "bang", "bang", "bang", "bang", "" ],
                                                    "patching_rect": [ 240.23380584716801, 138.92193460464478, 540.2439153194427, 22.0 ],
                                                    "text": "select 0 1 2 3 4",
                                                    "varname": "select_step"
                                                }
                                            },
                                            {
                                                "box": {
                                                    "id": "obj-44",
                                                    "maxclass": "message",
                                                    "numinlets": 2,
                                                    "numoutlets": 1,
                                                    "outlettype": [ "" ],
                                                    "patching_rect": [ 240.23380584716801, 453.0, 413.0, 22.0 ],
                                                    "text": "source bss_stats, destination combined, deststartchan 0, numchans 7, bang",
                                                    "varname": "msg_compose_bss"
                                                }
                                            },
                                            {
                                                "box": {
                                                    "id": "obj-46",
                                                    "maxclass": "message",
                                                    "numinlets": 2,
                                                    "numoutlets": 1,
                                                    "outlettype": [ "" ],
                                                    "patching_rect": [ 344.48258891105655, 404.0, 426.0, 22.0 ],
                                                    "text": "source mfcc_stats, destination combined, deststartchan 7, numchans 12, bang",
                                                    "varname": "msg_compose_mfcc"
                                                }
                                            },
                                            {
                                                "box": {
                                                    "id": "obj-48",
                                                    "maxclass": "message",
                                                    "numinlets": 2,
                                                    "numoutlets": 1,
                                                    "outlettype": [ "" ],
                                                    "patching_rect": [ 448.7313719749451, 363.0, 414.0, 22.0 ],
                                                    "text": "source bp_stats, destination combined, deststartchan 19, numchans 2, bang",
                                                    "varname": "msg_compose_bp"
                                                }
                                            },
                                            {
                                                "box": {
                                                    "id": "obj-51",
                                                    "maxclass": "message",
                                                    "numinlets": 2,
                                                    "numoutlets": 1,
                                                    "outlettype": [ "" ],
                                                    "patching_rect": [ 552.9801550388337, 313.62073624134064, 410.0, 22.0 ],
                                                    "text": "source bl_stats, destination combined, deststartchan 21, numchans 2, bang",
                                                    "varname": "msg_compose_bl"
                                                }
                                            },
                                            {
                                                "box": {
                                                    "id": "obj-55",
                                                    "maxclass": "message",
                                                    "numinlets": 2,
                                                    "numoutlets": 1,
                                                    "outlettype": [ "" ],
                                                    "patching_rect": [ 657.2289381027222, 169.0424176454544, 262.19512820243835, 22.0 ],
                                                    "text": "source combined, destination flat, axis 0, bang",
                                                    "varname": "msg_final_flatten"
                                                }
                                            },
                                            {
                                                "box": {
                                                    "id": "obj-56",
                                                    "maxclass": "newobj",
                                                    "numinlets": 1,
                                                    "numoutlets": 2,
                                                    "outlettype": [ "bang", "bang" ],
                                                    "patching_rect": [ 752.0, 230.48820304870605, 119.68677735328674, 22.0 ],
                                                    "text": "t b b",
                                                    "varname": "done_trig"
                                                }
                                            },
                                            {
                                                "box": {
                                                    "comment": "",
                                                    "id": "obj-77",
                                                    "index": 1,
                                                    "maxclass": "inlet",
                                                    "numinlets": 0,
                                                    "numoutlets": 1,
                                                    "outlettype": [ "" ],
                                                    "patching_rect": [ 60.5, 39.999999765625034, 30.0, 30.0 ],
                                                    "varname": "obj-3"
                                                }
                                            },
                                            {
                                                "box": {
                                                    "comment": "",
                                                    "id": "obj-78",
                                                    "index": 2,
                                                    "maxclass": "inlet",
                                                    "numinlets": 0,
                                                    "numoutlets": 1,
                                                    "outlettype": [ "" ],
                                                    "patching_rect": [ 240.2338105559387, 39.999999765625034, 30.0, 30.0 ],
                                                    "varname": "obj-2"
                                                }
                                            },
                                            {
                                                "box": {
                                                    "comment": "",
                                                    "id": "obj-79",
                                                    "index": 1,
                                                    "maxclass": "outlet",
                                                    "numinlets": 1,
                                                    "numoutlets": 0,
                                                    "patching_rect": [ 50.000000555938726, 547.0020747656249, 30.0, 30.0 ],
                                                    "varname": "obj-1"
                                                }
                                            },
                                            {
                                                "box": {
                                                    "comment": "",
                                                    "id": "obj-80",
                                                    "index": 2,
                                                    "maxclass": "outlet",
                                                    "numinlets": 1,
                                                    "numoutlets": 0,
                                                    "patching_rect": [ 752.4096835559387, 547.0020747656249, 30.0, 30.0 ],
                                                    "varname": "obj-0"
                                                }
                                            }
                                        ],
                                        "lines": [
                                            {
                                                "patchline": {
                                                    "destination": [ "obj-41", 0 ],
                                                    "midpoints": [ 320.5, 93.0, 249.73380584716801, 93.0 ],
                                                    "source": [ "obj-2", 0 ]
                                                }
                                            },
                                            {
                                                "patchline": {
                                                    "destination": [ "obj-1", 0 ],
                                                    "source": [ "obj-3", 0 ]
                                                }
                                            },
                                            {
                                                "patchline": {
                                                    "destination": [ "obj-65", 0 ],
                                                    "source": [ "obj-31", 0 ]
                                                }
                                            },
                                            {
                                                "patchline": {
                                                    "destination": [ "obj-79", 0 ],
                                                    "source": [ "obj-36", 0 ]
                                                }
                                            },
                                            {
                                                "patchline": {
                                                    "destination": [ "obj-42", 0 ],
                                                    "source": [ "obj-41", 0 ]
                                                }
                                            },
                                            {
                                                "patchline": {
                                                    "destination": [ "obj-44", 0 ],
                                                    "source": [ "obj-42", 0 ]
                                                }
                                            },
                                            {
                                                "patchline": {
                                                    "destination": [ "obj-46", 0 ],
                                                    "source": [ "obj-42", 1 ]
                                                }
                                            },
                                            {
                                                "patchline": {
                                                    "destination": [ "obj-48", 0 ],
                                                    "source": [ "obj-42", 2 ]
                                                }
                                            },
                                            {
                                                "patchline": {
                                                    "destination": [ "obj-51", 0 ],
                                                    "source": [ "obj-42", 3 ]
                                                }
                                            },
                                            {
                                                "patchline": {
                                                    "destination": [ "obj-55", 0 ],
                                                    "source": [ "obj-42", 4 ]
                                                }
                                            },
                                            {
                                                "patchline": {
                                                    "destination": [ "obj-31", 0 ],
                                                    "midpoints": [ 249.73380584716801, 484.93291177272795, 151.23494470119476, 484.93291177272795 ],
                                                    "source": [ "obj-44", 0 ]
                                                }
                                            },
                                            {
                                                "patchline": {
                                                    "destination": [ "obj-31", 0 ],
                                                    "midpoints": [ 353.98258891105655, 446.93291177272795, 151.23494470119476, 446.93291177272795 ],
                                                    "source": [ "obj-46", 0 ]
                                                }
                                            },
                                            {
                                                "patchline": {
                                                    "destination": [ "obj-31", 0 ],
                                                    "midpoints": [ 458.2313719749451, 396.93291177272795, 151.23494470119476, 396.93291177272795 ],
                                                    "source": [ "obj-48", 0 ]
                                                }
                                            },
                                            {
                                                "patchline": {
                                                    "destination": [ "obj-31", 0 ],
                                                    "midpoints": [ 562.4801550388337, 350.9570083808899, 219.7630162334442, 350.9570083808899, 219.7630162334442, 441.93291177272795, 151.23494470119476, 441.93291177272795 ],
                                                    "source": [ "obj-51", 0 ]
                                                }
                                            },
                                            {
                                                "patchline": {
                                                    "destination": [ "obj-9", 0 ],
                                                    "source": [ "obj-55", 0 ]
                                                }
                                            },
                                            {
                                                "patchline": {
                                                    "destination": [ "obj-72", 0 ],
                                                    "source": [ "obj-56", 0 ]
                                                }
                                            },
                                            {
                                                "patchline": {
                                                    "destination": [ "obj-73", 0 ],
                                                    "source": [ "obj-56", 1 ]
                                                }
                                            },
                                            {
                                                "patchline": {
                                                    "destination": [ "obj-3", 0 ],
                                                    "source": [ "obj-65", 0 ]
                                                }
                                            },
                                            {
                                                "patchline": {
                                                    "destination": [ "obj-80", 0 ],
                                                    "source": [ "obj-72", 0 ]
                                                }
                                            },
                                            {
                                                "patchline": {
                                                    "destination": [ "obj-36", 0 ],
                                                    "midpoints": [ 862.1867773532867, 298.572509765625, 59.5, 298.572509765625 ],
                                                    "source": [ "obj-73", 0 ]
                                                }
                                            },
                                            {
                                                "patchline": {
                                                    "destination": [ "obj-36", 1 ],
                                                    "source": [ "obj-77", 0 ]
                                                }
                                            },
                                            {
                                                "patchline": {
                                                    "destination": [ "obj-41", 0 ],
                                                    "source": [ "obj-78", 0 ]
                                                }
                                            },
                                            {
                                                "patchline": {
                                                    "destination": [ "obj-56", 0 ],
                                                    "source": [ "obj-9", 1 ]
                                                }
                                            }
                                        ]
                                    },
                                    "patching_rect": [ 179.5180789232254, 795.1807522773743, 185.54217553138733, 22.0 ],
                                    "text": "p compose",
                                    "varname": "obj-42[1]"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-76",
                                    "maxclass": "newobj",
                                    "numinlets": 4,
                                    "numoutlets": 1,
                                    "outlettype": [ "bang" ],
                                    "patcher": {
                                        "fileversion": 1,
                                        "appversion": {
                                            "major": 9,
                                            "minor": 1,
                                            "revision": 0,
                                            "architecture": "x64",
                                            "modernui": 1
                                        },
                                        "classnamespace": "box",
                                        "rect": [ 34.0, 77.0, 1852.0, 921.0 ],
                                        "boxes": [
                                            {
                                                "box": {
                                                    "comment": "",
                                                    "id": "obj-2",
                                                    "index": 4,
                                                    "maxclass": "inlet",
                                                    "numinlets": 0,
                                                    "numoutlets": 1,
                                                    "outlettype": [ "bang" ],
                                                    "patching_rect": [ 1411.4458334445953, 40.0000125225601, 30.0, 30.0 ],
                                                    "varname": "obj-20"
                                                }
                                            },
                                            {
                                                "box": {
                                                    "id": "obj-70",
                                                    "maxclass": "newobj",
                                                    "numinlets": 2,
                                                    "numoutlets": 1,
                                                    "outlettype": [ "bang" ],
                                                    "patching_rect": [ 1411.4458334445953, 220.48193216323853, 61.0, 22.0 ],
                                                    "text": "delay 150",
                                                    "varname": "obj-67"
                                                }
                                            },
                                            {
                                                "box": {
                                                    "id": "obj-69",
                                                    "maxclass": "newobj",
                                                    "numinlets": 2,
                                                    "numoutlets": 1,
                                                    "outlettype": [ "bang" ],
                                                    "patching_rect": [ 995.7831674814224, 220.48193216323853, 61.0, 22.0 ],
                                                    "text": "delay 100",
                                                    "varname": "obj-66"
                                                }
                                            },
                                            {
                                                "box": {
                                                    "id": "obj-68",
                                                    "maxclass": "newobj",
                                                    "numinlets": 2,
                                                    "numoutlets": 1,
                                                    "outlettype": [ "bang" ],
                                                    "patching_rect": [ 535.5421866178513, 232.53012537956238, 54.0, 22.0 ],
                                                    "text": "delay 50",
                                                    "varname": "obj-65"
                                                }
                                            },
                                            {
                                                "box": {
                                                    "id": "obj-60",
                                                    "maxclass": "newobj",
                                                    "numinlets": 1,
                                                    "numoutlets": 1,
                                                    "outlettype": [ "bang" ],
                                                    "patching_rect": [ 1411.4458334445953, 192.77108776569366, 22.0, 22.0 ],
                                                    "text": "t b",
                                                    "varname": "obj-63"
                                                }
                                            },
                                            {
                                                "box": {
                                                    "id": "obj-63",
                                                    "maxclass": "newobj",
                                                    "numinlets": 1,
                                                    "numoutlets": 1,
                                                    "outlettype": [ "bang" ],
                                                    "patching_rect": [ 995.7831674814224, 192.77108776569366, 22.0, 22.0 ],
                                                    "text": "t b",
                                                    "varname": "obj-62"
                                                }
                                            },
                                            {
                                                "box": {
                                                    "id": "obj-53",
                                                    "maxclass": "newobj",
                                                    "numinlets": 1,
                                                    "numoutlets": 1,
                                                    "outlettype": [ "bang" ],
                                                    "patching_rect": [ 535.5421866178513, 197.5903650522232, 22.0, 22.0 ],
                                                    "text": "t b",
                                                    "varname": "obj-61"
                                                }
                                            },
                                            {
                                                "box": {
                                                    "id": "obj-50",
                                                    "maxclass": "newobj",
                                                    "numinlets": 1,
                                                    "numoutlets": 1,
                                                    "outlettype": [ "bang" ],
                                                    "patching_rect": [ 50.0, 192.77108776569366, 22.0, 22.0 ],
                                                    "text": "t b",
                                                    "varname": "obj-60"
                                                }
                                            },
                                            {
                                                "box": {
                                                    "id": "obj-16",
                                                    "maxclass": "newobj",
                                                    "numinlets": 2,
                                                    "numoutlets": 2,
                                                    "outlettype": [ "", "" ],
                                                    "patching_rect": [ 1411.4458334445953, 161.44578540325165, 364.0, 22.0 ],
                                                    "text": "fluid.bufstats~ @source bl_features @stats bl_stats @numderivs 1",
                                                    "varname": "obj-39"
                                                }
                                            },
                                            {
                                                "box": {
                                                    "id": "obj-14",
                                                    "maxclass": "newobj",
                                                    "numinlets": 2,
                                                    "numoutlets": 2,
                                                    "outlettype": [ "", "" ],
                                                    "patching_rect": [ 995.7831674814224, 161.44578540325165, 372.0, 22.0 ],
                                                    "text": "fluid.bufstats~ @source bp_features @stats bp_stats @numderivs 1",
                                                    "varname": "obj-37"
                                                }
                                            },
                                            {
                                                "box": {
                                                    "id": "obj-8",
                                                    "maxclass": "newobj",
                                                    "numinlets": 2,
                                                    "numoutlets": 2,
                                                    "outlettype": [ "", "" ],
                                                    "patching_rect": [ 535.5421866178513, 161.44578540325165, 382.0, 22.0 ],
                                                    "text": "fluid.bufstats~ @source bss_features @stats bss_stats @numderivs 1",
                                                    "varname": "obj-33"
                                                }
                                            },
                                            {
                                                "box": {
                                                    "id": "obj-59",
                                                    "maxclass": "newobj",
                                                    "numinlets": 2,
                                                    "numoutlets": 2,
                                                    "outlettype": [ "", "" ],
                                                    "patching_rect": [ 50.0, 161.44578540325165, 396.0, 22.0 ],
                                                    "text": "fluid.bufstats~ @source mfcc_features @stats mfcc_stats @numderivs 1",
                                                    "varname": "obj-8"
                                                }
                                            },
                                            {
                                                "box": {
                                                    "id": "obj-10",
                                                    "maxclass": "newobj",
                                                    "numinlets": 1,
                                                    "numoutlets": 2,
                                                    "outlettype": [ "", "" ],
                                                    "patching_rect": [ 535.5421866178513, 104.81927728652954, 429.26830291748047, 22.0 ],
                                                    "text": "fluid.bufspectralshape~ @source audio @features bss_features @numchans 1",
                                                    "varname": "obj-25"
                                                }
                                            },
                                            {
                                                "box": {
                                                    "id": "obj-13",
                                                    "maxclass": "newobj",
                                                    "numinlets": 1,
                                                    "numoutlets": 2,
                                                    "outlettype": [ "", "" ],
                                                    "patching_rect": [ 50.0, 104.81927728652954, 480.48781633377075, 22.0 ],
                                                    "text": "fluid.bufmfcc~ 13 @startcoeff 1 @source audio @features mfcc_features @numchans 1",
                                                    "varname": "obj-3"
                                                }
                                            },
                                            {
                                                "box": {
                                                    "id": "obj-15",
                                                    "maxclass": "newobj",
                                                    "numinlets": 1,
                                                    "numoutlets": 2,
                                                    "outlettype": [ "", "" ],
                                                    "patching_rect": [ 995.7831674814224, 100.0, 378.0487895011902, 22.0 ],
                                                    "text": "fluid.bufpitch~ @source audio @features bp_features @numchans 1",
                                                    "varname": "obj-36"
                                                }
                                            },
                                            {
                                                "box": {
                                                    "id": "obj-23",
                                                    "maxclass": "newobj",
                                                    "numinlets": 1,
                                                    "numoutlets": 2,
                                                    "outlettype": [ "", "" ],
                                                    "patching_rect": [ 1411.4458334445953, 100.0, 444.0, 22.0 ],
                                                    "text": "fluid.bufloudness~ @source audio @features bl_features @numchans 1",
                                                    "varname": "obj-35"
                                                }
                                            },
                                            {
                                                "box": {
                                                    "comment": "",
                                                    "id": "obj-40",
                                                    "index": 1,
                                                    "maxclass": "inlet",
                                                    "numinlets": 0,
                                                    "numoutlets": 1,
                                                    "outlettype": [ "bang" ],
                                                    "patching_rect": [ 50.0, 40.0000125225601, 30.0, 30.0 ],
                                                    "varname": "obj-4"
                                                }
                                            },
                                            {
                                                "box": {
                                                    "comment": "",
                                                    "id": "obj-43",
                                                    "index": 2,
                                                    "maxclass": "inlet",
                                                    "numinlets": 0,
                                                    "numoutlets": 1,
                                                    "outlettype": [ "bang" ],
                                                    "patching_rect": [ 535.5421935673523, 40.0000125225601, 30.0, 30.0 ],
                                                    "varname": "obj-3[1]"
                                                }
                                            },
                                            {
                                                "box": {
                                                    "comment": "",
                                                    "id": "obj-74",
                                                    "index": 3,
                                                    "maxclass": "inlet",
                                                    "numinlets": 0,
                                                    "numoutlets": 1,
                                                    "outlettype": [ "bang" ],
                                                    "patching_rect": [ 995.7831674814224, 40.0000125225601, 30.0, 30.0 ],
                                                    "varname": "obj-2"
                                                }
                                            },
                                            {
                                                "box": {
                                                    "comment": "",
                                                    "id": "obj-75",
                                                    "index": 1,
                                                    "maxclass": "outlet",
                                                    "numinlets": 1,
                                                    "numoutlets": 0,
                                                    "patching_rect": [ 50.0, 390.7692680358887, 30.0, 30.0 ],
                                                    "varname": "obj-1"
                                                }
                                            },
                                            {
                                                "box": {
                                                    "attr": "select",
                                                    "id": "obj-3",
                                                    "maxclass": "attrui",
                                                    "numinlets": 1,
                                                    "numoutlets": 1,
                                                    "outlettype": [ "" ],
                                                    "parameter_enable": 0,
                                                    "patching_rect": [ 581.0, 40.0000125225601, 387.8873575925827, 22.0 ],
                                                    "varname": "obj-0"
                                                }
                                            }
                                        ],
                                        "lines": [
                                            {
                                                "patchline": {
                                                    "destination": [ "obj-8", 0 ],
                                                    "source": [ "obj-10", 0 ]
                                                }
                                            },
                                            {
                                                "patchline": {
                                                    "destination": [ "obj-59", 0 ],
                                                    "source": [ "obj-13", 0 ]
                                                }
                                            },
                                            {
                                                "patchline": {
                                                    "destination": [ "obj-63", 0 ],
                                                    "source": [ "obj-14", 0 ]
                                                }
                                            },
                                            {
                                                "patchline": {
                                                    "destination": [ "obj-14", 0 ],
                                                    "source": [ "obj-15", 0 ]
                                                }
                                            },
                                            {
                                                "patchline": {
                                                    "destination": [ "obj-60", 0 ],
                                                    "source": [ "obj-16", 0 ]
                                                }
                                            },
                                            {
                                                "patchline": {
                                                    "destination": [ "obj-23", 0 ],
                                                    "source": [ "obj-2", 0 ]
                                                }
                                            },
                                            {
                                                "patchline": {
                                                    "destination": [ "obj-16", 0 ],
                                                    "source": [ "obj-23", 0 ]
                                                }
                                            },
                                            {
                                                "patchline": {
                                                    "destination": [ "obj-10", 0 ],
                                                    "midpoints": [ 590.5, 90.0, 545.0421866178513, 90.0 ],
                                                    "source": [ "obj-3", 0 ]
                                                }
                                            },
                                            {
                                                "patchline": {
                                                    "destination": [ "obj-13", 0 ],
                                                    "source": [ "obj-40", 0 ]
                                                }
                                            },
                                            {
                                                "patchline": {
                                                    "destination": [ "obj-10", 0 ],
                                                    "source": [ "obj-43", 0 ]
                                                }
                                            },
                                            {
                                                "patchline": {
                                                    "destination": [ "obj-75", 0 ],
                                                    "source": [ "obj-50", 0 ]
                                                }
                                            },
                                            {
                                                "patchline": {
                                                    "destination": [ "obj-68", 0 ],
                                                    "source": [ "obj-53", 0 ]
                                                }
                                            },
                                            {
                                                "patchline": {
                                                    "destination": [ "obj-50", 0 ],
                                                    "source": [ "obj-59", 0 ]
                                                }
                                            },
                                            {
                                                "patchline": {
                                                    "destination": [ "obj-70", 0 ],
                                                    "source": [ "obj-60", 0 ]
                                                }
                                            },
                                            {
                                                "patchline": {
                                                    "destination": [ "obj-69", 0 ],
                                                    "source": [ "obj-63", 0 ]
                                                }
                                            },
                                            {
                                                "patchline": {
                                                    "destination": [ "obj-75", 0 ],
                                                    "midpoints": [ 545.0421866178513, 348.0, 59.5, 348.0 ],
                                                    "source": [ "obj-68", 0 ]
                                                }
                                            },
                                            {
                                                "patchline": {
                                                    "destination": [ "obj-75", 0 ],
                                                    "midpoints": [ 1005.2831674814224, 348.0, 59.5, 348.0 ],
                                                    "source": [ "obj-69", 0 ]
                                                }
                                            },
                                            {
                                                "patchline": {
                                                    "destination": [ "obj-75", 0 ],
                                                    "midpoints": [ 1420.9458334445953, 348.0, 59.5, 348.0 ],
                                                    "source": [ "obj-70", 0 ]
                                                }
                                            },
                                            {
                                                "patchline": {
                                                    "destination": [ "obj-15", 0 ],
                                                    "source": [ "obj-74", 0 ]
                                                }
                                            },
                                            {
                                                "patchline": {
                                                    "destination": [ "obj-53", 0 ],
                                                    "source": [ "obj-8", 0 ]
                                                }
                                            }
                                        ]
                                    },
                                    "patching_rect": [ 118.07229351997375, 551.8072493076324, 791.289185166359, 22.0 ],
                                    "text": "p descriptors",
                                    "varname": "obj-41[1]"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-39",
                                    "maxclass": "newobj",
                                    "numinlets": 1,
                                    "numoutlets": 4,
                                    "outlettype": [ "bang", "int", "int", "" ],
                                    "patcher": {
                                        "fileversion": 1,
                                        "appversion": {
                                            "major": 9,
                                            "minor": 1,
                                            "revision": 0,
                                            "architecture": "x64",
                                            "modernui": 1
                                        },
                                        "classnamespace": "box",
                                        "rect": [ 34.0, 77.0, 1852.0, 921.0 ],
                                        "boxes": [
                                            {
                                                "box": {
                                                    "id": "obj-33",
                                                    "maxclass": "newobj",
                                                    "numinlets": 3,
                                                    "numoutlets": 1,
                                                    "outlettype": [ "float" ],
                                                    "patching_rect": [ 157.0, 193.0, 127.0, 22.0 ],
                                                    "text": "peek~ audio_slice",
                                                    "varname": "peek_i"
                                                }
                                            },
                                            {
                                                "box": {
                                                    "id": "obj-34",
                                                    "maxclass": "newobj",
                                                    "numinlets": 3,
                                                    "numoutlets": 1,
                                                    "outlettype": [ "float" ],
                                                    "patching_rect": [ 288.0, 192.0, 127.0, 22.0 ],
                                                    "text": "peek~ audio_slice",
                                                    "varname": "peek_ip1"
                                                }
                                            },
                                            {
                                                "box": {
                                                    "id": "obj-35",
                                                    "maxclass": "newobj",
                                                    "numinlets": 2,
                                                    "numoutlets": 1,
                                                    "outlettype": [ "int" ],
                                                    "patching_rect": [ 288.0, 154.0, 29.5, 22.0 ],
                                                    "text": "+ 1",
                                                    "varname": "plus_one"
                                                }
                                            },
                                            {
                                                "box": {
                                                    "id": "obj-39",
                                                    "maxclass": "newobj",
                                                    "numinlets": 1,
                                                    "numoutlets": 3,
                                                    "outlettype": [ "bang", "int", "int" ],
                                                    "patching_rect": [ 50.0, 83.0, 126.0, 22.0 ],
                                                    "text": "t b i i",
                                                    "varname": "iter_trig"
                                                }
                                            },
                                            {
                                                "box": {
                                                    "id": "obj-40",
                                                    "maxclass": "newobj",
                                                    "numinlets": 2,
                                                    "numoutlets": 1,
                                                    "outlettype": [ "int" ],
                                                    "patching_rect": [ 288.0, 243.0, 29.5, 22.0 ],
                                                    "text": "- 0",
                                                    "varname": "sub_for_nframes"
                                                }
                                            },
                                            {
                                                "box": {
                                                    "id": "obj-74",
                                                    "maxclass": "newobj",
                                                    "numinlets": 2,
                                                    "numoutlets": 1,
                                                    "outlettype": [ "int" ],
                                                    "patching_rect": [ 50.0, 284.0, 29.5, 22.0 ],
                                                    "text": "i",
                                                    "varname": "int_start_check"
                                                }
                                            },
                                            {
                                                "box": {
                                                    "id": "obj-75",
                                                    "maxclass": "newobj",
                                                    "numinlets": 2,
                                                    "numoutlets": 1,
                                                    "outlettype": [ "int" ],
                                                    "patching_rect": [ 89.0, 284.0, 218.0, 22.0 ],
                                                    "text": "i",
                                                    "varname": "int_length_check"
                                                }
                                            },
                                            {
                                                "box": {
                                                    "id": "obj-76",
                                                    "maxclass": "newobj",
                                                    "numinlets": 2,
                                                    "numoutlets": 1,
                                                    "outlettype": [ "int" ],
                                                    "patching_rect": [ 144.0, 495.0, 29.5, 22.0 ],
                                                    "text": "i",
                                                    "varname": "int_start_send"
                                                }
                                            },
                                            {
                                                "box": {
                                                    "id": "obj-77",
                                                    "maxclass": "newobj",
                                                    "numinlets": 2,
                                                    "numoutlets": 1,
                                                    "outlettype": [ "int" ],
                                                    "patching_rect": [ 97.0, 495.0, 29.5, 22.0 ],
                                                    "text": "i",
                                                    "varname": "int_length_send"
                                                }
                                            },
                                            {
                                                "box": {
                                                    "id": "obj-78",
                                                    "maxclass": "newobj",
                                                    "numinlets": 1,
                                                    "numoutlets": 2,
                                                    "outlettype": [ "bang", "bang" ],
                                                    "patching_rect": [ 49.903613567352295, 172.0, 58.0, 22.0 ],
                                                    "text": "t b b",
                                                    "varname": "t_check_order"
                                                }
                                            },
                                            {
                                                "box": {
                                                    "id": "obj-80",
                                                    "maxclass": "newobj",
                                                    "numinlets": 1,
                                                    "numoutlets": 3,
                                                    "outlettype": [ "bang", "bang", "bang" ],
                                                    "patching_rect": [ 50.0, 422.0, 113.0, 22.0 ],
                                                    "text": "t b b b",
                                                    "varname": "t_valid_send"
                                                }
                                            },
                                            {
                                                "box": {
                                                    "comment": "",
                                                    "id": "obj-6",
                                                    "index": 1,
                                                    "maxclass": "inlet",
                                                    "numinlets": 0,
                                                    "numoutlets": 1,
                                                    "outlettype": [ "" ],
                                                    "patching_rect": [ 49.99999956735229, 39.999999820312496, 30.0, 30.0 ],
                                                    "varname": "obj-4"
                                                }
                                            },
                                            {
                                                "box": {
                                                    "comment": "",
                                                    "id": "obj-7",
                                                    "index": 3,
                                                    "maxclass": "outlet",
                                                    "numinlets": 1,
                                                    "numoutlets": 0,
                                                    "patching_rect": [ 144.0, 550.0, 30.0, 30.0 ],
                                                    "varname": "obj-3"
                                                }
                                            },
                                            {
                                                "box": {
                                                    "comment": "",
                                                    "id": "obj-24",
                                                    "index": 1,
                                                    "maxclass": "outlet",
                                                    "numinlets": 1,
                                                    "numoutlets": 0,
                                                    "patching_rect": [ 50.0, 495.0, 30.0, 30.0 ],
                                                    "varname": "obj-2"
                                                }
                                            },
                                            {
                                                "box": {
                                                    "comment": "",
                                                    "id": "obj-25",
                                                    "index": 2,
                                                    "maxclass": "outlet",
                                                    "numinlets": 1,
                                                    "numoutlets": 0,
                                                    "patching_rect": [ 97.0, 550.0, 30.0, 30.0 ],
                                                    "varname": "obj-1"
                                                }
                                            },
                                            {
                                                "box": {
                                                    "comment": "",
                                                    "id": "obj-38",
                                                    "index": 4,
                                                    "maxclass": "outlet",
                                                    "numinlets": 1,
                                                    "numoutlets": 0,
                                                    "patching_rect": [ 365.0, 550.0, 30.0, 30.0 ],
                                                    "varname": "obj-0"
                                                }
                                            },
                                            {
                                                "box": {
                                                    "id": "obj-8",
                                                    "maxclass": "newobj",
                                                    "numinlets": 2,
                                                    "numoutlets": 2,
                                                    "outlettype": [ "", "" ],
                                                    "patching_rect": [ 50.0, 364.0, 334.0, 22.0 ],
                                                    "text": "if $i1 >= 0 && $i2 >= 1024 then bang else out2 bang",
                                                    "varname": "if_valid"
                                                }
                                            }
                                        ],
                                        "lines": [
                                            {
                                                "patchline": {
                                                    "destination": [ "obj-40", 1 ],
                                                    "midpoints": [ 166.5, 228.0, 308.0, 228.0 ],
                                                    "order": 0,
                                                    "source": [ "obj-33", 0 ]
                                                }
                                            },
                                            {
                                                "patchline": {
                                                    "destination": [ "obj-74", 1 ],
                                                    "midpoints": [ 166.5, 270.0, 70.0, 270.0 ],
                                                    "order": 2,
                                                    "source": [ "obj-33", 0 ]
                                                }
                                            },
                                            {
                                                "patchline": {
                                                    "destination": [ "obj-76", 1 ],
                                                    "order": 1,
                                                    "source": [ "obj-33", 0 ]
                                                }
                                            },
                                            {
                                                "patchline": {
                                                    "destination": [ "obj-40", 0 ],
                                                    "source": [ "obj-34", 0 ]
                                                }
                                            },
                                            {
                                                "patchline": {
                                                    "destination": [ "obj-34", 0 ],
                                                    "source": [ "obj-35", 0 ]
                                                }
                                            },
                                            {
                                                "patchline": {
                                                    "destination": [ "obj-33", 0 ],
                                                    "source": [ "obj-39", 2 ]
                                                }
                                            },
                                            {
                                                "patchline": {
                                                    "destination": [ "obj-35", 0 ],
                                                    "midpoints": [ 113.0, 144.0, 297.5, 144.0 ],
                                                    "source": [ "obj-39", 1 ]
                                                }
                                            },
                                            {
                                                "patchline": {
                                                    "destination": [ "obj-78", 0 ],
                                                    "source": [ "obj-39", 0 ]
                                                }
                                            },
                                            {
                                                "patchline": {
                                                    "destination": [ "obj-75", 1 ],
                                                    "order": 0,
                                                    "source": [ "obj-40", 0 ]
                                                }
                                            },
                                            {
                                                "patchline": {
                                                    "destination": [ "obj-77", 1 ],
                                                    "midpoints": [ 297.5, 272.0, 36.0, 272.0, 36.0, 480.0, 117.0, 480.0 ],
                                                    "order": 1,
                                                    "source": [ "obj-40", 0 ]
                                                }
                                            },
                                            {
                                                "patchline": {
                                                    "destination": [ "obj-39", 0 ],
                                                    "source": [ "obj-6", 0 ]
                                                }
                                            },
                                            {
                                                "patchline": {
                                                    "destination": [ "obj-8", 0 ],
                                                    "source": [ "obj-74", 0 ]
                                                }
                                            },
                                            {
                                                "patchline": {
                                                    "destination": [ "obj-8", 1 ],
                                                    "midpoints": [ 98.5, 341.0, 374.5, 341.0 ],
                                                    "source": [ "obj-75", 0 ]
                                                }
                                            },
                                            {
                                                "patchline": {
                                                    "destination": [ "obj-7", 0 ],
                                                    "source": [ "obj-76", 0 ]
                                                }
                                            },
                                            {
                                                "patchline": {
                                                    "destination": [ "obj-25", 0 ],
                                                    "source": [ "obj-77", 0 ]
                                                }
                                            },
                                            {
                                                "patchline": {
                                                    "destination": [ "obj-74", 0 ],
                                                    "source": [ "obj-78", 0 ]
                                                }
                                            },
                                            {
                                                "patchline": {
                                                    "destination": [ "obj-75", 0 ],
                                                    "source": [ "obj-78", 1 ]
                                                }
                                            },
                                            {
                                                "patchline": {
                                                    "destination": [ "obj-38", 0 ],
                                                    "source": [ "obj-8", 1 ]
                                                }
                                            },
                                            {
                                                "patchline": {
                                                    "destination": [ "obj-80", 0 ],
                                                    "source": [ "obj-8", 0 ]
                                                }
                                            },
                                            {
                                                "patchline": {
                                                    "destination": [ "obj-24", 0 ],
                                                    "source": [ "obj-80", 0 ]
                                                }
                                            },
                                            {
                                                "patchline": {
                                                    "destination": [ "obj-76", 0 ],
                                                    "source": [ "obj-80", 2 ]
                                                }
                                            },
                                            {
                                                "patchline": {
                                                    "destination": [ "obj-77", 0 ],
                                                    "source": [ "obj-80", 1 ]
                                                }
                                            }
                                        ]
                                    },
                                    "patching_rect": [ 119.27711284160614, 403.61447274684906, 767.403614, 22.0 ],
                                    "text": "p slice_buffer",
                                    "varname": "obj-40"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-3",
                                    "maxclass": "newobj",
                                    "numinlets": 1,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 1377.1084846258163, 20.48192846775055, 70.0, 22.0 ],
                                    "text": "loadmess 7",
                                    "varname": "obj-59"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-19",
                                    "maxclass": "newobj",
                                    "numinlets": 1,
                                    "numoutlets": 2,
                                    "outlettype": [ "float", "bang" ],
                                    "patching_rect": [ 1496.3855974674225, 980.7229278087616, 91.0, 22.0 ],
                                    "text": "buffer~ bl_stats",
                                    "varname": "obj-46"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-20",
                                    "maxclass": "newobj",
                                    "numinlets": 1,
                                    "numoutlets": 2,
                                    "outlettype": [ "float", "bang" ],
                                    "patching_rect": [ 1496.3855974674225, 948.1928061246872, 109.0, 22.0 ],
                                    "text": "buffer~ bl_features",
                                    "varname": "obj-45"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-21",
                                    "maxclass": "newobj",
                                    "numinlets": 1,
                                    "numoutlets": 2,
                                    "outlettype": [ "float", "bang" ],
                                    "patching_rect": [ 1372.2892073392868, 980.7229278087616, 95.0, 22.0 ],
                                    "text": "buffer~ bp_stats",
                                    "varname": "obj-44"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-22",
                                    "maxclass": "newobj",
                                    "numinlets": 1,
                                    "numoutlets": 2,
                                    "outlettype": [ "float", "bang" ],
                                    "patching_rect": [ 1372.2892073392868, 948.1928061246872, 113.0, 22.0 ],
                                    "text": "buffer~ bp_features",
                                    "varname": "obj-43"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-18",
                                    "maxclass": "newobj",
                                    "numinlets": 1,
                                    "numoutlets": 2,
                                    "outlettype": [ "float", "bang" ],
                                    "patching_rect": [ 1091.566305398941, 980.7229278087616, 100.0, 22.0 ],
                                    "text": "buffer~ bss_stats",
                                    "varname": "obj-42"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-17",
                                    "maxclass": "newobj",
                                    "numinlets": 1,
                                    "numoutlets": 2,
                                    "outlettype": [ "float", "bang" ],
                                    "patching_rect": [ 1091.566305398941, 948.1928061246872, 118.0, 22.0 ],
                                    "text": "buffer~ bss_features",
                                    "varname": "obj-41"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-347",
                                    "maxclass": "newobj",
                                    "numinlets": 1,
                                    "numoutlets": 1,
                                    "outlettype": [ "bang" ],
                                    "patching_rect": [ 1237.3494433164597, 110.84337759017944, 22.0, 22.0 ],
                                    "text": "t b",
                                    "varname": "obj-32"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-338",
                                    "maxclass": "newobj",
                                    "numinlets": 2,
                                    "numoutlets": 1,
                                    "outlettype": [ "bang" ],
                                    "patching_rect": [ 1237.3494433164597, 150.60241520404816, 54.0, 22.0 ],
                                    "text": "delay 50",
                                    "varname": "obj-31"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-326",
                                    "linecount": 4,
                                    "maxclass": "message",
                                    "numinlets": 2,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 1237.3494433164597, 184.33735620975494, 110.6884663105011, 64.0 ],
                                    "text": "centroid spread skew kurtosis rolloff flatness crest",
                                    "varname": "obj-30"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-316",
                                    "maxclass": "number",
                                    "maximum": 7,
                                    "minimum": 1,
                                    "numinlets": 1,
                                    "numoutlets": 2,
                                    "outlettype": [ "", "bang" ],
                                    "parameter_enable": 0,
                                    "patching_rect": [ 1377.1084846258163, 59.03614675998688, 50.0, 22.0 ],
                                    "varname": "obj-29"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-314",
                                    "maxclass": "newobj",
                                    "numinlets": 2,
                                    "numoutlets": 2,
                                    "outlettype": [ "", "" ],
                                    "patching_rect": [ 1328.915711760521, 150.60241520404816, 67.0, 22.0 ],
                                    "text": "zl.stream 7",
                                    "varname": "obj-28"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-142",
                                    "maxclass": "newobj",
                                    "numinlets": 1,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 967.4699152708054, 279.5180826187134, 87.0, 22.0 ],
                                    "text": "prepend select",
                                    "varname": "obj-27"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-37",
                                    "maxclass": "message",
                                    "numinlets": 2,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 1328.915711760521, 110.84337759017944, 273.0, 22.0 ],
                                    "text": "centroid spread skew kurtosis rolloff flatness crest",
                                    "varname": "obj-26"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-12",
                                    "maxclass": "newobj",
                                    "numinlets": 1,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 890.3614786863327, 178.31325960159302, 92.0, 22.0 ],
                                    "text": "prepend source",
                                    "varname": "obj-20"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-11",
                                    "maxclass": "comment",
                                    "numinlets": 1,
                                    "numoutlets": 0,
                                    "patching_rect": [ 90.3614491224289, 25.30120575428009, 125.0, 20.0 ],
                                    "text": "index list sliced buffer",
                                    "varname": "obj-19"
                                }
                            },
                            {
                                "box": {
                                    "comment": "",
                                    "id": "obj-5",
                                    "index": 2,
                                    "maxclass": "inlet",
                                    "numinlets": 0,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 890.3614786863327, 20.48192846775055, 30.0, 30.0 ],
                                    "varname": "obj-18"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-4",
                                    "maxclass": "comment",
                                    "numinlets": 1,
                                    "numoutlets": 0,
                                    "patching_rect": [ 927.7108776569366, 25.30120575428009, 106.0, 20.0 ],
                                    "text": "single audio buffer",
                                    "varname": "obj-17"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-67",
                                    "maxclass": "newobj",
                                    "numinlets": 5,
                                    "numoutlets": 4,
                                    "outlettype": [ "int", "", "", "int" ],
                                    "patching_rect": [ 54.216869473457336, 220.4819358587265, 61.0, 22.0 ],
                                    "text": "counter",
                                    "varname": "obj-13"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-66",
                                    "maxclass": "message",
                                    "numinlets": 2,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 179.5180789232254, 843.3735251426697, 91.0, 22.0 ],
                                    "text": "addpoint $1 flat",
                                    "varname": "obj-12"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-61",
                                    "maxclass": "newobj",
                                    "numinlets": 1,
                                    "numoutlets": 2,
                                    "outlettype": [ "float", "bang" ],
                                    "patching_rect": [ 1231.3253467082977, 980.7229278087616, 107.0, 22.0 ],
                                    "text": "buffer~ mfcc_stats",
                                    "varname": "obj-9"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-54",
                                    "maxclass": "message",
                                    "numinlets": 2,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 368.6747124195099, 446.98796832561493, 85.0, 22.0 ],
                                    "text": "numframes $1",
                                    "varname": "obj-7"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-52",
                                    "maxclass": "message",
                                    "numinlets": 2,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 618.0723119974136, 446.98796832561493, 79.0, 22.0 ],
                                    "text": "startframe $1",
                                    "varname": "obj-5"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-49",
                                    "maxclass": "newobj",
                                    "numinlets": 1,
                                    "numoutlets": 2,
                                    "outlettype": [ "float", "bang" ],
                                    "patching_rect": [ 1231.3253467082977, 948.1928061246872, 125.0, 22.0 ],
                                    "text": "buffer~ mfcc_features",
                                    "varname": "obj-4"
                                }
                            },
                            {
                                "box": {
                                    "comment": "",
                                    "id": "obj-115",
                                    "index": 1,
                                    "maxclass": "inlet",
                                    "numinlets": 0,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 54.216869473457336, 20.48192846775055, 30.0, 30.0 ],
                                    "varname": "obj-1"
                                }
                            },
                            {
                                "box": {
                                    "comment": "",
                                    "id": "obj-116",
                                    "index": 1,
                                    "maxclass": "outlet",
                                    "numinlets": 1,
                                    "numoutlets": 0,
                                    "patching_rect": [ 179.5180789232254, 954.2169027328491, 30.0, 30.0 ],
                                    "varname": "obj-0"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-1",
                                    "maxclass": "newobj",
                                    "numinlets": 1,
                                    "numoutlets": 2,
                                    "outlettype": [ "float", "bang" ],
                                    "patching_rect": [ 1631.3253614902496, 948.1928061246872, 122.0, 22.0 ],
                                    "text": "buffer~ combined",
                                    "varname": "buf_combined"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-2",
                                    "maxclass": "newobj",
                                    "numinlets": 1,
                                    "numoutlets": 2,
                                    "outlettype": [ "float", "bang" ],
                                    "patching_rect": [ 1631.3253614902496, 978.3132891654968, 86.0, 22.0 ],
                                    "text": "buffer~ flat",
                                    "varname": "buf_flat"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-27",
                                    "maxclass": "message",
                                    "numinlets": 2,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 380.72290563583374, 128.91566741466522, 70.0, 22.0 ],
                                    "text": "clear",
                                    "varname": "clear_msg"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-30",
                                    "maxclass": "message",
                                    "numinlets": 2,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 54.216869473457336, 154.2168731689453, 70.0, 22.0 ],
                                    "text": "jam 0",
                                    "varname": "reset_counter_msg"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-57",
                                    "maxclass": "newobj",
                                    "numinlets": 5,
                                    "numoutlets": 4,
                                    "outlettype": [ "int", "", "", "int" ],
                                    "patching_rect": [ 118.07229351997375, 613.2530347108841, 86.0, 22.0 ],
                                    "text": "counter 0 3",
                                    "varname": "sync_counter"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-58",
                                    "maxclass": "newobj",
                                    "numinlets": 2,
                                    "numoutlets": 2,
                                    "outlettype": [ "bang", "" ],
                                    "patching_rect": [ 118.07229351997375, 672.289181470871, 85.54217183589935, 22.0 ],
                                    "text": "select 3",
                                    "varname": "sync_select"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-62",
                                    "maxclass": "message",
                                    "numinlets": 2,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 118.07229351997375, 732.5301475524902, 38.55421829223633, 22.0 ],
                                    "text": "jam 0",
                                    "varname": "msg_jam_compose"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-64",
                                    "maxclass": "comment",
                                    "numinlets": 1,
                                    "numoutlets": 0,
                                    "patching_rect": [ 1091.566305398941, 918.0723230838776, 730.1205089092255, 20.0 ],
                                    "text": "Order descriptors: bss_stats(0-27) -> mfcc_stats(28-75) -> bp_stats(76-83) -> bl_stats(84-91). Total feature vector length = 92 per slice",
                                    "varname": "cmt_compose_order"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-32",
                                    "maxclass": "newobj",
                                    "numinlets": 2,
                                    "numoutlets": 1,
                                    "outlettype": [ "int" ],
                                    "patching_rect": [ 325.301216840744, 251.80723822116852, 29.5, 22.0 ],
                                    "text": "i",
                                    "varname": "int_frames"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-47",
                                    "maxclass": "newobj",
                                    "numinlets": 1,
                                    "numoutlets": 2,
                                    "outlettype": [ "bang", "bang" ],
                                    "patching_rect": [ 54.216869473457336, 80.72289454936981, 346.0, 22.0 ],
                                    "text": "t b b",
                                    "varname": "start_trig"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-8",
                                    "maxclass": "newobj",
                                    "numinlets": 1,
                                    "numoutlets": 0,
                                    "patching_rect": [ 528.9156821966171, 338.55422937870026, 95.0, 22.0 ],
                                    "text": "print total_slices",
                                    "varname": "dbg_print_intframes"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-14",
                                    "maxclass": "newobj",
                                    "numinlets": 0,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 325.301216840744, 220.4819358587265, 97.0, 22.0 ],
                                    "text": "r slice_count",
                                    "varname": "slice_count_recv"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-15",
                                    "maxclass": "newobj",
                                    "numinlets": 2,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 54.30121684074402, 310.8433849811554, 290.0, 22.0 ],
                                    "text": "if $i1 < ($i2 - 1) then $i1",
                                    "varname": "if_in_range"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-16",
                                    "maxclass": "newobj",
                                    "numinlets": 2,
                                    "numoutlets": 1,
                                    "outlettype": [ "int" ],
                                    "patching_rect": [ 57.30120575428009, 1003.6144949197769, 29.5, 22.0 ],
                                    "text": "i",
                                    "varname": "int_paused_idx"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-23",
                                    "maxclass": "newobj",
                                    "numinlets": 2,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 25.30120575428009, 1067.4699189662933, 51.0, 22.0 ],
                                    "text": "gate 1",
                                    "varname": "gate_loop"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-24",
                                    "maxclass": "newobj",
                                    "numinlets": 0,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 367.4698930978775, 878.3132854700089, 138.0, 22.0 ],
                                    "text": "receive training_run",
                                    "varname": "recv_training_run"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-25",
                                    "maxclass": "newobj",
                                    "numinlets": 1,
                                    "numoutlets": 2,
                                    "outlettype": [ "int", "int" ],
                                    "patching_rect": [ 367.4698930978775, 915.6626844406128, 79.24096608161926, 22.0 ],
                                    "text": "t i i",
                                    "varname": "trig_gate_seq"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-28",
                                    "maxclass": "newobj",
                                    "numinlets": 2,
                                    "numoutlets": 2,
                                    "outlettype": [ "bang", "" ],
                                    "patching_rect": [ 367.4698930978775, 957.8313606977463, 34.0, 22.0 ],
                                    "text": "sel 1",
                                    "varname": "sel_resume"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-31",
                                    "maxclass": "newobj",
                                    "numinlets": 2,
                                    "numoutlets": 1,
                                    "outlettype": [ "int" ],
                                    "patching_rect": [ 1278.3133002519608, 701.2048451900482, 77.10843658447266, 22.0 ],
                                    "text": ">= 0",
                                    "varname": "ge_done_check"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-33",
                                    "maxclass": "newobj",
                                    "numinlets": 2,
                                    "numoutlets": 1,
                                    "outlettype": [ "float" ],
                                    "patching_rect": [ 1336.4217368364334, 651.8072530031204, 32.0, 22.0 ],
                                    "text": "- 1.",
                                    "varname": "sub_sc_1"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-34",
                                    "maxclass": "newobj",
                                    "numinlets": 2,
                                    "numoutlets": 2,
                                    "outlettype": [ "bang", "" ],
                                    "patching_rect": [ 1278.3133002519608, 740.9638828039169, 34.0, 22.0 ],
                                    "text": "sel 1",
                                    "varname": "sel_done"
                                }
                            },
                            {
                                "box": {
                                    "comment": "",
                                    "id": "obj-36",
                                    "index": 2,
                                    "maxclass": "outlet",
                                    "numinlets": 1,
                                    "numoutlets": 0,
                                    "patching_rect": [ 1278.3133002519608, 819.7108739614487, 30.0, 30.0 ],
                                    "varname": "outlet_done"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-41",
                                    "maxclass": "newobj",
                                    "numinlets": 2,
                                    "numoutlets": 1,
                                    "outlettype": [ "bang" ],
                                    "patching_rect": [ 1278.3133002519608, 774.6988238096237, 54.0, 22.0 ],
                                    "text": "delay 50",
                                    "varname": "delay_done"
                                }
                            }
                        ],
                        "lines": [
                            {
                                "patchline": {
                                    "destination": [ "obj-47", 0 ],
                                    "source": [ "obj-115", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-76", 3 ],
                                    "order": 0,
                                    "source": [ "obj-12", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-76", 2 ],
                                    "midpoints": [ 899.8614786863327, 527.3855420351028, 642.4317502975464, 527.3855420351028 ],
                                    "order": 1,
                                    "source": [ "obj-12", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-76", 1 ],
                                    "midpoints": [ 899.8614786863327, 527.3855420351028, 385.00202190876007, 527.3855420351028 ],
                                    "order": 2,
                                    "source": [ "obj-12", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-76", 0 ],
                                    "midpoints": [ 899.8614786863327, 527.3855420351028, 127.57229351997375, 527.3855420351028 ],
                                    "order": 3,
                                    "source": [ "obj-12", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-32", 0 ],
                                    "source": [ "obj-14", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-76", 1 ],
                                    "midpoints": [ 976.9699152708054, 527.3855420351028, 385.00202190876007, 527.3855420351028 ],
                                    "source": [ "obj-142", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-16", 0 ],
                                    "source": [ "obj-15", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-23", 1 ],
                                    "source": [ "obj-16", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-63", 0 ],
                                    "source": [ "obj-23", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-25", 0 ],
                                    "source": [ "obj-24", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-23", 0 ],
                                    "midpoints": [ 437.21085917949677, 1055.361445426941, 34.80120575428009, 1055.361445426941 ],
                                    "source": [ "obj-25", 1 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-28", 0 ],
                                    "source": [ "obj-25", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-82", 0 ],
                                    "source": [ "obj-27", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-16", 0 ],
                                    "midpoints": [ 376.9698930978775, 990.0, 66.80120575428009, 990.0 ],
                                    "source": [ "obj-28", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-316", 0 ],
                                    "source": [ "obj-3", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-67", 0 ],
                                    "source": [ "obj-30", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-34", 0 ],
                                    "source": [ "obj-31", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-326", 1 ],
                                    "source": [ "obj-314", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-314", 1 ],
                                    "order": 0,
                                    "source": [ "obj-316", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-347", 0 ],
                                    "midpoints": [ 1386.6084846258163, 93.74594404220579, 1246.8494433164597, 93.74594404220579 ],
                                    "order": 2,
                                    "source": [ "obj-316", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-37", 0 ],
                                    "midpoints": [ 1386.6084846258163, 93.74594404220579, 1338.415711760521, 93.74594404220579 ],
                                    "order": 1,
                                    "source": [ "obj-316", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-15", 1 ],
                                    "order": 2,
                                    "source": [ "obj-32", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-33", 0 ],
                                    "midpoints": [ 334.801216840744, 285.0, 954.0, 285.0, 954.0, 636.0, 1345.9217368364334, 636.0 ],
                                    "order": 0,
                                    "source": [ "obj-32", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-8", 0 ],
                                    "midpoints": [ 334.801216840744, 284.38554203510284, 538.4156821966171, 284.38554203510284 ],
                                    "order": 1,
                                    "source": [ "obj-32", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-142", 0 ],
                                    "midpoints": [ 1246.8494433164597, 264.7816238594055, 976.9699152708054, 264.7816238594055 ],
                                    "source": [ "obj-326", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-31", 1 ],
                                    "source": [ "obj-33", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-326", 0 ],
                                    "source": [ "obj-338", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-41", 0 ],
                                    "source": [ "obj-34", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-338", 0 ],
                                    "source": [ "obj-347", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-314", 0 ],
                                    "source": [ "obj-37", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-52", 0 ],
                                    "source": [ "obj-39", 2 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-54", 0 ],
                                    "source": [ "obj-39", 1 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-76", 3 ],
                                    "midpoints": [ 128.77711284160614, 537.0240966081619, 899.8614786863327, 537.0240966081619 ],
                                    "order": 0,
                                    "source": [ "obj-39", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-76", 2 ],
                                    "midpoints": [ 128.77711284160614, 537.0240966081619, 642.4317502975464, 537.0240966081619 ],
                                    "order": 1,
                                    "source": [ "obj-39", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-76", 1 ],
                                    "midpoints": [ 128.77711284160614, 537.0240966081619, 385.00202190876007, 537.0240966081619 ],
                                    "order": 2,
                                    "source": [ "obj-39", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-76", 0 ],
                                    "order": 3,
                                    "source": [ "obj-39", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-86", 0 ],
                                    "source": [ "obj-39", 3 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-36", 0 ],
                                    "source": [ "obj-41", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-72", 0 ],
                                    "source": [ "obj-42", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-27", 0 ],
                                    "source": [ "obj-47", 1 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-30", 0 ],
                                    "source": [ "obj-47", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-12", 0 ],
                                    "source": [ "obj-5", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-76", 3 ],
                                    "midpoints": [ 627.5723119974136, 537.0240966081619, 899.8614786863327, 537.0240966081619 ],
                                    "order": 0,
                                    "source": [ "obj-52", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-76", 2 ],
                                    "midpoints": [ 627.5723119974136, 537.0240966081619, 642.4317502975464, 537.0240966081619 ],
                                    "order": 1,
                                    "source": [ "obj-52", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-76", 1 ],
                                    "midpoints": [ 627.5723119974136, 537.0240966081619, 385.00202190876007, 537.0240966081619 ],
                                    "order": 2,
                                    "source": [ "obj-52", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-76", 0 ],
                                    "midpoints": [ 627.5723119974136, 537.0240966081619, 127.57229351997375, 537.0240966081619 ],
                                    "order": 3,
                                    "source": [ "obj-52", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-76", 3 ],
                                    "midpoints": [ 378.1747124195099, 537.0240966081619, 899.8614786863327, 537.0240966081619 ],
                                    "order": 0,
                                    "source": [ "obj-54", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-76", 2 ],
                                    "midpoints": [ 378.1747124195099, 537.0240966081619, 642.4317502975464, 537.0240966081619 ],
                                    "order": 1,
                                    "source": [ "obj-54", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-76", 1 ],
                                    "midpoints": [ 378.1747124195099, 537.0240966081619, 385.00202190876007, 537.0240966081619 ],
                                    "order": 2,
                                    "source": [ "obj-54", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-76", 0 ],
                                    "midpoints": [ 378.1747124195099, 537.0240966081619, 127.57229351997375, 537.0240966081619 ],
                                    "order": 3,
                                    "source": [ "obj-54", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-31", 0 ],
                                    "source": [ "obj-56", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-58", 0 ],
                                    "source": [ "obj-57", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-62", 0 ],
                                    "source": [ "obj-58", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-81", 1 ],
                                    "midpoints": [ 127.57229351997375, 780.6385545730591, 355.56025445461273, 780.6385545730591 ],
                                    "source": [ "obj-62", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-39", 0 ],
                                    "source": [ "obj-65", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-116", 0 ],
                                    "source": [ "obj-66", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-15", 0 ],
                                    "order": 1,
                                    "source": [ "obj-67", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-88", 0 ],
                                    "order": 0,
                                    "source": [ "obj-67", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-23", 0 ],
                                    "midpoints": [ 658.8976143598557, 1042.1566261053085, 34.80120575428009, 1042.1566261053085 ],
                                    "source": [ "obj-72", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-57", 0 ],
                                    "source": [ "obj-76", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-66", 0 ],
                                    "source": [ "obj-81", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-84", 0 ],
                                    "source": [ "obj-81", 1 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-116", 0 ],
                                    "source": [ "obj-83", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-67", 0 ],
                                    "midpoints": [ 163.7168731689453, 206.38554203510284, 63.716869473457336, 206.38554203510284 ],
                                    "source": [ "obj-85", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-67", 0 ],
                                    "midpoints": [ 242.03012907505035, 206.38554203510284, 63.716869473457336, 206.38554203510284 ],
                                    "source": [ "obj-87", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-81", 0 ],
                                    "source": [ "obj-89", 0 ]
                                }
                            }
                        ],
                        "styles": [
                            {
                                "name": "max6box",
                                "default": {
                                    "accentcolor": [ 0.8, 0.839216, 0.709804, 1.0 ],
                                    "bgcolor": [ 1.0, 1.0, 1.0, 0.5 ],
                                    "textcolor_inverse": [ 0.0, 0.0, 0.0, 1.0 ]
                                },
                                "parentstyle": "",
                                "multi": 0
                            },
                            {
                                "name": "max6inlet",
                                "default": {
                                    "color": [ 0.423529, 0.372549, 0.27451, 1.0 ]
                                },
                                "parentstyle": "",
                                "multi": 0
                            },
                            {
                                "name": "max6message",
                                "default": {
                                    "bgfillcolor": {
                                        "angle": 270.0,
                                        "autogradient": 0,
                                        "color": [ 0.290196, 0.309804, 0.301961, 1.0 ],
                                        "color1": [ 0.866667, 0.866667, 0.866667, 1.0 ],
                                        "color2": [ 0.788235, 0.788235, 0.788235, 1.0 ],
                                        "proportion": 0.39,
                                        "type": "gradient"
                                    },
                                    "textcolor_inverse": [ 0.0, 0.0, 0.0, 1.0 ]
                                },
                                "parentstyle": "max6box",
                                "multi": 0
                            },
                            {
                                "name": "max6outlet",
                                "default": {
                                    "color": [ 0.0, 0.454902, 0.498039, 1.0 ]
                                },
                                "parentstyle": "",
                                "multi": 0
                            }
                        ]
                    },
                    "patching_rect": [ 686.7470133304596, 213.2530199289322, 103.61446166038513, 22.0 ],
                    "text": "p analysis",
                    "varname": "obj-18"
                }
            },
            {
                "box": {
                    "buffername": "audio",
                    "chanoffset": 2,
                    "id": "obj-9",
                    "maxclass": "waveform~",
                    "numinlets": 5,
                    "numoutlets": 6,
                    "outlettype": [ "float", "float", "float", "float", "list", "" ],
                    "patching_rect": [ 9.353654742240906, 617.0, 318.2926905155182, 65.63036715984344 ],
                    "presentation": 1,
                    "presentation_rect": [ 67.46988201141357, 234.93976771831512, 318.2926905155182, 65.63036715984344 ],
                    "varname": "obj-17"
                }
            },
            {
                "box": {
                    "bgcolor": [ 0.074509803921569, 0.070588235294118, 0.070588235294118, 1.0 ],
                    "id": "obj-148",
                    "maxclass": "newobj",
                    "numinlets": 6,
                    "numoutlets": 2,
                    "outlettype": [ "", "" ],
                    "patcher": {
                        "fileversion": 1,
                        "appversion": {
                            "major": 9,
                            "minor": 1,
                            "revision": 0,
                            "architecture": "x64",
                            "modernui": 1
                        },
                        "classnamespace": "box",
                        "rect": [ 34.0, 77.0, 1852.0, 921.0 ],
                        "boxes": [
                            {
                                "box": {
                                    "comment": "",
                                    "id": "obj-42",
                                    "index": 6,
                                    "maxclass": "inlet",
                                    "numinlets": 0,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 1390.0, 279.0, 30.0, 30.0 ]
                                }
                            },
                            {
                                "box": {
                                    "comment": "",
                                    "id": "obj-41",
                                    "index": 5,
                                    "maxclass": "inlet",
                                    "numinlets": 0,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 1251.0, 273.0, 30.0, 30.0 ]
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-40",
                                    "maxclass": "message",
                                    "numinlets": 2,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 1390.0, 349.0, 88.0, 22.0 ],
                                    "text": "offthreshold $1"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-34",
                                    "maxclass": "message",
                                    "numinlets": 2,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 1251.0, 345.0, 88.0, 22.0 ],
                                    "text": "onthreshold $1"
                                }
                            },
                            {
                                "box": {
                                    "comment": "",
                                    "id": "obj-30",
                                    "index": 4,
                                    "maxclass": "inlet",
                                    "numinlets": 0,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 849.0, 48.0, 30.0, 30.0 ]
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-29",
                                    "maxclass": "message",
                                    "numinlets": 2,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 849.0, 137.0, 75.0, 22.0 ],
                                    "text": "threshold $1"
                                }
                            },
                            {
                                "box": {
                                    "comment": "",
                                    "id": "obj-25",
                                    "index": 3,
                                    "maxclass": "inlet",
                                    "numinlets": 0,
                                    "numoutlets": 1,
                                    "outlettype": [ "int" ],
                                    "patching_rect": [ 243.5, 31.0, 30.0, 30.0 ]
                                }
                            },
                            {
                                "box": {
                                    "comment": "",
                                    "id": "obj-24",
                                    "index": 2,
                                    "maxclass": "inlet",
                                    "numinlets": 0,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 139.5, 31.0, 30.0, 30.0 ]
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-23",
                                    "maxclass": "message",
                                    "numinlets": 2,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 243.5, 111.0, 58.0, 22.0 ],
                                    "text": "metric $1"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-14",
                                    "maxclass": "message",
                                    "numinlets": 2,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 139.5, 111.0, 75.0, 22.0 ],
                                    "text": "threshold $1"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-3",
                                    "maxclass": "newobj",
                                    "numinlets": 1,
                                    "numoutlets": 2,
                                    "outlettype": [ "", "" ],
                                    "patching_rect": [ 1138.0, 229.0, 269.0, 22.0 ],
                                    "text": "fluid.bufampgate~ @source audio @indices slice"
                                }
                            },
                            {
                                "box": {
                                    "comment": "",
                                    "id": "obj-9",
                                    "index": 2,
                                    "maxclass": "outlet",
                                    "numinlets": 1,
                                    "numoutlets": 0,
                                    "patching_rect": [ 243.5, 850.0, 30.0, 30.0 ]
                                }
                            },
                            {
                                "box": {
                                    "comment": "",
                                    "id": "obj-68",
                                    "index": 1,
                                    "maxclass": "inlet",
                                    "numinlets": 0,
                                    "numoutlets": 1,
                                    "outlettype": [ "int" ],
                                    "patching_rect": [ 65.0, 31.0, 30.0, 30.0 ]
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-67",
                                    "maxclass": "newobj",
                                    "numinlets": 5,
                                    "numoutlets": 5,
                                    "outlettype": [ "bang", "bang", "bang", "bang", "" ],
                                    "patching_rect": [ 65.0, 95.0, 64.0, 22.0 ],
                                    "text": "sel 0 1 2 3"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-57",
                                    "maxclass": "newobj",
                                    "numinlets": 1,
                                    "numoutlets": 2,
                                    "outlettype": [ "float", "bang" ],
                                    "patching_rect": [ 1434.0, 229.0, 73.0, 22.0 ],
                                    "text": "buffer~ slice"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-8",
                                    "maxclass": "newobj",
                                    "numinlets": 1,
                                    "numoutlets": 1,
                                    "outlettype": [ "bang" ],
                                    "patching_rect": [ 560.0, 71.0, 58.0, 22.0 ],
                                    "text": "loadbang",
                                    "varname": "obj-24"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-10",
                                    "linecount": 5,
                                    "maxclass": "message",
                                    "numinlets": 2,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 560.0, 116.0, 235.0, 77.0 ],
                                    "text": "reset, slowrampup 4410, slowrampdown 4410, onthreshold 0.5, offthreshold 0.2, fastrampup 10, fastrampdown 2205, minslicelength 4410, highpassfreq 20, floor -40",
                                    "varname": "obj-23"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-11",
                                    "maxclass": "newobj",
                                    "numinlets": 1,
                                    "numoutlets": 2,
                                    "outlettype": [ "", "" ],
                                    "patching_rect": [ 849.0, 229.0, 284.0, 22.0 ],
                                    "text": "fluid.bufnoveltyslice~ @indices slice @source audio",
                                    "varname": "obj-22"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-6",
                                    "maxclass": "newobj",
                                    "numinlets": 1,
                                    "numoutlets": 2,
                                    "outlettype": [ "", "" ],
                                    "patching_rect": [ 560.0, 229.0, 269.0, 22.0 ],
                                    "text": "fluid.bufampslice~ @indices slice @source audio",
                                    "varname": "obj-17"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-2",
                                    "maxclass": "newobj",
                                    "numinlets": 1,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 277.0, 692.0, 86.0, 22.0 ],
                                    "text": "prepend slices",
                                    "varname": "obj-16"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-1",
                                    "maxclass": "newobj",
                                    "numinlets": 1,
                                    "numoutlets": 0,
                                    "patching_rect": [ 277.0, 735.0, 32.0, 22.0 ],
                                    "text": "print",
                                    "varname": "obj-15"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-78",
                                    "maxclass": "newobj",
                                    "numinlets": 1,
                                    "numoutlets": 2,
                                    "outlettype": [ "", "" ],
                                    "patching_rect": [ 65.0, 229.0, 334.0, 22.0 ],
                                    "text": "fluid.bufonsetslice~ @indices slice @metric 1 @source audio",
                                    "varname": "obj-10"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-39",
                                    "maxclass": "newobj",
                                    "numinlets": 1,
                                    "numoutlets": 2,
                                    "outlettype": [ "", "bang" ],
                                    "patching_rect": [ 148.0, 441.0, 29.5, 22.0 ],
                                    "text": "t l b",
                                    "varname": "obj-9"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-38",
                                    "maxclass": "newobj",
                                    "numinlets": 2,
                                    "numoutlets": 1,
                                    "outlettype": [ "float" ],
                                    "patching_rect": [ 277.0, 520.0, 45.0, 22.0 ],
                                    "text": "/ 1000.",
                                    "varname": "obj-8"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-37",
                                    "maxclass": "newobj",
                                    "numinlets": 2,
                                    "numoutlets": 1,
                                    "outlettype": [ "float" ],
                                    "patching_rect": [ 221.0, 549.0, 75.0, 22.0 ],
                                    "text": "* 1.",
                                    "varname": "obj-7"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-36",
                                    "maxclass": "newobj",
                                    "numinlets": 1,
                                    "numoutlets": 10,
                                    "outlettype": [ "float", "list", "float", "float", "float", "float", "float", "", "int", "" ],
                                    "patching_rect": [ 221.0, 491.0, 102.99999999999994, 22.0 ],
                                    "text": "info~ audio",
                                    "varname": "obj-6"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-32",
                                    "maxclass": "message",
                                    "numinlets": 2,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 221.0, 583.0, 41.0, 22.0 ],
                                    "text": "set $1",
                                    "varname": "obj-5"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-27",
                                    "maxclass": "newobj",
                                    "numinlets": 1,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "patching_rect": [ 148.0, 642.0, 49.0, 22.0 ],
                                    "text": "append",
                                    "varname": "obj-4"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-31",
                                    "maxclass": "newobj",
                                    "numinlets": 2,
                                    "numoutlets": 1,
                                    "outlettype": [ "list" ],
                                    "patching_rect": [ 65.0, 338.0, 187.0, 22.0 ],
                                    "text": "fluid.buf2list 32767 @source slice",
                                    "varname": "obj-2"
                                }
                            },
                            {
                                "box": {
                                    "comment": "",
                                    "id": "obj-147",
                                    "index": 1,
                                    "maxclass": "outlet",
                                    "numinlets": 1,
                                    "numoutlets": 0,
                                    "patching_rect": [ 148.0, 731.0, 30.0, 30.0 ],
                                    "varname": "obj-0"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-12",
                                    "maxclass": "newobj",
                                    "numinlets": 2,
                                    "numoutlets": 2,
                                    "outlettype": [ "", "" ],
                                    "patching_rect": [ 43.0, 776.0, 141.0, 22.0 ],
                                    "text": "zl.len @zlmaxsize 32767",
                                    "varname": "slice_count_len"
                                }
                            },
                            {
                                "box": {
                                    "id": "obj-13",
                                    "maxclass": "newobj",
                                    "numinlets": 1,
                                    "numoutlets": 0,
                                    "patching_rect": [ 44.0, 841.0, 99.0, 22.0 ],
                                    "text": "s slice_count",
                                    "varname": "slice_count_send"
                                }
                            },
                            {
                                "box": {
                                    "attr": "rampdown",
                                    "id": "obj-15",
                                    "maxclass": "attrui",
                                    "numinlets": 1,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "parameter_enable": 0,
                                    "patching_rect": [ 1077.0, 95.0, 150.0, 22.0 ]
                                }
                            },
                            {
                                "box": {
                                    "attr": "rampup",
                                    "id": "obj-16",
                                    "maxclass": "attrui",
                                    "numinlets": 1,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "parameter_enable": 0,
                                    "patching_rect": [ 983.0, 60.0, 150.0, 22.0 ]
                                }
                            },
                            {
                                "box": {
                                    "attr": "minsilencelength",
                                    "id": "obj-17",
                                    "maxclass": "attrui",
                                    "numinlets": 1,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "parameter_enable": 0,
                                    "patching_rect": [ 1122.0, 129.0, 150.0, 22.0 ]
                                }
                            },
                            {
                                "box": {
                                    "attr": "minlengthabove",
                                    "id": "obj-19",
                                    "maxclass": "attrui",
                                    "numinlets": 1,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "parameter_enable": 0,
                                    "patching_rect": [ 1253.0, 60.0, 150.0, 22.0 ]
                                }
                            },
                            {
                                "box": {
                                    "attr": "minlengthbelow",
                                    "id": "obj-20",
                                    "maxclass": "attrui",
                                    "numinlets": 1,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "parameter_enable": 0,
                                    "patching_rect": [ 1414.0, 60.0, 150.0, 22.0 ]
                                }
                            },
                            {
                                "box": {
                                    "attr": "lookback",
                                    "id": "obj-21",
                                    "maxclass": "attrui",
                                    "numinlets": 1,
                                    "numoutlets": 1,
                                    "outlettype": [ "" ],
                                    "parameter_enable": 0,
                                    "patching_rect": [ 1506.0, 163.0, 150.0, 22.0 ]
                                }
                            }
                        ],
                        "lines": [
                            {
                                "patchline": {
                                    "destination": [ "obj-6", 0 ],
                                    "source": [ "obj-10", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-31", 0 ],
                                    "midpoints": [ 858.5, 324.0, 74.5, 324.0 ],
                                    "source": [ "obj-11", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-13", 0 ],
                                    "order": 1,
                                    "source": [ "obj-12", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-9", 0 ],
                                    "order": 0,
                                    "source": [ "obj-12", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-78", 0 ],
                                    "source": [ "obj-14", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-3", 0 ],
                                    "source": [ "obj-15", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-3", 0 ],
                                    "source": [ "obj-16", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-3", 0 ],
                                    "source": [ "obj-17", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-3", 0 ],
                                    "source": [ "obj-19", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-1", 0 ],
                                    "midpoints": [ 286.5, 728.0, 286.5, 728.0 ],
                                    "source": [ "obj-2", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-3", 0 ],
                                    "source": [ "obj-20", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-3", 0 ],
                                    "source": [ "obj-21", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-78", 0 ],
                                    "source": [ "obj-23", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-14", 0 ],
                                    "source": [ "obj-24", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-23", 0 ],
                                    "source": [ "obj-25", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-12", 0 ],
                                    "order": 2,
                                    "source": [ "obj-27", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-147", 0 ],
                                    "order": 1,
                                    "source": [ "obj-27", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-2", 0 ],
                                    "midpoints": [ 157.5, 682.0, 286.5, 682.0 ],
                                    "order": 0,
                                    "source": [ "obj-27", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-11", 0 ],
                                    "source": [ "obj-29", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-31", 0 ],
                                    "midpoints": [ 1147.5, 324.0, 74.5, 324.0 ],
                                    "source": [ "obj-3", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-29", 0 ],
                                    "source": [ "obj-30", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-39", 0 ],
                                    "source": [ "obj-31", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-27", 0 ],
                                    "midpoints": [ 230.5, 618.0, 157.5, 618.0 ],
                                    "source": [ "obj-32", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-3", 0 ],
                                    "source": [ "obj-34", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-37", 0 ],
                                    "source": [ "obj-36", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-38", 0 ],
                                    "source": [ "obj-36", 6 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-32", 0 ],
                                    "source": [ "obj-37", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-37", 1 ],
                                    "source": [ "obj-38", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-27", 0 ],
                                    "source": [ "obj-39", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-36", 0 ],
                                    "midpoints": [ 168.0, 476.0, 230.5, 476.0 ],
                                    "source": [ "obj-39", 1 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-3", 0 ],
                                    "source": [ "obj-40", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-34", 0 ],
                                    "source": [ "obj-41", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-40", 0 ],
                                    "source": [ "obj-42", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-31", 0 ],
                                    "midpoints": [ 569.5, 324.0, 74.5, 324.0 ],
                                    "source": [ "obj-6", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-11", 0 ],
                                    "midpoints": [ 97.0, 168.0, 547.0, 168.0, 547.0, 213.0, 858.5, 213.0 ],
                                    "source": [ "obj-67", 2 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-3", 0 ],
                                    "midpoints": [ 108.25, 168.0, 547.0, 168.0, 547.0, 213.0, 1147.5, 213.0 ],
                                    "source": [ "obj-67", 3 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-6", 0 ],
                                    "midpoints": [ 85.75, 168.0, 547.0, 168.0, 547.0, 216.0, 569.5, 216.0 ],
                                    "source": [ "obj-67", 1 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-78", 0 ],
                                    "source": [ "obj-67", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-67", 0 ],
                                    "source": [ "obj-68", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-31", 0 ],
                                    "source": [ "obj-78", 0 ]
                                }
                            },
                            {
                                "patchline": {
                                    "destination": [ "obj-10", 0 ],
                                    "source": [ "obj-8", 0 ]
                                }
                            }
                        ]
                    },
                    "patching_rect": [ 350.0, 182.67470502853394, 268.75, 22.0 ],
                    "text": "p slice",
                    "varname": "obj-15"
                }
            },
            {
                "box": {
                    "id": "obj-2",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "outlettype": [ "buffer" ],
                    "patching_rect": [ 350.0, 230.0, 246.0, 22.0 ],
                    "text": "fluid.list2buf 32767 @destination audio_slice",
                    "varname": "obj-14"
                }
            },
            {
                "box": {
                    "id": "obj-109",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 2,
                    "outlettype": [ "float", "bang" ],
                    "patching_rect": [ 349.0, 268.2926893234253, 109.0, 22.0 ],
                    "text": "buffer~ audio_slice",
                    "varname": "obj-13"
                }
            },
            {
                "box": {
                    "id": "obj-52",
                    "maxclass": "button",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "outlettype": [ "bang" ],
                    "parameter_enable": 0,
                    "patching_rect": [ 31.0, 220.0843448638916, 24.0, 24.0 ],
                    "varname": "obj-12"
                }
            },
            {
                "box": {
                    "id": "obj-17",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 2,
                    "outlettype": [ "float", "bang" ],
                    "patching_rect": [ 31.0, 268.2926893234253, 136.0, 22.0 ],
                    "text": "buffer~ audio @chans 2",
                    "varname": "obj-11"
                }
            },
            {
                "box": {
                    "id": "obj-11",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "outlettype": [ "dictionary" ],
                    "patching_rect": [ 31.0, 171.0843436717987, 226.0, 22.0 ],
                    "text": "fluid.concataudiofiles @destination audio",
                    "varname": "fluid.concataudiofiles[1]"
                }
            },
            {
                "box": {
                    "id": "obj-7",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 31.0, 114.4578355550766, 94.0, 22.0 ],
                    "text": "fluid.audiofilesin",
                    "varname": "fluid.concataudiofiles"
                }
            },
            {
                "box": {
                    "id": "obj-39",
                    "lastchannelcount": 0,
                    "maxclass": "live.gain~",
                    "numinlets": 2,
                    "numoutlets": 5,
                    "orientation": 1,
                    "outlettype": [ "signal", "signal", "", "float", "list" ],
                    "parameter_enable": 1,
                    "patching_rect": [ 1854.0, 1051.5, 136.0, 47.0 ],
                    "saved_attribute_attributes": {
                        "valueof": {
                            "parameter_initial": [ -6 ],
                            "parameter_initial_enable": 1,
                            "parameter_longname": "live.gain~[1]",
                            "parameter_mmax": 6.0,
                            "parameter_mmin": -70.0,
                            "parameter_modmode": 0,
                            "parameter_shortname": "Volume",
                            "parameter_type": 0,
                            "parameter_unitstyle": 4
                        }
                    },
                    "varname": "live.gain~[1]"
                }
            },
            {
                "box": {
                    "id": "obj-24",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 2,
                    "outlettype": [ "", "" ],
                    "patching_rect": [ 912.5925626754761, 537.7777601480484, 110.0, 22.0 ],
                    "text": "fluid.datasetquery~",
                    "varname": "dq"
                }
            },
            {
                "box": {
                    "id": "obj-55",
                    "maxclass": "comment",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 881.4258852005005, 60.0, 148.14815998077393, 20.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 1173.4940192699432, 198.79518806934357, 148.14815998077393, 20.0 ],
                    "text": "spectralshape (cols 0-97)",
                    "varname": "cmt_bss"
                }
            },
            {
                "box": {
                    "id": "obj-58",
                    "maxclass": "comment",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 1031.4258852005005, 60.0, 107.22891962528229, 20.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 1324.0964344739914, 198.79518806934357, 107.22891962528229, 20.0 ],
                    "text": "mfcc (cols 98-265)",
                    "varname": "cmt_mfcc"
                }
            },
            {
                "box": {
                    "id": "obj-61",
                    "maxclass": "comment",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 1145.4258852005005, 60.0, 115.66265487670898, 20.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 1436.1446313858032, 198.79518806934357, 115.66265487670898, 20.0 ],
                    "text": "pitch (cols 266-293)",
                    "varname": "cmt_pitch"
                }
            },
            {
                "box": {
                    "id": "obj-66",
                    "maxclass": "comment",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 1265.8536887168884, 60.0, 140.96386063098907, 20.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 1555.4217442274094, 198.79518806934357, 140.96386063098907, 20.0 ],
                    "text": "loudness (cols 294-321)",
                    "varname": "cmt_loud"
                }
            },
            {
                "box": {
                    "id": "obj-67",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 2,
                    "outlettype": [ "", "" ],
                    "patching_rect": [ 1854.1665959358215, 171.0843436717987, 180.0, 22.0 ],
                    "text": "fluid.umap~ @numdimensions 2",
                    "varname": "obj-25"
                }
            },
            {
                "box": {
                    "id": "obj-72",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 8,
                    "outlettype": [ "bang", "bang", "bang", "bang", "bang", "bang", "bang", "bang" ],
                    "patching_rect": [ 1482.9268646240234, 43.90244007110596, 190.01295483112335, 22.0 ],
                    "text": "t b b b b b b b b",
                    "varname": "build_trig"
                }
            },
            {
                "box": {
                    "id": "obj-74",
                    "maxclass": "message",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 1653.9398194551468, 298.4375, 70.0, 22.0 ],
                    "text": "clear",
                    "varname": "msg_clear_dq"
                }
            },
            {
                "box": {
                    "id": "obj-80",
                    "maxclass": "message",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 912.5925626754761, 268.2926893234253, 86.0, 22.0 ],
                    "text": "addrange 0 98",
                    "varname": "msg_ar_bss"
                }
            },
            {
                "box": {
                    "id": "obj-82",
                    "maxclass": "message",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 1022.348662853241, 268.2926893234253, 99.0, 22.0 ],
                    "text": "addrange 98 168",
                    "varname": "msg_ar_mfcc"
                }
            },
            {
                "box": {
                    "id": "obj-84",
                    "maxclass": "message",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 1149.1779341697693, 268.2926893234253, 99.0, 22.0 ],
                    "text": "addrange 266 28",
                    "varname": "msg_ar_pitch"
                }
            },
            {
                "box": {
                    "id": "obj-86",
                    "maxclass": "message",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 1299.177937746048, 268.2926893234253, 99.0, 22.0 ],
                    "text": "addrange 294 28",
                    "varname": "msg_ar_loud"
                }
            },
            {
                "box": {
                    "id": "obj-88",
                    "maxclass": "message",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 1531.7877088614873, 213.2530199289322, 242.0, 22.0 ],
                    "text": "transform audio_analysis audio_slice_query",
                    "varname": "msg_transform_dq"
                }
            },
            {
                "box": {
                    "id": "obj-92",
                    "maxclass": "message",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 1854.1665959358215, 129.0, 251.0, 22.0 ],
                    "text": "fittransform audio_analysis audio_slice_query",
                    "varname": "msg_fitpredict_umap"
                }
            },
            {
                "box": {
                    "attr": "learnrate",
                    "id": "obj-47",
                    "maxclass": "attrui",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "parameter_enable": 0,
                    "patching_rect": [ 2431.0, 114.44879627227783, 150.0, 22.0 ],
                    "varname": "obj-0[2]"
                }
            },
            {
                "box": {
                    "id": "obj-73",
                    "maxclass": "toggle",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "outlettype": [ "int" ],
                    "parameter_enable": 0,
                    "patching_rect": [ 802.9068168997765, 10.97561001777649, 24.0, 24.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 575.9036357402802, 108.87349927425385, 40.80722713470459, 40.80722713470459 ],
                    "varname": "toggle_training"
                }
            },
            {
                "box": {
                    "id": "obj-76",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 802.9068168997765, 130.48780798912048, 104.62504315376282, 22.0 ],
                    "text": "send training_run",
                    "varname": "send_training_run"
                }
            },
            {
                "box": {
                    "id": "obj-94",
                    "maxclass": "newobj",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "int" ],
                    "patching_rect": [ 802.9068168997765, 71.95122122764587, 34.146342277526855, 22.0 ],
                    "text": "== 0",
                    "varname": "invert_toggle"
                }
            },
            {
                "box": {
                    "id": "obj-6",
                    "maxclass": "message",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 140.0, 221.0, 50.0, 22.0 ],
                    "text": "read $1",
                    "varname": "obj-1"
                }
            },
            {
                "box": {
                    "attr": "iterations",
                    "id": "obj-77",
                    "maxclass": "attrui",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "parameter_enable": 0,
                    "patching_rect": [ 1802.0, 53.0, 150.0, 22.0 ],
                    "varname": "obj-0[1]"
                }
            },
            {
                "box": {
                    "id": "obj-156",
                    "maxclass": "newobj",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 406.0, 644.0, 157.0, 22.0 ],
                    "text": "expr 100. * ($f1-1.) / ($f2-1.)",
                    "varname": "obj-114"
                }
            },
            {
                "box": {
                    "id": "obj-78",
                    "maxclass": "message",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 212.0, 221.0, 71.0, 22.0 ],
                    "text": "normalize 1",
                    "varname": "obj-3"
                }
            },
            {
                "box": {
                    "id": "obj-217",
                    "maxclass": "message",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 3297.5610542297363, 665.8536744117737, 44.0, 22.0 ],
                    "text": "dump",
                    "varname": "cm_dpts"
                }
            },
            {
                "box": {
                    "id": "obj-220",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 2,
                    "outlettype": [ "", "" ],
                    "patching_rect": [ 3297.5610542297363, 704.8780655860901, 176.0, 22.0 ],
                    "text": "fluid.labelset~ pendulum_labels",
                    "varname": "cm_pts"
                }
            },
            {
                "box": {
                    "id": "obj-254",
                    "maxclass": "newobj",
                    "numinlets": 2,
                    "numoutlets": 2,
                    "outlettype": [ "", "" ],
                    "patching_rect": [ 3454.8781311511993, 781.7073357105255, 84.0, 22.0 ],
                    "text": "route dump",
                    "varname": "cf_route"
                }
            },
            {
                "box": {
                    "id": "obj-256",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 2,
                    "outlettype": [ "", "" ],
                    "patching_rect": [ 3454.8781311511993, 815.8536779880524, 120.0, 22.0 ],
                    "saved_object_attributes": {
                        "legacy": 0
                    },
                    "text": "dict.unpack data:",
                    "varname": "cf_unpack"
                }
            },
            {
                "box": {
                    "id": "obj-258",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 3454.8781311511993, 857.3170936107635, 64.0, 22.0 ],
                    "text": "dict.iter",
                    "varname": "cf_iter"
                }
            },
            {
                "box": {
                    "id": "obj-259",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 3517.073254585266, 936.5853881835938, 87.0, 22.0 ],
                    "text": "fromsymbol",
                    "varname": "cf_fromsym"
                }
            },
            {
                "box": {
                    "id": "obj-262",
                    "maxclass": "newobj",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "int" ],
                    "patching_rect": [ 3413.414715528488, 963.4146571159363, 44.0, 22.0 ],
                    "text": "== 0",
                    "varname": "cf_eq"
                }
            },
            {
                "box": {
                    "id": "obj-263",
                    "maxclass": "newobj",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 3413.414715528488, 1015.853682756424, 59.58528923988342, 22.0 ],
                    "text": "gate 1",
                    "varname": "cf_gate"
                }
            },
            {
                "box": {
                    "id": "obj-265",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 2,
                    "outlettype": [ "", "" ],
                    "patching_rect": [ 3454.8781311511993, 907.3170948028564, 82.0, 22.0 ],
                    "text": "unpack s s",
                    "varname": "cf_unp2"
                }
            },
            {
                "box": {
                    "id": "obj-278",
                    "maxclass": "message",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 3950.0, 706.0, 42.0, 22.0 ],
                    "text": "dump",
                    "varname": "cf_xydump"
                }
            },
            {
                "box": {
                    "id": "obj-279",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 2,
                    "outlettype": [ "", "" ],
                    "patching_rect": [ 3950.0, 740.0, 205.0, 22.0 ],
                    "text": "fluid.dataset~ audio_slicenorm",
                    "varname": "cf_xyset"
                }
            },
            {
                "box": {
                    "id": "obj-280",
                    "maxclass": "newobj",
                    "numinlets": 2,
                    "numoutlets": 2,
                    "outlettype": [ "", "" ],
                    "patching_rect": [ 3950.0, 790.0, 84.0, 22.0 ],
                    "text": "route dump",
                    "varname": "cf_xyroute"
                }
            },
            {
                "box": {
                    "id": "obj-283",
                    "maxclass": "message",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 4152.0, 897.0, 70.0, 22.0 ],
                    "text": "clear",
                    "varname": "cf_clearmsg"
                }
            },
            {
                "box": {
                    "id": "obj-284",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 2,
                    "outlettype": [ "", "" ],
                    "patching_rect": [ 3950.0, 829.0, 120.0, 22.0 ],
                    "saved_object_attributes": {
                        "legacy": 0
                    },
                    "text": "dict.unpack data:",
                    "varname": "cf_xunpack"
                }
            },
            {
                "box": {
                    "id": "obj-285",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 3950.0, 868.4615325927734, 64.0, 22.0 ],
                    "text": "dict.iter",
                    "varname": "cf_xiter"
                }
            },
            {
                "box": {
                    "id": "obj-286",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 3950.0, 906.0, 100.0, 22.0 ],
                    "text": "prepend store",
                    "varname": "cf_store"
                }
            },
            {
                "box": {
                    "coll_data": {
                        "count": 239,
                        "data": [
                            {
                                "key": "1",
                                "value": [ 0.5043951092072617, 0.9317070106273359 ]
                            },
                            {
                                "key": "10",
                                "value": [ 0.4660654085460471, 0.21530770704446112 ]
                            },
                            {
                                "key": "100",
                                "value": [ 0.45662017240253433, 0.9148815263375605 ]
                            },
                            {
                                "key": "101",
                                "value": [ 0.20998395967500358, 0.11189684331144194 ]
                            },
                            {
                                "key": "102",
                                "value": [ 0.4482402030349121, 0.9481902763979753 ]
                            },
                            {
                                "key": "103",
                                "value": [ 0.3144542426548651, 0.1937589432890263 ]
                            },
                            {
                                "key": "104",
                                "value": [ 0.20041697773062023, 0.24673642608777513 ]
                            },
                            {
                                "key": "105",
                                "value": [ 0.012136845879073153, 0.17697494260327473 ]
                            },
                            {
                                "key": "106",
                                "value": [ 0.4439341211559298, 0.9612248356196788 ]
                            },
                            {
                                "key": "107",
                                "value": [ 0.24076572855996833, 0.2937726864481707 ]
                            },
                            {
                                "key": "108",
                                "value": [ 0.23750066846496082, 0.2381761805687818 ]
                            },
                            {
                                "key": "109",
                                "value": [ 0.16115646593234834, 0.22062802536625253 ]
                            },
                            {
                                "key": "11",
                                "value": [ 0.43396708365199893, 0.9995104644047262 ]
                            },
                            {
                                "key": "110",
                                "value": [ 0.11210272327880498, 0.1441341291392316 ]
                            },
                            {
                                "key": "111",
                                "value": [ 0.7659700056836687, 0.045455799171569895 ]
                            },
                            {
                                "key": "112",
                                "value": [ 0.6136828846842528, 0.2585034854236681 ]
                            },
                            {
                                "key": "113",
                                "value": [ 0.7872662332521412, 0.01515733817183733 ]
                            },
                            {
                                "key": "114",
                                "value": [ 0.6858636437230559, 0.15086339901052026 ]
                            },
                            {
                                "key": "115",
                                "value": [ 0.5840306724947342, 0.2792413770480987 ]
                            },
                            {
                                "key": "116",
                                "value": [ 0.2223483828776422, 0.2748707681386287 ]
                            },
                            {
                                "key": "117",
                                "value": [ 0.3047281847443768, 0.09587377551968264 ]
                            },
                            {
                                "key": "118",
                                "value": [ 0.25840636401883194, 0.13399588976283458 ]
                            },
                            {
                                "key": "119",
                                "value": [ 0.45315410407752615, 0.9971560731877722 ]
                            },
                            {
                                "key": "12",
                                "value": [ 0.16104707988805014, 0.06795338141506022 ]
                            },
                            {
                                "key": "120",
                                "value": [ 0.1562930397463612, 0.14902647075423917 ]
                            },
                            {
                                "key": "121",
                                "value": [ 0.2380236596373172, 0.0830248906282073 ]
                            },
                            {
                                "key": "122",
                                "value": [ 0.16691923804978842, 0.09216200072717236 ]
                            },
                            {
                                "key": "123",
                                "value": [ 0.2703900249607458, 0.290354890886263 ]
                            },
                            {
                                "key": "124",
                                "value": [ 0.6025905323352255, 0.21754972839618233 ]
                            },
                            {
                                "key": "125",
                                "value": [ 0.9112302742546872, 0.5777686627180485 ]
                            },
                            {
                                "key": "126",
                                "value": [ 0.7729427091575238, 0.5298727523801929 ]
                            },
                            {
                                "key": "127",
                                "value": [ 0.6930092852356821, 0.021727909022921845 ]
                            },
                            {
                                "key": "128",
                                "value": [ 0.4871322780383938, 0.2345160858374976 ]
                            },
                            {
                                "key": "129",
                                "value": [ 0.12944323989085604, 0.12615824024350375 ]
                            },
                            {
                                "key": "13",
                                "value": [ 0.7825532371823375, 0.026267533529576604 ]
                            },
                            {
                                "key": "130",
                                "value": [ 0.14328347213489173, 0.09307573527241726 ]
                            },
                            {
                                "key": "131",
                                "value": [ 0.14932198426783994, 0.0869467006585907 ]
                            },
                            {
                                "key": "132",
                                "value": [ 0.46192978466053736, 0.9744416424799638 ]
                            },
                            {
                                "key": "133",
                                "value": [ 0.28657640609766044, 0.23289728545513694 ]
                            },
                            {
                                "key": "134",
                                "value": [ 0.7315039779120164, 0.06650015556789872 ]
                            },
                            {
                                "key": "135",
                                "value": [ 0.6505805371516327, 0.21360507461273523 ]
                            },
                            {
                                "key": "136",
                                "value": [ 0.7671621729412319, 0.5414321251385794 ]
                            },
                            {
                                "key": "137",
                                "value": [ 0.7431919029428438, 0.01849023870967346 ]
                            },
                            {
                                "key": "138",
                                "value": [ 0.8915277961469071, 0.5342079948335889 ]
                            },
                            {
                                "key": "139",
                                "value": [ 0.5051666483711751, 0.8900114717324784 ]
                            },
                            {
                                "key": "14",
                                "value": [ 0.6231244144733565, 0.24871080881772561 ]
                            },
                            {
                                "key": "140",
                                "value": [ 0.759079021365881, 0.5324373157263984 ]
                            },
                            {
                                "key": "141",
                                "value": [ 0.8663399350086278, 0.5842811873298941 ]
                            },
                            {
                                "key": "142",
                                "value": [ 0.9018699035215392, 0.5195512321517651 ]
                            },
                            {
                                "key": "143",
                                "value": [ 0.039269717613991055, 0.14216524533966696 ]
                            },
                            {
                                "key": "144",
                                "value": [ 0.49579376811759923, 0.9413079196343038 ]
                            },
                            {
                                "key": "145",
                                "value": [ 0.3433348979975768, 0.17165193186103408 ]
                            },
                            {
                                "key": "146",
                                "value": [ 0.23306548469902807, 0.21809685798763379 ]
                            },
                            {
                                "key": "147",
                                "value": [ 0.9726047136181547, 0.5746601501731509 ]
                            },
                            {
                                "key": "148",
                                "value": [ 0.44842666132515385, 0.923910304346963 ]
                            },
                            {
                                "key": "149",
                                "value": [ 0.22778613592724326, 0.16902585040199278 ]
                            },
                            {
                                "key": "15",
                                "value": [ 0.3032711652205703, 0.1493018729239419 ]
                            },
                            {
                                "key": "150",
                                "value": [ 0.05479941544798018, 0.16811737107549662 ]
                            },
                            {
                                "key": "151",
                                "value": [ 0.4420100892980879, 0.9911482814214945 ]
                            },
                            {
                                "key": "152",
                                "value": [ 0.9216640451321645, 0.5851955680314986 ]
                            },
                            {
                                "key": "153",
                                "value": [ 0.13089289715304736, 0.11738087836118011 ]
                            },
                            {
                                "key": "154",
                                "value": [ 0.33000356852811086, 0.07154314588305415 ]
                            },
                            {
                                "key": "155",
                                "value": [ 0.2530309021913133, 0.16181359029416625 ]
                            },
                            {
                                "key": "156",
                                "value": [ 0.7747354736705876, 0.005397562454228516 ]
                            },
                            {
                                "key": "157",
                                "value": [ 0.5756792421228122, 0.2544407117318043 ]
                            },
                            {
                                "key": "158",
                                "value": [ 0.9832243084043197, 0.612504349614341 ]
                            },
                            {
                                "key": "159",
                                "value": [ 0.8384691650938297, 0.63090123963075 ]
                            },
                            {
                                "key": "16",
                                "value": [ 0.3026882099039155, 0.07222773158859186 ]
                            },
                            {
                                "key": "160",
                                "value": [ 0.2860408890454998, 0.21319909102782447 ]
                            },
                            {
                                "key": "161",
                                "value": [ 0.4487424304357287, 1.0 ]
                            },
                            {
                                "key": "162",
                                "value": [ 0.17243928671405112, 0.26195579609207315 ]
                            },
                            {
                                "key": "163",
                                "value": [ 0.46926073800173695, 0.9100149455197185 ]
                            },
                            {
                                "key": "164",
                                "value": [ 0.9543076166692238, 0.5915911934302277 ]
                            },
                            {
                                "key": "165",
                                "value": [ 0.32824587263182864, 0.1740949500461075 ]
                            },
                            {
                                "key": "166",
                                "value": [ 0.4383196877863867, 0.9073227042264875 ]
                            },
                            {
                                "key": "167",
                                "value": [ 0.4508970231254598, 0.9806577117627059 ]
                            },
                            {
                                "key": "168",
                                "value": [ 0.777253540898822, 0.00832325510352106 ]
                            },
                            {
                                "key": "169",
                                "value": [ 0.6109366830682553, 0.255280620668273 ]
                            },
                            {
                                "key": "17",
                                "value": [ 0.31888154898001836, 0.06628708564764534 ]
                            },
                            {
                                "key": "170",
                                "value": [ 0.7800215312867063, 0.004983122299575924 ]
                            },
                            {
                                "key": "171",
                                "value": [ 0.5966973244220258, 0.28403033667109184 ]
                            },
                            {
                                "key": "172",
                                "value": [ 0.46824872328642314, 0.9628809947778351 ]
                            },
                            {
                                "key": "173",
                                "value": [ 0.33326053554549634, 0.19630260365148697 ]
                            },
                            {
                                "key": "174",
                                "value": [ 0.05437766530615557, 0.202227837033461 ]
                            },
                            {
                                "key": "175",
                                "value": [ 0.8958737997441815, 0.590954671550034 ]
                            },
                            {
                                "key": "176",
                                "value": [ 0.30864269783769843, 0.14016208778006609 ]
                            },
                            {
                                "key": "177",
                                "value": [ 0.030269854444882782, 0.15654862016615403 ]
                            },
                            {
                                "key": "178",
                                "value": [ 0.27261824741533414, 0.15102213907574888 ]
                            },
                            {
                                "key": "179",
                                "value": [ 0.6731281446723718, 0.5425363295546987 ]
                            },
                            {
                                "key": "18",
                                "value": [ 0.1539806026287957, 0.08252970022119127 ]
                            },
                            {
                                "key": "180",
                                "value": [ 0.7345138190556855, 0.57622159199687 ]
                            },
                            {
                                "key": "181",
                                "value": [ 0.6876395487988658, 0.5581716785177173 ]
                            },
                            {
                                "key": "182",
                                "value": [ 0.7438600913248224, 0.5840622449400944 ]
                            },
                            {
                                "key": "183",
                                "value": [ 0.7187614793869931, 0.585255624528557 ]
                            },
                            {
                                "key": "184",
                                "value": [ 0.8758037370004433, 0.6469044333945173 ]
                            },
                            {
                                "key": "185",
                                "value": [ 0.8511101065715653, 0.6492930605652986 ]
                            },
                            {
                                "key": "186",
                                "value": [ 0.8792404290603794, 0.6406464979219264 ]
                            },
                            {
                                "key": "187",
                                "value": [ 0.8565955944114473, 0.652410435621841 ]
                            },
                            {
                                "key": "188",
                                "value": [ 0.9362139915553442, 0.6254468334776703 ]
                            },
                            {
                                "key": "189",
                                "value": [ 0.9533625591808634, 0.6365459236054161 ]
                            },
                            {
                                "key": "19",
                                "value": [ 0.22195468816405103, 0.29562510144906273 ]
                            },
                            {
                                "key": "190",
                                "value": [ 0.9569033686322808, 0.6396212880650796 ]
                            },
                            {
                                "key": "191",
                                "value": [ 0.958230512978085, 0.6412514157374052 ]
                            },
                            {
                                "key": "192",
                                "value": [ 0.9435069597892776, 0.6274935261727016 ]
                            },
                            {
                                "key": "193",
                                "value": [ 0.9613335372321211, 0.6065847253276765 ]
                            },
                            {
                                "key": "194",
                                "value": [ 0.9808326163216546, 0.6289174901240729 ]
                            },
                            {
                                "key": "195",
                                "value": [ 0.9981749548147847, 0.5965233795439023 ]
                            },
                            {
                                "key": "196",
                                "value": [ 1.0, 0.5914682238877205 ]
                            },
                            {
                                "key": "197",
                                "value": [ 0.42975920067791223, 0.9270663328526967 ]
                            },
                            {
                                "key": "198",
                                "value": [ 0.458229447774228, 0.2274069690657487 ]
                            },
                            {
                                "key": "199",
                                "value": [ 0.10886516703964233, 0.19990768570158265 ]
                            },
                            {
                                "key": "2",
                                "value": [ 0.4226995383371209, 0.21134880295646027 ]
                            },
                            {
                                "key": "20",
                                "value": [ 0.6946322533088461, 0.6123512286785288 ]
                            },
                            {
                                "key": "200",
                                "value": [ 0.9973898502471118, 0.6042462046655191 ]
                            },
                            {
                                "key": "201",
                                "value": [ 0.12467644238749565, 0.1900658291474642 ]
                            },
                            {
                                "key": "202",
                                "value": [ 0.2855909222129009, 0.08698325463790718 ]
                            },
                            {
                                "key": "203",
                                "value": [ 0.9598087155559611, 0.564467664535318 ]
                            },
                            {
                                "key": "204",
                                "value": [ 0.34251759588369296, 0.06095731413979973 ]
                            },
                            {
                                "key": "205",
                                "value": [ 0.7157207370460255, 0.5829351951476834 ]
                            },
                            {
                                "key": "206",
                                "value": [ 0.7305477687096752, 0.5702827714478351 ]
                            },
                            {
                                "key": "207",
                                "value": [ 0.750251013942497, 0.5903831137616472 ]
                            },
                            {
                                "key": "208",
                                "value": [ 0.7643007204352612, 0.6049548957343899 ]
                            },
                            {
                                "key": "209",
                                "value": [ 0.774173474608357, 0.6089263389695263 ]
                            },
                            {
                                "key": "21",
                                "value": [ 0.6222922861390502, 0.12581821242333455 ]
                            },
                            {
                                "key": "210",
                                "value": [ 0.8276710513634038, 0.6377374814440122 ]
                            },
                            {
                                "key": "211",
                                "value": [ 0.8592335087770214, 0.6269243192336705 ]
                            },
                            {
                                "key": "212",
                                "value": [ 0.8424905672764442, 0.6494490221812819 ]
                            },
                            {
                                "key": "213",
                                "value": [ 0.8406496314182846, 0.6451215634934057 ]
                            },
                            {
                                "key": "214",
                                "value": [ 0.8030832567498157, 0.6294022143155573 ]
                            },
                            {
                                "key": "215",
                                "value": [ 0.8926773062581685, 0.6207739549915194 ]
                            },
                            {
                                "key": "216",
                                "value": [ 0.5785521683431236, 0.2869311263105259 ]
                            },
                            {
                                "key": "217",
                                "value": [ 0.9863995958246418, 0.619725308732352 ]
                            },
                            {
                                "key": "218",
                                "value": [ 0.9788842061322893, 0.612666907645988 ]
                            },
                            {
                                "key": "219",
                                "value": [ 0.6976041658336322, 0.5695361054635707 ]
                            },
                            {
                                "key": "22",
                                "value": [ 0.3890061226364361, 0.21763979887044174 ]
                            },
                            {
                                "key": "220",
                                "value": [ 0.1705026683114826, 0.12455925768956086 ]
                            },
                            {
                                "key": "221",
                                "value": [ 0.3522008468057636, 0.18098667921175013 ]
                            },
                            {
                                "key": "222",
                                "value": [ 0.056643613312745214, 0.19370314131471775 ]
                            },
                            {
                                "key": "223",
                                "value": [ 0.07503292124917917, 0.16923952733697628 ]
                            },
                            {
                                "key": "224",
                                "value": [ 0.09750023899626813, 0.1791545107825673 ]
                            },
                            {
                                "key": "225",
                                "value": [ 0.04230321470398346, 0.18423632288551306 ]
                            },
                            {
                                "key": "226",
                                "value": [ 0.1270668602187495, 0.2304786687360356 ]
                            },
                            {
                                "key": "227",
                                "value": [ 0.33383626408555617, 0.06629242218097257 ]
                            },
                            {
                                "key": "228",
                                "value": [ 0.9895275518695302, 0.578049492852818 ]
                            },
                            {
                                "key": "229",
                                "value": [ 0.15766999732736336, 0.19256052954389413 ]
                            },
                            {
                                "key": "23",
                                "value": [ 0.7915168273307078, 0.0 ]
                            },
                            {
                                "key": "230",
                                "value": [ 0.3197299527927311, 0.053531378651301274 ]
                            },
                            {
                                "key": "231",
                                "value": [ 0.029944349102798064, 0.19409366507143708 ]
                            },
                            {
                                "key": "232",
                                "value": [ 0.8813229691619354, 0.5369608912170374 ]
                            },
                            {
                                "key": "233",
                                "value": [ 0.6624713277597436, 0.16028463320780081 ]
                            },
                            {
                                "key": "234",
                                "value": [ 0.4232746915900467, 0.889295782389866 ]
                            },
                            {
                                "key": "235",
                                "value": [ 0.014728409632949992, 0.15978830490289955 ]
                            },
                            {
                                "key": "236",
                                "value": [ 0.02350606086222355, 0.15810236615942258 ]
                            },
                            {
                                "key": "237",
                                "value": [ 0.49235657845003783, 0.9458276858261963 ]
                            },
                            {
                                "key": "238",
                                "value": [ 0.7509816640178046, 0.03331239629995478 ]
                            },
                            {
                                "key": "239",
                                "value": [ 0.4769845031444876, 0.22285042359865329 ]
                            },
                            {
                                "key": "24",
                                "value": [ 0.6322215067526049, 0.23680128515486565 ]
                            },
                            {
                                "key": "25",
                                "value": [ 0.7298237287728905, 0.08812411939996995 ]
                            },
                            {
                                "key": "26",
                                "value": [ 0.5879864574991983, 0.24971178132925956 ]
                            },
                            {
                                "key": "27",
                                "value": [ 0.747796066612456, 0.011071992717173268 ]
                            },
                            {
                                "key": "28",
                                "value": [ 0.5111337047253021, 0.2802856516733724 ]
                            },
                            {
                                "key": "29",
                                "value": [ 0.7274129020753595, 0.04038410360756852 ]
                            },
                            {
                                "key": "3",
                                "value": [ 0.09226801080308904, 0.165779761510832 ]
                            },
                            {
                                "key": "30",
                                "value": [ 0.5242738530809982, 0.2457486030184996 ]
                            },
                            {
                                "key": "31",
                                "value": [ 0.30993058957378583, 0.07171207625968642 ]
                            },
                            {
                                "key": "32",
                                "value": [ 0.2923096024391942, 0.09268908361018838 ]
                            },
                            {
                                "key": "33",
                                "value": [ 0.36090982432433594, 0.07166967187253702 ]
                            },
                            {
                                "key": "34",
                                "value": [ 0.9219872118717094, 0.5293099062280074 ]
                            },
                            {
                                "key": "35",
                                "value": [ 0.65917003675696, 0.12846306800648957 ]
                            },
                            {
                                "key": "36",
                                "value": [ 0.7043258997958369, 0.11934704729300506 ]
                            },
                            {
                                "key": "37",
                                "value": [ 0.6682510680471911, 0.17491453535693105 ]
                            },
                            {
                                "key": "38",
                                "value": [ 0.6563802329192716, 0.17931880916300635 ]
                            },
                            {
                                "key": "39",
                                "value": [ 0.6341598724067335, 0.10980893744091699 ]
                            },
                            {
                                "key": "4",
                                "value": [ 0.3707660380024418, 0.1411349554102168 ]
                            },
                            {
                                "key": "40",
                                "value": [ 0.7358859489933883, 0.5447799495767166 ]
                            },
                            {
                                "key": "41",
                                "value": [ 0.449094777822175, 0.8955984683732247 ]
                            },
                            {
                                "key": "42",
                                "value": [ 0.8503233196455099, 0.521561768823316 ]
                            },
                            {
                                "key": "43",
                                "value": [ 0.27394185460090775, 0.24045505176345375 ]
                            },
                            {
                                "key": "44",
                                "value": [ 0.6933954994884247, 0.10138873506058414 ]
                            },
                            {
                                "key": "45",
                                "value": [ 0.2901916081910063, 0.040851402479425945 ]
                            },
                            {
                                "key": "46",
                                "value": [ 0.3492967692732034, 0.07758059707313711 ]
                            },
                            {
                                "key": "47",
                                "value": [ 0.35354409352830973, 0.15275579477232806 ]
                            },
                            {
                                "key": "48",
                                "value": [ 0.4587592869577791, 0.9700772970592668 ]
                            },
                            {
                                "key": "49",
                                "value": [ 0.0, 0.17362358749703288 ]
                            },
                            {
                                "key": "5",
                                "value": [ 0.7213588075086105, 0.023422840711965938 ]
                            },
                            {
                                "key": "50",
                                "value": [ 0.005798486060371378, 0.18237104029587 ]
                            },
                            {
                                "key": "51",
                                "value": [ 0.6952076148164029, 0.029459317773008458 ]
                            },
                            {
                                "key": "52",
                                "value": [ 0.8393849667201586, 0.5415260895519953 ]
                            },
                            {
                                "key": "53",
                                "value": [ 0.7142080318645894, 0.06321346393746143 ]
                            },
                            {
                                "key": "54",
                                "value": [ 0.6308650898079476, 0.2286786391857291 ]
                            },
                            {
                                "key": "55",
                                "value": [ 0.22560123148662514, 0.1921662158608327 ]
                            },
                            {
                                "key": "56",
                                "value": [ 0.9022192080222655, 0.5560067313399807 ]
                            },
                            {
                                "key": "57",
                                "value": [ 0.6639502589537254, 0.10664258465400737 ]
                            },
                            {
                                "key": "58",
                                "value": [ 0.4335733667317406, 0.8753655007624974 ]
                            },
                            {
                                "key": "59",
                                "value": [ 0.04242569589183501, 0.20492232742473385 ]
                            },
                            {
                                "key": "6",
                                "value": [ 0.5720485838399998, 0.2675270019530972 ]
                            },
                            {
                                "key": "60",
                                "value": [ 0.44107925247597074, 0.9209202902552511 ]
                            },
                            {
                                "key": "61",
                                "value": [ 0.28206055292698795, 0.2776318322877053 ]
                            },
                            {
                                "key": "62",
                                "value": [ 0.3641658499425957, 0.14805929021111602 ]
                            },
                            {
                                "key": "63",
                                "value": [ 0.9156464486651605, 0.529436178100938 ]
                            },
                            {
                                "key": "64",
                                "value": [ 0.824237707023823, 0.5490972499514888 ]
                            },
                            {
                                "key": "65",
                                "value": [ 0.21689135697348583, 0.25270523761373337 ]
                            },
                            {
                                "key": "66",
                                "value": [ 0.7816526132635696, 0.0059106811713944135 ]
                            },
                            {
                                "key": "67",
                                "value": [ 0.5860781856534687, 0.29367406638985805 ]
                            },
                            {
                                "key": "68",
                                "value": [ 0.4374703567671667, 0.22821868955639196 ]
                            },
                            {
                                "key": "69",
                                "value": [ 0.008739365738062796, 0.1812382992709651 ]
                            },
                            {
                                "key": "7",
                                "value": [ 0.29367547443411707, 0.11945001198822551 ]
                            },
                            {
                                "key": "70",
                                "value": [ 0.13672702909956705, 0.17638907393237152 ]
                            },
                            {
                                "key": "71",
                                "value": [ 0.4244843048729661, 0.9271788241366781 ]
                            },
                            {
                                "key": "72",
                                "value": [ 0.26510409784851924, 0.21110224342723036 ]
                            },
                            {
                                "key": "73",
                                "value": [ 0.1643649612226671, 0.23566385086681868 ]
                            },
                            {
                                "key": "74",
                                "value": [ 0.22111964715424465, 0.29532667068804974 ]
                            },
                            {
                                "key": "75",
                                "value": [ 0.21407819063212616, 0.19546066428517303 ]
                            },
                            {
                                "key": "76",
                                "value": [ 0.11373257378956425, 0.10828666227304849 ]
                            },
                            {
                                "key": "77",
                                "value": [ 0.2720149601561574, 0.2517452322804446 ]
                            },
                            {
                                "key": "78",
                                "value": [ 0.47186688390262277, 0.22259266403568184 ]
                            },
                            {
                                "key": "79",
                                "value": [ 0.13539086026159608, 0.12119967879096098 ]
                            },
                            {
                                "key": "8",
                                "value": [ 0.4430772706146318, 0.9982520347738985 ]
                            },
                            {
                                "key": "80",
                                "value": [ 0.18974603433485607, 0.08143152921813603 ]
                            },
                            {
                                "key": "81",
                                "value": [ 0.20250776553845404, 0.1607859389045713 ]
                            },
                            {
                                "key": "82",
                                "value": [ 0.7079046207733741, 0.03181704371426486 ]
                            },
                            {
                                "key": "83",
                                "value": [ 0.4508013723068161, 0.23815945564697755 ]
                            },
                            {
                                "key": "84",
                                "value": [ 0.4408891574683608, 0.9727076758145458 ]
                            },
                            {
                                "key": "85",
                                "value": [ 0.25353547073643856, 0.3060834392287245 ]
                            },
                            {
                                "key": "86",
                                "value": [ 0.7533132111166173, 0.0514805657719984 ]
                            },
                            {
                                "key": "87",
                                "value": [ 0.6375605229904806, 0.1511549309599036 ]
                            },
                            {
                                "key": "88",
                                "value": [ 0.7425678616588328, 0.06679691548169656 ]
                            },
                            {
                                "key": "89",
                                "value": [ 0.5972633962370261, 0.2602070303511912 ]
                            },
                            {
                                "key": "9",
                                "value": [ 0.4975683300277806, 0.9325052854850698 ]
                            },
                            {
                                "key": "90",
                                "value": [ 0.2050148148212145, 0.1903650525416909 ]
                            },
                            {
                                "key": "91",
                                "value": [ 0.20833151372833136, 0.29014490927719383 ]
                            },
                            {
                                "key": "92",
                                "value": [ 0.44174109005773043, 0.9420581687788404 ]
                            },
                            {
                                "key": "93",
                                "value": [ 0.7870168389573117, 0.019150866541062454 ]
                            },
                            {
                                "key": "94",
                                "value": [ 0.5881159654793071, 0.2894543863298318 ]
                            },
                            {
                                "key": "95",
                                "value": [ 0.4804457219253223, 0.9525623876589226 ]
                            },
                            {
                                "key": "96",
                                "value": [ 0.6250010896088461, 0.1232716248294816 ]
                            },
                            {
                                "key": "97",
                                "value": [ 0.6919603577774672, 0.09597092673003978 ]
                            },
                            {
                                "key": "98",
                                "value": [ 0.5737423488419959, 0.258978443624732 ]
                            },
                            {
                                "key": "99",
                                "value": [ 0.7403724856451294, 0.5184444444229872 ]
                            }
                        ]
                    },
                    "id": "obj-292",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 4,
                    "outlettype": [ "", "", "", "" ],
                    "patching_rect": [ 3950.0, 965.0, 146.0, 22.0 ],
                    "saved_object_attributes": {
                        "embed": 1,
                        "precision": 6
                    },
                    "text": "coll xydata @embed 1",
                    "varname": "cf_coll"
                }
            },
            {
                "box": {
                    "attr": "maximum",
                    "id": "obj-411",
                    "maxclass": "attrui",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "parameter_enable": 0,
                    "patching_rect": [ 3250.000077486038, 363.41464281082153, 150.0, 22.0 ],
                    "varname": "obj-2"
                }
            },
            {
                "box": {
                    "attr": "minimum",
                    "id": "obj-422",
                    "maxclass": "attrui",
                    "numinlets": 1,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "parameter_enable": 0,
                    "patching_rect": [ 3404.8781299591064, 363.41464281082153, 150.0, 22.0 ],
                    "varname": "obj-1[1]"
                }
            },
            {
                "box": {
                    "id": "obj-433",
                    "maxclass": "message",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 3697.0, 891.0, 43.0, 22.0 ],
                    "text": "zlclear",
                    "varname": "obj-0[3]"
                }
            },
            {
                "box": {
                    "id": "obj-460",
                    "maxclass": "newobj",
                    "numinlets": 4,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 3950.0000941753387, 1153.6585640907288, 306.8048849105835, 22.0 ],
                    "text": "pack f f f f",
                    "varname": "pb_pack"
                }
            },
            {
                "box": {
                    "id": "obj-462",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 3950.0000941753387, 1189.024418592453, 57.0, 22.0 ],
                    "text": "s bounds",
                    "varname": "pb_send_b"
                }
            },
            {
                "box": {
                    "id": "obj-464",
                    "maxclass": "newobj",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 3171.0, 987.1585593223572, 55.0, 22.0 ],
                    "text": "s anchor",
                    "varname": "pb_send_a"
                }
            },
            {
                "box": {
                    "id": "obj-251",
                    "maxclass": "message",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 3689.024478197098, 329.2683005332947, 156.0, 22.0 ],
                    "text": "fit audio_slicenorm.means",
                    "varname": "gp_fit"
                }
            },
            {
                "box": {
                    "id": "obj-3",
                    "items": [ "onset", ",", "amp", ",", "novelty", ",", "gate" ],
                    "maxclass": "umenu",
                    "numinlets": 1,
                    "numoutlets": 3,
                    "outlettype": [ "int", "", "" ],
                    "parameter_enable": 0,
                    "patching_rect": [ 350.24095499515533, 105.6875, 100.0, 22.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 424.0964012145996, 49.0, 100.0, 22.0 ],
                    "varname": "obj-43"
                }
            },
            {
                "box": {
                    "id": "obj-13",
                    "maxclass": "dropfile",
                    "numinlets": 1,
                    "numoutlets": 2,
                    "outlettype": [ "", "" ],
                    "patching_rect": [ 31.0, 6.0, 202.0, 89.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 122.8915708065033, 48.19277286529541, 202.0, 89.0 ],
                    "varname": "obj-10"
                }
            },
            {
                "box": {
                    "id": "obj-341",
                    "maxclass": "message",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 2692.682991027832, -178.0487847328186, 70.0, 22.0 ],
                    "text": "run $1",
                    "varname": "run_msg"
                }
            },
            {
                "box": {
                    "id": "obj-343",
                    "maxclass": "message",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 2784.5, -178.0487847328186, 70.0, 22.0 ],
                    "text": "interval $1",
                    "varname": "int_msg"
                }
            },
            {
                "box": {
                    "background": 1,
                    "border": 12,
                    "bordercolor": [ 0.2980392156862745, 0.0, 0.0, 1.0 ],
                    "id": "obj-403",
                    "maxclass": "panel",
                    "numinlets": 1,
                    "numoutlets": 0,
                    "patching_rect": [ 156.09756469726562, 1242.682956457138, 128.0, 128.0 ],
                    "presentation": 1,
                    "presentation_rect": [ 8.433735251426697, 4.819277286529541, 1724.0964492559433, 755.4217146635056 ],
                    "rounded": 21,
                    "varname": "obj-0"
                }
            },
            {
                "box": {
                    "id": "obj-57",
                    "maxclass": "message",
                    "numinlets": 2,
                    "numoutlets": 1,
                    "outlettype": [ "" ],
                    "patching_rect": [ 762.9837364554405, 523.0, 33.0, 22.0 ],
                    "text": "read"
                }
            }
        ],
        "lines": [
            {
                "patchline": {
                    "destination": [ "obj-166", 0 ],
                    "source": [ "obj-1", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-164", 0 ],
                    "midpoints": [ 780.8614749908447, 294.0, 655.5, 294.0 ],
                    "source": [ "obj-10", 1 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-19", 1 ],
                    "midpoints": [ 696.2470133304596, 264.0, 830.2392135262489, 264.0 ],
                    "order": 0,
                    "source": [ "obj-10", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-60", 0 ],
                    "order": 2,
                    "source": [ "obj-10", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-87", 0 ],
                    "order": 1,
                    "source": [ "obj-10", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-110", 0 ],
                    "source": [ "obj-100", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-101", 0 ],
                    "source": [ "obj-102", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-172", 2 ],
                    "order": 1,
                    "source": [ "obj-103", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-9", 2 ],
                    "order": 0,
                    "source": [ "obj-103", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-172", 3 ],
                    "order": 1,
                    "source": [ "obj-104", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-9", 3 ],
                    "order": 0,
                    "source": [ "obj-104", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-93", 0 ],
                    "source": [ "obj-105", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-60", 0 ],
                    "source": [ "obj-106", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-118", 0 ],
                    "source": [ "obj-107", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-188", 0 ],
                    "source": [ "obj-108", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-52", 0 ],
                    "source": [ "obj-11", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-96", 0 ],
                    "source": [ "obj-110", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-62", 1 ],
                    "source": [ "obj-111", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-169", 0 ],
                    "source": [ "obj-112", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-193", 0 ],
                    "source": [ "obj-113", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-27", 0 ],
                    "source": [ "obj-114", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-124", 1 ],
                    "order": 0,
                    "source": [ "obj-116", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-124", 0 ],
                    "order": 1,
                    "source": [ "obj-116", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-153", 0 ],
                    "source": [ "obj-117", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-95", 0 ],
                    "source": [ "obj-118", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-128", 0 ],
                    "source": [ "obj-121", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-124", 2 ],
                    "source": [ "obj-122", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-39", 1 ],
                    "source": [ "obj-124", 1 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-39", 0 ],
                    "source": [ "obj-124", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-156", 0 ],
                    "source": [ "obj-125", 1 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-45", 0 ],
                    "source": [ "obj-125", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-121", 0 ],
                    "order": 1,
                    "source": [ "obj-127", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-186", 0 ],
                    "midpoints": [ 2621.6951842308044, -189.58537030220032, 3235.0487954616547, -189.58537030220032, 3235.0487954616547, 342.0, 3235.9268312454224, 342.0, 3235.9268312454224, 465.0, 3259.500077486038, 465.0 ],
                    "order": 0,
                    "source": [ "obj-127", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-346", 0 ],
                    "source": [ "obj-128", 1 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-62", 0 ],
                    "source": [ "obj-128", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-343", 0 ],
                    "source": [ "obj-129", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-7", 0 ],
                    "source": [ "obj-13", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-148", 2 ],
                    "source": [ "obj-132", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-113", 0 ],
                    "midpoints": [ 2295.042253136635, 824.6144579648972, 1935.0, 824.6144579648972, 1935.0, 702.0, 1863.5, 702.0 ],
                    "source": [ "obj-140", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-140", 0 ],
                    "source": [ "obj-142", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-140", 1 ],
                    "midpoints": [ 2496.4457660019402, 1014.0, 2643.0, 1014.0, 2643.0, 909.0, 2337.0, 909.0, 2337.0, 779.0, 2318.042253136635, 779.0 ],
                    "source": [ "obj-143", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-2", 0 ],
                    "source": [ "obj-148", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-79", 1 ],
                    "order": 0,
                    "source": [ "obj-148", 1 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-81", 0 ],
                    "order": 1,
                    "source": [ "obj-148", 1 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-31", 0 ],
                    "source": [ "obj-15", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-207", 0 ],
                    "source": [ "obj-150", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-150", 1 ],
                    "source": [ "obj-151", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-115", 0 ],
                    "source": [ "obj-153", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-117", 0 ],
                    "source": [ "obj-156", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-124", 0 ],
                    "source": [ "obj-157", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-157", 0 ],
                    "source": [ "obj-158", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-127", 0 ],
                    "midpoints": [ 3639.5488657951355, 259.3246955871582, 3710.5397202968597, 259.3246955871582, 3710.5397202968597, -242.92683482170105, 2621.6951842308044, -242.92683482170105 ],
                    "source": [ "obj-159", 2 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-271", 1 ],
                    "source": [ "obj-159", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-56", 0 ],
                    "midpoints": [ 3613.5488657951355, -87.0167760848999, 3115.832389354706, -87.0167760848999, 3115.832389354706, -240.48781037330627, 2702.182991027832, -240.48781037330627 ],
                    "source": [ "obj-159", 1 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-195", 0 ],
                    "source": [ "obj-163", 1 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-8", 0 ],
                    "source": [ "obj-164", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-163", 1 ],
                    "source": [ "obj-165", 1 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-207", 0 ],
                    "source": [ "obj-165", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-167", 0 ],
                    "source": [ "obj-166", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-158", 0 ],
                    "source": [ "obj-167", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-170", 0 ],
                    "order": 1,
                    "source": [ "obj-169", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-251", 0 ],
                    "midpoints": [ 2928.5, 768.0, 3153.0, 768.0, 3153.0, 291.0, 3698.524478197098, 291.0 ],
                    "order": 0,
                    "source": [ "obj-169", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-150", 0 ],
                    "source": [ "obj-170", 1 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-241", 1 ],
                    "midpoints": [ 2928.5, 828.0, 2715.0, 828.0, 2715.0, 315.0, 2057.6665959358215, 315.0 ],
                    "source": [ "obj-170", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-181", 0 ],
                    "midpoints": [ 2848.5, 739.681816, 2768.5, 739.681816 ],
                    "source": [ "obj-171", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-104", 0 ],
                    "source": [ "obj-173", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-103", 0 ],
                    "order": 1,
                    "source": [ "obj-174", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-114", 0 ],
                    "order": 0,
                    "source": [ "obj-174", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-10", 0 ],
                    "source": [ "obj-175", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-241", 1 ],
                    "midpoints": [ 2768.5, 828.0, 2715.0, 828.0, 2715.0, 315.0, 2057.6665959358215, 315.0 ],
                    "source": [ "obj-176", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-181", 0 ],
                    "source": [ "obj-177", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-180", 0 ],
                    "order": 1,
                    "source": [ "obj-178", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-187", 0 ],
                    "midpoints": [ 2244.8659069538116, 336.0, 2387.5, 336.0 ],
                    "order": 0,
                    "source": [ "obj-178", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-175", 0 ],
                    "source": [ "obj-179", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-191", 0 ],
                    "source": [ "obj-179", 1 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-41", 0 ],
                    "source": [ "obj-18", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-190", 0 ],
                    "source": [ "obj-180", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-176", 0 ],
                    "source": [ "obj-181", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-111", 0 ],
                    "midpoints": [ 2244.8659069538116, 261.0, 2133.0, 261.0, 2133.0, 557.0, 1990.5, 557.0 ],
                    "order": 1,
                    "source": [ "obj-182", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-178", 0 ],
                    "order": 0,
                    "source": [ "obj-182", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-62", 0 ],
                    "midpoints": [ 2289.5, 668.0, 2043.0, 668.0, 2043.0, 594.0, 1863.5, 594.0 ],
                    "source": [ "obj-183", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-178", 1 ],
                    "source": [ "obj-184", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-224", 0 ],
                    "order": 4,
                    "source": [ "obj-186", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-262", 1 ],
                    "order": 2,
                    "source": [ "obj-186", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-406", 0 ],
                    "order": 1,
                    "source": [ "obj-186", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-436", 0 ],
                    "order": 0,
                    "source": [ "obj-186", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-441", 0 ],
                    "order": 3,
                    "source": [ "obj-186", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-190", 1 ],
                    "source": [ "obj-187", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-98", 0 ],
                    "source": [ "obj-188", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-54", 0 ],
                    "source": [ "obj-19", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-62", 0 ],
                    "midpoints": [ 2244.5, 555.0, 1863.5, 555.0 ],
                    "source": [ "obj-190", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-10", 1 ],
                    "source": [ "obj-191", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-108", 0 ],
                    "source": [ "obj-193", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-183", 0 ],
                    "source": [ "obj-194", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-464", 0 ],
                    "source": [ "obj-195", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-183", 1 ],
                    "source": [ "obj-197", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-183", 3 ],
                    "source": [ "obj-199", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-241", 0 ],
                    "source": [ "obj-20", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-293", 0 ],
                    "order": 0,
                    "source": [ "obj-20", 1 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-65", 0 ],
                    "midpoints": [ 2064.6665959358215, 255.0, 1575.0416909456253, 255.0 ],
                    "order": 1,
                    "source": [ "obj-20", 1 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-183", 2 ],
                    "source": [ "obj-200", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-183", 5 ],
                    "source": [ "obj-203", 1 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-183", 4 ],
                    "source": [ "obj-203", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-163", 0 ],
                    "source": [ "obj-207", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-183", 6 ],
                    "source": [ "obj-209", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-60", 0 ],
                    "source": [ "obj-21", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-220", 0 ],
                    "source": [ "obj-217", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-254", 0 ],
                    "source": [ "obj-220", 1 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-165", 0 ],
                    "source": [ "obj-224", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-34", 0 ],
                    "source": [ "obj-23", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-181", 0 ],
                    "order": 0,
                    "source": [ "obj-233", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-236", 0 ],
                    "order": 1,
                    "source": [ "obj-233", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-151", 0 ],
                    "midpoints": [ 2768.5, 525.0, 2745.0, 525.0, 2745.0, 729.0, 3121.5, 729.0 ],
                    "order": 1,
                    "source": [ "obj-235", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-233", 0 ],
                    "order": 2,
                    "source": [ "obj-235", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-412", 0 ],
                    "midpoints": [ 2768.5, 525.0, 2745.0, 525.0, 2745.0, 459.0, 2814.0, 459.0, 2814.0, 309.0, 3153.0, 309.0, 3153.0, 315.0, 3175.5, 315.0 ],
                    "order": 0,
                    "source": [ "obj-235", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-112", 0 ],
                    "source": [ "obj-236", 2 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-237", 0 ],
                    "source": [ "obj-236", 1 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-238", 0 ],
                    "source": [ "obj-236", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-171", 0 ],
                    "source": [ "obj-237", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-177", 0 ],
                    "source": [ "obj-238", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-69", 0 ],
                    "midpoints": [ 922.0925626754761, 575.0, 1147.5, 575.0 ],
                    "source": [ "obj-24", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-203", 0 ],
                    "midpoints": [ 1863.6665959358215, 567.0, 2488.5, 567.0 ],
                    "order": 0,
                    "source": [ "obj-241", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-62", 0 ],
                    "order": 1,
                    "source": [ "obj-241", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-128", 0 ],
                    "source": [ "obj-25", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-268", 1 ],
                    "source": [ "obj-251", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-256", 0 ],
                    "source": [ "obj-254", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-258", 0 ],
                    "source": [ "obj-256", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-265", 0 ],
                    "source": [ "obj-258", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-262", 0 ],
                    "source": [ "obj-259", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-235", 0 ],
                    "source": [ "obj-26", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-263", 0 ],
                    "source": [ "obj-262", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-292", 0 ],
                    "midpoints": [ 3422.914715528488, 1053.0, 3936.0, 1053.0, 3936.0, 960.0, 3959.5, 960.0 ],
                    "source": [ "obj-263", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-259", 0 ],
                    "source": [ "obj-265", 1 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-263", 1 ],
                    "source": [ "obj-265", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-186", 0 ],
                    "source": [ "obj-268", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-103", 1 ],
                    "order": 1,
                    "source": [ "obj-27", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-104", 1 ],
                    "order": 0,
                    "source": [ "obj-27", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-268", 0 ],
                    "source": [ "obj-271", 1 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-296", 0 ],
                    "source": [ "obj-271", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-287", 0 ],
                    "source": [ "obj-276", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-279", 0 ],
                    "source": [ "obj-278", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-280", 0 ],
                    "midpoints": [ 4145.5, 777.0, 3959.5, 777.0 ],
                    "source": [ "obj-279", 1 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-35", 0 ],
                    "source": [ "obj-28", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-284", 0 ],
                    "source": [ "obj-280", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-292", 0 ],
                    "source": [ "obj-283", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-285", 0 ],
                    "source": [ "obj-284", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-286", 0 ],
                    "source": [ "obj-285", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-292", 0 ],
                    "source": [ "obj-286", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-271", 0 ],
                    "source": [ "obj-287", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-379", 0 ],
                    "source": [ "obj-292", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-62", 0 ],
                    "source": [ "obj-297", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-148", 0 ],
                    "source": [ "obj-3", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-80", 0 ],
                    "source": [ "obj-30", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-304", 0 ],
                    "order": 1,
                    "source": [ "obj-303", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-309", 0 ],
                    "midpoints": [ 3959.0, 653.0, 4020.0, 653.0, 4020.0, 693.0, 4161.5, 693.0 ],
                    "order": 0,
                    "source": [ "obj-303", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-278", 0 ],
                    "source": [ "obj-304", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-283", 0 ],
                    "source": [ "obj-309", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-82", 0 ],
                    "source": [ "obj-31", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-129", 0 ],
                    "source": [ "obj-33", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-184", 0 ],
                    "source": [ "obj-331", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-84", 0 ],
                    "source": [ "obj-34", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-128", 0 ],
                    "midpoints": [ 2702.182991027832, -115.95121884346008, 2621.6951842308044, -115.95121884346008 ],
                    "source": [ "obj-341", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-128", 0 ],
                    "midpoints": [ 2794.0, -105.0, 2622.0, -105.0, 2622.0, -57.0, 2621.6951842308044, -57.0 ],
                    "source": [ "obj-343", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-135", 0 ],
                    "source": [ "obj-346", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-86", 0 ],
                    "source": [ "obj-35", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-302", 0 ],
                    "order": 0,
                    "source": [ "obj-36", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-72", 0 ],
                    "order": 1,
                    "source": [ "obj-36", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-50", 0 ],
                    "source": [ "obj-37", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-380", 0 ],
                    "order": 0,
                    "source": [ "obj-374", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-390", 0 ],
                    "order": 1,
                    "source": [ "obj-374", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-67", 0 ],
                    "midpoints": [ 2125.125, 204.0, 1851.0, 204.0, 1851.0, 168.0, 1863.6665959358215, 168.0 ],
                    "source": [ "obj-377", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-374", 0 ],
                    "source": [ "obj-379", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-395", 0 ],
                    "source": [ "obj-379", 1 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-111", 0 ],
                    "source": [ "obj-38", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-460", 1 ],
                    "source": [ "obj-380", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-377", 0 ],
                    "source": [ "obj-381", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-67", 0 ],
                    "midpoints": [ 2251.1707859039307, 198.0, 2046.0, 198.0, 2046.0, 204.0, 1851.0, 204.0, 1851.0, 168.0, 1863.6665959358215, 168.0 ],
                    "source": [ "obj-383", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-383", 0 ],
                    "source": [ "obj-385", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-391", 0 ],
                    "source": [ "obj-388", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-63", 1 ],
                    "source": [ "obj-39", 1 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-63", 0 ],
                    "source": [ "obj-39", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-460", 0 ],
                    "source": [ "obj-390", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-67", 0 ],
                    "midpoints": [ 2351.6875, 150.0, 2316.0, 150.0, 2316.0, 114.0, 1839.0, 114.0, 1839.0, 168.0, 1863.6665959358215, 168.0 ],
                    "source": [ "obj-391", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-396", 0 ],
                    "order": 1,
                    "source": [ "obj-395", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-397", 0 ],
                    "order": 0,
                    "source": [ "obj-395", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-460", 2 ],
                    "source": [ "obj-396", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-460", 3 ],
                    "source": [ "obj-397", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-30", 0 ],
                    "source": [ "obj-4", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-99", 0 ],
                    "source": [ "obj-40", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-381", 0 ],
                    "source": [ "obj-404", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-385", 0 ],
                    "order": 1,
                    "source": [ "obj-405", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-388", 0 ],
                    "order": 0,
                    "source": [ "obj-405", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-433", 0 ],
                    "source": [ "obj-406", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-148", 1 ],
                    "source": [ "obj-409", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-91", 1 ],
                    "midpoints": [ 2622.99153200388, 915.0, 2091.5, 915.0 ],
                    "source": [ "obj-41", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-409", 0 ],
                    "order": 1,
                    "source": [ "obj-410", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-427", 0 ],
                    "order": 0,
                    "source": [ "obj-410", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-186", 0 ],
                    "source": [ "obj-411", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-411", 0 ],
                    "source": [ "obj-412", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-132", 0 ],
                    "source": [ "obj-415", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-186", 0 ],
                    "source": [ "obj-422", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-148", 3 ],
                    "source": [ "obj-427", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-148", 4 ],
                    "source": [ "obj-429", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-148", 5 ],
                    "source": [ "obj-431", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-429", 0 ],
                    "order": 1,
                    "source": [ "obj-432", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-431", 0 ],
                    "order": 0,
                    "source": [ "obj-432", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-374", 0 ],
                    "midpoints": [ 3706.5, 1038.0, 3959.5, 1038.0 ],
                    "order": 1,
                    "source": [ "obj-433", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-395", 0 ],
                    "midpoints": [ 3706.5, 951.0, 4197.0, 951.0, 4197.0, 1038.0, 4177.5, 1038.0 ],
                    "order": 0,
                    "source": [ "obj-433", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-437", 0 ],
                    "source": [ "obj-436", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-374", 0 ],
                    "midpoints": [ 3810.5, 1038.0, 3959.5, 1038.0 ],
                    "source": [ "obj-437", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-395", 0 ],
                    "midpoints": [ 3823.5, 951.0, 4197.0, 951.0, 4197.0, 1038.0, 4177.5, 1038.0 ],
                    "source": [ "obj-437", 1 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-179", 0 ],
                    "source": [ "obj-44", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-217", 0 ],
                    "source": [ "obj-441", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-153", 0 ],
                    "source": [ "obj-45", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-455", 0 ],
                    "source": [ "obj-453", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-128", 0 ],
                    "source": [ "obj-455", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-462", 0 ],
                    "source": [ "obj-460", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-25", 0 ],
                    "source": [ "obj-469", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-67", 0 ],
                    "midpoints": [ 2440.5, 204.0, 1839.0, 204.0, 1839.0, 165.0, 1863.6665959358215, 165.0 ],
                    "source": [ "obj-47", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-15", 0 ],
                    "midpoints": [ 922.375, 45.0, 867.0, 45.0, 867.0, 93.0, 1032.9375, 93.0 ],
                    "order": 2,
                    "source": [ "obj-5", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-23", 0 ],
                    "midpoints": [ 922.375, 45.0, 1140.0, 45.0, 1140.0, 93.0, 1159.5, 93.0 ],
                    "order": 1,
                    "source": [ "obj-5", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-28", 0 ],
                    "midpoints": [ 922.375, 45.0, 1260.0, 45.0, 1260.0, 90.0, 1309.5, 90.0 ],
                    "order": 0,
                    "source": [ "obj-5", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-4", 0 ],
                    "order": 3,
                    "source": [ "obj-5", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-143", 1 ],
                    "source": [ "obj-51", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-54", 1 ],
                    "source": [ "obj-53", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-59", 1 ],
                    "source": [ "obj-54", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-341", 0 ],
                    "source": [ "obj-56", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-60", 0 ],
                    "source": [ "obj-57", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-125", 0 ],
                    "midpoints": [ 719.4837364554405, 544.0, 585.0, 544.0, 585.0, 585.0, 369.5, 585.0 ],
                    "source": [ "obj-59", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-17", 0 ],
                    "midpoints": [ 149.5, 255.0, 40.5, 255.0 ],
                    "source": [ "obj-6", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-102", 0 ],
                    "source": [ "obj-60", 1 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-113", 0 ],
                    "source": [ "obj-62", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-241", 1 ],
                    "midpoints": [ 1990.5, 690.0, 2079.0, 690.0, 2079.0, 315.0, 2057.6665959358215, 315.0 ],
                    "source": [ "obj-62", 1 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-128", 0 ],
                    "midpoints": [ 2873.5, -96.9999988079071, 2622.0, -96.9999988079071, 2622.0, -57.0, 2621.6951842308044, -57.0 ],
                    "source": [ "obj-64", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-20", 0 ],
                    "source": [ "obj-67", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-29", 0 ],
                    "source": [ "obj-69", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-11", 0 ],
                    "source": [ "obj-7", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-235", 0 ],
                    "source": [ "obj-71", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-30", 1 ],
                    "midpoints": [ 1565.7181309802193, 198.0, 945.375, 198.0 ],
                    "source": [ "obj-72", 3 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-31", 1 ],
                    "midpoints": [ 1590.148553098951, 198.0, 1055.131100177765, 198.0 ],
                    "source": [ "obj-72", 4 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-34", 1 ],
                    "midpoints": [ 1614.578975217683, 198.0, 1181.9603714942932, 198.0 ],
                    "source": [ "obj-72", 5 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-35", 1 ],
                    "midpoints": [ 1639.0093973364148, 198.0, 1331.960375070572, 198.0 ],
                    "source": [ "obj-72", 6 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-37", 0 ],
                    "source": [ "obj-72", 1 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-74", 0 ],
                    "source": [ "obj-72", 7 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-88", 0 ],
                    "source": [ "obj-72", 2 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-92", 0 ],
                    "midpoints": [ 1492.4268646240234, 99.0, 1863.6665959358215, 99.0 ],
                    "source": [ "obj-72", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-94", 0 ],
                    "source": [ "obj-73", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-24", 0 ],
                    "midpoints": [ 1663.4398194551468, 337.4310876131058, 922.0925626754761, 337.4310876131058 ],
                    "source": [ "obj-74", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-67", 0 ],
                    "source": [ "obj-77", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-17", 0 ],
                    "source": [ "obj-78", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-85", 0 ],
                    "source": [ "obj-79", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-60", 0 ],
                    "source": [ "obj-8", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-24", 0 ],
                    "source": [ "obj-80", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-83", 0 ],
                    "source": [ "obj-81", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-24", 0 ],
                    "midpoints": [ 1031.848662853241, 486.0, 922.0925626754761, 486.0 ],
                    "source": [ "obj-82", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-79", 0 ],
                    "source": [ "obj-83", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-24", 0 ],
                    "midpoints": [ 1158.6779341697693, 486.0, 922.0925626754761, 486.0 ],
                    "source": [ "obj-84", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-156", 1 ],
                    "source": [ "obj-85", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-24", 0 ],
                    "midpoints": [ 1308.677937746048, 486.0, 922.0925626754761, 486.0 ],
                    "source": [ "obj-86", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-106", 0 ],
                    "order": 2,
                    "source": [ "obj-87", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-19", 0 ],
                    "order": 0,
                    "source": [ "obj-87", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-59", 0 ],
                    "order": 1,
                    "source": [ "obj-87", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-79", 0 ],
                    "order": 3,
                    "source": [ "obj-87", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-24", 0 ],
                    "midpoints": [ 1541.2877088614873, 424.9233875274658, 922.0925626754761, 424.9233875274658 ],
                    "source": [ "obj-88", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-53", 0 ],
                    "source": [ "obj-89", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-68", 0 ],
                    "source": [ "obj-90", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-75", 0 ],
                    "source": [ "obj-90", 1 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-116", 0 ],
                    "source": [ "obj-91", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-122", 0 ],
                    "source": [ "obj-91", 1 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-143", 0 ],
                    "midpoints": [ 2053.5, 966.0, 2496.4457660019402, 966.0 ],
                    "source": [ "obj-91", 5 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-90", 0 ],
                    "source": [ "obj-91", 4 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-67", 0 ],
                    "source": [ "obj-92", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-128", 0 ],
                    "midpoints": [ 2939.353660106659, -95.78048658370972, 2622.0, -95.78048658370972, 2622.0, -57.0, 2621.6951842308044, -57.0 ],
                    "source": [ "obj-93", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-76", 0 ],
                    "source": [ "obj-94", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-128", 0 ],
                    "source": [ "obj-95", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-128", 0 ],
                    "midpoints": [ 3030.817076921463, -98.21951103210449, 2622.0, -98.21951103210449, 2622.0, -57.0, 2621.6951842308044, -57.0 ],
                    "source": [ "obj-96", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-105", 0 ],
                    "source": [ "obj-97", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-91", 0 ],
                    "source": [ "obj-98", 0 ]
                }
            },
            {
                "patchline": {
                    "destination": [ "obj-64", 0 ],
                    "source": [ "obj-99", 0 ]
                }
            }
        ],
        "parameters": {
            "obj-115": [ "live.numbox", "live.numbox", 0 ],
            "obj-39": [ "live.gain~[1]", "Volume", 0 ],
            "obj-51": [ "live.dial", "loop_between", 0 ],
            "parameterbanks": {
                "0": {
                    "index": 0,
                    "name": "",
                    "parameters": [ "-", "-", "-", "-", "-", "-", "-", "-" ],
                    "buttons": [ "-", "-", "-", "-", "-", "-", "-", "-" ]
                }
            },
            "inherited_shortname": 1
        },
        "autosave": 0,
        "styles": [
            {
                "name": "hans002",
                "default": {
                    "accentcolor": [ 0.741176, 0.356863, 0.047059, 1.0 ],
                    "bgcolor": [ 0.664464, 0.639616, 0.388173, 1.0 ],
                    "bgfillcolor": {
                        "angle": 270.0,
                        "autogradient": 0,
                        "color": [ 0.290196, 0.309804, 0.301961, 1.0 ],
                        "color1": [ 0.862745, 0.870588, 0.878431, 1.0 ],
                        "color2": [ 0.65098, 0.666667, 0.662745, 1.0 ],
                        "proportion": 0.39,
                        "type": "gradient"
                    },
                    "color": [ 1.0, 1.0, 1.0, 1.0 ],
                    "fontsize": [ 11.0 ],
                    "textcolor_inverse": [ 0.0, 0.0, 0.0, 1.0 ]
                },
                "parentstyle": "",
                "multi": 0
            }
        ]
    }
}