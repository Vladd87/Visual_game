# Critic log

Every round follows the same steps (PLAN.md §5):
1. Capture the 8 fixed shots at both aspects: inner 2256×2504 and cover 1080×2520, rendered at half size.
2. Build a blind packet (`tools/critic/make_packet.py`): images only, re-encoded identically, references renamed, A/B pairs randomised. The answer key stays outside the packet.
3. A **fresh** critic subagent judges the packet with the prompt in `tools/critic/critic_prompt.md`. It gets no code and none of my reasoning.

**Scores** are realism, 1–10. The target is ≥ 7.5 for every shot.

**Stop rules:**
- A system stops after two consecutive rounds that each gain less than 0.3 in mean score, or after 8 rounds.
- Everything stops when every shot scores ≥ 7.5.

**Paired panel (from round 9, at your request).** Rounds 1–8 used one fresh critic each. Its own calibration offset made round-to-round changes noisy: in round 8, shots the changes never touched also dropped 0.5. From round 9:
- **Two fresh critics** score each round. Each gets its own packet holding the round under review **and the current best round of the same system**, as sets X and Y in an independent random order. They score both side by side; only one also runs the A/B test. Prompt: `tools/critic/critic_prompt_paired.md`.
- **Gain** = the median over critics of (new − best). Each critic's offset cancels in its own difference. **Absolute score** = the mean of the critics' scores for the new round.
- **Ratchet.** The new version becomes the best only if its gain is above zero. Otherwise the code goes back to the best version (clear bug fixes are kept) and the next attempt starts from there. The stop rule counts gains over the best: two consecutive rounds under +0.3 stop the system, at its best version.
- Aggregation: `tools/critic/panel_score.py`.
- **A/B, from round 10.** Until now the render half of each pair was a crop of a capture the same critic had just reviewed, so critics matched it rather than judged it (they said so). The pairs now go to a **separate fresh critic that sees only the 4 shuffled pairs**: no captures and no references (`tools/critic/critic_prompt_ab.md`, packet `<packet>_ab`). The scoring critics no longer get the pairs.

| Round | System | Inner mean | Cover mean | Overall | Min | A/B fooled | Notes |
|---|---|---|---|---|---|---|---|
| m1-greybox | (baseline, not critiqued) | | | | | | Plain-lighting greybox |
| round-1 | water v1 | 1.06 | 1.13 | 1.09 | 1 | 0/4 (see note) | Water read as opaque matte brown |
| round-2 | water v2 | 1.56 | 1.81 | 1.69 | 1 | 0/4 | +0.60. Water alone 1.5/10: pebble bed, planar reflection, but the surface still invisible |
| round-3 | water v3 | 2.06 | 2.13 | 2.09 | 1.5 | 0/4 | +0.40. Water 2/10; "glass over gravel", no sky reflection |
| round-4 | water v4 | 1.81 | 2.00 | 1.91 | 1.5 | 0/4 | −0.18 (1st sub-0.3 round). Water 2/10; sky sheen read as a uniform "frosted lavender veil" |
| round-5 | water v5 | 1.81 | 1.81 | 1.81 | 1.5 | 0/4 | −0.10 (2nd sub-0.3 round in a row → **water stops**). Water 3/10; depth and lantern spill work, the reflection is now too weak |
| round-6 | stone/moss v1 | 2.75 | 2.75 | 2.75 | 2 | 0/4 | **+0.94**. Stone/ground 3/10: scanned rocks read as rock; banks "camouflage", rocks not wet, no moss caps |
| round-7 | stone/moss v2 | 3.13 | 3.00 | 3.06 | 2 | 0/4 | +0.31 (continue). Stone 3.5/10: moss texture on every rock face, soft dark contact halos, uniform dirt lip |
| round-8 | stone/moss v3 | 2.50 | 2.44 | 2.47 | 2 | 0/4 | −0.59 (1st sub-0.3 round for M3). Stone 3/10: projected moss caps read as "lawn on rocks", stretched rock texels, blurred black bank edge |
| round-9 | stone/moss v4 (panel) | 3.22 | 3.03 | 3.12 | 2.5 | 0/4 | Paired panel vs round 7: **−0.56** (critics −0.56 / −0.56). v4 rejected; **M3 stops at v2** |
| round-10 | lighting/fog v1 (panel) | 3.69 | 3.91 | 3.80 | 3.5 | 0/4 (A/B-only critic) | Panel vs M3 final: **+0.83** (critics +0.91 / +0.75). New best; lighting alone 4.5 vs 3 |
| round-11 | lighting/fog v2 (panel) | 3.25 | 3.38 | 3.31 | 3.0 | 0/4 (A/B-only critic) | Panel vs round 10: **+0.38** (critics +0.38 / +0.38). New best; lighting alone 4.25 vs 3.75 |
| round-12 | lighting/fog v3 (panel) | 3.22 | 3.41 | 3.31 | 3.0 | 0/4 (A/B-only critic) | Panel vs round 11: **+0.45** (critics +0.41 / +0.50). New best; lighting alone 3.75 vs 3.25 |
| round-13 | lighting/fog v4 (panel) | 3.56 | 3.56 | 3.56 | 3.0 | 0/4 (A/B-only critic) | Panel vs round 12: **−0.11** (critics +0.38 / −0.59). Rejected; round 12 stays the best. 1st sub-0.3 round in M4 |
| round-14 | lighting/fog v5 (panel) | 3.25 | 3.33 | 3.29 | 2.75 | 0/4 (A/B-only critic) | Panel vs round 12: **+0.44** (critics +0.38 / +0.50). New best; lighting alone 3.5 vs 3.0 (both critics). Resets the sub-0.3 count |
| round-15 | lighting/fog v6 (panel) | 3.44 | 3.31 | 3.38 | 2.75 | 0/4 (A/B-only critic) | Panel vs round 14: **+0.36** (critics +0.22 / +0.50). New best; lighting alone 4.0 vs 3.5 (both critics) |
| round-16 | lighting/fog v7 (panel) | 3.41 | 3.44 | 3.42 | 3.0 | 0/4 (A/B-only critic) | Panel vs round 15: **−0.31** (critics −0.50 / −0.12). Rejected; round 15 stays the best. 1st sub-0.3 round since round 14 |
| round-17 | lighting/fog v8 (panel) | 3.75 | 3.86 | 3.80 | 3.25 | 0/4 (A/B-only critic) | Panel vs round 15: **+0.05** (critics +0.50 / −0.41). New best by the ratchet (gain above zero), within noise. 2nd sub-0.3 round in a row and M4's 8th round → **M4 stops at round 17** |
| round-18 | rain v1 (panel) | 3.56 | 3.84 | 3.70 | 3.25 | 0/4 (A/B-only critic) | Panel vs round 17: **−0.34** (critics −0.44 / −0.25). Rejected; round 17 stays the best. Rain alone 3.0 / 3.5 vs 2.0 (no rain). 1st sub-0.3 round in M5 |
| round-19 | rain v2 (panel) | 3.78 | 3.97 | 3.88 | 3.25 | 0/4 (A/B-only critic) | Panel vs round 17: **+0.31** (critics +0.31 / +0.31). New best; resets the sub-0.3 count. Rain alone split (2.5 vs 3; 3 vs 2) |
| round-20 | rain v3 (panel) | 3.69 | 3.81 | 3.75 | 3.25 | 0/4 (A/B-only critic) | Panel vs round 19: **−0.02** (critics −0.38 / +0.34). Rejected; round 19 stays the best. 1st sub-0.3 round since round 19 |
| round-21 | rain v4 (panel) | 3.44 | 3.72 | 3.58 | 2.75 | 0/4 (A/B-only critic) | Panel vs round 19: **+0.09** (critics +0.12 / +0.06). New best by the ratchet. 2nd sub-0.3 round in a row → **M5 stops at round 21** |
| round-22 | vegetation v1 (panel) | 3.97 | 4.03 | 4.00 | 3.5 | 0/4 (A/B-only critic) | Panel vs round 21 (M5 final): **+0.62** (critics +0.69 / +0.56). New best; vegetation alone 4 vs 2.5 (both critics) |
| round-23 | vegetation v2 (panel) | 3.53 | 3.62 | 3.58 | 3.0 | 0/4 (A/B-only critic) | Panel vs round 22: **−0.06** (critics −0.22 / +0.09). Rejected; round 22 stays the best. 1st sub-0.3 round in M6 |
| round-24 | vegetation v3 (panel) | 4.12 | 3.97 | 4.05 | 3.38 | 0/4 (A/B-only critic) | Panel vs round 22: **+0.33** (critics +0.31 / +0.34). New best; resets the sub-0.3 count |
| round-25 | vegetation v4 (panel) | 3.72 | 3.72 | 3.72 | 3.0 | 0/4 (A/B-only critic) | Panel vs round 24: **−0.14** (critics +0.03 / −0.31). Rejected; round 24 stays the best. 1st sub-0.3 round since round 24 |
| round-26 | vegetation v5 (panel) | 3.56 | 4.03 | 3.80 | 3.0 | 0/4 (A/B-only critic) | Panel vs round 24: **−0.11** (critics +0.12 / −0.34). Rejected. 2nd sub-0.3 round in a row → **M6 stops at round 24** |
| round-27 | lantern v1 (panel) | 4.09 | 4.44 | 4.27 | 4.0 | 0/4 (A/B-only critic) | Panel vs round 24: **+1.00** (critics +0.94 / +1.06). New best; lantern system 5 vs 2.5 and 5 vs 3 |
| round-28 | lantern v2 (panel) | 4.00 | 4.22 | 4.11 | 3.75 | 0/4 (A/B-only critic) | Panel vs round 27: **+0.50** (critics +0.38 / +0.62). New best; lantern system 3.5 vs 3.0 and 4.5 vs 3.5 |
| round-29 | lantern v3 (panel) | 3.72 | 4.16 | 3.94 | 3.25 | 0/4 (A/B-only critic) | Panel vs round 28: **+0.00** (critics −0.25 / +0.25). Rejected; round 28 stays the best. 1st sub-0.3 round in M7 |
| round-30 | lantern v4 (panel) | 3.66 | 4.11 | 3.88 | 3.38 | 0/4 (A/B-only critic) | Panel vs round 28: **−0.03** (critics +0.25 / −0.31). Rejected. 2nd sub-0.3 round in a row → **M7 stops at round 28** |
| round-31 | post v1 (panel) | 4.16 | 4.12 | 4.14 | 3.5 | 0/4 (A/B-only critic) | Panel vs round 28: **+0.36** (critics +0.34 / +0.38). New best; camera system 4 vs 3 and 4.5 vs 3.5 |
| round-32 | post v2 (panel) | 4.47 | 4.75 | 4.61 | 4.0 | 0/4 (A/B-only critic) | Panel vs round 31: **+0.09** (critics +0.50 / −0.31). New best by the ratchet; 1st sub-0.3 round in M8 |
| round-33 | post v3 (panel) | 3.97 | 4.41 | 4.19 | 3.5 | 0/4 (A/B-only critic) | Panel vs round 32: **+0.47** (critics +0.50 / +0.44). New best; resets the sub-0.3 count; camera system 5.0 vs 3.5 and 5 vs 4 |
| round-34 | post v4 (panel) | 4.12 | 4.34 | 4.23 | 3.5 | 0/4 (A/B-only critic) | Panel vs round 33: **+0.00** (critics +0.50 / −0.50). Rejected; round 33 stays the best. 1st sub-0.3 round since round 33 |
| round-35 | post v5 (panel) | 3.94 | 4.09 | 4.02 | 3.75 | 0/4 (A/B-only critic) | Panel vs round 33: **−0.30** (critics −0.25 / −0.34). Rejected. 2nd sub-0.3 round in a row → **M8 stops at round 33** |
| round-36 | grade v1 (panel) | 3.34 | 3.78 | 3.56 | 2.5 | 0/4 (A/B-only critic) | Panel vs round 33: **−0.42** (critics −0.34 / −0.50). Rejected; round 33 stays the best. 1st sub-0.3 round in M9 |
| round-37 | grade v2 (panel) | 4.31 | 4.56 | 4.44 | 4.0 | 0/4 (A/B-only critic) | Panel vs round 33: **+0.50** (critics +0.50 / +0.50). New best; resets the sub-0.3 count; grade 5 vs 4 and 5 vs 3.5 |
| round-38 | grade v3 (panel) | 4.53 | 4.56 | 4.55 | 4.25 | 0/4 (A/B-only critic) | Panel vs round 37: **+0.08** (critics −0.28 / +0.44). New best by the ratchet; 1st sub-0.3 round since round 37 |
| round-39 | grade v4 (panel) | 3.88 | 4.12 | 4.00 | 3.62 | 0/4 (A/B-only critic) | Panel vs round 38: **−0.48** (critics −0.36 / −0.59). Rejected. 2nd sub-0.3 round in a row → **M9 stops at round 38** |
| round-40 | M11 baseline: the M10 final, re-captured | 4.22 | 4.13 | 4.17 | 3.75 | (not run) | **M11.0:** captured at the critics' image size with the phone's detail (1444 × 1603 inner, 691 × 1613 cover). Scored only as round 41's comparison |
| round-41 | M11.1 camera and lantern v1 (panel) | 4.91 | 5.00 | 4.95 | 4.50 | 0/4 (A/B-only critic) | Panel vs round 40: **+0.78** (critics +1.00 / +0.56). New best; viewpoint and lantern 5 vs 3.5 and 5 vs 4 |
| round-42 | M11.2 water v1 (not judged) | | | | | | Glitter v1 too faint to see (sparse sub-pixel glints); not sent to critics. See round 44 |
| round-43 | M11.1 camera and lantern v2 (panel) | 4.97 | 5.50 | 5.23 | 4.50 | 0/4 (A/B-only critic) | Panel vs round 41: **+1.45** (critics +1.66 / +1.25). New best: sky corridor in the far water, soft tray shade, brush characters, dimmer paper |
| round-44 | M11.2 water v1 (panel) | 4.78 | 5.31 | 5.05 | 4.25 | 0/4 (A/B-only critic) | Panel vs round 43: **+0.06** (critics −0.38 / +0.50). New best by the ratchet; 1st sub-0.3 round of M11.2 |
| round-45 | M11.3 wet film v1 (panel) | 5.09 | 5.73 | 5.41 | 4.80 | 0/4 (A/B-only critic) | Panel vs round 44: **−0.08** (critics +0.23 / −0.39). Rejected; round 44 stays the best. 1st sub-0.3 round of M11.3 |
| round-46 | M11.2 water v2 (panel) | 4.61 | 5.12 | 4.87 | 4.12 | 0/4 (A/B-only critic) | Panel vs round 44: **+0.00** (critics −0.16 / +0.16). Rejected. 2nd sub-0.3 round in a row → **M11.2 stops at round 44** |
| round-47 | M11.3 wet film v2 (panel) | 5.16 | 5.84 | 5.50 | 4.50 | 0/4 (A/B-only critic) | Panel vs round 44: **−0.08** (critics +0.00 / −0.16). Rejected. 2nd sub-0.3 round in a row → **M11.3 stops at round 44** (film off) |
| round-48 | M11.4 air v1 (panel) | 5.34 | 5.78 | 5.56 | 4.75 | (not run) | Panel vs round 44: **+0.31** (critics +0.31 / +0.31). New best: fireflies 2 cm, rock cracks closed; the mist glow invisible |

## Round 1: water v1

**Scores (1–10)**
- inner: 1, 1, 1.5, 1, 1, 1, 1, 1
- cover: 1.5, 1, 1.5, 1, 1, 1, 1, 1

**Top 5 giveaways, worst first**
1. **Opaque matte water.** No mirrored lantern, banks or sky; no glitter path; the bed isn't visible; a scratchy "brushed metal" overlay; the lantern light reads as a spotlight on a matte floor. Estimated +1.5 to +2.
2. **Stones.** Untextured ellipsoids with no waterline, no wet darkening, no moss, interpenetrating; hairy foam fringe. Estimated +1 to +1.5.
3. **Banks.** A featureless blurred mint-green void. Estimated +1 inner, +0.5 cover.
4. **Lantern.** A pure-white unshaded emissive box. Estimated +0.5 to +1.
5. **Hard artefacts.** Black polygonal shadow wedges, a sawtooth rim and black bar at the pool, square tan leaf quads, firefly dots that look pasted on stones. Each one caps its shot at 1.

Also flagged: no photographic camera response. Blacks are lifted (p1 luma 23–44 vs < 20 in the references), highlights are capped, there's no grain, and edge detail is low.

**A/B:** the critic picked the real photo in 4/4 pairs at 100 % confidence. That result is invalid because the packet was flawed:
- the real halves were crops of photos also present in `references/`
- a source-JPEG comment leaked through re-encoding

Fixed in `make_packet.py`: the A/B photos are now held out of `references/`, and pixels are copied into fresh images with no metadata.

**Plan for round 2** (water system; fixing artefacts that cap every shot):
- pebble bed under the water, so refraction and caustics have something to show
- planar reflection (lantern, rocks, banks) plus a dusk-sky HDRI for sky reflection
- foam reshaped into streaks trailing downstream
- soft lantern shadows
- ground extended past the pool
- smoother pool rim

Stones, banks, lantern and grade belong to later systems (M3, M6, M7, M9), but their artefacts are noted here.


## Round 2: water v2

**Scores (1–10)**
- inner: 1.5, 1.5, 2, 1.5, 1.5, 1.5, 1, 2 (mean 1.56)
- cover: 2, 1.5, 2.5, 2, 1.5, 1.5, 1, 2.5 (mean 1.81)

**Water alone:** 1.5/10.

**Top 5 giveaways, worst first**
1. Rocks are untextured eggs. Some looked like open shells with gravel inside (this was a water bug, see below).
2. No visible water surface: no sky or bank reflection, no lantern glitter path; the light pool reads like "a lamp over a driveway".
3. The banks are a featureless blur with a fur fringe.
4. The lantern is a flat white card.
5. Placeholder effects: rectangle leaves, fur-like foam, fireflies with dark halos, a smeared bottom edge.

Also flagged:
- Lifted blacks (p1 ≈ 40 vs 0–14 in the references) and compressed highlights.
- Water issues in detail:
  - no reflective surface
  - no motion cues (no ripples, flow lines, wobble or caustics; foam reads as fur)
  - the bed has no depth or variety

**A/B:** the critic picked the real photo in 4/4 pairs at 99 %. Each render crop contained a placeholder (egg rocks, leaf rectangles).

**Verified myself before fixing**
- **"Open shell" rocks** were a water bug, not geometry. I had exaggerated the refraction reach ×2.5, which also overshot the flat (apparent-depth) bend, so lookups behind a submerged rock landed on gravel. A no-water capture showed intact rocks.
  - Fix: physical reach, with only the ripple-induced part amplified, plus a depth-discontinuity guard so refraction never samples across an object's edge.
- **Smeared bottom edge** is real but mild: the last ~8 rows, from the bicubic upscale clamping at the border. Logged for M8 (post).

**Changes for round 3**
- the refraction fix above
- drifting foam flecks and bubbles carried by the current, denser in wakes (still-frame motion cue)
- stronger absorption and a cooler murk veil (depth cue)
- sky sheen at F0 0.04 (a deliberate mild cheat)
- a meniscus highlight at waterlines
- big cobbles and silt flats in the bed
- softer, greyer, partly transparent foam instead of fur


## Round 3: water v3

**Scores (1–10)**
- inner: 2.5, 2, 2.5, 2, 1.5, 2, 2, 2 (mean 2.06)
- cover: 2.5, 2, 2.5, 2, 1.5, 2, 2, 2.5 (mean 2.13)

**Water alone:** 2/10.

**Water issues**
1. No sky, lantern or rock reflection and no glitter path: the stream reads as glass over gravel.
2. No foam, wakes or waterlines around obstacles; no visible ripples.
3. Bed: a single-scale pebble pattern; caustics read as smears rather than a network; no depth falloff; a "plastic film" strip along both edges.

**Other giveaways** (later systems): egg rocks with shell slits and fur (M3); featureless blurred banks with a perfectly circular pool (M3/M6); box lantern, square leaves, pin-dot fireflies (M6/M7); milky lifted blacks with p1 ≈ 42/255 (M9).

**A/B:** 0/4 fooled, 99 % confidence on each.

**Verified myself:** the water's sky reflection was effectively absent. The engine IBL specular was gated by the mirror capture's alpha, which appears to be 1 over empty background. Even ungated, a physically weighted dusk sky at the diffuse environment level is only 1–5 % of the lantern-lit bed.

**Changes for round 4**
- The water now computes its own sky reflection from a blurred equirect baked from the same HDRI (`tools/bake/bake_sky.py`, engine IBL off for water). Mirrored objects replace it only where the capture is non-empty.
- The reflected sky is 2.5× the diffuse sky level. This stands in for channel occlusion of the bed's sky light until the lighting milestone.
- A broad 0.5 m undulation layer makes the sky reflect in soft patches.
- Caustics: geometric mean of two layers with a power curve gives crisper filaments.
- Narrower meniscus line (removes the edge "film" strip).


## Round 4: water v4

**Scores (1–10)**
- inner: 2, 2, 2, 1.5, 2, 2, 1.5, 1.5 (mean 1.81)
- cover: 2, 2, 2.5, 2, 2, 2, 1.5, 2 (mean 2.00)

**Water alone:** 2/10.

**Water issues**
1. Still "no surface": a uniform frosted-lavender veil with no sky or bank reflections and no glints.
2. No ripples, flow lines or foam at rocks and lantern.
3. Uniform haze with no depth darkening; refraction smears in shot 8; a single-colour bed.

**Other giveaways** (later systems): egg rocks with clipping and seams; geometric shorelines (the pool is a circle joined by a notch); the lantern is a white box with a star flare; milky grade with p1 ≈ 47–51/255 and mean saturation 0.15.

**A/B:** 0/4 fooled, 99 % confidence on each.

**Reading of the regression:** the reflected-sky boost added haze, not structure. Physically, a 2.5 % Fresnel sky over a clear, lantern-lit shallow bed is swamped. In refs 02, 08 and 11, deep water goes dark and tannin-coloured, and only the margins show the bed; the dark water is what makes glints and sky patches visible.

**Changes for round 5**
- **Deeper channel** (≈28 cm centre, shallow margins) with **tannin absorption** (7, 9, 13 per metre): a dark reflective centre and visible shallows.
- **Rocks** extended down to the deeper bed so none float.
- **Reflected sky broken by a canopy/treeline mask**, so ripples alternate bright sky gaps and dark foliage (refs 06, 11). The boost is reduced to 1.6×.
- **Whiter foam** in the fast sections.


## Round 5: water v5 (final water round)

**Scores (1–10)**
- inner: 2, 1.5, 2.5, 2, 2, 1.5, 1.5, 1.5 (mean 1.81)
- cover: 2, 1.5, 2.5, 2, 2, 1.5, 1.5, 1.5 (mean 1.81)

**Water alone:** 3/10, up from 2. The critic credits the "depth darkening toward the channel and the warm light spill on the bed". The biggest remaining problem is "no surface reflection at all: no sky, no broken specular glitter, no reflection of the lantern".

**Top 5 giveaways**
1. Clay-egg boulders: no texture, wetness, moss or waterline. They fuse, and are not seated in the water (+2).
2. Featureless blurred green banks: a spline edge with a glassy rim and a yellow halo stripe (+1 to +1.5 inner).
3. Water:
   - no reflection, specular or Fresnel
   - swirl and smear flow artefacts (concentric arcs in shot 8, radial streaks in shot 4)
   - compressed tone: p1 ≈ 0.10 against ≈ 0.02 in the refs; p99 0.4–0.6 against ≥ 0.9
   - fine-detail energy 2–8× lower than the refs
4. Debug-looking sprites:
   - square orange leaves
   - outlined firefly discs
   - a ring of square specks in the pool
   - a hard dark trapezoid in shot 5
   - a "translucent grey cylinder" under the lantern in shots 2 and 6
5. The lantern: a clipped white box with a lens-flare star and no reflection.

**A/B:** 0/4 fooled, all at 100 % confidence. The critic notes that each render half is a recognisable crop of a capture under review, so A/B can't discriminate until the gap closes.

