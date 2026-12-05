# LANTERN: final report

LANTERN is a short Flutter game for Android built around one image: a paper lantern floating down a mossy stream at dusk, in light rain, seen from a fixed camera tilted down at it (45° since M11, with a phone-like lens). Fireflies keep its flame alive, collisions dim it, and a run lasts 3–5 minutes. The target device is the Galaxy Z Fold8 Ultra. The game handles fold and unfold, Flex mode, dynamic resolution, a 60 fps lock and thermal stepping.

This report covers what was built, how close it got to looking like a photograph, and what is still missing. The detail behind every number is in `CRITIC_LOG.md` (63 critic rounds) and `PLAN.md` (every decision and why it was made). M11, the realism pass after the first release, and M12, the five next steps it recommended, have their own sections below.

## The verdict

**The realism target was not met.** The target was 7.5 out of 10 on every shot. After M11, blind critic panels score the final look at about **5.5** out of 10 (inner screen about 5.3, cover screen about 5.8), which their rubric places between "clearly CG but with photographic elements" (4) and "plausible at a glance, fails on inspection" (6). At the end of M10 the same kind of panel gave about 4.5, and about 4.2 at M11's stricter, phone-resolution capture settings. In the separate blind A/B test (run through round 47), critics picked the real photograph in **every pair of every round**.

M12 worked through all five recommended improvements. Three of them were kept (soft light, wet features, new bank content), each with a small gain, and two were rejected (lantern paper, rain on the water). The absolute panel score is still **about 5.6** (5.45–5.78 across the last four panels, against 5.55 at round 53). After M12 you asked for the APK: the final release in `releases/` was rebuilt with every M12 change, and none of them has been seen on the phone yet.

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
| M12 five next steps | 54–63 | +0.51 in paired gains; absolute still about 5.6 | stop rule per step; see below |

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

## M12: the five next steps

You asked for all five improvements from the list below ("What would raise the score next" at the end of M11). Each one went through the same blind paired panel against the best round so far. A change was kept only if it gained, and each step stopped after two rounds in a row under +0.3. New features sat behind URL switches, so a lost round cost nothing.

| Step | Round | Change | Gain | Outcome |
|---|---|---|---|---|
| 1. Lantern paper | 54 | light falling off from the flame, cream core and amber rim, paper fibre, stick shadows, halation | −0.23 | off |
| | 56 | v3b: near-white only low in the box, darker ink, halation kept | −0.38 | off; step stopped |
| 2. Soft area light | 55 | weaker near the lantern, reaching 1.1 m, larger emitter | −0.09 | off |
| | 57 | v2: steeper falloff (d⁻³) with a soft tail to 0.7 m, no hard edge | +0.02 | **kept**; step stopped |
| 3. Rain on the water | 58 | rings 2.2× denser, two more layers, splash crowns, wakes behind rocks | −0.65 | off |
| | 59 | v2: only the fine pocking denser and a little stronger | −0.05 | off; step stopped |
| 4. Wet features | 60 | puddles in bank hollows mirroring the sky with soaked rims; pools on level stone tops | +0.30 | **kept** |
| | 62 | rain beads near the lantern carrying its glint; rain rings in the puddles | +0.05 | **kept**; step stopped |
| 5. Bank content | 61 | scanned grass clumps, broad-leaved weeds and nettles, moss cushions with relief, fallen leaves | +0.06 | **kept** |
| | 63 | nettles only in dense stands, merged moss lobes in a moss green, leaves in drifts | +0.08 | **kept**; step stopped |

- **What worked:** the wet features. Puddles were the first M12 change both critics preferred: "pooled water on ground is the strongest single 'it's raining' cue". The bank content helped the plants' own score (+0.5 in both rounds) but moved the whole frame only a little.
- **What did not:** anything that added a visible layer over an existing surface. The paper's halation read as a bloom filter, the denser rings as stamped bubbles and the wakes as frosted glass. That is the same lesson M11 taught with the wet film and the drizzle.
- **Why the absolute score barely moved:** each gain is small and measured against the previous round by a new pair of critics on their own calibration. The kept gains add up to +0.51 over round 53, but the four panels since put the build at 5.45–5.78, against 5.55 for round 53. That is within the critics' spread, so I would not claim more than "about 5.6".
- **The phone cost (not measured, as agreed):** the new banks raise the plant count on the 40 m course from 13,354 (M11) to 22,926: 20,144 in round 61, plus 2,782 in round 63, mostly moss lobes and leaves. All are instanced, but this is the change most likely to cost frame time on the phone, and it is untested there. The puddles, beads and glints add shader work on the ground and rocks, but no draws or textures. If the phone struggles, `banks4` (round 63) is the first thing to turn off, then `banks3`.
- **Not yet seen on the phone:** every M12 result here comes from the web build captures in `captures/round-54` to `round-63`. The M12 rounds built no test APKs, as you asked; afterwards you asked for the APK, and the final release was rebuilt with all of M12.

