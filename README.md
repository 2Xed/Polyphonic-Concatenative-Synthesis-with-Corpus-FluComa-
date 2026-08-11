# Polyphonic Concatenative Synthesis with Corpus (FluCoMa)

A corpus-based concatenative synthesis engine for Max/MSP built with the FluCoMa package, navigated in real time by a physically simulated pendulum.

# Concatenative Synthesis (FluCoMa) — PENDULUM

The patch turns a folder of audio files into a single concatenated buffer, segments it, describes every segment with a 322-dimensional feature vector, projects the corpus onto a normalised 2D map via UMAP, and plays it back polyphonically through a k-d tree lookup.

What distinguishes this implementation from a standard mouse-driven corpus browser is the **navigation layer**: the position query into the corpus is not driven by a pointer but by a damped pendulum integrated in JavaScript, anchored to the mean of a k-means cluster and constrained inside that cluster's bounding box. The result is a self-playing, physically coherent trajectory through timbre space, where gravity, rod length and friction become compositional parameters. Gamepad, random and recorded-gesture navigation modes are also available.

---

## Signal Chain

```
folder of audio files
   │  fluid.audiofilesin → fluid.concataudiofiles
   ▼
buffer~ audio (2 ch)
   │  fluid.bufampgate~ / bufampslice~ / bufonsetslice~ / bufnoveltyslice~
   ▼
slice indices  ──►  buffer~ audio_slice (per-slice buffer)
   │  fluid.bufspectralshape~ · bufmfcc~ · bufpitch~ · bufloudness~
   │  → fluid.bufstats~ (@numderivs 1) → 322 columns per slice
   ▼
fluid.dataset~ audio_analysis
   │  fluid.datasetquery~   (descriptor group enable/disable)
   ▼
fluid.umap~ @numdimensions 2  →  fluid.normalize~  →  fluid.dataset~ audio_slicenorm
   │                                    │
   │                                    ├─► fluid.plotter (2D corpus map)
   │                                    ├─► fluid.kmeans~ → labelset + means dataset
   │                                    └─► fluid.kdtree~ audio_slice.tree
   ▼
navigation (pendulum · gamepad · random · recorded gesture)
   │  [x y] in [0,1] → knearest
   ▼
poly~ playback_plotter_POLY 32 @parallel 1  →  windowed play~  →  stereo out
```

---

## Key Features

- **Folder-to-corpus ingestion:** a dropped folder is concatenated consecutively into one `buffer~ audio` via `fluid.concataudiofiles`, with a bang on completion. No manual file management, no per-file buffer allocation.
- **Four interchangeable segmentation algorithms:** amplitude gate, amplitude slice, onset slice and novelty slice, selectable at runtime with their own thresholds. Slice indices are converted to a list and counted, so the analysis loop always knows its own length.
- **322-dimensional feature vector:** four descriptor families, each summarised by `fluid.bufstats~` with one derivative and seven statistics. Descriptor groups can be enabled or disabled independently through `fluid.datasetquery~` before re-training.
- **Non-blocking analysis loop:** slices are analysed one at a time through a counter with staged `delay` scheduling, and the loop can be stopped and resumed mid-corpus, avoiding the stack overflow that synchronous recursion over thousands of slices produces.
- **Normalised 2D embedding:** UMAP reduces the feature space to two dimensions, then `fluid.normalize~` maps it into `[0,1]` so that plotter coordinates, k-d tree queries and pendulum coordinates all share one unit square.
- **Cluster-aware physics:** `fluid.kmeans~` partitions the embedding; the selected cluster's mean becomes the pendulum anchor and the cluster's min/max its bounding box. Changing cluster re-derives the pendulum geometry, so the oscillation always stays inside the timbral region it belongs to.
- **32-voice polyphony:** each position query returns up to *k* nearest slices, which are scrambled and dispatched to free voices in `poly~ ... 32 @parallel 1`. Every voice is windowed by a Hamming curve read through `lookup~`, eliminating clicks at slice boundaries.
- **Four navigation modes:** pendulum simulation, gamepad right stick, timed random walk, and recorded/replayed mouse gestures (`mtr`), all writing to the same normalised XY pair.

---

## Analysis: Feature Vector Layout

Each slice is described by four FluCoMa analysers, each passed through `fluid.bufstats~ @numderivs 1` (7 statistics × 2 derivative orders):