**Stop rule applied.** Round 4 (−0.18) and round 5 (−0.10) both gained less than 0.3, so water stops at v5. Overall scores are now held down by things water can't fix: rocks, banks, sprites, lantern and grade.

**Carried forward**
- **Reflection balance** (sky and canopy against the bed): v4 was too much, a veil; v5 too little, no surface. This is really a light-balance problem (sky radiance against lantern-lit bed), so it moves to **M4 lighting and fog** and is re-tuned there with real numbers.
- **Specular glitter** from the lantern on wavelets: M7 (lantern glow).
- **Tone compression:** M9 grade.
- **Swirl smears:** M8 (the TAA history on flow-advected detail is suspected).

**Bugs fixed before the M2 APK**
- The shot-5 trapezoid was the greybox leaf's shadow from the lantern's point light 3 cm away, magnified onto the bed. Leaves no longer cast shadows; M6 brings real leaves with soft shadows.
- The shot 2/6 "cylinder" is a greybox rock stretched down to the deeper bed (a regression in v5). The M3 scanned rocks replace it.


## Round 6: stone and moss v1 (M3)

**What changed:**
- The greybox egg rocks are replaced by 13 Poly Haven photogrammetry scans (decimated to 2.4k triangles), seated on gravel mounds.
- The rock shader darkens wet stone by height.
- The banks use ambientCG Ground037 and Moss001 cushions, with Poly Haven mud along the waterline.
- The shoreline wanders off the sim's spline.

**Scores (1–10)**
- inner: 3, 2.5, 3.5, 2.5, 3, 2.5, 3, 2 (mean 2.75)
- cover: 3, 2.5, 3.5, 2.5, 3, 2.5, 3, 2 (mean 2.75)

**Stone and ground alone:** 3/10. Biggest problem: "nothing is wet and nothing touches the water". The rocks and bank edges are dry and matte, with no darker wet band, sheen or moss caps. The banks are a flat painted texture.

**Top 5 giveaways** (the systems they belong to are in brackets)
1. The lantern is a clipped white emissive box with no paper, structure or reflection (M7).
2. The water has no surface: no reflection, Fresnel or glints; smear and swirl artefacts (M4 and M8, carried forward).
3. Game sprites: orange squares and square-pixel fireflies (M6 and M7).
4. Banks:
   - flat, painterly "camouflage" texture with tiled dark clover patches
   - dark "burn" decals
   - a bank cut of uniform width
   - lit like noon, not dusk (the lighting part goes to M4)
5. Rocks don't sit in the water:
   - no wet band, gloss or moss caps
   - fuzzy white foam rings and ruler-straight white streaks
   - some rocks lit gold "from no source"
   - a few box-like silhouettes

**A/B:** 0/4 fooled (99 %).

**Builder notes**
- The "burn decals" were bank hollows dipping within 3 cm of the waterline, which the mud-and-soak rule then turned to mud. A `noshadow=1` probe ruled out the lantern's shadow. Fixed: mud is limited to the stream margin, and the bank never sags back toward the waterline.

**Changes for round 7 (M3 v2)**
- Rocks:
  - moss caps on upward faces above the splash zone (Moss001, planar from above)
  - near-black wet stone with gloss in the splash band
  - albedo greyed and darkened toward refs 03, 09 and 13
- Render-only shore stones that step down into the water along both margins.
- The bank lip varies in width and steepness; moss reaches the water's edge in places; the mud strip is no longer uniform.
- Sharper height-based detile, so two photo taps no longer cross-fade into a painterly smear.
- Rock foam: the straight flank streaks are removed and the fuzzy collar softened. These belong to the rock-water contact, so they are handled here.


## Round 7: stone and moss v2 (M3)

**What changed:**
- Rock footprints are baked from the scans, so foam and contact hug each stone's real outline.
- Moss caps, a wet gloss band and render-only shore stones.
- Sharper detile, a varied mud strip and a varied bank lip.

**Scores (1–10)**
- inner: 3.5, 3, 4, 2.5, 3.5, 3, 3, 2.5 (mean 3.13)
- cover: 3, 3, 4, 2.5, 3.5, 3, 3, 2 (mean 3.00)

**Stone and ground alone:** 3.5/10. Biggest problem: rocks and banks "do not react to water or gravity":
- the same matte moss texture covers every face, including vertical sides and the waterline
- they meet the water with a soft dark halo

ref03 and ref09 show moss only on top, glossy black wet sides, and a bright wet line where stone enters the stream.