## M13: the phone fixes and the reflection

You asked for the four items I proposed after M12. Items 1–3 fix what you saw on the phone; item 4 went through the critic loop.

| Item | Round | Change | Gain | Outcome |
|---|---|---|---|---|
| 1. Phone load | 64 | nettles, sorrel and rosettes simplified: about 4.9 M of the course's ~12 M plant triangles gone, silhouettes matching to 84–98 % | | kept (fix) |
| 2. Bead glints | 64 | fewer and larger, dimming with distance like the light, on stones only along the rims | | kept (fix) |
| 3. Puddle by the lantern | 64 | the broad pale disc replaced by the lantern's own sharp mirror image | | kept (fix) |
| 1–3 together | 64 | judged against round 63 | −0.05 | kept: a tie, and the only cost named was the fewer far glints that were the point |
| 4. Broken reflection | 65 | v4: short-lived facets, each a small dash | −0.27 | off |
| | 66 | v5c: a continuous ripple field breaking the column into horizontal bands | +0.08 | **kept**, on by default; step stopped |

- **The plant push** (your screenshots after M12): bent plants no longer tear near the lantern, and the grass no longer pokes through its walls. Each tuft slides clear of the lantern and squeezes smoothly on the side facing it.
- **The reflection:** round 65's facets read as "a particle system" and "sparks" fanned over dark water. Round 66 keeps the reflection in one column the width of the lantern, hanging from its base and broken into bands with wavy edges by the ripples. One critic called it "a brighter warm column ... running straight down from its base", against round 64's "dim, murky blob". The other found the two builds the same. Both still want it longer and broken into glints running toward the camera, as in ref02 and ref11.
- **The phone cost (not measured, as agreed):** item 1 takes about 40 % of the plant triangles off the denser M12 banks. The new reflection adds four texture samples and one box test per water pixel, about as much as the glitter path already does. `?glints=0` is the switch if it shows in the frame time.
- **On the phone:** at your request the final release was rebuilt with all of M13 (`releases/lantern-final-release.apk`). Nothing in M13 has been seen on the phone yet.

## M14: more lifelike

You asked for all six proposed items, and for the lantern to disturb the water instead of hovering over it. Each item went through the blind critic loop against the best round.

| Item | Rounds | Gain | Outcome |
|---|---|---|---|
| 1. The lantern in the water | 67, 68 | +0.03, +0.05 | **kept** |
| 2. Moving water (current seams, wakes behind rocks) | 69, 70 | −0.11, +0.00 | off |
| 3. Wet rocks (soaked waterline, sky sheen, rim highlights) | 71, 72 | +0.00, −0.91 | off |
| 4. A candle inside the lantern | 73, 74 | +0.01, −0.16 | **kept** (round 73) |
| 5. Rain rings of varied size | 75, 76 | −0.04, −0.08 | off |
| 6. A denser grass mat with dead stems | 77 | −0.02 | off |

- **The lantern in the water:** it now floats 8 mm deep instead of sitting on the surface, so its bobbing no longer lifts it clear. It sheds broken rings as it bobs; when you nudge it, the rings it leaves behind form a V-shaped wake, with a swell ahead of it, and a thin meniscus runs round the tray. A lantern simply carried by the current makes no wake, as on real water.
- **The candle:** the paper is brightest low down, where the flame is, fading to a quarter at the rim, and the bright spot sways a little. One critic liked the near-clipping face and the halo ("the way a real exposure would"); the other found the halo too wide. A smaller, hotter flame over dimmer paper lost to it.
- **What did not work:** the moving water's chop split the critics (one saw current, the other a tiled texture). The wet rocks were either invisible or, stronger, "crumpled foil". Varied rain rings left the dark water emptier, and smaller, denser ones read as grain. The grass mat hid the puddles' sky sheen and cost about a million triangles.
- **On the phone:** the final release is rebuilt with round 73 (`releases/lantern-final-release.apk`). Nothing from M14 has been seen on the phone yet.

## M15: glitter, shallows and grass stands

You said "Continue", and I took the top three items from "What would raise the score next". Same blind loop and stop rule.