| Descriptor | Object | Channels | Columns |
| --- | --- | --- | --- |
| **Spectral shape** | `fluid.bufspectralshape~` | 7 (centroid, spread, skew, kurtosis, rolloff, flatness, crest) | 0 – 97 |
| **MFCC** | `fluid.bufmfcc~ 13 @startcoeff 1` | 12 (coefficient 0 discarded) | 98 – 265 |
| **Pitch** | `fluid.bufpitch~` | 2 (pitch, confidence) | 266 – 293 |
| **Loudness** | `fluid.bufloudness~` | 2 (loudness, true peak) | 294 – 321 |

**Total feature vector length: 322 columns per slice.**

The four ranges are exposed as `addrange` messages to `fluid.datasetquery~`, so any combination of descriptor families can be excluded from the projection. Disabling a group requires re-running the training.

---

## Mathematical Implementation: The Pendulum

The navigation agent is a damped simple pendulum integrated with **semi-implicit (symplectic) Euler**, which preserves the oscillatory behaviour over long runs where explicit Euler would drift:

$$\dot{\omega} = -\frac{g}{L}\sin\theta - b\,\omega \qquad \omega_{n+1} = \omega_n + \dot{\omega}\,\Delta t \qquad \theta_{n+1} = \theta_n + \omega_{n+1}\,\Delta t$$

The angle is mapped onto the plotter as an arc rising from the anchor, not as a bob hanging below a pivot:

$$x = a_x + L_{geo}\sin\theta \qquad y = a_y + s_y\,L_{geo}\,(1 - \cos\theta)$$

where $(a_x, a_y)$ is the cluster mean and $s_y = \pm 1$ opens the arc towards whichever vertical side of the anchor has more room inside the cluster bounds.

Geometry is recomputed whenever the anchor or the bounds change:

1. **Arc radius:** $L_{geo} = 0.99 \cdot v_{room}$, where $v_{room}$ is the larger of the vertical distances from the anchor to the box edges.
2. **Swing amplitude:** $\theta_{amp} = \arcsin\left(\min\left(\frac{h_{room}}{v_{room}},\ \sin 80°\right)\right)$, clamped to a minimum of 0.05 rad so the point always keeps moving.
3. **Initial impulse:** $\omega_0 = \sqrt{2\frac{g}{L}(1 - \cos\theta_{amp})}$ — exactly the angular velocity required to reach $\theta_{amp}$ and no further.
4. **Containment:** output coordinates are clamped to the cluster box, so the trajectory never queries slices outside the selected timbral region.

Integration is driven by an internal `Task` rather than an external `metro`, keeping the physics rate independent from the patch's scheduler load.

---

## Navigation Modes

| Mode | Source | Behaviour |
| --- | --- | --- |
| **Pendulum** | `v8.codebox` running `pendolo.js` | Autonomous oscillation anchored to the selected cluster mean. `run 1` starts, `reset` returns the point to the anchor and re-applies the initial impulse. |
| **Gamepad** | `gamepad` object, right stick (axes 2–3), buttons 0–1 | Axes are rescaled from `-1 … 1` to `0 … 1`; the Y axis is inverted to match plotter orientation. |
| **Random** | `metro` + two `random @range 0. 1.` | Uncorrelated jumps at a settable interval — useful as a baseline against the pendulum's continuity. |
| **Gesture** | `mousestate` polling + `mtr 2` | Records the XY pair drawn over the plotter and replays it (`record` / `play` / `stop` / `clear`), with a `pipe 1000` to align playback. |

All four write the same normalised `[x, y]` pair into the k-d tree query.

---

## Playback Engine

`playback_plotter_POLY.maxpat` is the voice instantiated 32 times inside `poly~ ... @parallel 1`:

- `peek~ audio_slice` retrieves the start and end sample index of the requested slice.
- Sample indices are converted to milliseconds against the **buffer's own sample rate** (`info~`), not the host rate, so corpora at mixed sample rates play at correct speed.
- `play~ audio 2` reads the segment in stereo from the concatenated buffer.
- A `line~` ramp from -1 to 1 across the slice duration drives `lookup~` over a `buffer~ curve` filled with a **Hamming window** (selectable size: 128, 256, 512, 1024, 2048, 4096 or 8192 samples), applied as the amplitude envelope.
- `thispoly~` reports the voice as busy for the slice duration and frees it on completion.
- A `matrix~ 3 2 @ramp 50` at the output handles mono/stereo routing.

---

## Parameters