**Top 5 giveaways**
1. Water has no surface (M4 and M8). It also has a "pale grey plastic film" over the new shallow shelves, which **is** M3's doing: the water shader's shore term doubles the reflection where the water is thin.
2. The lantern is a white self-lit cube (M7).
3. Flat fake dusk:
   - lifted blacks (p1 15–26/255 against 3–14 in the references)
   - no blue/warm contrast
   - dark AO-like halos along the banks and under rocks (the halos are M3's contact term)
4. Flat orange squares, hard firefly dots, "glowing eye pairs" (M6 and M7).
5. Matte, copy-pasted ground and rocks:
   - moss on every rock face
   - stretched sides
   - a uniform dirt lip
   - blotches all the same size
   - no overhangs (overhangs are M6)

**A/B:** 0/4 fooled (99 %).

**Changes for round 8 (M3 v3)**
- Rocks:
  - the scan's own moss is suppressed on steep and low faces, which become dark wet stone
  - caps only on faces within about 35° of horizontal
  - the whole rock is rain-wet (glossy sides)
  - vertical stretch capped at 1.25×, with mounds doing the rest
- The contact halo is tightened and weakened.
- The water's thin-shore reflection boost drops from 2× to 1.3×, removing the plastic film on the shelves.
- The banks get a second, larger patch scale (whole mossy zones against bare litter zones), and more shore stones.


## Round 8: stone and moss v3 (M3)

**Scores (1–10)**
- inner: 3, 2.5, 3, 2, 2.5, 2.5, 2.5, 2 (mean 2.50)
- cover: 3, 2.5, 3, 2, 2.5, 2.5, 2.5, 1.5 (mean 2.44)

**Stone and ground alone:** 3/10, down from 3.5. "Nothing is wet or seated": the rocks are matte, with "the lawn texture projected onto their tops". There is no wet band, sheen or waterline.

**Top 5 giveaways**
1. The lantern is a flat white box or hexagon (M7).
2. Dusk lit like an overcast day:
   - the lawn is 2–3× brighter than the water
   - milky blacks (p1 0.06–0.10)
   - p99 only 0.52–0.71
   - a lavender cast

   This is M4, and the critic expects it to be worth +1 to +1.5.
3. Water has no surface: dark funnel shadows, swirl smears, a uniform cobble decal (M4 and M8).
4. Rocks and banks are dry and unseated:
   - lawn-like moss projected onto rock tops
   - stretched texels on rock sides
   - a blurred black halo at the bank edge
5. Debug-looking particles (M6 and M7).

The critic's ceiling estimate: even with all five fixed, about 5–6. The map-like framing with no haze and no grass blades at macro scale would remain (M4, M6 and M8).

**A/B:** 0/4 fooled.

**Builder notes.** The v2-to-v3 changes were small (rocks darker and wetter, a moss-zone scale), but the score dropped 0.59. A good part of that is likely critic-to-critic variance; I'm not reading it as a real regression. Three stone-level faults are concrete and mine, though:
- The Moss001 caps projected from above look like lawn at rock scale.
- The rock atlases at 1k are too coarse on sides lit by the lantern.
- Planar xz mapping smears the steep bank lip into a blurred black band.

**Changes for round 9 (M3 v4; decides whether M3 stops):**
- The projected caps are dropped. Rock tops keep the scan's own photographed moss, a little more saturated; it is real moss at real scale.
- The rock colour and normal atlases go to 2k (about +3 MB of APK).
- The ground uses dominant-axis triplanar mapping on steep faces, so the bank lip shows real soil and mud texture instead of smeared streaks.


## Round 9: stone and moss v4 (M3), the first paired panel

**What changed (v4):**
- Projected moss caps dropped; only the scan's own moss is kept, on top faces.
- 2k rock atlases.
- Arc-length bank UVs.

**Panel**

Two fresh critics each scored round 9 against round 7 (the best, v2), side by side, as unlabelled X and Y. The order was flipped between the two critics.

| Critic | Round 9 (new) | Round 7 (best) | Difference | Stone, new vs best |
|---|---|---|---|---|
| a (new = X, ran A/B) | 3.09 | 3.66 | −0.56 | 3.5 vs 4.5 |
| b (new = Y) | 3.16 | 3.72 | −0.56 | 3 vs 4 |

- **Gain −0.56**, with a critic spread of 0.00.
- The new round's absolute score is 3.12 (inner 3.22, cover 3.03; worst shot 2.5).
- A/B: 0/4 fooled.
- Tokens: about 350k for the panel (174k and 176k).

**Why v2 wins, in the critics' words:**
- v4 rocks are "bare, sharp-faceted charcoal with a violet cast", reading as "coal lumps or props".
- The denser shore stones look "dropped in": sharp, black and sitting on the turf.
- v2's moss caps over dark sides match refs 03 and 09.

Both critics also point out that the v2 moss is brown-olive (R above G, about 54/50/45) where real moss is yellow-green (about 70/78/46). That colour comes partly from the lavender dusk light (M4).

**Decision**
- Rounds 8 and 9 both failed to beat the best by 0.3 (−0.59 single-critic, then −0.56 panel), so **M3 stops at its best version, v2**.
- Kept from v3 and v4 as clear fixes: arc-length bank UVs, the weaker contact halo, the water thin-shore reflection fix, and the 2k rock atlases.
- The final M3 build is captured as `captures/m3-final/`. That is the baseline the first M4 round is judged against.
- The panel's highest-gain items for later systems:
  - the lantern (M7)
  - dusk light balance: darker, bluer ambient; a local warm key; grain (M4 and M8)
  - the water surface: sky reflection, glints, wakes (M4)
  - leaves and fireflies (M6 and M7)


## Round 10: lighting and fog v1 (M4)

**What changed:**
- **Sky:** a blue-hour sky (Poly Haven Aarfontein Dawn) behind a baked forest treeline; Venus and stars removed.
- **Light balance:** no directional light; the lantern is the key light (×1.6, 3 m range).
- **Atmosphere:** dark mist that hugs the ground, plus 8 cm ground-truth ambient occlusion.
- **Water colour:** amber tannin instead of red, which removed the magenta cast.

**Panel** (each critic compared this round with `captures/m3-final` side by side, order flipped)

| Critic | Round 10 (new) | M3 final (best) | Difference | Lighting alone, new vs best |
|---|---|---|---|---|
| a (new = Y) | 3.78 | 2.88 | +0.91 | 4.5 vs 3 |
| b (new = X) | 3.81 | 3.06 | +0.75 | 4.5 vs 3 |

- **Gain +0.83** (critic spread 0.16), so **this round becomes the best**.
- Absolute score 3.80 (inner 3.69, cover 3.91; worst shot 3.5). Highest so far.
- **A/B**, now judged by a separate critic that saw only the four pairs: **0/4 fooled**, 99 % each. The giveaway it named was the white glowing box.
- Tokens: 172k + 166k for the panel, 73k for the A/B critic.

**What both critics credit:**
- true dusk blacks (p1 0.01–0.04, against 0.05–0.10 before)
- a cool, neutral ambient (far grass about 38/42/41, against ref11's dusk tree mass at 43/47/51)
- the warm lantern dominating against the cool surroundings
- no grey veil

**What both critics flag as M4 problems:**
1. **The lantern lights like a stage light.** Bank slopes 400–500 px away glow in long, even bands that end at a hard line on the bank crest. A candle lantern's light should die within about a metre (refs 02, 03).
2. **Near-black shadow holes on the bed** under rocks. Under water, shadows are filled by the sky and broken up by caustics (refs 05, 06).
3. **Glossy "bean" highlights on submerged pebbles.** Stones under water lose their sheen; the highlight belongs on the water surface (refs 02, 07, 08).
4. **No glow in the damp air around the lantern**, and little loss of contrast with distance.

**Other giveaways, for later stages:**
- the lantern is a clipped white cube (M7)
- the water has no surface or glitter (M7 glints)
- sprite leaves and fireflies (M6, M7)
- flat tiled grass (M6)

**Changes for round 11 (M4 v2):**
- Lantern light range 3 m → 1.3 m, with the near pool kept, and a softer shadow.
- No specular on submerged ground.
- A small sky fill so shadows on the bed aren't black.
- Slightly denser dark mist, so contrast drops with distance.

## Round 11: lighting and fog v2 (M4)

**What changed** (the round-10 list):
- Lantern light range 3 m → 1.3 m, keeping the near pool; softer shadow.
- No specular on submerged ground or rocks.
- A small sky fill in the water, so shadows on the bed are not black.
- Slightly denser dark mist, so contrast drops with distance.

**Panel** (each critic compared this round with `captures/round-10` side by side, order flipped)

| Critic | Round 11 (new) | Round 10 (best) | Difference | Lighting alone, new vs best |
|---|---|---|---|---|
| a (new = X) | 3.28 | 2.91 | +0.38 | 4.5 vs 4 |
| b (new = Y) | 3.34 | 2.97 | +0.38 | 4 vs 3.5 |

- **Gain +0.38** (critic spread 0.00), so **this round becomes the best** and M4 continues.
- Absolute score 3.31 (inner 3.25, cover 3.38; worst shot 3.0). This is lower than round 10's 3.80 although both critics prefer round 11 in the same sitting. The absolute level drifts from panel to panel (calibration), which is why the ratchet uses only the paired difference.
- **A/B** (separate critic, pairs only): **0/4 fooled**, 97–99 %. It named the glowing white box lantern, flat card leaves and sprite fireflies.
- Tokens: 179k + 179k for the panel, 72k for the A/B critic.

**What both critics credit:**
- The lantern pool is tight: the bed and water fall to the ambient level away from it, as in ref02 and ref06.
- The far water is cooler (about 24/23/28 against 32/28/29), which keeps the warm-against-cool contrast of a dusk photo.
- The gravel-like highlights on submerged pebbles are gone.

**What they flag as remaining lighting problems:**
1. **The ambient is flat and directionless.** It reads as a darkened daytime render, not blue-hour skylight. The blacks are lifted (darkest 1 % at 7–13/255) and grain-free.
2. **No glow in the damp air** around the lantern: only a tight bloom (refs 01, 03).
3. **The key light is near-white.** The lantern core measures about 250/244/230. A paper lantern stays amber (ref02 paper about 248/170/95, ref10 about 248/214/124).
4. **The banks still catch a bright rim** of lantern light about a metre away, sometimes brighter than the water beside the lantern.
5. **The mist over the water reads as an even veil** with no ripple structure (critic a counts it against round 11, critic b in its favour).

**Other giveaways, for later stages:**
- the water has no surface: no sky reflection, ripples or glitter (M7 glints)
- the lantern is a featureless box (M7)
- flat tiled grass (M6)
- card leaves and dot fireflies (M6, M7)
- no grain or depth of field (M8 post)

**Changes for round 12 (M4 v3):**
- An amber key: amber light colour and an amber core instead of near-white.
- A soft glow around the lantern in the damp air.
- A directional blue-hour fill (brighter from the sky side), with the uniform ambient term lowered so the blacks go deeper.
- Less lantern spill on bank slopes about a metre away.

## Round 12: lighting and fog v3 (M4)

**What changed:**
- **Lantern colour:** amber light and paper; the emission is cut so tone mapping no longer bleaches it white. The light source now sits inside the paper; a larger sphere had lit the lantern's own outer faces.
- **Glow in the air:** low, wide bloom that only emitters pass.
- **Sky light:** a faint, cool, shadowless directional light from the open side of the valley.
- **Darker blacks:** a darker mist colour, and banks 25 % darker (rain-damp ground).
- **Reach:** lantern range 1.3 m → 1.0 m, in the engine light and in the custom shaders.

Cover shots 7 and 8 were captured in a second run from the same web build, after the first run hit its one-hour limit; the CPU was shared with device-bring-up browser tests.

**Panel** (each critic compared this round with `captures/round-11` side by side, order flipped)

| Critic | Round 12 (new) | Round 11 (best) | Difference | Lighting alone, new vs best |
|---|---|---|---|---|
| a (new = X) | 3.19 | 2.78 | +0.41 | 3.5 vs 3 |
| b (new = Y) | 3.44 | 2.94 | +0.50 | 4 vs 3.5 |

- **Gain +0.45** (critic spread 0.09), so **this round becomes the best** and M4 continues (round 3 of at most 8).
- Absolute score 3.31 (inner 3.22, cover 3.41; worst shot 3.0).
- **A/B** (separate critic, pairs only): **0/4 fooled**, 98–99 %. It named the cube lantern, tiled moss, card leaves, and missing water optics (caustics, reflections broken by stones).
- Tokens: 196k + 183k for the panel, 72k for the A/B critic.

**What both critics credit:**
- The lantern is no longer a clipped white box with a black outline. It is unclipped and warm: luma about 178, matching the paper in ref02.
- The surround is 12–14 % darker, so the single warm source dominates (refs 02, 05, 10, 11).
- The pool is warmer: red minus blue is 75–83 against 64–70, a stronger warm/cool split.

**What both flag as remaining lighting problems:**
1. **Hard-edged bright stripes on the bank slopes.** In shot 2 the lit bank is about 2.5 times as bright as the bed beside the lantern. A candle in paper barely lights a bank a few lantern-widths away (refs 01, 10).
2. **The cube is dimmer than its own hot spot:** about 178 against 235–249 directly beneath it, so it reads as a box on a lamp. A real lantern has an opaque base, so the bed right under it is shaded and the paper is the brightest thing in frame (ref01's darker base).
3. **Flat, directionless ambient and no visible glow in the air** around the light.

**Other giveaways, for later stages:**
- the stream reads as dry gravel, with no surface, glints or sky sheen (water; see the device note below)
- the cube lantern itself (M7)
- tiled grass (M6)
- card leaves and disc fireflies (M6, M7)

**Device note.** The first frames from the phone (test builds 10 to 12) found three problems the browser captures do not show:
- the pebble bed rendered as a regular lattice (16-bit shader precision; fixed);
- the water is not drawn at all on the phone: the effects probe measured about 1.4 luma change when the water is hidden, against 9.4 in the browser (being bisected in test build 13);
- the glow may be weaker.

The captures and this panel are browser-only.

**Changes for round 13 (M4 v4):**
- An opaque, dark base under the lantern that casts a shadow down: no hot spot beneath it, and the paper becomes the brightest thing.
- Lantern core slightly brighter, still amber.
- Softer, weaker bank spill: wider shadow penumbra, lower light intensity on the slopes.
- A faint glow around the lantern in the damp air.

## Round 13: lighting and fog v4 (M4), rejected

**What changed:**
- **Base:** a dark wooden base under the lantern, casting the lantern light's shadow downward.
- **Brightness:** amber core 0.6 → 0.9; light intensity about 15 % lower.
- **Shadows:** softness 5 → 11.
- **Glow:** a faint additive halo that fades out where it meets surfaces.
- **Banks:** a damp, darker margin within about 14 cm of the stream.

**Panel** (each critic compared this round with `captures/round-12` side by side, order flipped)

| Critic | Round 13 (new) | Round 12 (best) | Difference | Lighting alone, new vs best |
|---|---|---|---|---|
| a (new = Y) | 3.91 | 3.53 | +0.38 | 4 vs 3.5 |
| b (new = X) | 3.22 | 3.81 | −0.59 | 3.5 vs 4.5 |

- **Gain −0.11**, with a critic spread of 0.97, the widest so far. **Rejected: round 12 stays the best.** This is M4's first round under 0.3. If the next is under 0.3 too, M4 stops at round 12.
- Absolute score 3.56. This is higher than round 12's 3.31 from its own panel, but levels drift between panels; only the paired difference counts.
- **A/B** (separate critic, pairs only): **0/4 fooled**, 97–98 %.
- Tokens: 182k + 171k for the panel, 72k for the A/B critic.

**Why the critics split** (the lantern's base shadow):
- **Critic a:** the bed in shadow under the lantern makes it float above the water, and the tighter pool is right for a candle in paper (ref02, ref10).
- **Critic b:** the shadow reads as a hard-edged black hole beside the lantern, a teardrop, oval or wedge that "looks like missing geometry" (shots 3, 4, 5, 8; cover 1).
- **Both:** the shape is too clean, lumpy and evenly dark. A real one would be soft and broken up by the rippled surface (ref07).

**What both now rank first:**
- **The water has no surface:** no dusk-sky sheen, no broken reflection or glitter of the lantern, no flow. They estimate +1.5 to +2 for fixing it.
- Then the blank cube lantern, the tiled grass, the flat grey ambient with spotlight-like bank stripes, and the card leaves and dot fireflies.

**Changes for round 14 (M4 v5, built on round 13, judged against round 12):**
- The base shrinks to a 4 cm candle holder: a small, soft darkening under the lantern, not a void beside it.
- Lantern radiance well above the scene (emission about 1.6), so its mirror image and glints show on the water at a 55° view, the way a candle dominates ref02.
- Lantern light about 15 % lower again on the banks, to fight the stripes.


## Round 14: lighting and fog v5 (M4)

**What changed** (built on round 13, judged against round 12, the best):
- **Base:** the dark wooden base became a 4 cm candle holder, giving a small, soft darkening under the lantern.
- **Lantern radiance:** emission 1.6, well above the rest of the scene, so the lantern reads as the light source.
- **Bank spill:** lantern light about 15 % lower again.
- **Kept from round 13:** shadow softness 11, the faint additive halo and the damp bank margin.
- **Bug fix kept by the ratchet either way:** refraction offsets are capped at 6 mm, which ends the radial smears next to lit rocks (task 26, verified in the browser).

**Panel** (each critic compared this round with `captures/round-12` side by side, order flipped)

| Critic | Round 14 (new) | Round 12 (best) | Difference | Lighting alone, new vs best |
|---|---|---|---|---|
| a (new = X) | 3.42 | 3.05 | +0.38 | 3.5 vs 3 |
| b (new = Y) | 3.16 | 2.66 | +0.50 | 3.5 vs 3 |

- **Gain +0.44**, critic spread 0.12. **Round 14 is the new best.** It is M4's fifth round, so three remain (rounds 15–17). Round 13's sub-0.3 result no longer counts toward the stop rule, because this round cleared 0.3.
- Absolute score 3.29 (inner 3.25, cover 3.33); lowest shot 2.75.
- **A/B** (separate critic, pairs only): **0/4 fooled**, 99 % on every pair.
- Tokens: 183k + 173k for the panel; the A/B critic ran separately.

**Why both critics preferred round 14:**
- **The lantern reads as a light source.** Its body measures about L 213 against L 177 in round 12. Round 12's lantern looked like "a beige-grey box sitting in its own light".
- **The pool is tighter.** In round 12 the lantern-to-surroundings ratio was about 2.7:1. Now it is about 3.5:1. The references are about 4:1 (ref02) and 20:1 (ref10).
- **Shadows are cooler.** Critic b also noted the lantern's face is brighter and its warm pool tighter.

**What both now rank first (unchanged since round 12):**
1. **The water has no visible surface.** Open water measures L≈14–17, half the brightness of the grass (L≈31–37). In ref11 and ref01 the water is brighter than the banks because it mirrors the sky. Critic a calls this "the biggest lighting giveaway": the scene looks lit by a flat grey fill plus one point light rather than by a sky. Estimated gain if fixed: +1.5 to +2.
2. **The lantern is a featureless glowing cube.** Its light is pale cream: the spill's green-to-red ratio is about 0.77, against 0.44 in ref02.
3. **Flat, tiled, dry banks and matte rocks.**
4. **Sprite props:** flat orange quads and identical round fireflies.
5. **The "dusk" is a flat grey night.** There is no blue-hour colour in the darks (blue minus red is only about +4), no mist halos and no grain.

**A/B methodology note (from the A/B critic, recorded as given).** The test is weak as built. All four render halves are frames of the same scene with the same giveaways (the emissive cube, the tiled banks, the floating quads, the same overhead night view). The photos differ in subject, viewpoint and lighting. So the pairs only show that the renders are easy to tell apart, not how realistic the water, wet stone or moss looks. A stronger test would pair each photo with a render of a matching subject, framing and time of day. *My response:* the fixed camera and scene make true matched pairs impossible for most references. From round 15 I keep the test (you asked for it) and read it as a pass/fail floor, not a gradient. The paired panel remains the measure of progress.

**Changes for round 15 (M4 v6, built on round 14):**
- **Blue-hour sky in the water.** The sky gaps in the reflection get brighter and bluer, so open water reads lighter than the banks where it faces the sky. The treeline mask stays, to avoid round 4's uniform veil. This is sky brightness, a lighting parameter; the water shader's structure is unchanged.
- **Saturated amber light.** The lantern's light colour moves toward the candle amber of ref02. The body stays the brightest thing in frame.
- **Blue in the darks.** The skylight gets a cooler, deeper blue, so shadowed banks read blue-hour rather than grey. Black levels are kept.

## Round 15: lighting and fog v6 (M4)

**What changed** (built on round 14, judged against it):
- **Reflection balance.** The water reflects an open blue-hour sky at three times its old level (1.2 against 0.4; an earlier version of this entry said 0.8, the value of a browser test). It sees that sky through a leaf layer 2.5 m above the stream (half cover) and past a crisp treeline. Ripples move the reflected ray across those edges, so the surface breaks into sky gaps and leaf shadows (ref10).
  - A browser test without the leaves gave a uniform blue veil over the near water (round 4's failure), so the leaves are what makes this work.
- **Darker fill.** The canopy-shaded diffuse fill on banks, rocks and bed went from 0.25 to 0.19.
- **Skylight.** Bluer and slightly stronger: colour (0.32, 0.48, 1.0), intensity 0.09.
- **Lantern colour.** Light (1.0, 0.42, 0.13), paper (1.0, 0.44, 0.12); both were paler.
- **Browser tuning.** Look constants now read query parameters, so variants come from one web build. Android ignores them.

**Panel** (each critic compared this round with `captures/round-14` side by side, order flipped)

| Critic | Round 15 (new) | Round 14 (best) | Difference | Lighting alone, new vs best |
|---|---|---|---|---|
| a (new = X) | 3.28 | 3.06 | +0.22 | 4 vs 3.5 |
| b (new = Y) | 3.47 | 2.97 | +0.50 | 4 vs 3.5 |

- **Gain +0.36**, critic spread 0.28. **Round 15 is the new best.** It is M4's sixth round, so two remain (rounds 16 and 17).
- Absolute score 3.38 (inner 3.44, cover 3.31); lowest shot 2.75.
- **A/B** (separate critic, pairs only): **0/4 fooled**, 98–99 %. It read pair 3's "perfect concentric ripple rings" as a render tell.
- Tokens: 179k + 171k for the panel, 73k for the A/B critic.

**What the critics agree on**
- **Why the new round wins: the water now has a surface.** Sky sheen, ripples and flow detail replace "the bed as if through air" and "dry gravel".
- **The new blacks are deeper.** In critic b's measurements the darkest 5 % fell from about 12–15 to 8–11 out of 255. Critic a found the old round "lifted" by 0.015–0.02.
- **What limits the gain: the ripples now visibly look procedural.** The sky gaps reveal the ripple texture's structure:
  - fingerprint swirls (shots 1, 2, 3, 6, 7)
  - brushed-metal streaks (shot 4 and the covers of 2 and 6)
  - evenly spaced concentric rings across the pool in shot 8
  - critic a takes back X's advantage entirely in shot 4 and on cover 8
- **The water still has no glitter path.** It reflects the lantern only as a small blob at its base, with no broken column of glints (ref02).

**Top giveaways (both critics):**
1. Procedural ripple patterns and no glitter path (+1.0 to +1.5).
2. The lantern is a featureless glowing box (+0.5 to +1.5).
3. Flat, tiled bank carpet.
4. **A sourceless blue fill with no true blacks.** Measured against the references, the fraction of pixels below 0.03 is 33 % (ref05) and 66 % (ref10), against about 2 % here. The lantern lights the bank lips as long, evenly lit strips instead of falling off fast (ref10, ref02). There is no grain.
5. Card leaves and sprite fireflies.

**Changes for round 16 (M4 v7, built on round 15):**
- **Ripples without patterns.** The reflection's ripple slopes come from more scales, mixed so no single pattern dominates. This removes the visible rings, whorls and brushed streaks while keeping the broken sky gaps.
- **Deeper blacks.** Less canopy-shaded fill, so frames away from the lantern fall toward black, as in ref10. The water's sky gaps stay as they are, so the surface reads against darker banks.
- **Faster falloff.** The lantern light drops off faster with distance, so the banks show a bright spot near the lantern rather than long, evenly lit strips.

## Round 16: lighting and fog v7 (M4), rejected

**What changed** (built on round 15, judged against it):
- **Sky and leaf reflection.** It takes 30 % of the broad wave tilt and 140 % of the fine ripple tilt (it took 100 % of both). This was meant to remove the contour rings, whorls and brushed streaks.
- **Leaves.** Leaf clusters 2.2 times finer, with slightly softer edges.
- **Darker fill.** 0.19 → 0.13.
- **Lantern reach.** 1.0 m → 0.65 m.

**Panel** (each critic compared this round with `captures/round-15` side by side, order flipped)

| Critic | Round 16 (new) | Round 15 (best) | Difference | Lighting alone, new vs best |
|---|---|---|---|---|
| a (new = X) | 3.50 | 4.00 | −0.50 | 3.5 vs 4 |
| b (new = Y) | 3.34 | 3.47 | −0.12 | 4 vs 3.5 |

- **Gain −0.31**, critic spread 0.38. **Rejected: round 15 stays the best.** This is M4's seventh round and its first under 0.3 since round 14. Round 17 is the eighth and last M4 round under the stop rule.
- Absolute score 3.42; lowest shot 3.0.
- **A/B** (separate critic, pairs only): **0/4 fooled**, 99 % on every pair.
- Tokens: 187k + 184k for the panel, 75k for the A/B critic.

**Where the critics agree:**
- **The open water became a veil (the main loss).** Without the broad tilt, the open water away from the lantern turned into a smooth lilac-grey sheet. Over the darker banks it is brighter than they are (critic b: veil about 24/26/36, banks 19/23/25), so it reads as "frosted glass or ice". Critic a: "bluish-lavender veil with soft dark blotches and brush-like streaks". This repeats round 4's failure. At this steep view real water is mostly transparent, shows the bed (ref07, ref08) and carries reflections as glints and broken shapes. The rings were reduced but not gone (critic a still saw them in shot 8).
- **The shorter lantern reach is more photographic (both critics, though in opposite sets).** Critic a, for the new set: "X's tighter pool is closer to a candle"; light on a nearby surface dies within one or two lantern widths (ref10). Critic b, for the new set: distant rocks stay cool grey instead of glowing orange.
- **Darker fill:** split. Critic a preferred the brighter round 15 (more like blue-hour dusk, less like night). Critic b preferred the darker, cooler new round.
- **The new pool reflection in shot 8 is the one place the new water won** (critic b: "a real dusk pond reflecting trees").

**Top giveaways now (both critics):**
1. The water has no glints or broken lantern reflection, and the ring pattern persists.
2. The lantern is a glowing cube with a soft-capped core and no halation.
3. Flat, stamped bank texture.
4. Murky, compressed tones with no mist or scatter around the light.
5. Card leaves and dot fireflies.

**Ratchet.** The code goes back to round 15. Kept regardless of the result:
- **Water depth test.** The shader now skips any water fragment with opaque scene in front of it, with highp depth values. This fixes a device bug: water drawn over low bank grass (test17 run b, `captures/device/`).
- **The parameters themselves** (`sky_broad`, `canopy_scale`, `lantern_range`), set to round-15 values.

**Changes for round 17 (M4 v8, the last M4 round, built on round 15):**
- **Lantern reach 0.65 m.** Both critics preferred it.
- **Sky reflection: 60 % of the broad tilt.** Half-way between round 15 (rings) and round 16 (veil). The leaf edges stay round 16's slightly softer ones, so fewer contour lines show.
- **Halation.** Bloom intensity 0.12 → 0.18, so the lantern glows into the damp air (critics in rounds 14 and 16: "never enters the air as mist, scatter or halation"; ref03).

## Round 17: lighting and fog v8 (M4), the last M4 round

**What changed** (built on round 15, judged against it):
- Lantern reach 1.0 m → 0.65 m.
- The sky/leaf reflection takes 60 % of the broad wave tilt, with slightly softer leaf edges.
- Bloom intensity 0.12 → 0.18.

**Panel** (each critic compared this round with `captures/round-15` side by side, order flipped)

| Critic | Round 17 (new) | Round 15 (best) | Difference | Lighting alone, new vs best |
|---|---|---|---|---|
| a (new = Y) | 4.09 | 3.59 | +0.50 | 4 vs 3.5 |
| b (new = X) | 3.52 | 3.92 | −0.41 | 3.5 vs 4 |

- **Gain +0.05**, with a critic spread of 0.91. By the ratchet rule (any gain above zero) round 17 is the new best, but the result is within noise: the critics flatly disagree.
- Absolute score 3.80 (inner 3.75, cover 3.86); lowest shot 3.25.
- **A/B** (separate critic, pairs only): **0/4 fooled**, 98–99 %.
- Tokens: 172k + 186k for the panel, 74k for the A/B critic.

**The disagreement is about one thing: how far the lantern's light reaches.**
- **Critic a (for round 17's 0.65 m):** "A candle in paper is a weak source whose light dies off within about a lantern-width or two" (ref01). Round 15 "behaves like a large-radius point light", and its orange spreads so the frame "looks graded rather than lit".
- **Critic b (for round 15's 1.0 m):** surfaces facing a bright source should all catch some of its light (ref10's ceiling, ref11). Round 17's pool "reads like a game light radius". It also found the stronger bloom a uniform haze that washes out the pebble contact shadows, while ref10's lantern has "essentially no bloom".
- **Across rounds 16 and 17, three of the four critic opinions favoured the shorter reach.**

## M4 lighting and fog: summary

M4 stops at round 17 under the stop rules: two consecutive rounds under +0.3 (rounds 16 and 17), and its eighth round.

| | Round 10 (M4 v1) | Round 17 (M4 final) |
|---|---|---|
| Panel gains along the way | +0.83 over M3 | +0.38, +0.45, (−0.11), +0.44, +0.36, (−0.31), +0.05 |
| Lighting score, new set | 4.5 vs 3 (M3) | 4 vs 3.5 (critic a); critic b preferred round 15, 4 vs 3.5 |

The paired gains compound to roughly **+2.4 over M3's final version** in total, though gains measured on different panels don't add exactly. Absolute scores drift between panels (3.3–4.1), so the paired gains are the honest measure.

**What M4 achieved:**
- A blue-hour fill with deeper blacks.
- An amber paper lantern as the light that dominates the scene, falling off quickly.
- A water surface that reflects a sky gap through overhanging leaves.
- Bloom used as halation.
- On the phone: the black-screen fix, precision fixes, water drawn at all, and the depth test that stops water drawing over the banks.

**What critics still rank highest:**
1. **Flat, stamped banks.** Now the top giveaway for both round-17 critics: no blades or clumps; this is M6 vegetation.
2. **The lantern is a uniform glowing cube** (M7 lantern).
3. **The water has no glints and still shows procedural ripple swirls or rings.** It also has no rain rings (M5 rain).
4. **A flat, directionless ambient with no mist** (M5 rain and M8 post).
5. **Card leaves and dot fireflies** (M7).

## Round 18: rain v1 (M5), rejected

**What changed** (built on round 17, the M4 final, judged against it):
- **Streaks.** Rain streaks as particles. About 600 drops sit in a slab around the lantern and are lit by it; each glints like a small lens within 1 m. A faint share of sky light reaches them too. Streaks are about 1/40 s of motion. The game clock drives them, so captures freeze them like a photo.
- **Rain rings on the water.** Three offset cell layers, one drop per cell per 0.8–1.7 s. Each ring is a 1 cm crest train growing at 11 cm/s. A splash glint shows at impact. Slopes are doubled.
- **Wet banks and rocks.** Damp 0.35 → 0.7, and bare stone is glossier.

**Panel** (each critic compared this round with `captures/round-17` side by side, order flipped). `System` here scores the rain and wetness alone.

| Critic | Round 18 (new) | Round 17 (best) | Difference | Rain and wetness, new vs best |
|---|---|---|---|---|
| a (new = X) | 3.62 | 4.06 | −0.44 | 3 vs 2 |
| b (new = Y) | 3.78 | 4.03 | −0.25 | 3.5 vs 2 |

- **Gain −0.34**, critic spread 0.19. **Rejected: round 17 stays the best.** This is M5's first round under 0.3; if the next is under 0.3 too, M5 stops at round 17, with no rain.
- Absolute score 3.70; lowest shot 3.25.
- **A/B** (separate critic, pairs only): **0/4 fooled**, 97–98 %. It named "evenly spaced, perfectly straight rain streaks" of identical length and angle.
- Tokens: 193k + 184k for the panel, 73k for the A/B critic.

**Where the critics agree:**
- **The streaks read as an overlay, and they cost more than they add.** Both critics measured the same thing: every streak is about 1 px wide, the same length, the same lean and in sharp focus. Spread evenly up to a third of the frame from the lantern, they are "a field of streaks over the scene", not rain recorded by a lens.
  - A camera this steep would see drops foreshortened and converging toward the point straight below it.
  - Drops near the lens would be wide, soft smears.
  - Critic a: "Real rainy-evening photos often show no streaks at all" (ref05: puddles and wet sheen everywhere, no streaks). Ref03 shows rain only through what it does to the water.
  - Near the lantern the streaks lay "an orange, hairy halo" over the lit cobbles, with dark ticks over the bright water.
- **The water should carry the rain, and it barely reacts.** Both critics barely found the rings: "the water does not react to it". Ref03 shows "the dense field of small overlapping impact rings and splash crowns". The large ripple swirls are still there and still read as painted.
- **Wetness:** critic b preferred the new round's wet glints along the lantern-lit bank edges and rocks. It measured them 15–25 levels brighter, following the edges as on wet stone (refs 07, 01, 04), and found the darker banks right. Critic a saw the banks darker but "no wet sheen" and was neutral.

**Changes for round 19 (rain v2, built on round 17):**
- **No streaks.** The particle code stays but is off by default.
- **Rings and crowns carry the rain.** A dense field of small overlapping rings: four cell layers of 7–14 cm, crests 6 mm apart, about three times as many rings at once. Splash crowns catch the lantern's light strongly near it: a crown is a small vertical sheet of water facing every way, so it glints where a flat surface cannot.
- **Wetness is kept:** damp 0.7 and glossier bare stone.

## Round 19: rain v2 (M5)

**What changed** (built on round 17, judged against it):
- **No falling streaks.**
- **Denser, smaller rain rings:** four cell layers of 7–14 cm, crests 6 mm apart.
- **Splash crowns** glint with the lantern's light.
- **Wind ripples at half strength in rain.**
- **Wetness from round 18 kept:** damp 0.7 and glossier bare stone.

**Panel** (each critic compared this round with `captures/round-17` side by side, order flipped)

| Critic | Round 19 (new) | Round 17 (best) | Difference | Rain and wetness, new vs best |
|---|---|---|---|---|
| a (new = X) | 3.53 | 3.22 | +0.31 | 2.5 vs 3 |
| b (new = Y) | 4.22 | 3.91 | +0.31 | 3 vs 2 |

- **Gain +0.31**, critic spread 0.00. **Round 19 is the new best.** M5 continues; the sub-0.3 count resets.
- Absolute score 3.88 (inner 3.78, cover 3.97); lowest shot 3.25.
- **A/B** (separate critic, pairs only): **0/4 fooled**, 98–99 %. For the first time no tell was about the water or the rain. It named the cube lantern, the flat leaf cards and the tiled bed.
- Tokens: 180k + 169k for the panel, 73k for the A/B critic.

**What won: calmer water.** Both critics found the swirls far weaker in the new round.
- **Critic b:** the new water "reads as a calm, dark, reflective surface", while the old round is "covered in curl-noise swirls that look like fingerprints or brush strokes". No real water forms whorls (refs 01, 07, 10, 03).
- **Critic a, the other way round:** it saw the old round's whorls as oversized rain rings, "5–10 times too large and far too regular", and preferred the new round's "calm, glassy water with soft, wavy reflections".
- Both found the old round's concentric rings across the shot-8 pool read as "a pattern laid over the image".

**What still fails (both critics):**
- **The rain is too faint and at the wrong scale.** Light rain should show as "a fine, even pocking across the whole surface" from a distance (ref01). Close up it is many small overlapping rings with crowns (ref05). The new round has only a handful of crisp, identical rings, plus dark specks that "read as dust or insects".
- **The streaks should come back, inside the lantern's light only.** Critic b: "drops passing through a lamp's light should show as short bright streaks, not dark dots". Critic a: "no falling streaks anywhere, not even inside the lantern's light, where drops would catch it". Round 18's streaks failed because they spread a third of the frame out and were all identical, not because they existed.
- **The rest, unchanged:** the cube lantern; the tiled bank carpet with knife-cut, dry, matte edges; no glitter path; card leaves and dot fireflies.

**Changes for round 20 (rain v3, built on round 19):**
- **Pocking.** Two fine layers of tiny impacts (3 and 4.2 cm cells, rings to about 1 cm, 5 mm crests, 0.25 s life) give a dense stipple across all open water.
- **Varied rings.** Each drop gets its own strength and size, so the rings are no longer identical.
- **Streaks back, only inside the lantern's light.** Drops glint within its 0.65 m reach (round 18 used 1 m), so only a handful show near the flame. Fall speeds range 3–6 m/s, so streak lengths differ, and widths vary.
- **No dark specks.** The drifting foam flecks thin out in rain; dark against the sky sheen, they read as dirt.

## Round 20: rain v3 (M5), rejected

**What changed** (built on round 19, judged against it):
- **Streaks back, inside the lantern's 0.65 m reach only.** Fall speeds range 3–6 m/s and widths 2–6 mm.
- **Each rain ring varies.** Strength and size change per drop.
- **Two fine pocking layers** (3 and 4.2 cm cells).
- **Fewer foam flecks in rain.**
- **Fireflies shrink with their glow.** This had no effect: the glow never falls below 0.25 (see below).

**Panel** (each critic compared this round with `captures/round-19` side by side, order flipped)

| Critic | Round 20 (new) | Round 19 (best) | Difference | Rain and wetness, new vs best |
|---|---|---|---|---|
| a (new = X) | 3.34 | 3.72 | −0.38 | 3 vs 2.5 |
| b (new = Y) | 4.16 | 3.81 | +0.34 | 3.5 vs 2.5 |

- **Gain −0.02**, with a critic spread of 0.72. **Rejected: round 19 stays the best.** This is M5's first round under 0.3 since round 19; if round 21 is under 0.3 too, M5 stops at round 19.
- Absolute score 3.75; lowest shot 3.25.
- **A/B:** 0/4 fooled, all at 99 %. It named "identical straight streaks".
- Tokens: 184k + 192k for the panel, 73k for the A/B critic.

**The split is entirely about the streaks.**
- **Critic a: an overlay.** It measured detail 7–21 % more vertical near the lantern: "thin lines of similar length, almost perfectly vertical and parallel everywhere", laid "exactly on the brightest area" as "a scratched, striped texture".
- **Critic b: right in kind.** Warm, inside the lit zone only, and with "true perspective: the lean changes from about 12° at the left edge to about 1° at the right". It still found the length, width and brightness too uniform, saw no large out-of-focus drops near the camera, and noted the streaks stop sharply at the edge of the lit zone.

**Both found the pocking missing**, and they were right: it never reached the captures. The fine layers faded out where a crest spans under 3 pixels of the summed screen-space derivative (`fwidth`). At the half-resolution captures that fade removed about 85 % of the layers. At the phone's full resolution they show.

**Dark specks.** Critic b still saw "a patch of dark pepper specks on the pool in shot 8".
- I first blamed the fireflies' glow, wrongly.
- Isolation tests then ruled out, one by one: foam off (specks stay), lantern shadows off (stay), ambient occlusion off (stay). Hiding the fireflies (specks go) and turning the water reflection off (specks go) both cleared them.
- **The cause is the planar mirror.** It renders at 0.4 resolution, so a 13 mm firefly covers part of a pixel. The water treats any lit mirror pixel as "an object hides the sky here", so it swapped the sky reflection for that dim value, which shows as a dark speck.
- **The fix:** fireflies are now on a render layer the mirror skips. This also explains the "dark ring outlines" critics noted around fireflies since M2.

**Changes for round 21 (rain v4, built on round 19):**
- **Streaks off again.** They split the panel twice.
- **Pocking that survives the captures.** The fine layers fade only where a 7 mm crest spans under about 2 pixels on the worse axis.
- **Fireflies out of the mirror** (the speck fix).
- **Kept from round 20:** rings that vary per drop, and fewer foam flecks in rain.

## Round 21: rain v4 (M5), the last M5 round

**What changed** (built on round 19, judged against it):
- **Streaks off.**
- **Pocking sized to survive the half-resolution captures.**
- **Fireflies on a render layer the planar mirror skips** (the dark-speck fix).
- **Kept from round 20:** rings that vary per drop, and fewer foam flecks in rain.

**Panel** (each critic compared this round with `captures/round-19` side by side, order flipped)

| Critic | Round 21 (new) | Round 19 (best) | Difference | Rain and wetness, new vs best |
|---|---|---|---|---|
| a (new = X) | 3.53 | 3.41 | +0.12 | 2.5 vs 2 |
| b (new = Y) | 3.62 | 3.56 | +0.06 | 3 vs 2.5 |

- **Gain +0.09**, critic spread 0.06. By the ratchet round 21 is the new best. It is M5's second round in a row under 0.3, so **M5 stops at round 21**.
- Absolute score 3.58 (inner 3.44, cover 3.72); lowest shot 2.75.
- **A/B:** 0/4 fooled, all at 99 %. The tells it named were the box lantern, the repeating textures and the firefly dots; none was rain.
- Tokens: 206k + 190k for the panel, 73k for the A/B critic.

**What the gain was: the specks.** Both critics measured the old round's shot-8 pool against the new one.
- **Critic a:** the old round has "4–7× more dark specks".
- **Critic b:** "76 vs 42 isolated dark points, 12 vs 32 bright ones" in the new round's favour. Bright impact glints replaced black pepper.
- **Everything else** measured identical within noise.

**What still fails in the rain (both critics):**
- **Too sparse.** The rain is "a few sparse, crisp, dark-edged rings on an otherwise still mirror" rather than "a dense, even field of fine pocks catching the lantern light as glints" (refs 01, 04, 02).
- **Fine texture:** the fine pocking now registers only as 5–10 % more fine water texture (critic a).
- **Wetness:** rocks and banks still read matte and dry except the lit lip.

## M5 rain: summary

M5 stops at round 21 under the stop rule: two rounds in a row under +0.3 (rounds 20 and 21).

| Round | Change | Gain over best |
|---|---|---|
| 18 | lit particle streaks, rings, wet stone | −0.34 (rejected) |
| 19 | no streaks, denser rings, crowns, wind ripples at half strength | **+0.31** |
| 20 | streaks inside the lantern's light, varied rings, pocking (faded out of captures) | −0.02 (rejected) |
| 21 | no streaks, pocking visible, fireflies out of the mirror | +0.09 |

M5's net gain over M4 final is about +0.4. Most of it came from calming the wind ripples and from the dark-speck fix, not from rain itself.

**What M5 learned:**
- **Falling rain streaks split critics** whatever their density or extent: an overlay to one, rain to the other. A dusk photo mostly shows rain on surfaces.
- **At this steep 55° view,** water reflects about 2.5 %, so impact rings have little to catch. They need lit glints, which only exist near the lantern.

**Still open for later systems:**
- Rain visibility could come back through post (M8: grain, a little veiling glare in damp air) and through the lantern's reflection breaking on the rings (M7).

## Round 22: vegetation v1 (M6)

**What changed** (built on round 21, the M5 final, judged against it):
- **Plants on the banks:** Poly Haven `fern_02` (four variants) and `shrub_sorrel_01` (CC0 scans with alpha-masked leaves), plus procedural grass clumps of 16–28 tapering, arching blades.
- **Placement by distance from the noisy waterline:**
  - dense grass leaning over the water at the edge
  - ferns grouped near the water
  - grass stands across the bank
  - sorrel in the gaps
- **Patchiness:** a smooth noise field gives stands and bare patches.
- **Budget:** per-4 m-chunk instancing. Only ferns cast the lantern's shadow, and ground cover stays out of the mirror.

**Panel** (each critic compared this round with `captures/round-21` side by side, order flipped). `System` scores the vegetation and banks alone.

| Critic | Round 22 (new) | Round 21 (best) | Difference | Vegetation and banks, new vs best |
|---|---|---|---|---|
| a (new = Y) | 4.00 | 3.31 | +0.69 | 4 vs 2.5 |
| b (new = X) | 4.00 | 3.44 | +0.56 | 4 vs 2.5 |

- **Gain +0.62**, critic spread 0.12, the largest since round 10. **Round 22 is the new best.** Absolute score 4.00 (inner 3.97, cover 4.03); lowest shot 3.5.
- **A/B:** 0/4 fooled, all at 99 %. It named "identical repeated grass cards".
- Tokens: 166k + 166k for the panel, 72k for the A/B critic.

**Why both critics preferred it:**
- **Plants break the bank's outline and shade themselves.** The old banks read as "felt or carpet" or "a terrain prototype" (refs 01, 03, 05).
- **At the waterline, grass leans over the water.** It hides the hard spline-cut edge and the smeared, lantern-lit bank face. Near the lantern the blades "glow warm with light passing through" them. Critic b called this "the most photographic thing in either build" (ref02, ref07).
- **Grass shadows deepen the darks:** the darkest 1 % of pixels fell from about 7 to 2–3.

**What still fails in the vegetation (both critics):**
- **"One species of identical tufts, all the same size, evenly spaced on bare gravel,"** almost on a grid (right halves of shots 2, 6 and 7). There are no dense mats spilling toward the water, no dead brown blades and no mixed species. Real banks crowd where the ground is wet (refs 03, 05, 01, 09).
- **Flowers sprinkled at a constant density.** The ferns read as "flat dark cards".
- **The hard bank lip shows wherever there are no tufts.** It has stretched texture on the vertical faces and no dark wet band, silt or half-sunk stones.
- **Rocks are speckled props with no moss cushions** (critic b; refs 03, 09).

**Changes for round 23 (vegetation v2, built on round 22):**
- **Grass with mixed colour.** Each blade draws its colour from one of four columns: fresh green, olive, straw and dead brown. The mix leans brown away from the water.
- **Clump sizes range 0.5–2× and placement is irregular,** not one clump per grid cell.
- **Density rises toward the water:** a dense, continuous mat along the edge that spills over it.
- **Fewer, more clustered sorrel patches,** so the flowers stop sprinkling evenly.
- **Brighter ferns,** some bronze.

## Round 23: vegetation v2 (M6), rejected

**What changed** (built on round 22, judged against it):
- **Grass blade colours:** blades in four colours (green, olive, straw, dead brown).
- **Grass clumps:** low dense mats along the waterline; clump sizes 0.5–2× and placed irregularly; density rising toward the water.
- **Other plants:** fewer, clustered sorrel; brighter and partly bronze ferns.

**Panel** (each critic compared this round with `captures/round-22` side by side, order flipped)

| Critic | Round 23 (new) | Round 22 (best) | Difference | Vegetation and banks, new vs best |
|---|---|---|---|---|
| a (new = X) | 3.69 | 3.91 | −0.22 | 3.5 vs 4 |
| b (new = Y) | 3.47 | 3.38 | +0.09 | 3.5 vs 3 |

- **Gain −0.06**, critic spread 0.31. **Rejected: round 22 stays the best.** This is M6's first round under 0.3.
- Absolute score 3.58; lowest shot 3.0.
- **A/B:** 0/4 fooled, 98–99 %. It named "grass made of identical flat blade cards".
- **Interruption:** a usage limit stopped both scoring critics part-way. They were resumed from their saved state with the same packets.
- **Tokens:** 169k + 165k for the panel, 72k for the A/B critic.

**Where the critics agree and split:**
- **Split on the round-22 sorrel.** Critic a preferred round 22's low green rosettes between the tufts: green-dominant pixels were 1.5–1.8× round 23's, "where round 23's gaps are bare grey gravel that reads like asphalt". Critic b preferred round 23 for removing most of the "confetti" of identical pink flowers.
- **Both dislike the flowers.** They read as identical, evenly spaced pink dots.
- **The core complaint is the same for both:** "one spiky grass tuft repeated at even spacing over a flat grey gravel texture, with no moss, leaf litter, mixed species or wet darkening where the bank meets the water". The grey ground between plants, the photographed forest-ground texture, now dominates. Round 23's drier blades also made the banks "greyer, a dry gravel lot" (critic b).

**Changes for round 24 (vegetation v3, built on round 22):**
- **Mossy ground between plants.** Moss covers most of the bank, broken by soil only in patches, and the bank reads darker and damper. The gaps between plants become "moss running right to the waterline" (refs 09, 11), not grey grit.
- **Sorrel without flowers.** Its pink flower pixels are recoloured to leaf green at bake time. It stays the low green filler critic a credited.

## Round 24: vegetation v3 (M6)

**What changed** (built on round 22, judged against it):
- **Mossy ground.** Moss covers most of the bank between the plants (`moss_bias` 0.1), pushed to a deep, wet olive.
- **Sorrel without flowers.** Its flowers are cut out of the alpha mask at bake time.

**Panel** (each critic compared this round with `captures/round-22` side by side, order flipped)

| Critic | Round 24 (new) | Round 22 (best) | Difference | Vegetation and banks, new vs best |
|---|---|---|---|---|
| a (new = Y) | 4.31 | 4.00 | +0.31 | 4 vs 3.5 |
| b (new = X) | 3.78 | 3.44 | +0.34 | 3.5 vs 3 |

- **Gain +0.33**, critic spread 0.03. **Round 24 is the new best;** the sub-0.3 count resets.
- Absolute score 4.05 (inner 4.12, cover 3.97); lowest shot 3.38.
- **A/B:** 0/4 fooled, all at 99 %.
- Tokens: 178k + 174k for the panel, 72k for the A/B critic.

**Why both preferred it:**
- **Bank colour.** Round 22's ground was "cyan to blue-grey… grey gravel or ash under a cold grade" (median hue 180–200°, blue about equal to green). The new ground is green (hue about 160°, green 10 % above blue). It reads as "soil and grass", and as wet ground that keeps its colour in rain (refs 04, 06, 01, 05).
- **No flower decals.** Round 22 had 18–67 identical lilac specks per inner frame; the new round has 0–3.

**What still fails in the vegetation (both critics):**
- "Separate, near-identical tufts placed at even spacing on a flat, uniformly speckled ground".
- The waterline is "a clean, dry seam":
  - no moss running under the water
  - no plants rooted in the water
  - no dark wet band
  - no wet sheen on the ground or the blades
  
  Real banks show these things (iris clump standing in water in ref01, moss under a water film in ref09, ferns down to the waterline in ref02).
- **Critic a, beyond vegetation:** the frames sit at a median luminance of about 23/255, darker than a phone would auto-expose at dusk (refs 03, 07). They also lack the camera noise of a phone at blue hour. Both belong to the post and grade milestones.

**Changes for round 25 (vegetation v4, built on round 24):**
- **Plants rooted in the shallows.** Taller wet-grass clumps stand in the water up to 8 cm from the edge, their bases under the surface.
- **Irregular grass:** offsets up to about a cell beyond each grid cell, and clump sizes from 0.5 to 2×.
- **A wet waterline:**
  - a darker, glossier band where the bank meets the water
  - wet moss with a soft sheen instead of matte

## Round 25: vegetation v4 (M6), rejected

**What changed** (built on round 24, judged against it):
- **Grass rooted in the shallows:** taller, near-upright clumps standing up to 8 cm into the stream.
- **Irregular bank grass:** offsets up to most of a cell beyond the grid, sizes 0.5–2×.
- **A wet waterline:** a glossy soaked band (roughness 0.12) and wet moss with a sheen.

**Panel** (each critic compared this round with `captures/round-24` side by side, order flipped)

| Critic | Round 25 (new) | Round 24 (best) | Difference | Vegetation and banks, new vs best |
|---|---|---|---|---|
| a (new = Y) | 3.91 | 3.88 | +0.03 | 4 vs 3.5 |
| b (new = X) | 3.53 | 3.84 | −0.31 | 3.5 vs 4 |

- **Gain −0.14**, critic spread 0.34. **Rejected: round 24 stays the best.** This is M6's first round under 0.3 since round 24.
- Absolute score 3.72; lowest shot 3.0.
- **A/B:** 0/4 fooled, 98–99 %.
- Tokens: 179k + 186k for the panel, 73k for the A/B critic.

**Where the critics split and agree:**
- **Split on the clumps in the water.**
  - Critic a liked the "softer, untidy waterline" with grass leaning across it and tufts "rising out of shallow water", like ref01's iris clump and the plants trailing into the current in ref08.
  - Critic b found them "pasted on": grass standing in moving water with no wake or matching reflection. They also cover "the lantern-lit pebble bed, one of the most photographic parts of the frame".
- **Both found the lantern-lit grass wrong.** It was too bright and lemon-yellow. Critic a measured 3–5× as many pixels above level 120 and a red/green ratio of 1.24 against 1.37. Being taller as well, the tufts "read as self-lit props". In ref02, plants lit by a lantern go "amber-olive with a soft falloff".
- **Still common to both:** one clean green clump repeated, with "no variety of species, height, colour or dead material". The ferns are barely legible, and the edge has no wet, muddy band.
- **The A/B critic's "fine grid in the dark water"** lines up with the 8/16-pixel JPEG blocks of the packet (critic a). It is a compression artifact, not the render.

**Changes for round 26 (vegetation v5, built on round 24):**
- **Grass colour.** Blade tips are darker and more olive, so the lantern's light turns them amber-olive instead of lemon.
- **Some dead blades.** A light mix of straw and dead blades (about 10–15 %) goes into the mostly green clumps.
- **No clumps standing in the water.** The edge grass leans over the water from the bank, as in round 24.
- **Kept:** the glossy soaked band and the wet-moss sheen, which neither critic objected to.

## Round 26: vegetation v5 (M6), rejected; M6 stops

**What changed** (built on round 24, judged against it):
- **Darker, more olive blade tips.**
- **Straw and dead blades:** about 10–15 %, mixed into mostly green clumps.
- **Kept from round 25:** no clumps standing in the water, the glossy soaked band and the wet-moss sheen.

**Panel** (each critic compared this round with `captures/round-24` side by side, order flipped)

| Critic | Round 26 (new) | Round 24 (best) | Difference | Vegetation and banks, new vs best |
|---|---|---|---|---|
| a (new = Y) | 4.22 | 4.09 | +0.12 | 3.5 vs 3.5 |
| b (new = X) | 3.38 | 3.72 | −0.34 | 3.0 vs 3.5 |

- **Gain −0.11**, critic spread 0.47. **Rejected.** This is the second round in a row under +0.3 (rounds 25 and 26), so **M6 stops at round 24**. The code is back at round 24.
- Absolute score 3.80; lowest shot 3.0.
- **A/B:** 0/4 fooled, 98–99 %.
- Tokens: 176k + 169k for the panel, 73k for the A/B critic.

**What the darker tips did:**
- **Critic a, lantern-lit grass:** better. It became "amber or ochre" rather than lime, with "shadowed blades between the lit ones" that give the clump depth (refs 10, 03).
- **Critic a, the unlit field:** worse. The tufts became "dark stars stamped on lighter ground, which makes the even planting grid more obvious". From above, blade tips facing the sky should be lighter than the soil (refs 05, 01).
- **Critic b:** "sparse, stiff, near-black star-shaped tufts", teal-grey when unlit and straw-orange when lit.

## M6 vegetation: summary

M6 stops at round 24 under the stop rule: two rounds in a row under +0.3 (rounds 25 and 26).

| Round | Change | Gain over best |
|---|---|---|
| 22 | ferns, sorrel, procedural grass by zone and noise patches | **+0.62** |
| 23 | blade colour mix, edge mats, density toward the water | −0.06 (rejected) |
| 24 | mossy wet-olive ground, flowerless sorrel | **+0.33** |
| 25 | clumps in the shallows, irregular grass, glossy waterline | −0.14 (rejected) |
| 26 | olive blade tips, some dead blades | −0.11 (rejected) |

M6's net gain over the M5 final is about **+0.95**, the largest of any system since M2. Panel absolute scores are now about 4.0–4.2.

**What still fails (every critic):**
- **Identical tufts at even spacing over a speckled ground.** Real banks have continuous, mixed, overlapping cover with dead material (refs 03, 04, 05).
- **A hard, dry seam at the water.**

**Approaches likely to beat round 24:**
- **Fill the ground itself, not the tufts.** For example, a moss or turf material with real relief and blades in the texture, or shell-textured short grass, so no bare speckle shows between clumps.
- **Use several distinct grass meshes,** from scans or hand-built, instead of one procedural clump.

Both are bigger jobs than a tuning round. M7 comes first: the lantern, fireflies and floating leaves are now the top giveaways in every panel.

## Round 27: lantern v1 (M7)

**What changed** (built on round 24, judged against it):
- **The lantern** is a paper toro nagashi lantern instead of a glowing cube (ref02):
  - four slightly tapered paper panels (6.6 × 8.5 cm) standing in a dark wooden tray, open at the top
  - the paper shows the candle's light through it: a deeper orange band at the base, a pale hot spot above it, peach paper fading toward the rim, slightly darker folded corners and paper fibre
  - a column of brushed characters on each panel
  - brighter, paler inner faces seen through the open top
  - the candle no longer lights the lantern's own paper and wood, which had clipped them to white
- **Fireflies** are soft glows of varied size and brightness, a 4–6 mm core in a faint halo, drawn out into short streaks along their flight (ref06). Before, they were identical hard dots.
- **Floating leaves** are cupped leaf shapes with an outline, stalk, midrib, side veins and decay spots, tinted per leaf from rust and ochre to dull olive and soaked brown. Before, they were flat orange squares.

**Panel** (each critic compared this round with `captures/round-24` side by side, order flipped)

| Critic | Round 27 (new) | Round 24 (best) | Difference | Lantern, fireflies and leaves, new vs best |
|---|---|---|---|---|
| a (new = Y) | 3.72 | 2.78 | +0.94 | 5 vs 2.5 |
| b (new = X) | 4.81 | 3.75 | +1.06 | 5 vs 3 |

- **Gain +1.00**, critic spread 0.12. **Round 27 is the new best,** the largest single gain of any round so far.
- Absolute score 4.27 (inner 4.09, cover 4.44); lowest shot 4.0.
- **A/B:** 0/4 fooled, 97–98 %. The A/B critic still called the render's lantern "a glowing white cube" at its crop size.
- Tokens: 184k + 175k for the panel, 73k for the A/B critic.

**Why both preferred it** (the rest of each frame was identical, which both confirmed by difference maps):
- **The lantern.** The old one was "a single blown-out emissive block… a game pickup", with 2–4 times as many pixels above 200 near it. The new one "keeps the paper below clipping": walls, open top, tray, a calligraphy mark (refs 02, 11).
- **The leaves.** The old "flat orange squares… like confetti or UI tiles" are gone.
- **The fireflies.** The old spheres had "hard bright cores with a dark cap… tiny bug sprites"; the new ones are "soft round glows that fade smoothly" (ref06).

**What still fails in the lantern system:**
- **The paper is too pale and even.** Measured at about (221,175,132) against ref02's (249,176,98): it should be warmer amber, brightest at candle height low in the lantern, with bolder characters.
- **A bright blob at the waterline below the lantern,** brighter than the paper itself (about 245 against 210–220). In ref02 the lantern's reflection is a long, dimmer column broken by ripples.
- **Fireflies too pale and uniform:** about (213,209,167) against ref06's saturated yellow-green (about 208,231,127), all similar in size; a cluster in shot 8 looks evenly spaced.
- **Leaves too dark, one size and tone:** ref08's leaves are curled, mixed yellow and brown, some partly sunk.

**Beyond this system, both critics' top giveaways are unchanged:** the even grass field over speckled ground, water with too little rain or sky sheen and stair-stepped reflection edges, the clean point-light pool with hard edges on the banks, and no camera signature (grain, depth of field).

**Changes for round 28 (lantern v2, built on round 27):**
- **No waterline blob; the lantern's own reflection instead.** The blob was the candle light's specular reflection on the water. Treated as a small sphere about 70 times brighter than the paper is drawn, its 2.5 % reflection outshone the lantern. The candle light no longer reaches the water directly. The water now traces each pixel's reflected ray, tilted by ripples and rain, against the lantern's paper box. The reflection is then the paper's own shape and colour, dimmer than the lantern and broken at its edges (ref02).
- **A softer near field:** the candle light is treated as the 7 cm glowing box (radius 6 cm, not 3 cm), so the bed just under the lantern no longer outshines it.
- **Paper:** warmer amber, brightest at candle height and half as bright at the rim, with larger, bolder characters.
- **Fireflies** are saturated yellow-green, with a wider range of brightness.
- **Leaves** come in mixed yellows and browns, at sizes from 0.7 to 1.3. A third ride low, soaked, with their middles just under the surface.

## Round 28: lantern v2 (M7)

**What changed:** see "Changes for round 28" above.

**Panel** (each critic compared this round with `captures/round-27` side by side, order flipped)

| Critic | Round 28 (new) | Round 27 (best) | Difference | Lantern, fireflies and leaves, new vs best |
|---|---|---|---|---|
| a (new = X) | 3.66 | 3.28 | +0.38 | 3.5 vs 3.0 |
| b (new = Y) | 4.56 | 3.94 | +0.62 | 4.5 vs 3.5 |

- **Gain +0.50**, critic spread 0.25. **Round 28 is the new best.**
- Absolute score 4.11 (inner 4.00, cover 4.22); lowest shot 3.75. Absolute panel scores drift with each pair of critics; the paired difference is what counts.
- **A/B:** 0/4 fooled, 96–98 %.
- Tokens: 199k + 174k for the panel, 73k for the A/B critic.

**Why both preferred it:**
- **No waterline blob.** Round 27's "glow puck at the lantern's base, brighter than the paper" read as "a game pickup sitting on a spawn glow". In round 28 "the paper is the brightest thing", as a real lantern is (refs 10, 11).
- **Warmer, tighter light.** Round 27 washed the rocks next to the lantern near-white "like snow or frost"; round 28 keeps them amber.
- **Colour.** The paper is amber-peach, not LED-neutral, and the fireflies are yellow-green (ref05).

**What still fails in the lantern system:**
- **The reflection is an intact ghost copy** at 55–60 % of the paper's brightness. That is too bright for a high camera and too intact for rain-rippled water; it should be dim, warm and broken into fragments (refs 01, 04, 11).
- **The lantern still reads as an evenly glowing cube.** It needs a hot core where the flame is, and some frame or rib cue (ref11).
- **Fireflies are identical round dots,** with no visible streaks (ref05).
- **Leaves:** critic a found round 28's olive-grey leaves "pale discs or coins" and preferred round 27's rust-brown.
- **The light it casts** still reaches banks 4–5 lantern-widths away about as brightly as the pebbles beside it, with crisp edges along the bank crests.

**Beyond this system, unchanged:** the cloned grass carpet on flat banks, water without dense rain rings or glints, dry-looking rocks, and no haze or dusk ambient.

**Changes for round 29 (lantern v3, built on round 28):**
- **A dim, broken reflection:** about half as bright, and tilted 3.5 times as hard by the ripple and rain slopes, so it breaks into fragments.
- **A hot core:** the candle flame now sits on a 2.5 cm candle, so its tip shows through the open top. The paper's hot spot is tighter and brighter.
- **Frame cues:** dark, thin corner edges and a rim line on the paper.
- **Fireflies drawn out into visible streaks** (about three times the stretch), with a wider spread of sizes.
- **Leaves back to rust, ochre, amber and brown,** keeping the size variety and the low-riding soaked ones.

## Round 29: lantern v3 (M7)

**What changed:** see "Changes for round 29" above.

**Panel** (each critic compared this round with `captures/round-28` side by side, order flipped)

| Critic | Round 29 (new) | Round 28 (best) | Difference | Lantern, fireflies and leaves, new vs best |
|---|---|---|---|---|
| a (new = X) | 3.94 | 4.19 | −0.25 | 3.5 vs 4.0 |
| b (new = Y) | 3.94 | 3.69 | +0.25 | 4.5 vs 4.0 |

- **Gain +0.00**, critic spread 0.50. **Rejected by the ratchet** (it needs a gain above zero); round 28 stays the best. This is M7's first round under +0.3.
- **A/B:** 0/4 fooled, 98–99 %.
- Tokens: 204k + 195k for the panel, 75k for the A/B critic.

**The split:**
- **The reflection.** Critic b found round 29's "dimmer, smeared, stretched, broken up by the ripples" (ref11, ref09). Critic a found the area under the lantern "nearly empty", so the lantern "reads as sitting on the stream bed". Critic a preferred round 28's clear reflection, while still calling it "a crisp, undistorted copy".
- **The leaves.** Critic b preferred round 29's warmer tan-ochre. Critic a found them "flat stickers" and preferred round 28's darker olive-brown, the opposite of round 28's critic a.
- **Firefly streaks.** Both noted that every streak in shot 8 points straight down, where fireflies rise in the finale. One counted that as better than dots, the other as "a stretched effect or lit rain".
- Neither noticed the flame tip or the frame lines at this size.

**What both agree on, and the biggest lantern tell for both:** the light it casts.
- It lights banks 2–3 times farther away as brightly as the gravel beside the lantern.
- The pools have hard edges: brightness jumps from 30 to 80 over about 18 px, with crescents on the bank crests.
- There is no glow in the wet air (refs 02, 03, 10).

**Changes for round 30 (lantern v4, built on round 28; round 29's changes reverted):**
- **The light it casts.** Its reach is shorter (0.65 → 0.55 m), so the banks a few lantern-widths away fall off. Shadow edges are softer (penumbra 11 → 20), so the bank crests no longer cut the pool into crescents. The light sits at the paper's centre of glow (5.5 cm above the water, not the flame's 3.5 cm), as it leaves through the whole lower paper.
- **Glow in the wet air:** the soft halo around the lantern is twice as strong (refs 02, 03).
- **Reflection:** between rounds 28 and 29. It is slightly dimmer than round 28's (gain 13 → 11) and broken a little more at its edges (1.8 times the slope, against 1.0 and 3.5).

## Round 30: lantern v4 (M7)

**What changed:** see "Changes for round 30" above.

**Panel** (each critic compared this round with `captures/round-28` side by side, order flipped)

| Critic | Round 30 (new) | Round 28 (best) | Difference | Lantern, fireflies and leaves, new vs best |
|---|---|---|---|---|
| a (new = Y) | 4.02 | 3.77 | +0.25 | 3.75 vs 3.5 |
| b (new = X) | 3.75 | 4.06 | −0.31 | 3.5 vs 4.0 |

- **Gain −0.03**, critic spread 0.56. **Rejected.** This is the second round in a row under +0.3 (rounds 29 and 30), so **M7 stops at round 28**. The code is back at round 28, plus the inside/outside fix in the paper shader (which renders the same).
- **A/B:** 0/4 fooled, 98–99 %.
- Tokens: 209k + 170k for the panel, 71k for the A/B critic.

**The split:**
- **Critic a** preferred the shorter reach: "a candle in a paper box is a weak source and falls off quickly" (ref02, ref06). It also liked the cool sky sheen kept over the lit bed.
- **Critic b** preferred round 28's wider, warmer pool: "the lantern sits in it" (ref06, ref10). It found round 30's lantern "pasted onto the scene".
- **Both** saw a new dark wedge beside the lantern, pointing the same way in world space whatever the lantern's yaw. It is worst in shot 5, and both called it "a hole: a translucent lantern does not throw a dark shadow sideways". The likely cause is the wider shadow filter (penumbra 20) smearing across a seam of the point light's cube shadow map.
- **Neither** found the bank edges much softer: "the light ends in a crisp crescent… within about 20 px".

## M7 lantern and fireflies: summary

M7 stops at round 28 under the stop rule: two rounds in a row under +0.3 (rounds 29 and 30).

| Round | Change | Gain over best |
|---|---|---|
| 27 | paper lantern (panels, tray, characters, light-channel exclusion), soft billboard fireflies, leaf-shaped leaves | **+1.00** |
| 28 | the paper's own reflection instead of the point light's specular blob, an extended-source near field, warmer paper, yellow-green fireflies | **+0.50** |
| 29 | dimmer, more broken reflection, flame tip, frame lines, longer firefly streaks | +0.00 (rejected) |
| 30 | shorter, softer light reach, stronger air glow, reflection between rounds 28 and 29 | −0.03 (rejected) |

M7's net gain is about **+1.5** over the M6 final, the largest of any system. A/B critics were fooled 0/4 in every round.

**What still fails in this system:**
- **The light it casts** ends in crisp crescents on the bank crests. This is the lantern's biggest remaining tell for most critics, but shorter reach and a wider shadow filter (round 30) traded it for a dark wedge.
- **The lantern still reads as a clean, evenly glowing box** at this size. The characters, hot spot and frame cues mostly vanish below about 60 px.
- **The reflection:** critics want it "dim, warm and broken into fragments" but also present; round 29's version read as empty to one critic.
- **Fireflies and leaves** still read as particles and flat shapes.

**Beyond this system,** every critic since M6 ranks first the cloned grass carpet, the water without dense rain rings or glints, dry-looking rocks, and the missing camera signature: grain, glow, depth of field and black point. The last of these is M8 (post).

## Round 31: post v1 (M8)

**What changed** (built on round 28, judged against it):
- **Depth of field:** a thin lens at f/2.8 focused on the lantern every frame. Blur grows with distance from the focus plane, capped at 14 px, using the engine's low tier (16 taps, no post filter), which is the phone's budget. PLAN §1 asks for a shallow, slightly miniature band of focus (ref11). Critics since M6 have called the render "equally sharp from a high, almost orthographic viewpoint".
- **Grain:** sensor noise added in linear light before display encoding, so it shows in the shadows and vanishes in the lit areas, as a phone's does at dusk.
- **Vignette:** a gentle falloff toward the corners (intensity 0.25).
- **Two phone fixes since round 28, both also in these captures:**
  - Rain splash crowns away from the lantern are a third as bright. They speckled the water with white dots at the phone's full resolution.
  - The lantern paper now uses a precision-safe hash, so its brush strokes have different shapes.

The critics score this system as "the camera and lens (depth of field, motion, grain, bloom, sharpness)".

**Panel** (each critic compared this round with `captures/round-28` side by side, order flipped)

| Critic | Round 31 (new) | Round 28 (best) | Difference | Camera and lens, new vs best |
|---|---|---|---|---|
| a (new = Y) | 4.09 | 3.75 | +0.34 | 4 vs 3 |
| b (new = X) | 4.19 | 3.81 | +0.38 | 4.5 vs 3.5 |

- **Gain +0.36**, critic spread 0.03. **Round 31 is the new best.**
- Absolute score 4.14 (inner 4.16, cover 4.12); lowest shot 3.5.
- **A/B:** 0/4 fooled, 96–98 %. It still called the render's darks "smooth, noiseless", so the grain does not survive its crop and re-encoding.
- Tokens: 185k + 184k for the panel, 73k for the A/B critic.

**Why both preferred it:**
- **Grain.** Without it, round 28's dark water "breaks into flat patches": 35–51 % of neighbouring pixels are identical, against at most 24 % in any reference. That reads as a clean render.
- **The vignette.** "X's even field looks like a screen grab" (refs 04, 10, 11).
- **Neither noticed the depth of field.** A check at f/1 shows why: the frame spans only about 2.0–2.6 m around a 2.2 m focus, so only the near foreground softens.

**What both found wrong with the camera:**
- **The grain is an overlay.** It is as strong in near-black as in the mid-tones (about 3.7–5 levels RMS), where the references are almost clean in deep shadow (0.5–0.7) and grainy in the dark mid-tones (2.4–2.8). It has no colour component and none of a phone's noise reduction. It also buries the ripple rings and reflections that make the water read as water (shot 8 reads as "grey mottled wet concrete").
- **Exposure and the lantern.** The frame is underexposed (mean about 22/255, against about 69 for ref02 and 0.32–0.34 linear for the phone dusk references). The lantern never clips (peak about 249/212/176) and its glow is only about 20 px. A real exposure would blow out its core and spread a wide halo into the rainy air (refs 02, 03, 05, 10).

**Changes for round 32 (post v2, built on round 31):**
- **Phone-like sensor noise instead of flat film grain.** It is added in the app's final present pass, on the display image at the render's pixel size. It is strongest in the dark mid-tones (about 2.6 levels RMS), nearly clean in near-black (about 0.6) and fading in the highlights, as measured in the references. It is mostly luma with a little colour. The engine's flat linear grain is off.
- **Exposure +0.4 EV** (1.6 → 2.1). Mean luminance rises from about 20–23 to 26–30 out of 255.
- **A wider, stronger lens glow from the lantern** (bloom 0.18 → 0.3, scatter 0.85 → 0.92).
- Depth of field and the vignette are unchanged.

## Round 32: post v2 (M8)

**What changed:** see "Changes for round 32" above.

**Panel** (each critic compared this round with `captures/round-31` side by side, order flipped)

| Critic | Round 32 (new) | Round 31 (best) | Difference | Camera and lens, new vs best |
|---|---|---|---|---|
| a (new = Y) | 4.69 | 4.19 | +0.50 | 5.0 vs 4.5 |
| b (new = X) | 4.53 | 4.84 | −0.31 | 4 vs 5 |

- **Gain +0.09**, critic spread 0.81. **Round 32 is the new best by the ratchet** (gain above zero). This is M8's first round under +0.3. Its absolute score, 4.61, is the highest yet; lowest shot 4.0.
- **A/B:** 0/4 fooled, 98–99 %.
- Tokens: 180k + 187k for the panel, 73k for the A/B critic.

**The split, on taste:**
- **Critic a** preferred the brighter exposure, with a black floor of about 4–5/255 instead of crushed: "dusk is not pure black". It also preferred the quieter near-black grain (references 0.35–2.5 levels; phone noise reduction leaves deep shadows clean) and the more legible water, with rain rings, rippled reflections and a cool sheen.
- **Critic b** preferred round 31's darker frame and stronger grain (4–5 levels, like ref05). Darkness "sinks the gamey right bank", and the deep shadows of round 32 were "CG-clean" at 1.3 levels. It still agreed that round 32's water reads better as a pool (shot 8) and that its lifted black point suits dusk in rain (ref01 6.7, ref11 7.0). It also measured that round 32's noise repeats across shots. Every capture lands on the same frame count, so the present pass drew the same noise pattern each time; in play it animates.

**What both want next from the camera:**
- **Noise-reduction smear:** "a pin-sharp, noise-free render (crisp grass-card edges, tiled ground texture) with an even grain layer on top". A phone smears fine detail in the shadows.
- **Exposure time:** "fireflies, ripples and rain frozen pin-sharp, where a 1/15–1/4 s dusk exposure would streak them" (ref04).

**Changes for round 33 (post v3, built on round 32):**
- **Phone noise reduction in the shadows:** the present pass blends dark areas toward a small local blur and sharpens less (0.55 → 0.3). Fine detail in the shadows (grass-card edges, the tiled ground) softens the way a phone's noise reduction smears it, while lit areas stay crisp.
- **Grain between rounds 31 and 32:** about 30 % stronger, with more of it reaching the near-blacks. A per-launch seed means each capture gets its own noise.
- **Exposure-time streaks on the fireflies:** each one drifts in its own direction at 0.1–0.3 m/s on top of its sim motion, drawn out over about 1/8 s. They become dashes of different lengths and directions, not dots (ref04, ref06).

## Round 33: post v3 (M8)

**What changed:** see "Changes for round 33" above.

**Panel** (each critic compared this round with `captures/round-32` side by side, order flipped)

| Critic | Round 33 (new) | Round 32 (best) | Difference | Camera and lens, new vs best |
|---|---|---|---|---|
| a (new = X) | 3.72 | 3.22 | +0.50 | 5.0 vs 3.5 |
| b (new = Y) | 4.66 | 4.22 | +0.44 | 5 vs 4 |

- **Gain +0.47**, critic spread 0.06. **Round 33 is the new best**, and the sub-0.3 count resets. The absolute scores are lower than round 32's because this pair of critics is harsher; the paired difference is what counts.
- **A/B:** 0/4 fooled, 95–98 %.
- Tokens: 184k + 192k for the panel, 73k for the A/B critic.

**Why both preferred it:**
- **Softer detail, read as depth of field.** On the raised banks round 33 keeps 0.66–0.70 of round 32's fine detail, on the water plane 0.81–0.97, and around the lantern all of it. It "softens the crisp alpha-card edges of the grass", "mild enough not to look like a tilt-shift miniature" (refs 03, 08, 09). The shadow noise reduction and the depth of field together read as a lens.
- **Lifted, grainier shadows:** the darkest 1 % sits at 7–8/255 instead of 3–5 (refs 01, 02).
- **Firefly streaks.** In shot 8, the blobs are 2.4–3.5 times as long as wide, against 1.0–1.6 before. "A dusk exposure cannot freeze a flying insect."

**The biggest remaining camera tell, for both:** the shadows are too clean for this exposure. With a median around 24/255 in rain at dusk, a sensor shows heavy, brightness-dependent noise, partly coloured. Critic b measured the grain in comparable shadows at about half of ref04's and a third of ref02's. Critic a measured chroma noise at only 0.2–0.35 levels, against a near-colourless luma grain of about 2.

**Changes for round 34 (post v4, built on round 33):**
- **Heavier, coloured sensor noise.** Luma grain is about 1.7 times stronger. Chroma noise comes in soft clumps about 2 source pixels across, the low-frequency colour mottling a phone leaves after noise reduction, at about half the luma's strength. Both still follow brightness: strongest in the dark mid-tones, lighter in near-black, fading in the highlights.

## Round 34: post v4 (M8)

**What changed:** see "Changes for round 34" above (heavier, coloured sensor noise).

**Panel** (each critic compared this round with `captures/round-33` side by side, order flipped)

| Critic | Round 34 (new) | Round 33 (best) | Difference | Camera and lens, new vs best |
|---|---|---|---|---|
| a (new = Y) | 4.50 | 4.00 | +0.50 | 4.5 vs 3.5 |
| b (new = X) | 3.97 | 4.47 | −0.50 | 4.0 vs 4.5 |

- **Gain +0.00**, critic spread 1.00. **Rejected** (the ratchet needs a gain above zero); round 33 stays the best. This is the first round under +0.3 since round 33 reset the count.
- **A/B:** 0/4 fooled, 95–99 %.
- Tokens: 181k + 196k for the panel, 74k for the A/B critic.

**The split, on grain strength, settled by measurement:**
- **Critic a** preferred the heavier noise over smooth shadows. It still found it mostly luma, weaker in the deepest shadows than real sensor noise, and correlated 0.59 between inner shots 1 and 2, as if one seed were reused.
- **Critic b** measured both against the references:
  - In tones 15–40, round 33's fine-detail energy is 3.1–3.5, against ref03 4.45, ref10 3.24 and ref11 3.39. Round 34 is about 5.0.
  - In near-black, round 33 measures 1.5, round 34 2.5, and the references 0.7–1.25.
  - Round 34's chroma speckle (0.49–0.75) is above the colour-clean shadows of refs 04, 10 and 11, because phone processing removes colour noise first.
  - So round 33's grain level is the right one.

**What both still name for the camera (as in rounds 31–33):**
- **The lantern barely blooms.** Its glow falls from about 218 at the core to about 112 at 24 px, "essentially no halo", where lights in moist air bloom into wide halos (refs 02, 03, 04, 11).
- **The frame is flat, lifted grey-green** with no blue-hour colour. That is M9 (grade).

**Changes for round 35 (post v5, built on round 33; round 34's noise reverted):**
- **A lens halo in wet air.** Bloom is stronger and wider (intensity 0.3 → 0.8, scatter 0.92 → 0.96), with the threshold raised (0.6 → 0.75) so that only the lantern and fireflies bloom, not the lit grass. The lantern's soft air glow is 1.6 times as strong. Around the lantern in shot 1, brightness rises by about +11 levels at 40 px and +4 at 160 px.
- **A per-capture noise seed taken from the clock,** since `math.Random()` in the web build may repeat across page loads.

## Round 35: post v5 (M8)

**What changed:** see "Changes for round 35" above (a wider, stronger lens glow, plus a clock-based noise seed for captures).

**Panel** (each critic compared this round with `captures/round-33` side by side, order flipped)

| Critic | Round 35 (new) | Round 33 (best) | Difference | Camera and lens, new vs best |
|---|---|---|---|---|
| a (new = Y) | 4.22 | 4.47 | −0.25 | 5.0 vs 5.5 |
| b (new = X) | 3.81 | 4.16 | −0.34 | 5.0 vs 6.0 |

- **Gain −0.30**, critic spread 0.09: **both preferred round 33.** Rejected. This is the second round in a row under +0.3 (rounds 34 and 35), so **M8 stops at round 33**. The code is back at round 33; the clock-based capture seed stays, since it changes nothing visible.
- **A/B:** 0/4 fooled, 97–98 %.
- Tokens: 185k + 188k for the panel, 73k for the A/B critic.

**Why both rejected the glow:**
- **It flattens the scene.** Brightness 20–110 px from the lantern rose by 13–25 levels, and fine detail within 30–80 px dropped by 10–25 %. The lantern's edges lost 14–41 % of their sharpness. In cover 2 the wash reached the frame edges.
- **It makes the fireflies into orbs:** green discs about 40–60 px wide.
- **The references disagree with it.** "In ref02, a real paper lantern floating on a stream at night, the lantern has almost no halo and the water next to it stays dark." Halos as large as ref03's come with thick fog, which also hazes everything with distance; this scene has none, "so it reads as screen-space bloom, not air".
- The camera critics of rounds 31–34 asked for "glow around the light in wet air". Seen side by side, a wider glow lost. Their real complaint was the light falling on the banks and the flat tone curve, not the bloom.

## M8 post: summary

M8 stops at round 33 under the stop rule: two rounds in a row under +0.3 (rounds 34 and 35).

| Round | Change | Gain over best |
|---|---|---|
| 31 | depth of field f/2.8 on the lantern, film grain, vignette | **+0.36** |
| 32 | phone-like noise shaped by brightness (present pass), exposure +0.4 EV, more bloom | **+0.09** |
| 33 | shadow noise reduction and less sharpening, firefly exposure streaks, a per-launch noise seed | **+0.47** |
| 34 | heavier, coloured noise | +0.00 (rejected) |
| 35 | a wider, stronger lens glow | −0.30 (rejected) |

M8's net gain over the M7 final is about **+0.9**. Camera-system scores went from about 3–3.5 to 5–6 out of 10. A/B critics were fooled 0/4 in every round.

**What the camera critics still ask for:**
- **A tone curve that is not a game's.** The frame sits in a compressed band (median about 24/255, 90 % of pixels between about 11 and 60), with no blue-hour colour. That is M9 (grade).
- **Every other top giveaway belongs to earlier systems:**
  - the cloned grass carpet (M6)
  - water that does not read as rained on, with no glints or sky sheen and an intact lantern reflection (M2, M5, M7)
  - the hard-edged light the lantern casts on the banks (M4, M7)

## Round 36: grade v1 (M9)

**What changed** (built on round 33, judged against it):
- **Exposure +0.7 EV** (2.1 → 3.4, graded in linear HDR before AgX, so nothing is stretched after 8-bit quantisation). In shot 1 the median rises from 24 to 33/255, the 95th percentile from 55 to 71 and the 5th from 11 to 16. That is still below the references (median 44–102) but toward a phone's dusk exposure. The M8 critics called the round-33 frame "a game tone-mapper's compressed band".
- **Blue-hour colour:** a faint blue lift in the shadows and a warm gain on the highlights. The darks go from a neutral grey-teal (13, 17, 17) to a cool blue-teal (17, 24, 25), while the lantern's pool stays amber (refs 05, 07, 15).
- **A little more AgX contrast** (1.25 → 1.3) and **saturation 1.15**.
- **Not used:** the engine's contrast control pivots on linear mid-grey (0.18). This scene's ambient sits at 0.005–0.02, so even ×1.15 clamped it to black (a test frame went to median 4/255).

**Panel** (each critic compared this round with `captures/round-33` side by side, order flipped)

| Critic | Round 36 (new) | Round 33 (best) | Difference | Colour grade and tonal range, new vs best |
|---|---|---|---|---|
| a (new = X) | 4.00 | 4.34 | −0.34 | 4.0 vs 4.5 |
| b (new = Y) | 3.12 | 3.62 | −0.50 | 4 vs 5 |

- **Gain −0.42**, critic spread 0.16: **both preferred round 33.** Rejected. This is M9's first round under +0.3.
- **A/B:** 0/4 fooled, 93–98 %.
- Tokens: 176k + 185k for the panel, 73k for the A/B critic.

**Why both rejected it:**
- **Milky, lifted shadows:** "a flat teal-grey fill lies over every corner". The darkest 1 % went to (4, 10, 15) against round 33's (3, 6, 8), "a game night filter". The references have neutral or true blacks (ref11 about (7,7,7); refs 04, 05, 10 reach 0).
- **It reveals the CG.** The brighter surroundings "show the repeated grass tufts and the ground texture all the way to the frame edges". In night shots with a strong light, "the surroundings fall into darkness and the light dominates" (refs 04, 10).
- **Warmth in the wrong place.** The amber pushed into the lit grass and bed made the grass "neon yellow". In the references the strong colour stays in the lantern, and the light it casts is much less saturated. Cool shadows with orange highlights is "a well-known grading cliché, not something a camera produces".
- **Contrast.** Round 33 already measures 3.3–5.3:1 (bright to dark areas, fine detail blurred away), round 36 3.7–6.1:1, the references 7–36:1. "Nothing in the frame is too bright for the camera": the lantern peaks at about 245/255 without clipping, and the 95th percentile is only 0.18–0.36.

**Changes for round 37 (grade v2, built on round 33):**
- **Back to round 33's exposure, with no colour grading:** no lift, no warm gain, saturation 1.
- **A steeper AgX curve** (contrast 1.25 → 1.6): deeper neutral blacks and a brighter lantern core, widening the tonal range toward the references' instead of lifting it. In shot 1 the bright-to-dark ratio goes from 4.2:1 to about 8:1 (references 7–36:1). The darkest 1 % goes from (4, 8, 8) to near-neutral black, and the lantern's pool dominates while the banks recede.

## Round 37: grade v2 (M9)

**What changed:** see "Changes for round 37" above (round 33's exposure, no colour grading, AgX contrast 1.25 → 1.6).

**Panel** (each critic compared this round with `captures/round-33` side by side, order flipped)

| Critic | Round 37 (new) | Round 33 (best) | Difference | Colour grade and tonal range, new vs best |
|---|---|---|---|---|
| a (new = X) | 4.88 | 4.38 | +0.50 | 5 vs 4 |
| b (new = Y) | 4.00 | 3.50 | +0.50 | 5 vs 3.5 |

- **Gain +0.50**, critic spread 0.00. **Round 37 is the new best**, and the sub-0.3 count resets. Absolute score 4.44 (inner 4.31, cover 4.56); lowest shot 4.0.
- **A/B:** 0/4 fooled, 98–99 %.
- Tokens: 185k + 187k for the panel, 74k for the A/B critic.

**Why both preferred it:**
- **True blacks.** The 1st percentile is about 1–2/255 instead of 6–7, and the p5–p95 range is about 12:1 instead of 5:1. "Real low-light frames do reach true black" (ref06 28 % near black; refs 01, 11 at 4–9). Round 33's even grey veil "doesn't read as mist", because real mist brightens near the lights (ref03).
- **Deeper colour.** Mean saturation went from about 0.33 to 0.47, with a deep amber pool against cool shadow (refs 02, 11).
- **An isolated pool of light.** About 350 px from the lantern, luminance is 11 instead of 22. The frame reads as "a candle-lit pool in darkness" (refs 02, 06), and the darkness hides the tiled grass carpet on the far bank.

**What both want next from the grade:** outside the lantern's pool, water and banks sit at one flat level (about 9–14/255), which "reads as midnight, not dusk". At dusk, water reflecting the sky is much brighter than the banks (refs 01, 11), and real frames have large-scale light and dark structure. Critic b also warned that on a dim phone screen the darkest 40 % of the inner frame becomes near-black mush. Other notes: the lit grass turns acid yellow-green, and a lantern in wet air should lift the blacks most near the light.

**Changes for round 38 (grade v3, built on round 37):**
- **The water carries the dusk sky.** The sky's level in the water's reflection goes from 1.2 to 2.5, so open water outside the lantern's pool is clearly brighter than the banks. In shot 8 the median is water 27 to banks 9 (it was 14 to 9), the large-scale structure of a dusk photo of a stream.

## Round 38: grade v3 (M9)

**What changed:** see "Changes for round 38" above (the sky's level in the water 1.2 → 2.5).

**Panel** (each critic compared this round with `captures/round-37` side by side, order flipped)

| Critic | Round 38 (new) | Round 37 (best) | Difference | Colour grade and tonal range, new vs best |
|---|---|---|---|---|
| a (new = X) | 4.25 | 4.53 | −0.28 | 4.0 vs 3.5 |
| b (new = Y) | 4.84 | 4.41 | +0.44 | 4.5 vs 4.0 |

- **Gain +0.08**, critic spread 0.72. **Round 38 is the new best by the ratchet.** This is the first round under +0.3 since round 37. Absolute score 4.55; lowest shot 4.25.
- **A/B:** 0/4 fooled, 97–98 %.
- Tokens: 181k + 183k for the panel, 75k for the A/B critic.

**The split:**
- **Critic b:** the sky reflection is "the defining cue of water" at dusk. The water is now 1.05–1.5 times the banks instead of 0.7–0.96, so it no longer reads as a mud path (refs 06, 09, 11). Ripple arcs and flow streaks show (ref03). The cost is that the reflection is "milky, speckled lavender", in places like frost.
- **Critic a:** at this steep view the water should reflect only a few percent of the sky. The bright, grainy water reads as snow, frost or pale sand (shots 2, 6, covers 1, 8), and its soft dark blobs "read as a procedural noise mask". On colour alone it preferred round 38: a cool stream against a warm lantern, the blue-hour split of refs 07 and 11.

**What both say is now the biggest problem: the balance of light.**
- The lantern lights banks a metre away to about 140/255 while unlit grass sits near 15: "an electric lamp against near-black dusk". The ratio is 30–40 times in linear light, with crisp edges.
- Outside the pool everything sits on "one flat teal-green floor": a median about 14/255 and 90 % of pixels under 35, with no haze growing with distance. The dusk references have medians about 66–74, and even ref06's dark forest has its 90th percentile at about 71.
- At dusk "the sky light dominates and a candle in a paper box lights almost nothing" (refs 02, 07); round 36's global black lift read as a filter instead.

**Changes for round 39 (grade v4, built on round 38): the balance of light, not the black level.**
- **More sky light and less candle light.** The image-based dusk ambient, the cool skylight and the custom shaders' ambient go up 1.5×, and the lantern's light down to 0.7×. Unlit banks and stones get real mid-tones from the sky while crevices stay dark, and the lantern lights only its immediate surroundings (refs 02, 07, 11).
- **A middle step, from previews of shot 7.** Round 38 measures median 13, bright-to-dark ratio 9.7:1. Sky ×2 with candle ×0.6 gives 25 and 4.3:1. A stronger balance gives 34 and 3.3:1. More sky light also uncovers the grass carpet, the biggest giveaway, and gives back round 37's contrast.

## Round 39: grade v4 (M9)

**What changed:** see "Changes for round 39" above (more dusk sky light ×1.5, less candle ×0.7).

**Panel** (each critic compared this round with `captures/round-38` side by side, order flipped)

| Critic | Round 39 (new) | Round 38 (best) | Difference | Colour grade and tonal range, new vs best |
|---|---|---|---|---|
| a (new = Y) | 4.34 | 4.70 | −0.36 | 3.5 vs 4 |
| b (new = X) | 3.66 | 4.25 | −0.59 | 3.5 vs 5.0 |

- **Gain −0.48**, critic spread 0.23: **both preferred round 38.** Rejected. This is the second round in a row under +0.3 (rounds 38 and 39), so **M9 stops at round 38**. The code is back at round 38.
- **A/B:** 0/4 fooled, 98–99 %.
- Tokens: 183k + 177k for the panel, 73k for the A/B critic.

**Why both rejected it:**
- **It lifts the dark evenly.** The banks rose by 55–60 % with "a flat, even ambient with no haze and no occlusion variation", which "turns the right-hand meadow into a clearly readable carpet of repeated grass tufts". With one small warm source at dusk, the unlit surroundings should fall away (refs 02, 04, 11).
- **A green-teal cast:** "an olive-teal night LUT" against the neutral-to-warm wet dusk shadows of refs 01, 03 and 11.
- **A weaker lantern:** its pool became smaller and less saturated, "bright but under-lighting, as if pasted on". Candlelight in photos is strongly saturated orange (ref02).

**What both still ask of the grade:**
- The tones sit in the bottom fifth: median about 0.05–0.09, 95th percentile about 0.2, against the references' mean of 0.26–0.50 and 95th percentile of 0.70–0.95 for the night ones.
- Only the lantern face nears white: there is no halation, mist halo or wet glint anywhere.
- The darkness is "a uniform, colourless dimming of the ambient", with no blue dusk fill against the warm lantern and no mist glow around it.

Lifting the ambient (round 39) and the black level (round 36) both lost. The darkness that wins hides the weakest assets. The missing brights (glints on wet stone and leaves, a glitter path on the water, a halo in wet air) belong to the materials and the water, not the grade.

## M9 grade: summary

M9 stops at round 38 under the stop rule: two rounds in a row under +0.3 (rounds 38 and 39).

| Round | Change | Gain over best |
|---|---|---|
| 36 | +0.7 EV, blue lift in the shadows, warm gain, saturation 1.15 | −0.42 (rejected) |
| 37 | round 33 exposure, no tint, AgX contrast 1.25 → 1.6 (true blacks, about 12:1) | **+0.50** |
| 38 | the sky's level in the water 1.2 → 2.5 (water brighter than the banks) | **+0.08** |
| 39 | more dusk sky light ×1.5, less candle ×0.7 | −0.48 (rejected) |

M9's net gain over the M8 final is about **+0.6**. Grade scores went from about 3.5–4.5 to 4.5–5 out of 10. A/B critics were fooled 0/4 in every round.

**What the grade can no longer fix.** Every grade critic's top giveaways are now in the content:
- the cloned grass carpet (M6)
- water without dense rain rings, a glitter path or crisp reflections (M2, M5, M7)
- the hard-edged light the lantern casts on the banks (M4, M7)
- dry, matte stone and grass with no wet glints (M3, M6)
- the lantern as a clean glowing box (M7)

## M11: second pass (your request after M10)

Systems, in order: M11.1 camera and lantern, M11.2 water, M11.3 wetness, M11.4 mist, M11.5 banks and wind. Each round judges one system: every M11 feature has a switch, and the features of later systems are off. The stop rule and the ratchet are as before.

**M11.0 capture change.** From round 40, captures render at 0.64 of the screen size (1444 × 1603 inner, 691 × 1613 cover), which is the size the critic packets keep (1600 px). The 3D scene renders at that full size (`?rscale=1`), close to the phone's own detail; until M10 the captures were half size with the scene at 0.7–0.8 of that. Round 40 is the M10 final re-captured this way, as the baseline. Shots 2, 3 and 6 now stand at fixed distances down the stream, where their M10 event rules put them, so the bigger lantern's different path does not move them.

## Round 41: camera and lantern v1 (M11.1)

**What changed** (PLAN.md decisions log, M11.1):
- **Camera:** 45° down through a 46–50° lens from about 2.5 m (was 55°, 24–28°, 5 m), the same width of stream at the lantern.
- **Lantern 1.5× bigger** (your choice): 9.9 × 12.75 cm of paper, glowing at 0.75 of before per patch; bowed, wrinkled, creased paper with a wet band and beaded drops.

**Panel** (each critic compared this round with `captures/round-40` side by side, order flipped)

| Critic | Round 41 (new) | Round 40 (best) | Difference | Viewpoint and lantern, new vs best |
|---|---|---|---|---|
| a (new = Y) | 5.03 | 4.03 | +1.00 | 5 vs 3.5 |
| b (new = X) | 4.88 | 4.31 | +0.56 | 5 vs 4 |

- **Gain +0.78**, critic spread 0.44: **both preferred round 41.** New best.
- **A/B:** 0/4 fooled, 98–99 %.
- Tokens: 193k + 195k for the panel, 76k for the A/B critic.

**Why both preferred it:**
- **The viewpoint.** Round 40 is "a high, almost straight-down, drone-like view" where the lantern is "a sugar cube on a map". Round 41 reads as "a person on the bank looking down, which is the framing of ref02": the lantern's side panels and open top show, and the stream recedes.
- **The water.** At the lower angle it reads as water: dark where it mirrors the banks, bright where it mirrors the sky, with rain rings in those patches and "a proper mirrored reflection with a dark gap at the waterline". Round 40's steep view shows "a milky lavender sheen ... like frosted glass or wet sand".
- **The lit streambed** is warmer and darker, seen through water, where round 40's reads as dry, chalky gravel under a flashlight.

**New faults the lower camera shows:**
- **Hard black shapes beside the lantern** (shots 1, 3, 4, 5): the shadow of the candle holder on the bed, seen through the water, "like shadows of figures that aren't there".
- **Pitch-black far water** upstream (shots 1, 2, 6): the reflected treeline mask turns every ray under about 52° into foliage, and the far water now reflects at 20–35°.

**What both still flag:**
1. The cloned grass carpet on flat, bare banks (M11.5), now more visible from the angled view.
2. The candle lights the banks like a spotlight: hard-edged pools, saturated yellow grass.
3. The lantern is still a rigid, evenly glowing, pinkish-white box: no visible flame hot spot, the bow and creases too slight to see, and (the A/B critic) "made-up marks that only look like CJK characters".
4. Still water: no current lines, weak rain (M11.2).
5. Night rather than dusk, with no mist around the light (M11.4).

## Round 42: water v1 (M11.2), not judged

Captured with the glitter path v1 and finer rain dimples (round 41 plus water). Compared with round 41, the frames differ only by the per-run grain: the glints (one per 8 mm cell, a sub-pixel dot dimmed by its area) were too faint and sparse to see, and diagnostics showed why (they lit where expected, in front of the lantern, but rarely a whole pixel). Not sent to critics. Glitter was rebuilt for round 44 as the lantern's mirror broken by fine drifting ripples.

## Round 43: camera and lantern v2 (M11.1)

**What changed** (built on round 41; PLAN.md decisions log):
- **A sky corridor in the reflection.** The reflected treeline now drops along the stream's own direction, so the far water mirrors the dusk sky between tree silhouettes instead of foliage. From the lower camera, all of it had gone pitch black.
- **A soft tray shade.** The candle holder no longer casts the lantern light's shadow (round 41's "hard black shapes"); the bed under the lantern darkens softly instead, wider with depth.
- **The lantern:** real brush characters, 平和 and 心, in place of made-up glyphs; a stronger flame hot spot; a deeper bow and clearer creases; paper glow 0.6 of M10 (was 0.75), so it stops clipping to white.

**Panel** (each critic compared this round with `captures/round-41` side by side, order flipped)

| Critic | Round 43 (new) | Round 41 (best) | Difference | Viewpoint and lantern, new vs best |
|---|---|---|---|---|
| a (new = Y) | 5.25 | 3.59 | +1.66 | 4.5 vs 4 |
| b (new = X) | 5.22 | 3.97 | +1.25 | 4.5 vs 4 |

- **Gain +1.45**, critic spread 0.41: **both preferred round 43.** New best, absolute 5.23 (cover 5.50).
- **A/B:** 0/4 fooled, 92–97 %.
- Tokens: 189k + 189k for the panel (critic b paused at a usage limit and resumed), 74k for the A/B critic.

**Why both preferred it:**
- **The far water.** Round 41's upstream water is "a black hole in every shot"; round 43 reflects the dusk sky and canopy, brightest far away, "the way ref11's canal glows toward the distance". Top-quarter luminance 42–80 against 12–15.
- **Around the lantern:** one continuous surface, the lit bed seen through it with reflections over it, instead of "a hard-edged, fully black hole".
- **The colour:** a real blue-hour cast with warm lantern accents, about 1.5 times brighter.
- **The characters** read as brush kanji, though the A/B critic and critic a read the second as 咊, a mirrored 和: the characters were flipped the wrong way. Fixed for round 44.

**What both still flag:**
1. Game-grass tufts on bare, dry ground (M11.5).
2. **Reflection artifacts, new with the brighter sky:** stair-steps where the banks' mirror images meet the sky (the mirror renders at 0.4 of the screen), and thin white outlines round rocks. Fixed for round 44 (the mirror read with four taps; coverage from its alpha).
3. A perfect lens: everything sharp, little noise, no halation (M8 territory; depth of field is off on the phone).
4. The lantern: still "a flawless, sharp-edged cube ... standing dead upright", its reflection a clean copy (round 44's glitter breaks it up).
5. The light: a hard-edged pool on the banks, yellow grass, disc fireflies, no mist (M11.4).

## Round 44: water v1 (M11.2)

**What changed** (built on round 43):
- **The glitter path:** the lantern's mirror image broken by fine drifting ripples (1–3 cm features), spreading toward the camera (ref02).
- **Finer rain dimples** (1–2 cm rings).
- **Splash crowns** made round on screen (they read as horizontal dashes from the lower camera).
- **The mirror** read with four taps (against stair-steps) and covered where its alpha says an object is (against white rock outlines).
- **The characters' mirror flip removed** (bug fix: round 43 showed 咊 for 和).

**Panel** (each critic compared this round with `captures/round-43` side by side, order flipped)

| Critic | Round 44 (new) | Round 43 (best) | Difference | Water, new vs best |
|---|---|---|---|---|
| a (new = X) | 4.66 | 5.03 | −0.38 | 4.5 vs 5.0 |
| b (new = Y) | 5.44 | 4.94 | +0.50 | 5.5 vs 5.0 |

- **Gain +0.06**, critic spread 0.88: **the critics split.** New best by the ratchet; first sub-0.3 round of M11.2.
- **A/B:** 0/4 fooled, 95–97 %.
- Tokens: 227k + 206k for the panel, 74k for the A/B critic.

**Where they split: the lantern's reflection.**
- Critic b: round 44 breaks it into fragments "the way real water does" (refs 02, 05, 11), where round 43 is "a smooth, bright, coherent upside-down copy ... a planar mirror with blur".
- Critic a: round 44's is "confetti" and "shader noise", with isolated bright specks over the dark water; round 43's is "one coherent, gently wobbling warm panel" (ref11's buoy).
- Both want the same thing in the end: "a column of thin horizontal glints stretching toward the camera, dimmer than the lantern" (refs 02, 11). Round 44's fragments are round and stay near the lantern's base.

**What both agree on:**
- The characters now read correctly (平和); round 43's were mirrored.
- Stair-stepped reflection edges along the banks: softer in round 44 (critic a), still present in both (critic b).
- Thin white seams trace the rocks' waterlines in both: the meniscus brightening, which the old steep camera never showed.
- The banks (game-grass tufts, dry), the fireflies (flat glowing discs), and a water surface that doesn't flow (critic a: no current lines, wakes trailing downstream, or fine rain everywhere).

**Next for the water (round 46):** glints stretched into thin horizontal streaks in a longer column (ripple crests long across the stream, more tilt along the view), fading out past 0.6 m; a wider mirror blur; no meniscus line.

## Round 45: wet film v1 (M11.3)

**What changed** (built on round 44): the engine's physical model with a clear coat, a thin glossy film over rain-wet ground (thicker on soil than moss, full at the soaked margin and in puddles), on rocks (full in the splash band) and thinly on leaves and plants; beads of water, 2–3 mm, on a quarter of 8 mm cells on banks and rock tops.

**Panel** (each critic compared this round with `captures/round-44`, order flipped)

| Critic | Round 45 (new) | Round 44 (best) | Difference | Wetness, new vs best |
|---|---|---|---|---|
| a (new = Y) | 5.49 | 5.27 | +0.23 | 5 vs 3 |
| b (new = X) | 5.33 | 5.72 | −0.39 | 5 vs 4 |

- **Gain −0.08**, critic spread 0.62. Rejected; round 44 stays the best. First sub-0.3 round of M11.3.
- **A/B:** 0/4 fooled, 96–97 %.
- Tokens: 211k + 200k for the panel, 73k for the A/B critic.

**What both saw.** Only the land changed (the water is identical to within a level):
- **A blue-grey sky veil** over soil and moss, up to +15–20 levels on the far bank: "frost or grey sand, not wet earth" (critic b). Real rain-wet soil and moss go darker and more saturated (refs 01, 09); mirror-like sheen gathers only where water pools (refs 04, 07). Critic a counted the veil as "land and water finally agree that it is raining", but still "a uniform sky-coloured film".
- **Cool pinpoint glints spread evenly** over the far bank, about 1,000 in one frame, brighter than the sky they should reflect: "a glitter shader". Real droplets glint only near a light, warm (ref04: highlights follow the lamps).
- **The lantern is reflected by no wet surface on land.** The coat was so glossy (roughness 0.05–0.14) that a point lantern's highlight was a pinprick that rarely met the eye; ref05 shows every lamp as a sharp streak on wet ground.
- The lighter ground also showed off the repeated grass tufts as dark stamps on a grey floor.

**For round 47 (wet film v2):** wet soil and moss darker and more saturated; the film only where water pools or soaks the margin, rough enough (0.12–0.22) for the lantern to smear across it; beads only within about 0.7 m of the lantern; on rocks the film only on the splash band and bare upward stone; a much thinner film on plants and leaves.

## Round 46: water v2 (M11.2)

**What changed** (built on round 44): the glitter's fine ripples stretched across the stream and tilted more along the view (thin horizontal glints in a longer column), fading out past 0.6 m; the mirror read with a wider blur (1.2 texels); no meniscus brightening.

**Panel** (each critic compared this round with `captures/round-44`, order flipped)

| Critic | Round 46 (new) | Round 44 (best) | Difference | Water, new vs best |
|---|---|---|---|---|
| a (new = X) | 4.88 | 5.03 | −0.16 | 5.0 vs 5.25 |
| b (new = Y) | 4.86 | 4.70 | +0.16 | 5.75 vs 5.5 |

- **Gain +0.00**, critic spread 0.31. Rejected (the ratchet keeps a round only above zero). Second sub-0.3 round in a row (rounds 44 and 46), so **M11.2 stops at round 44**; the water shader is back at round 44.
- **A/B:** 0/4 fooled, 97–98 %.
- Tokens: 223k + 213k for the panel, 74k for the A/B critic.

**Why it split:** both saw only the water change.
- Critic b: round 46's reflection under the lantern is dimmer and more broken (10–25 % darker), with less crinkle and fewer stray specks; closer to refs 01 and 11, where a lantern's own reflection is far dimmer than the lantern.
- Critic a: round 46 loses most of the reflection below the lantern in shots 3–5 (16 px against 51 px in shot 5), so the lantern "looks pasted onto a dark sheet"; "the ideal is round 44's length and brightness with round 46's banding".
- **The white seams along the rocks' waterlines remain in both**, so they were not the meniscus line.

## M11.2 water: summary

M11.2 stops at round 44 under the stop rule (rounds 44 and 46 under +0.3).

| Round | Change | Gain over best |
|---|---|---|
| 42 | sparse sub-pixel glints, finer dimples | not judged (glitter invisible) |
| 44 | the lantern's mirror broken by fine ripples; round crowns; mirror four-tap and alpha coverage; characters unmirrored | **+0.06** |
| 46 | glints stretched into horizontal streaks, wider mirror blur, no meniscus line | +0.00 (rejected) |

**What the critics still ask of the water:** rain that visibly breaks the surface everywhere (dense small overlapping rings and crowns, softened reflections; refs 01, 04); flow structure (V-wakes and foam lines behind rocks instead of rings radiating from them; refs 02, 09); a glitter column of thin horizontal glints; no swirly "crumpled foil" crinkle on the sky reflection; and no white seams at the rocks' waterlines.

## Round 47: wet film v2 (M11.3)

**What changed** (built on round 44): wet soil and moss darker and more saturated; the clear coat only where water pools or soaks the margin, rougher (0.12–0.22) so the lantern smears across it; beads only within 0.7 m of the lantern; on rocks the film only on the splash band and bare upward stone, the band rougher (0.07 → 0.22); a much thinner film on plants and leaves.

**Panel** (vs `captures/round-44`, order flipped)

| Critic | Round 47 (new) | Round 44 (best) | Difference | Wetness, new vs best |
|---|---|---|---|---|
| a (new = Y) | 5.88 | 5.88 | +0.00 | 4 vs 4 |
| b (new = X) | 5.12 | 5.28 | −0.16 | 3.5 vs 4.0 |

- **Gain −0.08.** Rejected; second sub-0.3 round in a row (45 and 47), so **M11.3 stops at round 44**: the wet film is off by default (`?wetcoat=1` turns it on).
- **A/B:** 0/4 fooled, 93–96 %.
- The critics were paused by the account's weekly usage limit and resumed after its reset, from their saved work.

**Why:** critic a found the two builds indistinguishable at viewing size (the banks 0.2–2.5 levels apart); critic b read round 47's banks as darker and duller rather than wetter. Both still say the land looks dry: "a wet water surface set into a dry diorama". What they ask for: broad, soft sky-coloured sheen on wet stone tops and paths (ref01), glossy dark wet rock (refs 03, 07), water caught in plants (ref09). Two subtle settings lost to "none"; a convincing version needs larger, visible wet features (stone tops that mirror the sky, small puddles), not a film.

**The white seams found.** They persisted through the meniscus fix (round 46) and the softer splash band (round 47). The cause: every decimated rock scan has 130–320 open edges (cracks), and the rocks were drawn one-sided, so each crack showed the bright reflected sky behind. Rocks are now drawn two-sided, with faces seen from behind shaded as dark crevices (a bug fix, in from round 48).

## Round 48: air v1 (M11.4)

**What changed** (built on round 44): a wide, faint glow in the wet air round the lantern (1.8 m sprite); fireflies at 2 cm (were 4.5 cm, 5–10 times too large for the closer camera); rocks drawn two-sided with faces seen through scan cracks shaded as dark crevices (bug fix: the "white seams").

**Panel** (vs `captures/round-44`, order flipped)

| Critic | Round 48 (new) | Round 44 (best) | Difference | Air and glow, new vs best |
|---|---|---|---|---|
| a (new = X) | 6.03 | 5.72 | +0.31 | 3 vs 2.5 |
| b (new = Y) | 5.09 | 4.78 | +0.31 | 3 vs 2.5 |

- **Gain +0.31**, spread 0.00: both preferred round 48. New best, absolute 5.56 (cover 5.78). First M11.4 round, over +0.3.
- **A/B: not run** this round, to save usage (0/4 fooled in all 47 rounds so far; the account hit its weekly limit once).

**Why:** the fireflies are "tight points with a small falloff" (ref05), not "game pickups"; the rocks lost their "thin, pure-white crack-like lines" (critic b counted 54 pixels over 200 on the shot-4 rocks against 14). **The mist glow did not show:** both say the lantern "sits in perfectly clear air", no halo, no glow, and its paper "never blows out". Round 49 makes the wide glow three times brighter and lets the paper core clip a little.


## Round 49: air v2 (M11.4)

**What changed** (built on round 48): the wide glow in the wet air three times brighter; the inner halo 1.5; the paper brighter (`pdim2` 0.75), so its core nearly clips. Also in from this round, phone bug fixes (m11b–d): no alpha coverage on the water's mirror, dimmer sky-lit rain crowns, a guard against 16-bit overflow in the lantern's mirror, glitter sampled as a difference of two taps (no constant tilt), and no dark rims on the paper's beads.

**Panel** (vs `captures/round-48`, order flipped)

| Critic | Round 49 (new) | Round 48 (best) | Difference | Air and glow, new vs best |
|---|---|---|---|---|
| a (new = Y) | 5.47 | 5.17 | +0.30 | 3.5 vs 3.0 |
| b (new = X) | 5.12 | 5.25 | −0.12 | 3.5 vs 3.0 |

- **Gain +0.09** (spread 0.42). Kept: new best, absolute 5.30 on this panel's scale (inner 5.09, cover 5.50). First sub-0.3 round of M11.4.
- **A/B: not run** (usage).

**Why:** both critics score the air higher (3.5 vs 3.0): a soft warm halo now, "+13 levels at the lantern, +7 at 60–120 px". Both still call it "a smooth round bloom on top of the image": there is no lit medium (drizzle, mist) for the light to scatter in. They split on the lantern's reflection: critic a liked it broken into "a wider patch of warm glints with softer edges" (ref02); critic b preferred round 48's "one recognisable box whose edges wobble", reading round 49's as "a loose spray of orange sparkles". Both rank the instanced grass on flat, tiled ground as the worst giveaway (gain "+1.0 to +1.5"), ahead of the empty air, the lantern as a game point light with hard-edged pools, and the clean water.

**Decision:** move to M11.5 (banks), the giveaway both critics rank first, rather than a third air round. Air v3 would need lit drizzle in the light (M5's rain streaks were rejected then; revisit after the banks if usage allows).

**Phone (m11e–g):** the dark box under the lantern was the planar mirror drawing the lantern's paper dim brown on the phone (it did so with glitter off, m11e). From m11f the mirror skips the lantern's solid parts and the water shader draws the whole lantern reflection (sky cover plus light), identical on phone and web. The black dots on the paper were creases and the tide line drawn about half a millimetre wide, under a pixel: the phone broke them into points that its upscale and sharpen ringed in black. From m11g they are never thinner than a pixel. Both confirmed on the phone (m11f, m11g screenshots). These are in from round 50.

## Round 50: banks v1 (M11.5)

**What changed** (built on round 49): plants in their own material (plant.fmat), moving in the wind, with colour patches across the bank and light through thin blades; seven grass clump variants, with dead blades and dry flattened clumps grouped in patches. Also in: the phone fixes m11f (the lantern's reflection drawn by the water shader alone) and m11g (paper lines never thinner than a pixel).

**Panel** (vs `captures/round-49`, order flipped)

| Critic | Round 50 (new) | Round 49 (best) | Difference | Plants, new vs best |
|---|---|---|---|---|
| a (new = Y) | 5.50 | 5.47 | +0.03 | 4.5 vs 4.5 |
| b (new = X) | 6.12 | 6.31 | −0.19 | 4.5 vs 5.0 |

- **Gain −0.08** (spread 0.22). Rejected; round 49 stays best. First sub-0.3 round of M11.5.
- **A/B: not run** (usage).

**Why:** neither critic saw the new variety: both still describe "near-identical upright clumps at an even, almost grid-like spacing, all the same height". Critic b read the new material's shaded grass as teal ("takes on the blue dusk cast"; real dusk foliage stays dark green, refs 01, 05) and the lantern-lit tufts as more orange. The wind cannot show in stills.

**Next (round 51, banks v2):** grass heights in zones about half a metre across (0.55–1.45×), every inland tuft leaning its own way (dry clumps far over), second tufts grown into the first in dense stands, sparser stands with more bare ground between, and less sky sheen on the blades (specular 0.35).

## Round 51: banks v2 (M11.5)

**What changed** (built on round 50): grass heights in zones about half a metre across (0.55–1.45×); every inland tuft leans its own way (dry clumps far over); in dense stands a second, smaller tuft grows into the first; sparser stands with more bare ground between; blades' specular 0.35 (less blue sky sheen).

**Panel** (vs `captures/round-49`, order flipped)

| Critic | Round 51 (new) | Round 49 (best) | Difference | Plants, new vs best |
|---|---|---|---|---|
| a (new = Y) | 5.19 | 5.03 | +0.16 | 4.5 vs 4.0 |
| b (new = X) | 5.66 | 5.84 | −0.19 | 4.5 vs 5.0 |

- **Gain −0.02** (spread 0.34): a tie within the critics' noise. Not a new best. Second sub-0.3 round of M11.5 (50 and 51), so **M11.5 stops**.
- Both critics were stopped by the account's 5-hour limit and resumed after its reset.

**Why:** critic a preferred round 51's lantern-lit grass ("olive and straw with a softer falloff" against round 49's "neon yellow-green", ref02) and its denser cover; critic b preferred round 49's, though it also found round 51's bank "more grass tufts in place of the flat stamped leaves". Both still see "one tuft repeated at even spacing on a flat, bare, matte ground" with no moss cushions, litter or wet sheen: the variety in height and lean does not break the read of a single clump model. A fix needs different plant models and ground (a continuous mat, moss volume, litter), not more placement variety.

**Decision (shipping):** the wind and the bank variety stay on. The user asked for both ("Do all including the wind", and confirmed "The wind is fine" on the phone); the critics judge stills and cannot see motion, and on the stills the banks round 51 ships scored the same as round 49 (−0.02). Round 52 (lit drizzle) is therefore judged against round 51, the shipping banks.

## Round 52: drizzle in the lantern's light (M11.4)

**What changed** (built on round 51, judged against it): falling drops lit by the lantern within about 40 cm of it (box 0.8 × 0.6 m, about 1,200 drops a second), soft streaks of several sizes, short (1/70 s), kept out of the water's mirror.

**Panel** (vs `captures/round-51`, order flipped)

| Critic | Round 52 (new) | Round 51 | Difference | Rain, new vs old |
|---|---|---|---|---|
| a (new = X) | 4.88 | 5.47 | −0.59 | 3.5 vs 3.0 |
| b (new = Y) | 4.78 | 5.38 | −0.59 | 4.0 vs 4.5 |

- **Gain −0.59**, spread 0.00: both lost half a point or more in every shot. Rejected; the drizzle is off by default (`?rainlit=1` on).

**Why:** both read the streaks as a particle effect: "the same length, thickness and brightness, perfectly parallel, sharp at both ends, evenly spaced like pins"; "rain that exists only in a bubble around the lantern", ending at a hard edge; streaks "cutting across the paper and the 心 character", on the brightest object in the frame. Both point instead to the water: "dense, overlapping rings with splash crowns" (ref05) and a rain-roughened, speckled surface (ref01). As in round 18, rain recorded by a camera at dusk reads through the water and the wet surfaces, not through streaks in the air.

## Round 53: the shipping candidate

All shipping defaults: round 49's water, air and lantern; round 51's banks with wind; no wet film; no drizzle; and the lantern's small standing lean (3° and 2°), which every phone build since m11a has had but no capture had judged. Judged against round 51; if it holds, these captures are the final ones.

**Panel** (vs `captures/round-51`, order flipped)

| Critic | Round 53 (new) | Round 51 | Difference | Lantern and fireflies, new vs old |
|---|---|---|---|---|
| a (new = X) | 5.75 | 5.75 | +0.00 | 4.5 vs 4.5 |
| b (new = Y) | 5.34 | 5.34 | +0.00 | 5 vs 5 |

- **Gain +0.00**, spread 0.00: both critics found no systematic difference ("a tie; any preference would be noise"). The 3° lean is invisible at this distance. **These are the final captures** (`captures/final`), absolute 5.55 (inner 5.25, cover 5.84), lowest shot 4.75.
- Both name the lantern as the biggest remaining tell: "an evenly glowing, perfectly clean box with no bright core near the flame and no glow in the wet air".

## M11 summary

| Round | Change | Gain | Kept |
|---|---|---|---|
| 40 | baseline (M10 final, phone-resolution captures) | – | about 4.2 |
| 41 | lower camera, phone lens, lantern ×1.5 | +0.78 | yes |
| 43 | corridor, tray shade, real characters, dimmer paper | +1.45 | yes |
| 44 | glitter path | +0.06 | yes |
| 45, 47 | wet film v1, v2 | −0.08, −0.08 | no (off) |
| 46 | water v2 | +0.00 | no |
| 48 | air v1, fireflies 2 cm, rock cracks | +0.31 | yes |
| 49 | air v2 | +0.09 | yes |
| 50 | banks v1 (wind, seven clumps) | −0.08 | shipped (user request) |
| 51 | banks v2 | −0.02 | shipped (user request) |
| 52 | drizzle in the lantern's light | −0.59 | no (off) |
| 53 | shipping candidate (lean) | +0.00 | final |

Final panel absolute about 5.5 (cover 5.8), from about 4.2 at the same capture settings.

# M12: the five next steps

## Round 54: lantern paper v3 (M12.1)

**What changed** (built on round 53): the paper's light falls off with distance from the flame (a hot core just above the base, a third as bright at the top corners), cream at the core and amber where dim; washi formation and fibres; soft shadows of corner sticks and a folded top cuff; ink greyer and soaked into the fibres; a small halation glow over the paper.

**Panel** (vs `captures/round-53`, order flipped)

| Critic | Round 54 (new) | Round 53 | Difference | Lantern and fireflies, new vs old |
|---|---|---|---|---|
| a (new = X) | 4.41 | 4.66 | −0.25 | 4 vs 4.5 |
| b (new = Y) | 5.84 | 6.06 | −0.22 | 4.5 vs 5 |

- **Gain −0.23**, spread 0.03: **rejected** (`?paper3=1` keeps it for tests).
- **Why:** both read the new paper as "peach or salmon", a pastel tint, where real candle-lit washi exposed for dusk washes to near-white with the warmth at the base (ref02). Both found the greyer ink "faint, orange-brown ... a glowing decal"; ink on a backlit lantern is the darkest thing on it. Critic b liked the darker corner seams and the gradient ("the one place where it beats" round 53). Neither noticed the halation.
- **Note:** both critics flagged the `device/` screenshots (test build 17, M1-era greybox) as not matching either build; critic a scored every inner shot 3 from them, so its inner difference is zero. The same screenshots are in both sets, so the paired difference still holds.
- **Next (round 56, paper v3b):** round 53's near-white paper and dark ink, keeping the seams, the frame shadows and a gentler gradient from a hot, clipping core.

## Round 55: soft candle light (M12.2)

**What changed** (built on round 53, `?softlight=1`): the lantern's light 0.55 times as strong, reaching 1.1 m instead of 0.65 m, from a larger emitter (7.5 cm) with wider penumbrae.

**Panel** (vs `captures/round-53`, order flipped)

| Critic | Round 55 (new) | Round 53 | Difference | Lighting and atmosphere, new vs old |
|---|---|---|---|---|
| a (new = X) | 5.38 | 5.69 | −0.31 | 5 vs 5.5 |
| b (new = Y) | 6.12 | 6.00 | +0.12 | 5 vs 4.5 |

- **Gain −0.09**, spread 0.44: **rejected** (`?softlight=1` keeps it for tests).
- **Why, and the split:** critic a found the longer reach lit the far bank in "a long warm stripe" 400 px from the lantern, like an extra fill light, and the reflection under the lantern a "dull orange smear" next to round 53's brighter glints. Critic b preferred the same reach: light "fades smoothly" across the bank where round 53's pool "ends in a visible curved edge on the grass", and the near bank is no longer black beside the lantern. Both still want a halo in wet air and shadows from the grass.
- **Protocol slip, corrected:** the round 54 and 55 packets wrongly included `captures/device/`. Its README says the device shots are left out of paired panels: they show test build 17 from M1, not either build. Critic b scored every inner shot 3 from them, but also gave capture-only inner scores in brackets, which are the ones used above (with the raw JSON the gain is −0.16). Critic a in round 54 gave no capture-only scores; round 54 lost on both critics' cover screens anyway, so its verdict stands. From round 56 the paired packets leave `device/` out again.
- **Next:** round 56 is paper v3b; round 57 is soft light v2, splitting the difference: reach 0.85 m, so the pool still fades without an edge but stops short of the far bank.

## Round 56: lantern paper v3b (M12.1, second attempt)

**What changed** (built on round 53, `?paper3=1&halation=1`): cream paper that turns near-white only in the hot zone low in the box, the warm tone kept to the base band, ink as dark as before v3, the corner-stick and cuff shadows, and the small halation glow.

**Panel** (vs `captures/round-53`, order flipped; packets without `device/`)

| Critic | Round 56 (new) | Round 53 | Difference | Lantern and fireflies, new vs old |
|---|---|---|---|---|
| a (new = X) | 5.19 | 5.69 | −0.50 | 5 vs 5.5 |
| b (new = Y) | 4.84 | 5.09 | −0.25 | 4.5 vs 5 |

- **Gain −0.38**, spread 0.25: **rejected**.
- **Why:** both critics named the halation first: "a soft orange-pink haze ... a bloom filter laid over the image", lifting the blacks over the dark water. Real paper lanterns in their photos (ref10, ref02) keep a crisp outline with the dark right up to the edge. Both found the whiter paper flatter, with the ink "washed out by the glow"; critic b preferred round 53's deeper amber with its visible light-to-dark variation. Both said the warmth leaked over the whole frame.
- **M12.1 stops here** (two rounds in a row under +0.3): the paper stays as in round 53. Paper v3 and the halation remain switchable (`?paper3=1`, `?halation=1`) but off.
- **For the light (M12.2):** critic b put the candle's reach second among the giveaways: "a strong, hard-edged warm pool onto banks a metre away ... a real candle would do the opposite: a bright streak on the water and almost nothing on the far bank." Critic a: "the golden patch on the right bank stops at a fairly defined edge instead of fading out."

## Round 57: soft light v2 (M12.2, second attempt)

**What changed** (built on round 53, `?softlight=1&lint=0.15`): the lantern's light falls off as d^-3 (the engine's falloff exponent) under a 0.75 m window instead of d^-2 under 0.65 m. It is matched to the old light 15 cm from the lantern, half as strong at 30 cm, a third at 40 cm, and fades out by 0.7 m with no edge. The emitter is 7.5 cm with wider penumbrae, as in v1.

**Panel** (vs `captures/round-53`, order flipped; packets without `device/`)

| Critic | Round 57 (new) | Round 53 | Difference | Lighting and atmosphere, new vs old |
|---|---|---|---|---|
| a (new = X) | 5.00 | 5.41 | −0.41 | 4.5 vs 5 |
| b (new = Y) | 5.81 | 5.38 | +0.44 | 5.5 vs 5 |

- **Gain +0.02**, spread 0.84: **kept** (gain > 0), but it is a tie in all but name.
- **Where they agree on the facts:** the new light leaves weaker, less saturated pools on the banks, and the reflection under the lantern is a softer smear where round 53 broke it into bright glints.
- **Where they split on taste:** critic b took the dimmer pools ("Y still has these pools ... but they are dimmer and less saturated, so they are less obvious") and the calmer water. Critic a took round 53's warm grass edges ("X leaves the banks almost unlit, which looks more like light added on top of the image") and its glints.
- **M12.2 stops here** (rounds 55 and 57 both under +0.3). Soft light v2 is the default from now on.
- **Still named by both:** no halo or scattering in the wet air, an unclipped lantern, the banks, and weak rain on the water (next: round 58).

## Round 58: rain carried by the water (M12.3)

**What changed** (built on round 57, `?rain2=1`): rain rings 2.2 times as dense, plus two more layers of mid-size rings; crowns drawn as thin rings that stand for 0.03 s; streaky ripples in the wakes behind rocks.

**Panel** (vs `captures/round-57`, order flipped; packets without `device/`)

| Critic | Round 58 (new) | Round 57 | Difference | Water, new vs old |
|---|---|---|---|---|
| a (new = X) | 4.81 | 5.69 | −0.88 | 4.5 vs 6 |
| b (new = Y) | 4.88 | 5.31 | −0.43 | 4.5 vs 5 |

- **Gain −0.65**, spread 0.45: **rejected**.
- **Why:** both read the dense, same-sized rings as a stamped graphic: "a polka-dot grid", "bokeh or soap bubbles", "a stamped sprite layer". Round the lantern the lit crowns became "glowing orange disc dots ... particles lying on the water". The wake ripples turned the sky reflection into "frosted, speckled ... ground glass or wet concrete". Both described the same target: light rain seen from this distance is "a fine, even stipple" that softens the reflection, where "you cannot pick out individual rings". Critic a preferred round 57's "glassy" water with its coherent reflections.
- **Next (round 59, rain v2):** none of v1's additions. Only the existing fine pocking layers (1–4 cm cells) get denser (×1.8) and a little stronger (×1.35), and their glints are scaled down by the density so the number of lit dots stays the same.

## Round 59: rain v2, fine pocking (M12.3, second attempt)

**What changed** (built on round 57, `?rain2=1` on the new shader): only the fine pocking layers (1–4 cm cells) are denser (×1.8) and a little stronger (×1.35); their glints are scaled by 1/density, so no more lit dots. Round 58's extra ring layers, crown rings and wakes are gone.

**Panel** (vs `captures/round-57`, order flipped; packets without `device/`)

| Critic | Round 59 (new) | Round 57 | Difference | Water, new vs old |
|---|---|---|---|---|
| a (new = X) | 5.31 | 5.41 | −0.09 | 5.0 vs 5.3 |
| b (new = Y) | 5.81 | 5.81 | +0.00 | 5.5 vs 5.5 |

- **Gain −0.05**, spread 0.09: **rejected**.
- **Why:** both found the builds nearly identical (mean colour within 0.2 levels). Critic b scored them equal. Critic a saw the denser pocking break the bright upstream reflection into "small dark pits and stipples that look like a noise texture" and preferred round 57's "fewer, larger, clearer concentric ring arcs". Fine pocking alone does not read at phone resolution.
- **M12.3 stops here** (rounds 58 and 59 both under +0.3); the rain stays as in round 57 (`?rain2=1` keeps v2 for tests).
- **What both critics now name first for the water:** the lantern makes "a soft, dim blob" on the water instead of "a broken column of sharp, near-clipped orange glints" (ref01), and the sky reflection has no sharp glints. That is the reflection model, not the rain, and it is outside the five M12 steps.

## Round 60: puddles and pools on level stone (M12.4)

**What changed** (built on round 57, `?puddles=1`): still puddles in level hollows of the banks that mirror the sky, each with a darker soaked rim, and small pools on level stone tops; a sky sheen on the wet far banks.

**Panel** (vs `captures/round-57`, order flipped; packets without `device/`)

| Critic | Round 60 (new) | Round 57 | Difference | Wetness, new vs old |
|---|---|---|---|---|
| a (new = X) | 5.75 | 5.56 | +0.19 | 5 vs 3.5 |
| b (new = Y) | 5.81 | 5.41 | +0.41 | 5 vs 3.5 |

- **Gain +0.30** (+0.297 unrounded), spread 0.22: **kept**. This is the first M12 change both critics preferred. Puddles are on by default from now on.
- **Why:** both critics: "the far banks reflect the sky"; "pooled water on ground is the strongest single 'it's raining' cue"; darker soaked banks where round 57's "look like dry turf beside a stream that is being rained on".
- **What they still see:** the sheen comes in "broad blobs with clean edges", sometimes "like frost or plastic film"; the puddles are "flat pale cut-outs" without rain rings that reflect none of the plants over them. And both name the same missing thing: "no small, sharp highlights or droplets on blades, leaves and stone edges", and "nothing wet catches the lantern's light".
- **Stop rule:** +0.297 is under +0.3, so this is one slow round; M12.4 gets one more attempt (round 62, after the banks in round 61).

## Round 61: new bank content (M12.5)

**What changed** (built on round 60, `?banks3=1`): scanned Poly Haven grass clumps (two sets) replace a share of the procedural tufts in patches; broad-leaved weeds and nettles near the water; moss cushions with relief, shaded like the stones' moss caps; fallen leaves on the ground.

**Panel** (vs `captures/round-60`, order flipped; packets without `device/`)

| Critic | Round 61 (new) | Round 60 | Difference | Plants, new vs old |
|---|---|---|---|---|
| a (new = X) | 5.50 | 5.50 | +0.00 | 4.5 vs 4.0 |
| b (new = Y) | 5.91 | 5.78 | +0.12 | 5.0 vs 4.5 |

- **Gain +0.06**, spread 0.12: **kept**. Both critics scored the plants higher (+0.5 each). The new banks are on by default from now on.
- **What they liked:** raised moss mounds that "break up the flat, even bank"; dead leaves and dry seed heads ("the lit seed heads beside the lantern in shot 7 are the best plant detail in either build"); a mix of broad-leaved weeds and thin dry stems in place of one species.
- **What cost it:** both singled out "tall stalks with dark paddle-shaped heads" (the nettles): "thin, single stems with one flat, twisted leaf card on top", "cut-out flags" standing alone against the bright water beside the lantern, about −0.5 on four covers. In shot 5 the moss cushions became "flat round pads, like stepping stones or stamps", in the bank's own clover texture rather than fine bright moss. The fallen leaves are all one size and evenly spread.
- **Stop rule:** one slow round; M12.5 gets one more attempt (round 63): no lone nettles (only in dense groups, shorter), irregular moss cushions in the moss colour, leaves of mixed size in drifts.

## Round 62: wet v2 (M12.4, second attempt)

**What changed** (built on round 61, `?wet2=1`): rain beads (2–3 mm, on the ground within 0.75 m of the lantern and on bare stone tops within 0.55 m) now sit in the base layer, not in the clear-coat film, which has been off since round 47 so the beads never showed. Each bead also carries the lantern's own glint as an emissive point where its mirror direction meets the paper: the engine's highlight is spread wide by the lantern's 11 cm emitter radius, so no surface could show a sharp one. Rain rings in the puddles.

**Panel** (vs `captures/round-61`, order flipped; packets without `device/`)

| Critic | Round 62 (new) | Round 61 | Difference | Wetness, new vs old |
|---|---|---|---|---|
| a (new = X) | 5.56 | 5.56 | +0.00 | 4.5 vs 4.5 |
| b (new = Y) | 5.75 | 5.66 | +0.09 | 5.0 vs 4.5 |

- **Gain +0.05**, spread 0.09: **kept** (gain > 0), on by default.
- **Why so small:** critic a measured glint density on the banks equal to within ±0.5 per thousand pixels: "whatever changed between the two builds does not show up at this resolution". Critic b found them: "about 35% more strong point highlights in the lit bank region of shots 2 and 6", "small specular points on the moss and rock faces in the lantern's light", but "evenly scattered, single-pixel and random, so up close they look a little like dust rather than droplets".
- **M12.4 stops here** (rounds 60 and 62 both under +0.3).
- **What both still ask for:** wet rock and moss "near-black and slick", with a grey-blue sky sheen on every upward face and small white edge highlights (ref04, ref01), in place of the broad milky sheen.
- **Process note:** the container restarted during this capture. 8 of the 16 shots had been saved; the other 8 were captured again from the same build and merged, so `report.txt` has only those 8 lines.

## Round 63: banks v2 (M12.5, second attempt)

**What changed** (built on round 62, `?banks4=1`): nettles only in dense stands of 5–8 shorter stems, never alone; moss cushions as several merged, irregular lobes in a finer, yellow-green moss shade, brighter on top; fallen leaves of mixed sizes gathered in drifts.

**Panel** (vs `captures/round-62`, order flipped; packets without `device/`)

| Critic | Round 63 (new) | Round 62 | Difference | Plants, new vs old |
|---|---|---|---|---|
| a (new = X) | 5.44 | 5.56 | −0.12 | 4.0 vs 4.5 |
| b (new = Y) | 5.47 | 5.19 | +0.28 | 4.5 vs 4.0 |

- **Gain +0.08**, spread 0.41: **kept** (gain > 0), on by default.
- **Both critics saw the same one difference** (lighting, water, lantern, grass and exposure match to within 0.4/255) and disagreed on it. The new moss is smooth olive cushions with readable form; the old one was a blue-grey, high-contrast grain. Critic b: the new cushions are "rounded, olive-green, velvety mounds" where the old "reads as gravel or noisy lichen crust"; the moss lit by the lantern takes "a smooth warm gradient" in place of "orange-tinted speckle" (ref02, ref08). Critic a: the new moss is "felt, plush or clay", while the old grain is "less obviously game moss" at phone size, though its colour is wrong ("real moss stays green even in poor light", ref04). Neither commented on the nettle stands or the leaf drifts.
- **M12.5 stops here** (rounds 61 and 63 both under +0.3). All five M12 steps are done.
- **What both name as the biggest remaining plant giveaway:** the procedural grass, "identical, opaque, dark-bladed clumps scattered evenly over bare ground" on a clover-like ground texture, instead of a "dense, layered, mixed growth with dead material" (ref03, ref04). The moss both want is green with a fibrous, directional grain and fuzzy edges (ref08, ref10): the new shape and colour with the old grain.
- **Top giveaways overall:** the water as "a smeared, painted mirror" with soft rain rings, no wakes and no glints in the lantern's reflection (critic b: +1.0 to +1.5 if fixed); the clean emissive lantern with no halo in damp air; the grass; rocks that look dry in the rain; an image too clean for a dusk phone shot.

## Round 64: M13 phone fixes

**What changed** (on round 63; all from the user's phone screenshots of the M12 release): the lantern parts the plants with a smooth per-tuft push (no torn grass cards); nettles, sorrel and rosettes simplified (about 4.9 M fewer triangles over the course); bead glints that dim with distance from the lantern (d^-3), fewer and larger beads, on stones only along the rims; puddles near the lantern mirror the lantern itself in place of the engine's broad pale highlight.

**Panel** (vs `captures/round-63`, order flipped; packets without `device/`)

| Critic | Round 64 (new) | Round 63 | Difference | Wetness, new vs old |
|---|---|---|---|---|
| a (new = X) | 5.38 | 5.47 | −0.09 | 4.0 vs 4.5 |
| b (new = Y) | 5.38 | 5.38 | +0.00 | 3.5 vs 3.5 |

- **Gain −0.05**, spread 0.09: a tie within the critics' noise. **Kept** as phone fixes the user asked for (decision in PLAN.md).
- **The simplified plants are invisible:** critic b found the builds identical outside the water ("after blurring out fine detail, the difference is about 0.2 out of 255"), and critic a saw no plant difference either.
- **What cost the 0.05:** critic a counted 1.5–2 times as many pinpoint glints on dark ground in round 63 ("the right kind of cue ... but sparse, evenly scattered and barely above noise, so they help only a little"). That is the far glints this round dims on purpose: on the phone they read as orange dust round the lantern.
- **What both still name first:** the lantern's reflection, "a dim brown-orange smear" with "no bright reflection column ... broken by ripples" (ref01, ref02); stones and banks that look dry.

## Round 65: the lantern's reflection as glints (M13.4)

**What changed** (on round 64, `?glints=1`): short-lived water facets tilted at random about the ripple slope (spread 0.17), each drawing the lantern's box when its reflected ray meets it, as staggered dashes 1–3 cm wide; the smooth mirror image kept at 30 % beneath.

**Panel** (vs `captures/round-64`, order flipped; packets without `device/`)

| Critic | Round 65 (new) | Round 64 | Difference | Water, new vs old |
|---|---|---|---|---|
| a (new = X) | 4.56 | 5.12 | −0.56 | 4.5 vs 5.5 |
| b (new = Y) | 4.97 | 4.94 | +0.03 | 5.0 vs 4.5 |

- **Gain −0.27**, spread 0.59: **rejected**; glints stay off.
- **What both saw:** the right idea in the wrong form. Critic b: under the lantern "a broken column" is "more photographic" than round 64's "dim amber smear ... which reads as a light decal". But the glints are "round, all the same size and evenly spaced" ("a particle system"), a "regular lattice" under the lantern in shot 3, and they "spray in a wide fan ... over dark water and onto the rocks, like sparks". Critic a counted 2–20 times as many isolated bright points below the lantern and called them "a particle effect, or fireflies sitting on the water"; a light at water level seen from above "should reflect only in a short, compressed, broken streak directly below it" (ref02, ref11).
- **What they ask for:** "horizontal, squiggly dashes that follow ripple crests and stay inside the light's reflection path", "joined to the lantern base", "a short, ripple-broken streak right under the box with a few elongated glints".
- **Stop rule:** one slow round; one more attempt (round 66): streaks from a continuous, stretched high-frequency ripple field instead of cells, a narrower spread, and the coherent image kept stronger.

## Round 66: the reflection broken by ripples (M13.4, second attempt)

**What changed** (on round 64, `?glints=1`, v5c): no cells. A continuous ripple field, stretched across the view (3.6 × 11 and 6.2 × 19 per metre, drifting), tilts each point of the water, four times more along the view than across it. The lantern's box is mirrored wherever the tilted ray meets it, so the column breaks into horizontal bands with wavy edges and trails fragments toward the camera, while staying the lantern's width. The smooth image is kept at 25 % beneath it.

**Panel** (vs `captures/round-64`, order flipped; packets without `device/`)

| Critic | Round 66 (new) | Round 64 | Difference | Water, new vs old |
|---|---|---|---|---|
| a (new = X) | 5.53 | 5.53 | +0.00 | 5 vs 5 |
| b (new = Y) | 5.45 | 5.30 | +0.16 | 5.75 vs 5.5 |

- **Gain +0.08**, spread 0.16: **kept**; the glints are on by default (`?glints=0`: round 64).
- **What they saw:** critic b found the one consistent difference in all 16 pairs: round 64's "dim, murky blob ... darker than the water beside it" against round 66's "brighter warm column the width of the lantern, running straight down from its base", "closer to [ref11], but still too soft and too short". Critic a measured the builds as the same within noise and gave a marginal tiebreak to round 64's slightly warmer patch under the lantern.
- **What both still want from the water:** flow (current lines, wakes behind rocks), denser rain dimpling instead of stamped rings, crisp crest highlights, and a longer reflection with glints running toward the camera (ref02, ref11).
- **Stop rule:** rounds 65 (−0.27) and 66 (+0.08) are both under +0.3, so M13.4 stops. M13 is done.

## Round 67: the lantern in the water (M14.1)

**What changed** (on round 66, `?lwake=1`): the lantern rides 8 mm deep (its tray sat exactly at the surface, so each bob lifted it clear: the "hovering" the user saw on the phone); capillary rings shed as it bobs and as it moves through the water (computed from its velocity relative to the current), a bow swell and stern dip, and a meniscus round the tray.

**Panel** (vs `captures/round-66`, order flipped; packets without `device/`)

| Critic | Round 67 (new) | Round 66 | Difference | Water, new vs old |
|---|---|---|---|---|
| a (new = X) | 5.22 | 5.47 | −0.25 | 4.5 vs 5.0 |
| b (new = Y) | 5.31 | 5.00 | +0.31 | 5.0 vs 4.5 |

- **Gain +0.03**, spread 0.56: **kept**; on by default (`?lwake=0`: round 66). It is also the user's own ask.
- **What they saw:** critic b: "a floating object always disturbs the surface" (ref02, ref11); round 66's lantern "sits on undisturbed mirror water, which makes it look pasted in", and round 67's sits lower, "less like a stand under a box sitting on a mirror". Critic a read the same rings as "a centred target", "a game effect". Both: the rings are "perfect circles centred on the lantern".
- **Stop rule:** one slow round; one more attempt (round 68): broken, uneven rings (arcs of varying strength, a wobbling radius), fainter bobbing rings.

## Round 68: the lantern's rings broken up (M14.1 v2)

**What changed** (on round 67, `?lwv2=1`): each ring breaks into arcs of uneven strength and its radius wobbles (fixed at its birth, so it keeps its shape as it spreads); the bobbing rings are fainter (0.25 mm, was 0.4 mm).

**Panel** (vs `captures/round-67`, order flipped; packets without `device/`)

| Critic | Round 68 (new) | Round 67 | Difference | Water, new vs old |
|---|---|---|---|---|
| a (new = X) | 5.50 | 5.58 | −0.08 | 5.5 vs 5.75 |
| b (new = Y) | 5.41 | 5.22 | +0.19 | 5.5 vs 5.0 |

- **Gain +0.05**, spread 0.27: **kept**; on by default (`?lwv2=0`: round 67).
- **What they saw:** critic b: round 67 "keeps drawing clean concentric rings centred on the lantern, like a target ... a ripple-emitter effect"; round 68's water by the lantern "carries ordinary flow ripples instead". Critic a liked round 67's rings ("the lantern looks like it is in the water rather than on it"), but found them "too even and too perfectly circular".
- **Both, on the stream:** "rings around rocks where there should be downstream wakes", "no flow direction" (the next step).
- **Stop rule:** rounds 67 (+0.03) and 68 (+0.05) are both under +0.3, so M14.1 stops.

## Round 69: moving water (M14.2)

**What changed** (on round 68, `?flow2=1`): rough and smooth bands drifting with the current (`seam` 1.4), and a V wake (a 30° arm with a train of crests behind it) behind each of the six stream rocks nearest the lantern.

**Panel** (vs `captures/round-68`, order flipped; packets without `device/`)

| Critic | Round 69 (new) | Round 68 | Difference |
|---|---|---|---|
| a (new = X) | 5.81 | 5.81 | +0.00 |
| b (new = Y) | 4.69 | 4.91 | −0.22 |

- **Gain −0.11**, spread 0.22: **rejected**; `flow2` stays off.
- **What they saw:** critic b found round 69's rock wakes "5–8 even, nearly perfect circles ... a stamped decal", and the "curl-noise-like whorls" in the sky reflection stronger. Critic a called it a tie, but also read the new arcs as "crisper concentric rings around the two stones", where "real flow around stones makes V-shaped wakes and boils, not neat circles" (ref03, ref10).
- **Both, still:** "the water is a warped mirror"; critic b, new: at this steep view the water should be mostly see-through to the bed, not "a bright, opaque sky mirror".
- **Stop rule:** one slow round; one more attempt (round 70): the crests behind the rocks become a torn trail of streaks running with the current (`wakev3=1`).

## Round 70: moving water, wakes as streaks (M14.2 v3)

**What changed** (on round 68, `?flow2=1&wakev3=1`): round 69's current seams, but the crests behind each rock become a torn trail of streaks running with the current. The trail follows the current's heading past the rock, averaged on a ring round it: the local direction bends round the stone and curled the first v3 preview into rings.

**Panel** (vs `captures/round-68`, order flipped; packets without `device/`)

| Critic | Round 70 (new) | Round 68 | Difference | Water, new vs old |
|---|---|---|---|---|
| a (new = X) | 5.50 | 5.81 | −0.31 | 5.0 vs 5.5 |
| b (new = Y) | 5.75 | 5.44 | +0.31 | 6.0 vs 5.5 |

- **Gain +0.00**, spread 0.62: **rejected** (a gain must be above zero); `flow2` stays off.
- **What they saw:** both saw the same change and judged it opposite ways. Critic b: the fine chop "following the current" in the riffles beats round 68's "gel or liquid chrome", and it breaks reflection edges into jagged cells "exactly" as in ref11. Critic a: the same chop is "one even pattern of short parallel strokes ... like a tiled texture", which "cuts reflections into horizontal streaks", though "putting a riffle downstream of the rock bars is physically correct".
- **Both, on round 68:** the rings round the two upstream rocks in shot 4 (from the base ripples bending round the stones), which neither v2 nor v3 removed.
- **Stop rule:** rounds 69 (−0.11) and 70 (+0.00) are both under +0.3, so M14.2 stops. Next: wet rocks (round 71, `wet3=1`).

## Round 71: wet rocks (M14.3)

**What changed** (on round 68, `?wet3=1`): a soaked band a few centimetres above the waterline, a sky gloss on the water film where stone turns away from the camera (Fresnel, broken by the grain), and small sharp sky points on the rims.

**Panel** (vs `captures/round-68`, order flipped; packets without `device/`)

| Critic | Round 71 (new) | Round 68 | Difference |
|---|---|---|---|
| a (new = X) | 5.38 | 5.38 | +0.00 |
| b (new = Y) | 5.75 | 5.75 | +0.00 |

- **Gain +0.00**: **rejected**. Both critics scored every shot identically and found the two sets "the same build", differing only in animation phase; both still list "matte, dry-looking rocks" as a giveaway. The effect was too faint to survive the critics' image size: at this steep view the Fresnel term is 2–4 %.
- **Stop rule:** one slow round; one more attempt (round 72, `wet3=2`): the whole stone soaked darker and richer, a faint sky gloss even facing the camera, brighter rim points.

## Round 72: wet rocks, stronger (M14.3 v2)

**What changed** (on round 68, `?wet3=2`): round 71's wet stone, plus the whole stone soaked darker and more saturated, a sky gloss on the film even where it faces the camera, and rim points 3.4× brighter.

**Panel** (vs `captures/round-68`, order flipped; packets without `device/`)

| Critic | Round 72 (new) | Round 68 | Difference |
|---|---|---|---|
| a (new = X) | 4.50 | 5.62 | −1.12 |
| b (new = Y) | 4.81 | 5.50 | −0.69 |

- **Gain −0.91**, spread 0.44: **rejected**; `wet3` stays 0.
- **What they saw:** both, in nearly the same words: the rocks have "hard-edged, blown-white patches ... like crumpled foil or chrome" (shots 2, 3, 5–8), where "real wet stone at dusk has a soft, graded sheen ... it never breaks into scattered white flakes". The gloss also lit the clover pattern on the bank mounds into "pale, flat leaf prints ... like decals", and washed the moss off the boulder tops ("bare grey stone"). Critic a: "a soft version of X's sheen on Y's materials would beat both".
- **Stop rule:** rounds 71 (+0.00) and 72 (−0.91) are both under +0.3, so M14.3 stops. The rocks stay as in round 68. Next: the candle (round 73, `candle=1`).

## Round 73: the candle (M14.4)

**What changed** (on round 68, `?candle=1`): the paper's light falls off steeply up the box (a quarter at the rim) from a larger hot spot low in it, which sways a little with the flame.

**Panel** (vs `captures/round-68`, order flipped; packets without `device/`)

| Critic | Round 73 (new) | Round 68 | Difference |
|---|---|---|---|
| a (new = X) | 5.59 | 5.76 | −0.17 |
| b (new = Y) | 5.59 | 5.41 | +0.19 |

- **Gain +0.01**, spread 0.36: **kept**; on by default (`?candle=0`: round 68).
- **What they saw:** the same change, judged both ways. Critic b: the face "partly blows out, the way a real exposure would" (pixels above 230: 8 → 170 in inner 1), with "a camera's halo in damp air" that warms the lit pebbles; round 68's lantern "looks pasted onto a flat scene". Critic a: the "wider, warmer halo" reads as bloom (10–25 levels brighter 60–140 px out), where "a small candle lantern seen without fog barely glows"; it liked the whiter core.
- **Both, still:** "no hot spot from a flame inside", "the same brightness all over each face".
- **Stop rule:** one slow round; one more attempt (round 74, `candle=2`): a smaller, hotter flame spot that clips, over dimmer paper, so the box gives off no more light in all.

## Round 74: the candle, a smaller hotter flame (M14.4 v2)

**What changed** (on round 73, `?candle=2`): a smaller flame spot that clips, over paper dimmed toward the rim, so the box gives off no more light in all than round 73's.

**Panel** (vs `captures/round-73`, order flipped; packets without `device/`)

| Critic | Round 74 (new) | Round 73 | Difference | Water, new vs old |
|---|---|---|---|---|
| a (new = X) | 5.28 | 5.59 | −0.31 | 4.5 vs 5.0 |
| b (new = Y) | 5.72 | 5.73 | −0.02 | 5.5 vs 5.5 |

- **Gain −0.16**, spread 0.30: **rejected**; the candle stays as round 73 (`candle` 1).
- **What they saw:** both preferred round 73's brighter paper. Critic a: round 74's lantern is "a dim box with a hot top opening" with "hard edges against black water ... pasted in", where round 73's veiling glow is what "real night photos always show"; its warmer light on the nearby water blends into the reflections. Critic b: round 73's paper "clips towards cream-white with a warm fringe", as a dusk exposure would; round 74's is "a smaller, darker amber box ... tone-mapped".
- **Stop rule:** rounds 73 (+0.01) and 74 (−0.16) are both under +0.3, so M14.4 stops. Next: rain rings (round 75, `rain3=1`).

## Round 75: rain rings of varied size and age (M14.5)

**What changed** (on round 73, `?rain3=1`): drops from drizzle to large (many small, few big, the big ones stronger), each ring dying out at its own radius, and a second fainter ring inside the bigger ones.

**Panel** (vs `captures/round-73`, order flipped; packets without `device/`)

| Critic | Round 75 (new) | Round 73 | Difference | Water, new vs old |
|---|---|---|---|---|
| a (new = X) | 5.53 | 5.61 | −0.08 | 5.75 vs 6.0 |
| b (new = Y) | 5.44 | 5.44 | +0.00 | 5.5 vs 5.5 |

- **Gain −0.04**, spread 0.08: **rejected**; `rain3` stays 0.
- **What they saw:** critic b could not tell the two apart ("a different ripple field of the same quality"). Critic a preferred round 73: its bright water breaks into "finer, irregular chop with small rain pits" and shows "more visible impact rings inside the dark tree reflections"; round 75's water there "more glassy". The size spread moved strength into fewer, bigger rings and left the dark water emptier.
- **Stop rule:** one slow round; one more attempt (round 76, `rain3=2`): mostly small drops at full strength, a third more of them, the odd big one.

## Round 76: rain rings, mostly small (M14.5 v2)

**What changed** (on round 73, `?rain3=2`): a third more drops, mostly small at full strength, the odd big one; small rings die early.

**Panel** (vs `captures/round-73`, order flipped; packets without `device/`)

| Critic | Round 76 (new) | Round 73 | Difference | Water, new vs old |
|---|---|---|---|---|
| a (new = X) | 5.25 | 5.56 | −0.31 | 5.0 vs 5.5 |
| b (new = Y) | 5.66 | 5.50 | +0.16 | 5.5 vs 5.0 |

- **Gain −0.08**, spread 0.47: **rejected**; `rain3` stays 0.
- **What they saw:** opposite readings of the same water. Critic b: round 76's far water breaks "into finer, irregular facets" and its ring sets are "broken up by chop", where round 73's are "stamped decals". Critic a: round 76's far water is "covered in fine stipple, like grain or noise" (3–12 % more energy at the finest scale), and its rings "smeared into a milky sheen".
- **Stop rule:** rounds 75 (−0.04) and 76 (−0.08) are both under +0.3, so M14.5 stops. Next: the grass mat (round 77, `thatch=1`).

## Round 77: a denser grass mat with dead stems (M14.6)

**What changed** (on round 73, `?thatch=1`): a low mat of short, leaning, part-dead tufts (16 blades, 60 % dead) on a fine grid over the banks, filling the ground between the clumps: 10,949 more tufts, about 1.05 M triangles.

**Panel** (vs `captures/round-73`, order flipped; packets without `device/`)

| Critic | Round 77 (new) | Round 73 | Difference |
|---|---|---|---|
| a (new = X) | 5.53 | 5.64 | −0.11 |
| b (new = Y) | 6.06 | 6.00 | +0.06 |

- **Gain −0.02**, spread 0.17: **rejected**; `thatch` stays off.
- **What they saw:** neither critic saw a new grass mat; both saw the bank's tone change. The mat covers the ground between the clumps, so it also covers the puddles' sky sheen. Critic a missed that sheen ("Y's bank picks up a cool sky sheen ... X's bank stays matte and dry-looking while rain is hitting the water"). Critic b preferred the darker bank, where round 73's reads "like grey satin with a pale veil" and the water should be the brightest surface.
- **Stopped after one round** (a decision, not the rule): a second try would have to be sparser to leave the puddles clear, which makes it still less visible, and the mat costs about a million triangles on a phone already carrying the M12 banks. The bank critique ("instanced grass clumps", "decal ground cover") needs new clump shapes, not more of them.

## M14 summary

| Step | Rounds | Kept |
|---|---|---|
| 1. The lantern in the water | 67 (+0.03), 68 (+0.05) | yes: draft, rings, bow and meniscus |
| 2. Moving water | 69 (−0.11), 70 (+0.00) | no |
| 3. Wet rocks | 71 (+0.00), 72 (−0.91) | no |
| 4. The candle | 73 (+0.01), 74 (−0.16) | yes: round 73 |
| 5. Rain rings | 75 (−0.04), 76 (−0.08) | no |
| 6. Grass mat | 77 (−0.02) | no |

The final build is round 73. Every round's critics still named the same top giveaways: the lantern's reflection is a soft smear where the photos show a broken column of glints, and the banks are instanced game terrain.

## Round 78: a glitter path under the lantern (M15.1)

**What changed** (on round 73, `?sparkle=6`): sharp glints wherever a small ripple facet mirrors the lantern into the eye. Each pixel tests its own facet slope against the slope that would reflect the lantern (the half-vector), so hits are sparse and hard-edged. The facets are stretched along the view, so the glints run toward the camera.

**Panel** (vs `captures/round-73`, order flipped; packets without `device/`)

| Critic | Round 78 (new) | Round 73 | Difference | Water, new vs old |
|---|---|---|---|---|
| a (new = X) | 5.52 | 5.67 | −0.16 | 5.5 vs 6.0 |
| b (new = Y) | 5.61 | 5.38 | +0.24 | 4.8 vs 4.5 |

- **Gain +0.04**, spread 0.39: **kept**; `sparkle` now defaults to 6.
- **What they saw:** both critics saw the glints, but as a hairline: a thread about 10 % of the lantern's width running straight down from its centre, "what a point light produces in a renderer". A paper lantern is a lit panel, so its reflection should be as wide as the lantern and broken by ripples (ref02). Critic b still preferred it to round 73's unbroken warm slab.

## Round 79: see-through shallows (M15.2)

**What changed** (on round 78, `?clear=2&cleard=0.35`): less absorption. Over shallow water seen steeply, the mirror also gives way by up to 60 % and the bed is lifted by up to 80 %.

**Panel** (vs `captures/round-78`)

| Critic | Round 79 (new) | Round 78 | Difference | Water, new vs old |
|---|---|---|---|---|
| a (new = X) | 4.75 | 5.47 | −0.72 | 4.5 vs 5.5 |
| b (new = Y) | 5.56 | 5.28 | +0.28 | 5.5 vs 5.0 |

- **Gain −0.22**, spread 1.00: **rejected**.
- **What they saw:**
  - Critic b liked seeing the bed from above (ref07, ref08) and the lantern's light falling on it.
  - Both critics objected that the bed shows even under the bright sky reflection, "milky, like a double exposure", "dry gravel under cellophane".
  - Critic a: at dusk the bed should be darker than the wet bank, and the rocks lost their mirror images.
  - The common fix: show the bed only where the reflection is dark. That is what plain Fresnel does, without cutting the mirror or lifting the bed. That is v2 (round 81).

## Round 80: the glitter path as wide as the lantern (M15.1 v3)

**What changed** (on round 78, `?spw=0.05`): each pixel aims at the point of the paper nearest its flat-water reflected ray, not at the lantern's centre, so glints fill the lantern's whole mirror image. The slope window is tighter and the glints are stretched sideways into short dashes.

**Panel** (vs `captures/round-78`)

| Critic | Round 80 (new) | Round 78 | Difference | Water, new vs old |
|---|---|---|---|---|
| a (new = X) | 5.09 | 5.41 | −0.31 | 5.0 vs 5.5 |
| b (new = Y) | 5.28 | 4.97 | +0.31 | 5.0 vs 4.5 |

- **Gain +0.00**, spread 0.62: **rejected**; `spw` stays 0.
- **What they saw:**
  - Critic b measured what was intended: the same light spread over the lantern's width instead of a centred thread (21 % vs 45–58 % of the bright pixels in the central column), which it judged more photographic.
  - Critic a read the same patch as "a pixel-scale stipple ... a noisy rectangle pasted on otherwise smooth water".
  - Both called the texture speckle where ref01 shows horizontal dashes.
- **Stop rule:** rounds 78 (+0.04) and 80 (+0.00) are both under +0.3, so M15.1 stops; the glitter stays as round 78.

## Round 81: see-through shallows, absorption only (M15.2 v2)

**What changed** (on round 78, `?clear=2&crefl=0`): only less absorption (the bed path's absorption cut to 30 %). The mirror is not weakened and the bed not lifted, so Fresnel alone decides: the bed shows where the reflection is dark and stays hidden under the bright sky.

**Panel** (vs `captures/round-78`)

| Critic | Round 81 (new) | Round 78 | Difference | Water, new vs old |
|---|---|---|---|---|
| a (new = X) | 4.97 | 5.41 | −0.44 | 5.0 vs 5.5 |
| b (new = Y) | 6.12 | 5.95 | +0.17 | 5.5 vs 5.0 |

- **Gain −0.13**, spread 0.61: **rejected**.
- **What they saw:** both critics measured the same change, the water 10–20 % brighter and warmer where the lantern lights the bed, and judged it in opposite directions.
  - Critic b: "shallow stream water seen from above is see-through" (ref06, ref08); the lit pebble pool anchors the lantern.
  - Critic a: a "milky lilac veil" that greys out the foliage reflections; at dusk "a real paper lantern barely lights the water" (ref01).
- **Stop rule:** rounds 79 (−0.22) and 81 (−0.13) are both under +0.3, so M15.2 stops; the water stays as round 78. Next: grass stands (round 82, `stands=1`).

## Round 82: grass in stands (M15.3)

**What changed** (on round 78, `?stands=1`): the bank grass beyond 12 cm from the water grows in stands, not one tuft per 7 cm cell. Stand centres sit on a 30 cm jittered grid, about half of them empty. Each stand has one character (scanned clumps, dry and flattened, tall wispy grass, broad sedge, or mixed) and 2–15 tufts packed toward its middle, the tallest at the centre and the rim tufts leaning outward. Two new clump shapes: a tall wispy grass and a broad-bladed sedge. 11.3k tufts against 10.1k, with fewer blades per tuft on the new shapes.

**Panel** (vs `captures/round-78`)

| Critic | Round 82 (new) | Round 78 | Difference |
|---|---|---|---|
| a (new = X) | 5.34 | 5.41 | −0.06 |
| b (new = Y) | 5.16 | 5.09 | +0.06 |

- **Gain +0.00**, spread 0.12: **rejected**; `stands` stays 0.
- **What they saw:**
  - Critic a preferred round 78's denser cover; round 82 shows more of the "flat, repeating clover-like texture".
  - Critic b preferred round 82's ferns and moss mounds among the grass over round 78's "uniform carpet of identical grass tufts crushed to black".
  - Both put the banks' problem in the ground texture, smooth moss and dry stones.
- **Stopped after one round** (a decision, not the rule): see PLAN.md.

## M15 summary

| Step | Rounds | Kept |
|---|---|---|
| 1. Glitter path under the lantern | 78 (+0.04), 80 (+0.00) | yes: round 78 |
| 2. See-through shallows | 79 (−0.22), 81 (−0.13) | no |
| 3. Grass stands | 82 (+0.00) | no |

The final build is round 78. Every M15 critic still named the water's opaque, smeared mirror first, and listed the lantern's clean box, the tiled banks and the missing camera look (no grain, no halation, no depth of field).
