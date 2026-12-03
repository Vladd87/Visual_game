# LANTERN: final report

LANTERN is a short Flutter game for Android built around one image: a paper lantern floating down a mossy stream at dusk, in light rain, seen from a fixed camera tilted down at it (45° since M11, with a phone-like lens). Fireflies keep its flame alive, collisions dim it, and a run lasts 3–5 minutes. The target device is the Galaxy Z Fold8 Ultra. The game handles fold and unfold, Flex mode, dynamic resolution, a 60 fps lock and thermal stepping.

This report covers what was built, how close it got to looking like a photograph, and what is still missing. The detail behind every number is in `CRITIC_LOG.md` (53 critic rounds) and `PLAN.md` (every decision and why it was made). M11, the realism pass after the first release, has its own section below.

## The verdict

**The realism target was not met.** The target was 7.5 out of 10 on every shot. After M11, blind critic panels score the final look at about **5.5** out of 10 (inner screen about 5.3, cover screen about 5.8), which their rubric places between "clearly CG but with photographic elements" (4) and "plausible at a glance, fails on inspection" (6). At the end of M10 the same kind of panel gave about 4.5, and about 4.2 at M11's stricter, phone-resolution capture settings. In the separate blind A/B test (run through round 47), critics picked the real photograph in **every pair of every round**.

The game itself is complete:
- gameplay, fold and Flex handling, the performance governor, settings, sound, and a signed release APK
- all ten systems of the plan were built and judged in order, then M11 revisited the camera, lantern, water, air and banks

## What each system gained

Each round, two fresh critics compared the new build with the best so far, side by side, with the order flipped between them, and a separate critic ran the A/B test. A round was kept only if it gained. A system stopped after two rounds in a row that each gained less than +0.3.

| Milestone | Rounds | Kept gain over the previous milestone | Where it stopped |
|---|---|---|---|
| M2 water | 1–5 | absolute about 1.1 → 2.1 (single critics then) | stop rule |
| M3 stone and moss | 6–9 | +1.25 (rounds 6, 7) | stop rule |
| M4 lighting and fog | 10–17 | +2.5 (6 kept rounds) | 8-round limit and stop rule |
| M5 rain | 18–21 | +0.40 | stop rule |
| M6 vegetation | 22–26 | +0.95 | stop rule |
| M7 lantern and fireflies | 27–30 | +1.50 | stop rule |
| M8 camera look | 31–35 | +0.92 | stop rule |
| M9 grade | 36–39 | +0.58 | stop rule |
| M10 ship | – | sound, settings, release build | – |
| M11 realism pass | 40–53 | absolute about 4.2 → 5.5 at the new capture settings | stop rule per system; see below |

Paired gains do not add up to an absolute score.
- **The sum overstates:** the kept gains since round 6 add up to about +8, but the absolute panel score moved only from about 2.7 to about 4.5.
- **Why:** each pair of critics judges one change against the current best, on its own calibration. That is why the loop compares paired differences, and why those differences do not compound.
- **The absolute trend:** about 1 out of 10 at round 1, about 3 by M3, about 4 by M6, and about 4.5 at the end. This is the honest measure of progress.

## M11: the realism pass

You asked for everything that might convince the critics, wind included, with the lantern only half as large again. Captures moved to phone resolution, so the critics see what the phone shows. Each change was judged by the same blind panel against the best round so far.

| Change | Round | Gain | Outcome |
|---|---|---|---|
| Lower camera (45°) with a phone-like lens; lantern ×1.5 | 41 | +0.78 | shipped |
| Shadow corridor upstream, soft tray shade, real characters (平和, 心), dimmer paper | 43 | +1.45 | shipped |
| Glitter path: the lantern's reflection broken by fine ripples | 44 | +0.06 | shipped |
| Wet film (clear coat) on banks, rocks and plants, two versions | 45, 47 | −0.08, −0.08 | off |
| Water v2 (streaked glints, wider blur) | 46 | +0.00 | off |
| Soft glow in the wet air; fireflies 2 cm; rock cracks fixed | 48 | +0.31 | shipped |
| Stronger glow; brighter paper core | 49 | +0.09 | shipped |
| Plants in the wind; seven grass clumps, dead blades, colour patches | 50 | −0.08 | shipped (your request) |
| Grass heights by zone, own lean, merged clusters, less sky sheen | 51 | −0.02 (tie) | shipped (your request) |
| Drizzle lit by the lantern | 52 | −0.59 | off |
| Lantern's small standing lean (the shipping candidate) | 53 | +0.00 (tie) | shipped |

- **What worked:** the camera, the lens and the lantern's size and markings gave nearly all of M11's gain. A closer, lower view makes the lantern the subject, as in the references.
- **What did not:** anything thin and everywhere (a wet film, a drizzle of streaks) read as an overlay. The wet look needs visible wet features (puddles, stone tops mirroring the sky), and the rain reads through the water, not the air.
- **The banks and the wind:** the critics judge stills, so they cannot see the wind. On stills, both bank rounds tied with round 49 or lost slightly, so the bank work stopped by the rule. They ship anyway because you asked for them and confirmed the wind on the phone.
- **Not done:** matched reference photos. Openverse's anonymous quota was spent and the Commons candidates did not fit, so the approved reference set is unchanged.