**Slicing** — algorithm selector (0–3) plus per-algorithm controls: `threshold` and `metric` for onset slice, `threshold` for novelty slice, `onthreshold` / `offthreshold` for the amplitude gate. Gate defaults: `slowrampup 4410`, `slowrampdown 4410`, `onthreshold 0.5`, `offthreshold 0.2`, `fastrampup 10`, `fastrampdown 2205`, `minslicelength 4410`.

**Projection** — `learnrate`, `mindist` and `numneighbours` for `fluid.umap~`; number of clusters for `fluid.kmeans~`.

**Query** — `numneighbours` for `fluid.kdtree~ audio_slice.tree` (default 8): how many slices each position triggers simultaneously.

**Pendulum** (message names as implemented in `pendolo.js`):

| Message | Symbol | Default | Effect |
| --- | --- | --- | --- |
| `gravita $1` | $g$ | 9.81 | Gravitational constant — raises oscillation speed. |
| `lunghezza $1` | $L$ | 1.0 | Rod length — shorter swings faster. |
| `attrito $1` | $b$ | 0.0 | Damping. At 0 the pendulum never settles; above 0 it decays onto the anchor. |
| `passo $1` | $\Delta t$ | 0.01 | Integration step. |
| `interval $1` | — | 20 ms | Internal `Task` rate. |
| `anchor x y` | $(a_x, a_y)$ | 0.5 0.5 | Anchor point, normally the selected cluster mean. |
| `bounds xmin xmax ymin ymax` | — | 0 1 0 1 | Cluster bounding box. |

**Playback** — window size, mono/stereo, loop retrigger delay, output gain.

---

## Repository Contents

| File | Role |
| --- | --- |
| `Concatenative Synthesis (FluCoMa) (PENDULUM).maxpat` | Main patch: ingestion, slicing, analysis, projection, clustering, navigation, playback. |
| `playback_plotter_POLY.maxpat` | Polyphonic voice loaded by `poly~`. Must sit in the Max search path. |
| `pendolo.js` | Pendulum physics. Also embedded in the patch's `v8.codebox`; kept here as a readable standalone copy. |
| `pendolo_jsui.js` | `v8ui` visualiser: rod, neon bob, fading trail and HUD corners, driven by θ. |

---

## Requirements

- **Max 9.1** or later (the patch uses `v8.codebox`, `v8ui` and the native `gamepad` object).
- **[FluCoMa](https://www.flucoma.org/) package for Max** — install through the Max Package Manager.
- A gamepad is optional; the other three navigation modes need no extra hardware.

Validated on Windows 11 / Max 9.1 (x64).

---

## Usage

1. Place all four files in the same folder and add it to the Max search path (or open the main patch from that folder so `playback_plotter_POLY.maxpat` and the `.js` files resolve).
2. **Drop a folder of audio files** onto the `dropfile` area. Concatenation runs automatically and reports when finished.
3. Choose a **slicing algorithm** and set its thresholds, then run the slicing. The total slice count is printed.
4. Run the **analysis**. It proceeds slice by slice and can be paused and resumed; wait for the loop to reach the end.
5. Optionally enable or disable **descriptor groups**, then hit **training** to run UMAP, normalisation and the k-d tree fit. The corpus appears on the plotter.
6. Set the **number of clusters** and run k-means. Cluster means are plotted as seeds and the means selector chooses which one anchors the pendulum.
7. Pick a **navigation mode**, set `numneighbours` for the polyphony density, and start playback.

> **Corpus size:** analysis time grows linearly with the slice count. Aggressive thresholds on a long concatenation can produce several thousand slices — check the printed total before committing to a training run.

---

## Roadmap

- Export the analysis dataset as JSON for reuse in other projects, and render individual slices to disk.
- Additional physical agents (N-body, coupled pendula) sharing the same normalised navigation interface.
- Persistent corpus loading, to skip re-analysis of an unchanged folder.

---

## References

- Tremblay, P. A., Roma, G., & Green, O. (2021). *Enabling Programmatic Data Mining as Musicking: The Fluid Corpus Manipulation Toolkit*. Computer Music Journal, 45(2).
- Schwarz, D. (2007). *Corpus-Based Concatenative Synthesis*. IEEE Signal Processing Magazine, 24(2).
- McInnes, L., Healy, J., & Melville, J. (2018). *UMAP: Uniform Manifold Approximation and Projection for Dimension Reduction*. arXiv:1802.03426.
- Roads, C. (2001). *Microsound*. MIT Press.

---

## To the users

Contributions are welcome. Suggestions on the descriptor selection, on the UMAP parameterisation, or on alternative physical models for corpus navigation are especially appreciated.