| Item | Rounds | Gain | Outcome |
|---|---|---|---|
| 1. A glitter path under the lantern | 78, 80 | +0.04, +0.00 | **kept** (round 78) |
| 2. See-through shallows | 79, 81 | −0.22, −0.13 | off |
| 3. Grass in stands instead of an even sprinkle | 82 | +0.00 | off |

- **The glitter:** each water pixel now checks whether its own small ripple facet would mirror the lantern into the eye. Hits are sparse and hard-edged and run toward the camera, breaking the reflection under the lantern into sharp sparks. The critics saw it, but as "a hairline" from the lantern's centre, like a point light. Spreading the glints over the lantern's full width (round 80) split them: one critic called it more photographic, the other "pixel stipple".
- **The shallows split the critics both times.** One wanted to see the bed from this steep angle (ref07, ref08). The other found the water "milky", like "dry gravel under cellophane", and said a lantern at dusk barely lights the bed. The second version, which only lowered absorption, still lost.
- **The grass stands** (clusters of 2–15 tufts with bare ground between, plus a tall wispy grass and a broad sedge) changed the score by ±0.06; neither critic saw them as better or worse banks. Their bank complaint is about the ground texture, flat moss and dry stones, not where the grass sits. I stopped after one round instead of paying for a denser second try.
- **On the phone:** the final release is rebuilt with round 78 (`releases/lantern-final-release.apk`). The glitter adds eight texture samples per water pixel near the lantern (`?sparkle=0` turns it off). Nothing from M15 has been seen on the phone yet.

## What still gives it away

These are ranked by how often the M12–M15 critics named them (rounds 57–82):

1. **The water** reads as "a smeared, painted mirror" or "a glossy floor": no current lines and no wakes behind rocks. Since round 66 the lantern's reflection is a column broken by the ripples, but it is still shorter and softer than in the photos, which show glints running toward the camera (ref02, ref11). The rain rings are soft and identical. Critics put the gain from fixing this at +1.0 to +1.5, the largest single item.
2. **The grass:** identical, opaque, dark-bladed procedural clumps spaced evenly over a clover-like ground texture. Critics want "dense, layered, mixed growth with dead material" (ref03, ref04). The new moss, weeds and leaves did not change that impression, because the grass is still most of the bank.
3. **The lantern** is a clean emissive box with even glow, crisp edges and no halo in the damp air. Both paper rounds lost, so a better lantern needs a different approach, not more of the same.
4. **The rocks and banks look dry in the rain.** The puddles helped, but stone tops still lack the grey sky sheen, the darker waterline and the small white edge highlights of wet stone (ref01, ref04).
5. **The image is too clean:** sharp throughout, no mist, the fireflies read as sprites, and the shadows have none of a dusk phone shot's noise.

## What would raise the score next

My estimates. After M14 and M15, layering more on top of what is there (water chop, wet sheen, grass mats, more glints, transparency) has tied or split the critics twelve times out of fourteen. The two critics now disagree about the water itself: one rewards anything that breaks the mirror, the other anything that keeps the dark mirror clean. The remaining gains are elsewhere:

1. **A camera look** (about +0.5, the cheapest): every M15 critic listed "no camera": no grain at a dusk exposure, no glow round the lantern in damp air, everything equally sharp, fireflies as crisp dots. Fine sensor noise in the shadows and a soft halation round the lantern are post effects the phone can afford.
2. **The ground under the grass** (about +0.5 on the inner screen): the critics now name the flat, repeating clover-like ground texture and smooth moss lumps, not the grass layout. A ground texture with more varied leaf litter, soil and stems, and moss with fibrous height, replaces surfaces rather than adding plants.
3. **Rain in the air** (about +0.25–0.5): the water shows rain rings but nothing falls; faint streaks lit by the lantern near the camera.

Critics' own ceiling estimates stay at about 6.5–7, short of 7.5. The phone check for frame time with the M12 banks is still outstanding.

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
- everything from M12 (rounds 54–63), in the rebuilt final release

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

Every milestone build is in `releases/`, with checksums in `SHA256SUMS`. The M11 test builds are m11a–m11i. From m7.2 on, each build installs as its own app ("Lantern m8", "Lantern m9" and so on), so builds can be compared side by side. M12 has no test builds; the final release was rebuilt with all of it when you asked for the APK. The final release installs as plain **"Lantern"** and opens straight into the game, without the bring-up test menu. It is signed with the debug keystore, as planned. A store release needs a real signing key.