## What still gives it away

These are ranked by how often the M11 critics named them (rounds 48–53):

1. **The banks.** One grass model repeats over a flat, matte ground, with no moss cushions, leaf litter or wet sheen. Varying height, lean and clustering (round 51) did not break that impression: it needs new plant models and ground, not placement.
2. **The lantern** reads as a clean emissive box: even glow, sharp edges, characters like a decal. Critics want a hot core near the flame, paper texture or ribs, and halation in the wet air.
3. **The air.** No mist or haze; the glow round the lantern reads as a smooth bloom, not light scattered in a medium.
4. **The water.** Sparse, identical rain rings with no splash crowns; reflections too clean for flowing water; no wakes behind rocks.
5. **The light.** The lantern's light ends in hard-edged pools on the banks, lighting grass a metre away too brightly for a candle.
6. **The image is too clean:** no sensor noise or lens character for a dusk phone photo.

## What would raise the score next

My estimates, ranked by expected gain per unit of work:

1. **New bank content** (about +0.5–1 on the inner screen): several distinct grass and sedge models, moss cushions with relief, leaf litter, a continuous ground instead of a tiled one.
2. **The lantern's paper** (about +0.5): a candle hot spot low in the box with a gradient up, visible paper fibre and a frame or ribs, softer edges, and halation.
3. **Rain carried by the water** (about +0.5): dense overlapping rings with splash crowns, rain-roughened reflections, wakes behind rocks.
4. **A soft area light for the lantern** (about +0.5) in place of the point light, removing the hard-edged pools.
5. **Visible wet features** (about +0.3–0.5): small puddles and stone tops that mirror the sky, not a film.

Each is a content job of 1–3 days plus critic rounds. Critics who listed all of these still expected a ceiling of about 6.5–7, short of 7.5.

## Running on the phone

I could not run the phone myself, so everything there depended on your screenshots and on the on-device auto test. Problems you surfaced and that are now fixed:

| Problem | Cause | Fix |
|---|---|---|
| Black screen after loading (test builds 3–9) | layout: the page Stack was 0 × 0 | `StackFit.expand` plus a pre-build title check |
| Water missing | the custom-ambient shader variant fails to build on the phone | water keeps environment lighting |
| Crash at launch (M3) | the ground shader bound more samplers than Android guarantees | textures packed; the capture harness now fails anything over 16 samplers |
| Pebble bed collapsed into a lattice | 16-bit shader precision | world positions and ids declared `highp` |
| Water drawn over the bank grass | a depth-guard issue | the water discards behind nearer geometry |
| Lantern paper looked inside-out, with no characters | its hash collapsed at 16-bit precision | a precision-safe hash (m7.2) |
| White specks over the water at full resolution | rain-splash glints far from the lantern | glints dimmed |
| Whole stretches of bank smeared behind a hard edge (m8, m9) | the engine's depth of field misread depth on the phone and blurred those areas to its maximum radius | depth of field off (m10b and the final build). It never changed the browser image measurably: at this camera distance its true blur is under a pixel almost everywhere |
| Plant sway too mild to see (m11a) | 16-bit phases froze the motion | phases kept at full precision and wrapped; three times the travel (m11b; you confirmed "The wind is fine") |
| Dark box under the lantern in its reflection (m11a–e) | the water's mirror pass drew the lantern's paper dim brown on the phone | the water shader draws the lantern's whole reflection itself (m11f, confirmed) |
| Black dots on the lantern paper (m11b–f) | creases and a tide line about half a millimetre wide, thinner than a pixel, broke into points that the phone's sharpening ringed in black | lines kept at least a pixel wide (m11g, confirmed) |

**Confirmed on the phone:** the m7.2 paper fix. The m9 screenshots show brush strokes on the lantern's panels, though faint, because the paper glows nearly white.

**Not yet confirmed on the phone:**
- sound (m10a and the final build)
- that turning depth of field off removes the bank smear (m10b and the final build); none of your M11 screenshots shows the smear
- the round 51 banks (in m11h and the final build)
- the lantern's spin off the banks and the grass giving way to it (m11i and the final build, from your report after M11)

**Not measured at all, as you asked:**
- frame pacing over a 20-minute run
- thermal stepping
- 120 Hz behaviour

The perf overlay records all three; triple-tap to open it.

## Assets and licences

Everything is CC0 or self-made, and logged in `ASSETS.md`:
- **Poly Haven:** the HDRI, rock scans, fern and sorrel models, textures
- **ambientCG:** ground surfaces
- **Generated in code:** the water normals, the lantern paper, the leaves, the fireflies' texture, and all sound (`tools/audio/synth_audio.py`)

Reference photos are used only as the critics' bar, with sources in `references/SOURCES.md`; they are not shipped.

## Builds

Every milestone build is in `releases/`, with checksums in `SHA256SUMS`. The M11 test builds are m11a–m11i. From m7.2 on, each build installs as its own app ("Lantern m8", "Lantern m9" and so on), so builds can be compared side by side. The final release installs as plain **"Lantern"** and opens straight into the game, without the bring-up test menu. It is signed with the debug keystore, as planned. A store release needs a real signing key.
