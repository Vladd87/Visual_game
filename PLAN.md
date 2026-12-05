# LANTERN: plan

This plan covers what LANTERN should look like, how it is built, the order of work, and every decision taken without asking you (logged at the end, with reasons). It is written against `ENGINE.md` (flutter_scene 0.24.3 on Flutter 3.50.1 stable) and the approved `references/`.

---

## 1. Art direction

**The photograph we are faking.** A dusk macro shot of a garden rill in light rain, taken from a footbridge with a long lens wide open. One warm paper lantern drifts through a cold blue-grey world. Everything outside a thin band of focus melts. Refs 02, 11 and 12 are the camera; refs 01, 04 and 13 are the surfaces; refs 03, 07 and 14 are the warm light; ref 15 is the mood.

### Palette

Display-referred targets after AgX. These are checked with a colour picker against captures, never eyeballed.

| Role | Value | From |
|---|---|---|
| Fog / sky base, dusk | `#2A323C` → `#141920`. Darkest scene black never below `#07090B`. | 01, 15 |
| Water body (deep) | olive-brown `#1C1D15`; shallow areas over pebbles `#4A3F2A` | 08, 09, 12 |
| Water reflections | sky slate `#5D6874`; warm glints only near the lantern | 02, 10 |
| Wet stone | warm near-black `#1A1917`, broad sheen `#6E747A` | 01, 04, 13 |
| Dry stone tops | `#4D4B46` | 04 |
| Moss, shade | `#33401E` | 04, 13 |
| Moss, lantern-lit | `#7A8B37` with a fuzzy rim | 11 |
| Lantern paper | core `#FFC27A` (≈2400 K) to edge `#C9692A`; never pure white | 02, 14 |
| Candle flame | `#FFE3A8` core, under 2 % of lantern area | 14 |
| Fireflies | `#D6F05A` dashes, ≤ 3 px at inner-screen native res | 06 |

### Light

- **Sky:** one dusk HDRI from Poly Haven (CC0) at low intensity. It supplies ambient light and the sky seen in water reflections.
  - Candidates, A/B-tested in the lighting system: `qwantani_dusk_2`, `kiara_9_dusk`, `mossy_forest`, `dark_autumn_forest`.
  - The sun is already set, so there's no key sun. A weak cool directional "sky" light gives contact shadows only.
- **Lantern:** the only strong light. A warm point light inside it casts cube-map shadows, with a small radius and fast falloff (ref 14).
- **Fog:** height fog, thicker over the water. Near the lantern it is lit warm by an analytic in-scatter term (ref 03) and goes cold-neutral between sources.
- **Fireflies:** emissive only. At most four nearby ones get tiny unshadowed point lights.

### Lens

- **Camera:** fixed and tilted, 55° pitch, about 2.2 m from the lantern at real-world scale. Vertical FOV is 24° on the inner screen and 28° on the cover screen (≈ 56 mm and 48 mm equivalent).
- **Depth of field:** physical (f-stop, focal length, sensor height), focused on the lantern. About f/2 gives a ≈ 15–20 cm sharp band, which is the tilt-shift miniature look (ref 11).
- **Film:** subtle vignette, fine film grain, no chromatic aberration beyond a hint, and no lens flares.

### Five target adjectives

**hushed · wet · tactile · warm-in-cold · miniature**

### Five things it must never look like

1. **Plastic.** Uniform specular, clean normals, rocks that read as smooth blobs (the spike's look).
2. **A mobile-game glow fest.** Big bloom halos, neon fireflies, saturated magic sparkles.
3. **Crushed OLED black.** Stone, moss and water detail clipped to `#000` where the references still show texture.
4. **Tiled and copy-pasted.** Visible texture repeats, identical rocks, regularly spaced ferns.
5. **A CG water plane.** Mirror-flat, uniform blue, no depth tint, no foam at rocks, rain rings that look stamped on.

---

## 2. Game design (kept small)

- **Scale.** Real-world metres.
  - Lantern: 7 cm paper cube with a candle.
  - Stream: 0.45–0.9 m wide, about 40 m long.
  - Rocks: 4–35 cm. Ferns: 20–45 cm.
- **Run.** 3–5 minutes at 0.15–0.25 m/s of current. There are six sections of about 30–50 s each, each with its own hazards, rain level and fog density:
  1. calm mossy reach (tutorial by doing)
  2. rock garden with foam and eddies
  3. fern tunnel with falling leaves
  4. rain swell and firefly meadow
  5. misty narrows with strong eddies
  6. the still pool (end)
- **The stream.** Generated from a seed as a spline. Its banks and scatter are streamed in 2 m chunks with recycled instances. The same seed gives the same run, which the captures depend on.
- **Flame.** Starts at 1.0. It decays slowly (it would go out at about 4.5 min with no fireflies) and a little faster in heavy rain.
  - **Fireflies:** each one collected adds +0.06.
  - **Collisions:** take 0.04–0.20 depending on impact speed, with a haptic pulse scaled the same way.
  - **Leaves:** one landing on the lantern dims and slows it briefly.
- **Lose:** the flame goes out. A smoke wisp rises, the lantern drifts on in the dark, and a retry prompt appears.
- **Win:** the lantern reaches the still pool. The collected fireflies rise into the sky; their count is the score, with remaining flame and time as tie-breaks.
- **Saved:** the best run, using shared preferences.
- **Controls.**
  - **Drag (default):** a relative nudge from anywhere on screen, so the finger never covers the lantern. Force is clamped and the current does the rest.
  - **Tilt:** device gravity rotated into the active screen's coordinates. This accounts for display rotation and whether you're on the inner screen, cover screen or Flex mode. Tap the calibrate button to re-zero.
- **No characters, no text in the world.** The UI is a thin flame meter and a firefly count in the corners.

---

## 3. Architecture

```
app/                       Flutter project "lantern" (dev.lantern.lantern)
  lib/
    main.dart              boot, immersive mode, lifecycle → pause
    app/                   screens: loading/warm-up, title, run, results, settings
    sim/                   pure Dart, no Flutter imports, unit-tested
      rng.dart             seeded PRNG
      stream_course.dart   spline, sections, width/depth profile
      flow_field.dart      current velocity, eddies (Rankine vortices), rock wakes
      lantern_body.dart    2D rigid body on the water plane, buoyancy bob, spin
      collisions.dart      circle/capsule vs rocks and banks, impulses
      fireflies.dart       spawning and pickup
      leaves.dart          spawning and drift
      run_state.dart       flame, score, win/lose, section timeline
      world.dart           fixed 120 Hz step, interpolation for render
    render/
      scene_root.dart      owns Scene; builds chunks from sim data; instancing pools
      camera_rig.dart      framing per screen profile, crease-aware anchor, smooth reframe
      materials/           .fmat sources: water, wet_stone, moss, paper, fern, leaf, rain
      water.dart           water mesh, flow texture baked from flow_field, foam SDF
      scatter.dart         rocks, moss tufts, ferns, pebbles (InstancedMesh, LOD)
      lantern_fx.dart      flicker light, flame card, paper material params
      fireflies_fx.dart    billboards plus a few small lights
      rain_fx.dart         streak particles, splashes, water ripple normals
      post.dart            EnvironmentSettings per quality tier; DoF focus tracking
      upscale.frag         Catmull-Rom upscale + CAS sharpen + TPDF dither (Flutter shader)
      present.dart         internal-res RenderTexture → upscale painter at native res
      quality_governor.dart  render-scale and effect ladder, hysteresis, thermal input
      warmup.dart          draws every material/pipeline once behind the loading screen
    platform/              Dart side of the channels below
    ui/                    HUD, Flex-mode panel, perf overlay, settings
  android/app/src/main/kotlin/.../
    MainActivity.kt        immersive, configChanges, display-mode request
    DisplayModeHelper.kt   pick a 60 Hz (or 120 Hz) mode for the current display; reapply on display change
    ThermalHelper.kt       PowerManager thermal status listener and getThermalHeadroom()
    PostureHelper.kt       androidx.window WindowInfoTracker → FoldingFeature (hinge bounds, HALF_OPENED, orientation)
    HapticsHelper.kt       VibrationEffect with amplitude by impact
    TiltHelper.kt          rotation-vector sensor plus display rotation; sent as screen-space gravity
  test/                    sim unit tests (determinism, collisions, flame math)
tools/
  capture/                 Playwright harness for the 8 fixed shots × 2 aspects; blank-canvas detector
  critic/                  critic prompt and scoring template
  refs/                    reference fetch tools (done)
captures/round-N/{inner,cover}/   web captures per round
captures/device/                  your phone screenshots and perf logs (these override web captures)
releases/                  APKs
```

### Key mechanisms

- **Render path.**
  1. flutter_scene renders the 3D scene into a `RenderTexture` at internal resolution (inner default 0.70 × native, cover 0.80), with TAA, DoF, bloom and tonemapping.
  2. A Flutter `FragmentShader` upscales it to native resolution (Catmull-Rom + contrast-adaptive sharpen + ±1 LSB TPDF dither).
  3. The UI draws at native resolution on top.
  - Changing the internal resolution only resizes the off-screen target, never the display surface. This was proven in the spike.
- **Fold and unfold.**
  - The activity declares `screenSize|smallestScreenSize|screenLayout|density` config changes, so Android never recreates it and the Flutter GPU context, materials and meshes survive.
  - On a size change the sim keeps running from the same state. `camera_rig` moves the framing to the new profile over about 0.5 s with a critically damped spring. The present step keeps drawing the last completed frame until the new-size target has rendered once, so there is no black frame.
  - **Screen switch = soft pause.** The run is frozen under a minimal "tap to continue" veil while the camera reframes. Background also pauses.
- **Flex mode.** When the FoldingFeature is HALF_OPENED with a horizontal hinge, the game viewport moves to the top half (camera reframed for that aspect) and a minimal panel takes the bottom half: pause/resume, flame, fireflies, time, best. The game keeps running.
- **Crease and cutouts.**
  - The hinge rectangle comes from the FoldingFeature, never a hard-coded centre line. `camera_rig` anchors the lantern in the larger region beside the hinge, at about 32 % of width on the inner screen. The wider bank shows on the other side, which suits the diorama framing.
  - HUD sits in the corners away from the hinge, inside `MediaQuery.viewPadding` and display-cutout insets on both screens.
  - Hazards are spawned relative to the lantern's lane, so the action stays beside the crease rather than on it.
- **Frame pacing.**
  - **60 Hz:** `DisplayModeHelper` sets `preferredDisplayModeId` to a 60 Hz mode on the current display (plus `preferredRefreshRate`), and reapplies it on every fold and display change, so the LTPO panel locks to 60 instead of hunting between 60 and 120.
  - **120 Hz:** an optional Performance toggle requests the 120 Hz mode instead.
- **Thermal governor (High is the game).**
  - **Inputs:** the thermal status listener, `getThermalHeadroom(10 s)` polled every 2 s, and frame timings from `SchedulerBinding.addTimingsCallback` (build and raster).
  - **Ladder:** one notch at a time, with a cooldown of at least 8 s and hysteresis.
    1. **Render scale first.** 0.70 → 0.65 → 0.60 → 0.55 on the inner screen. TAA hides each 7 % step.
    2. **Then effects, one knob per step:** planar reflection 0.40 → 0.30 scale, then GTAO slices, then DoF quality high → medium, then rain particle count −30 %, then shadow map 1024 → 768.
  - **Recovery:** climbs back the same way.
  - **Medium/Low presets:** exist only as manual thermal fallbacks in settings.
- **Shader warm-up.** The loading screen draws every material × geometry pipeline once at tiny scale (`Scene.preload`, `scene.warmUp`, a pass through every `.fmat`) before the title screen. Debug builds log any pipeline build ≥ 8 ms, and that list must be empty mid-run.
- **Perf overlay (triple-tap).**
  - **Shows:** fps (1 s), p95 and max frame time (rolling 10 s, from frame timings and vsync deltas), internal render scale and resolution, quality tier and ladder notch, thermal status and headroom, active screen (inner/cover/flex) and refresh mode.
  - **Export:** a button writes a CSV log to app storage so you can drop it into `captures/device/`.
- **Determinism for captures.**
  - In capture mode (`--dart-define=LANTERN_CAPTURE=true`), URL parameters choose the shot, aspect and seed.
  - The sim is stepped to the shot time at a fixed dt. The view is then held while TAA, auto-exposure and DoF converge (64 frames), and the page sets `window.__lanternReady`.
  - The harness screenshots each shot in a fresh page, and fails if the canvas is blank or flat (pixel-variance check). A blank canvas is a harness bug, not a scene problem.

### Assets (CC0 only; every file logged in ASSETS.md with URL and licence)

- **Poly Haven models:** `rock_moss_set_01/02`, `moss_01`, `fern_02`, `stone_01`, `boulder_01`, `namaqualand_stones_01`
- **Poly Haven textures:** `mossy_rock`, `rock_pitted_mossy`, `river_small_rocks`, `ganges_river_pebbles`, `forest_ground_04`, `brown_mud_rocks_01`, `forest_leaves_02`
- **ambientCG:** `Moss001–004` as fallbacks
- **Formats:** flutter_scene's build hook cooks textures to `.fstex` (block-compressed, transcoded at load to ASTC where the GPU supports it, as Adreno does) with full mip chains. ETC1S KTX2 is used for large colour maps only if APK size forces it. Meshes go into `.fsceneb` at build time.
- **Procedural** (where it beats scans): water normals and flow, caustics, rain, ripples, fog, fireflies, the candle flame, and leaf variation.
- **Audio:** rain and stream ambience is synthesised offline (filtered-noise and droplet models) by a script in `tools/audio/`. It is CC0 by construction and needs no download.

---

## 4. Milestones

Every milestone ends with a commit and push, plus a fresh APK.

| # | Milestone | Done when |
|---|---|---|
| M0 | Engine spike, references | ✅ Approved |
| **M1** | **Playable greybox**, gameplay first. Course, flow field, lantern physics, collisions, fireflies, leaves, flame, win/lose, title and results, best run. Drag and tilt, haptics. Fold/unfold reframe, Flex-mode panel, crease-aware framing, immersive mode, pause. Perf overlay, quality governor skeleton, 60 Hz mode request. Internal-res present with upscaler. Capture harness working (blank-canvas check). Plain lighting. | Debug APK in `releases/`; sim unit tests pass; web build runs start to finish in captures at both aspects; README stub. **I'll stop for your playtest feedback.** |
| M2 | **Water**: flow-mapped normals, refraction and depth tint, Fresnel against the HDRI plus a planar reflection of banks and lantern, foam at rocks and banks, caustics on the bed, lantern glints | critic rounds per §5 |
| M3 | **Stone and moss**: scanned mossy rocks, wet darkening and sheen by height above water, moss sheen and fuzz, pebble bed, bank blending | critic rounds |
| M4 | **Lighting and fog**: HDRI A/B, lantern shadows, contact shadows, GTAO, height fog plus analytic lantern in-scatter | critic rounds |
| M5 | **Rain**: velocity-stretched streaks lit by the lantern, ripple normals on water, splashes on stones, wetness and puddles, per-section intensity | critic rounds |
| M6 | **Vegetation**: instanced ferns, grass and moss tufts with wind (vertex stage), LOD, falling leaves | critic rounds |
| M7 | **Lantern glow and fireflies**: paper diffuse transmission, flame card with flicker, light flicker coupled to flame value, firefly blink dashes, rise at the end | critic rounds |
| M8 | **Post**: DoF tracking and bokeh, TAA tuning, bloom restraint, grain, vignette, upscaler and sharpen tuning | critic rounds |
| M9 | **AMOLED grade**: AgX and LUT with a lifted toe (no crushed blacks), dither audit for banding in fog, sky and water; low- and high-brightness check (captures re-encoded through dim/bright display curves) | critic rounds |
| M10 | **Ship**: audio, settings, signed release APK (debug keystore), README (install, controls, settings, known weaknesses, perf overlay), final captures both aspects, final honest report | your sign-off |
| M11 | **Second pass** (your request after M10): M11.0 fairer captures; M11.1 a lower camera with a phone-like lens, the lantern 1.5× bigger with hand-folded, rained-on paper; M11.2 a glitter path and denser rain dimples on the water; M11.3 a wet film on ground, rocks, leaves and plants; M11.4 a mist glow in the wet air around the lantern; M11.5 varied grass clumps in patches, and plants that move in the wind. Each system is judged in its own critic rounds with the later ones switched off. | critic rounds, test builds |

The visual systems are strictly sequential, never in parallel. Each one ends with a release arm64 APK in `releases/` and a capture round.

---

## 5. Builder/critic loop

1. **Capture.** After each system, `tools/capture/capture.js` builds the web release and takes **8 fixed shots** at **inner 2256×2504** and **cover 1080×2520**. The cover resolution is my assumption; I'll correct it from your device screenshots. Both are rendered at half size (1128×1252 and 540×1260) because SwiftShader is slow. Quality features stay on; resolution goes down instead.
   - Output goes to `captures/round-N/{inner,cover}/`.
   - Fixed seed, fixed times, each shot in a fresh page, temporal effects settled.
   - **The shots:**
     1. opening reach, wide
     2. lantern beside foaming rocks
     3. firefly cluster close pass
     4. heavy rain on open water
     5. moss bank and ferns
     6. collision moment (flame dipped)
     7. misty narrows (lantern in-scatter)
     8. end pool with fireflies rising
2. **Critique.** A **fresh critic subagent** gets only a copied folder containing that round's captures, `references/` and `captures/device/`. It gets no repo path, no code and none of my reasoning, and is told not to look elsewhere. It:
   - scores realism 1–10 per shot per aspect
   - ranks the top 5 CG giveaways
   - runs a blind A/B (one capture plus one reference, randomised and unlabelled: which is real?)
3. **Log.** I fix the top issues, recapture and re-critique, and log every round in `CRITIC_LOG.md` (scores table, mean, giveaways, A/B outcome).
4. **Stop rules.**
   - A system stops after two consecutive rounds gaining < 0.3 mean, or after 8 rounds.
   - Everything stops when every shot scores ≥ 7.5, or when you say so.
   - Realism is never bought with a cost the phone can't hold for 20 minutes: if a fix is expensive, I find the cheaper trick and note it.
   - Your `captures/device/` screenshots and perf readings override web captures whenever they disagree.

---

## 6. Budgets (planning numbers, to be corrected by your device readings)

| | Inner (2504×2256) | Cover (≈1080×2520) |
|---|---|---|
| Internal render scale (High) | 0.70 (≈1753×1579, 2.8 MP) | 0.80 (≈864×2016, 1.7 MP) |
| Target GPU frame | ≤ 11 ms at 60 Hz (headroom for 20 min warm-room sessions) | ≤ 9 ms |
| Draw calls | < 150 (instancing everywhere) | same |
| Shadow casters | lantern cube shadow at 512²/face; static banks cached (`shadowStatic`) | same |
| APK | ≤ 95 MB target (hard cap 200 MB) | |

The APK target is 95 MB so it can live in git; GitHub rejects single files over 100 MB.

---

## 7. Decisions log (made without asking; tell me to change any of them)

| Decision | Why |
|---|---|
| flutter_scene 0.24.3 / Flutter 3.50.1, pinned | Passed every must-have in the spike; pre-1.0 API, so no mid-project upgrades unless blocked. |
| Real-world metric macro scale | Physical DoF values (f-stop, focal length, sensor) then give a believable tilt-shift band without hand-tuned fake blur. |
| Procedural seeded stream, streamed in chunks | A 40 m course at macro scale doesn't fit as one authored mesh; seeds make captures deterministic. |
| Own upscale pass (RenderTexture → Flutter shader) | The engine composite is bilinear on Android; ours is Catmull-Rom + sharpen + dither, and resizing the internal target never touches the display surface. |
| Dither instead of 10-bit | Flutter's Android surface is 8-bit and offers no 10-bit/wide-gamut option. ±1 LSB TPDF dither in the final pass prevents banding in fog, sky and water. |
| 60 Hz via `preferredDisplayModeId`, reapplied on display change | LTPO judder comes from refresh hunting; a fixed mode request per display is the reliable Android lever. |
| Screen switch = soft pause with reframe | You asked for both "continues seamlessly" and "pause on screen switch". Run state is kept, the camera reframes smoothly behind a pause veil, one tap resumes. Flex mode keeps playing. |
| Lantern anchored beside the hinge, from FoldingFeature bounds | Keeps gameplay off the inner crease on any orientation, and turns the extra width into the diorama bank. |
| Drag is the default control, tilt optional | Drag is precise on both screens; tilt is offered and posture/rotation-aware. |
| Synthesised CC0 ambience audio | No account or API key needed (Freesound requires one), so there is no licence ambiguity. |
| Game lives in `app/`; spike stays in `spike/` | Keeps the repo root readable. |
| minSdk 29, targetSdk 36, arm64-v8a only, release signed with the debug keystore | As specified; arm64-only keeps the APK small. |
| APKs committed to `releases/`, one current file per kind, overwritten each milestone | You asked for APKs in the repo. History grows by roughly one APK per milestone; I'll say if that becomes a problem. |
| Critic gets a copied folder, not the repo | The closest practical way to guarantee "no access to code or reasoning". |
| CC BY-NC reference (ref12) kept | References never ship, so non-commercial terms don't bind the app. |
| Water stopped at round 5 by the stop rule (M2) | Rounds 4 and 5 both gained less than 0.3. The remaining water problem, reflection strength against a lantern-lit bed, is a light-balance question, so it moves to M4 rather than spending more water rounds. |
| Rocks are photogrammetry scans decimated to 2,400 triangles (M3) | 13 Poly Haven scans at roughly 10k triangles each would be drawn in the main, mirror and shadow passes. At 2,400 the normal map carries the detail, and a rock is under about 200 px on screen. |
| Surface textures at 1k, three maps per surface: colour, normal, and AO/roughness/height (M3) | Enough texels for macro framing. Ten samplers in the ground shader stays under the 16-sampler limit on GLES and WebGL. The JPEGs keep the APK small (about 6.5 MB of surface textures). |
| The bed rises into gravel mounds under rocks that can't reach it (M3) | A rock stretched to the deep bed looked like a cylinder (round-5 critic). Rocks resting on gravel bars match refs 08 and 09 and keep every scan at natural proportions. |
| Paired two-critic panel with a best-version ratchet, from round 9 (your call) | One fresh critic per round swung ±0.5 on its own calibration. Two critics each scoring new against best side by side cancel that offset. Regressions are reverted instead of kept. Cost: about 3× the critic tokens per round (about 450k against 150k); wall time is unchanged because capture dominates. |
| At most about 6 of my own samplers per lit material; the harness fails any shader over 16 (after the M3 crash) | Android only guarantees 16 fragment samplers, and flutter_scene's lit pipeline uses about 10. The M3 ground shader's 11 extra textures crashed the phone at launch, which the 32-sampler capture browser hid. Surfaces are now packed: two images per surface and a shared atlas, decoded and packed on load. |
| On-device boot journal and safe mode | I can't run the phone. A launch that dies mid-boot is named on the next start, which then falls back to plain materials; errors show on screen, so a screenshot is a full report. |
| Game page Stack fills the screen (`StackFit.expand`); `tools/capture/title_check.js` before every APK | The phone's black screen (test builds 3–9) was a layout bug, not the GPU: on the title screen the page Stack's only non-positioned child was the empty diagnostics panel, so the Stack was 0 × 0 and clipped every layer away, leaving the page background (read back as exactly #07090B, offscreen too). The capture harness runs without that panel, so it never showed. I first blamed the surface format (build 7); the 18-run auto test disproved that, and Flutter's default surface is kept. |
| No `environment_lighting: false` in any material; shader coordinates, ids and time are `highp` | On the phone (Adreno 840) flutter_scene's custom-ambient shader variant fails to build and every material using it is silently not drawn: the water was missing on the phone (test builds 12–14). The water keeps environment lighting and sets occlusion 0, which removes the image-based light the same way. Materials run at 16-bit precision on the phone, so world positions, cell ids, texture coordinates and time are declared highp (the pebble bed had collapsed into a lattice). |
| Device screenshots in `captures/device/` judge milestone ends, not paired rounds | They show only the newest build, so in a blind X/Y panel they would reveal which set is new. |
| The water reflects a sky gap through overhanging leaves (M4 v6) | At this 55° view, Fresnel reflection is about 2.5 %, so a physically weighted open sky only laid a uniform blue veil over the stream (the round-4 failure, seen again in a browser test). The reflection now sees a leaf layer 2.5 m up (half cover) and a crisp treeline. Ripples move the reflected ray across those edges, so the surface breaks into sky gaps and leaf shadows (ref10). The open sky's level is set separately from the canopy-shaded fill on the banks (1.2 vs 0.19), which is the light balance critics asked for: water at least as light as the banks where it faces sky. Cost: two texture reads per water pixel. |
| Look constants read browser query parameters (`env`, `skylvl`, `tree`, `tsoft`, `canopy`, `cscale`, `skybroad`, `lrange`, `skyi`) | Variants can be captured from one web build instead of rebuilding for each. Android has no query string, so the phone always uses the defaults. |
| The sky/leaf reflection takes 30 % of the broad wave tilt and 140 % of the fine ripple tilt (M4 v7) | With the full broad tilt the leaf pattern was warped by over a metre, so its edges traced contour lines: fingerprint whorls, rings and brushed streaks (round-15 critics, A/B critic). Real reflections wobble gently on long waves and fragment on short ones. The surface shading, glints and refraction keep the full tilt. |
| Lantern light reach 1.0 m → 0.65 m, darker fill 0.19 → 0.13 (M4 v7) | Critics measured almost no true blacks (about 2 % of pixels under 0.03, against 33–66 % in the night references) and saw long, evenly lit bank strips. The lantern now dominates a small area, and away from it the scene falls toward black, while the water's sky gaps still read. |
| Rain streaks: CPU particles around the lantern, lit by it, stepped on the game clock (M5) | At dusk a camera sees only drops something lights. The drops sit in a 1.5 × 1.1 × 1.5 m slab around the lantern, about 600 alive, each coloured by its distance to the lantern: a drop glints like a small lens, with a softer 1 m window, plus a faint share of sky. The game, not the engine's wall clock, advances them. A capture therefore freezes them like a photo at about 1/40 s, while play follows real frame time; the engine's clock gave captures a new set of drops every slow browser frame, which TAA averaged away. Cost: one instanced draw and a loop over about 1,000 particles per frame. |
| Rain rings drawn in the water shader, not as particles (M5) | Three offset layers of cells. Each cell lands one drop per 0.8–1.7 s at a random spot, so rings of different ages and sizes overlap irregularly (refs 03–05). Each ring is a 1 cm crest train growing at 11 cm/s and decaying over about 0.4 s, with a splash glint at impact. Its slopes feed the surface normal, so rings show in the sky gaps, the lantern glints and the refraction. At this steep view water reflects about 2.5 %, so ordinary-strength rings are nearly invisible over dark reflections; their slope is doubled to match the steep first crests of a real impact. |
| Rain wets the banks and rocks: damp 0.35 → 0.7, bare stone glossier (M5) | Rain-wet stone is dark and glossy and moss stays matte (refs 01, 04). The banks get only a little glossier. |
| Rain v2: no falling streaks; the water carries the rain (M5 round 19) | In round 18 both critics read the lit particle streaks as a screen overlay: identical, parallel and sharp, with no foreshortening from a camera looking steeply down. "Real rainy-evening photos often show no streaks at all" (ref05; ref03 shows rain only on the water). The streak code stays behind `?rainstreaks=1`. The surface now carries the rain. There are four ring layers of 7–14 cm cells, about three times the impacts. The splash crowns glint with the lantern's light: a crown faces every way, so it catches light where flat water cannot. |
| Wind ripples at half strength while it rains (M5 round 19) | The pool and slow water are sheltered, so their small wind ripples are minor next to the drop rings. At full strength their flow-stretched pattern traced the pool's circulation as concentric arcs and fingerprint swirls, a top-three giveaway in every panel since round 15. At 0.5 the arcs mostly go, and the dark leaf reflections and rings take over. The sky-gap reflection keeps its broad tilt, so the round-16 veil does not return. |
| Rain v3: streaks only inside the lantern's light, plus fine pocking on all water (M5 round 20) | Both round-19 critics asked for short bright streaks where the lantern lights the drops, and for the "fine, even pocking" light rain gives a surface (ref01). Drops now glint only within the lantern's 0.65 m reach, with almost no sky share, so a handful show by the flame and none elsewhere. Fall speeds range 3–6 m/s and widths 2–6 mm, so streaks differ. Two fine ring layers (3 and 4.2 cm cells) pock all open water. They fade out where a crest would cover under about 3 pixels, so they cannot alias. |
| Rain v4: streaks off again, pocking sized for the captures (M5 round 21) | The round-20 streaks split the panel (+0.34 / −0.38): one critic found them right in kind, the other an overlay of parallel lines. That is two rounds against, so they stay off (`?rainstreaks=1`). The fine pocking had faded out of the half-resolution captures. The fade was based on the summed `fwidth`, so the critics never saw it. Now it fades only where a 7 mm crest spans under about 2 pixels on the worse axis. |
| Fireflies are kept out of the water's planar mirror (M5 round 21, a bug fix) | The "dark specks" critics saw in the pools since M2 were fireflies in the mirror, not on the water. The mirror renders at 0.4 resolution, where a 13 mm firefly covers part of a pixel. The water reads any lit mirror pixel as an object hiding the sky, so it swapped the sky reflection for that dim value. The cause was isolated by test captures with foam, shadows, ambient occlusion, fireflies and the reflection each switched off. Fireflies now sit on a render layer the mirror skips; their reflection would be a sub-pixel glint anyway. (A round-20 guess that unlit fireflies drew black was wrong: their glow never falls below 0.25.) |
| M6 vegetation: baked CC0 ferns and sorrel, procedural grass, scattered by zone and noise patches | The flat, tiled bank carpet with knife-cut, dry edges was a top-three giveaway in every panel since M3. Poly Haven `fern_02` (four variants, about 0.8–2.4k triangles each) and `shrub_sorrel_01` (one 3.3k-triangle clump) have real leaf geometry with an alpha mask. Grass is procedural: clumps of 16–28 tapering, arching blades, since the scanned grass patches are 1–1.6M triangles. Placement follows distance from the noisy waterline: dense grass leaning over the water at the edge, ferns grouped near the water, grass stands and sorrel gaps across the bank. A smooth noise field makes stands and bare patches instead of an even sprinkle. Batches are per 4 m chunk with per-instance culling. Only ferns cast the lantern's shadow. Sorrel and bank grass stay out of the water's mirror; edge plants and ferns reflect. |
| Vegetation v3: mossy, wet-olive ground between the plants; flowerless sorrel (M6 round 24) | Both round-23 critics put their main complaint on the ground between the plants. The photographed forest-ground texture shows through as "bare grey gravel that reads like asphalt" (real wet banks have moss running to the waterline, refs 09, 11). Moss cover goes from about 40 % to most of the bank (`moss_bias` 0.1). The moss is pushed toward a deeper, saturated olive, because the scan's fine grey speckle read as gravel under the blue fill. The sorrel's pink flowers, which read as identical evenly sprinkled dots, are cut out of its alpha mask at bake time; its green leaves stay as low filler. The round-23 grass changes (dry blades, sparser stands) were rejected and reverted. |
| Vegetation v4: plants rooted in the shallows, irregular grass, a wet waterline (M6 round 25) | Both round-24 critics still saw "a clean, dry seam" at the water, with "nothing crossing the waterline". Real banks have plants standing in the water (ref01's iris clump), moss under a water film (ref09), and a dark, glossy wet edge. So taller, near-upright grass clumps now stand up to 8 cm out into the stream with their bases below the surface, and they reflect in the mirror. The soaked band at the waterline is glossier (roughness 0.12), and rain-wet moss gets a soft sheen. Bank grass is offset up to most of a cell beyond its grid cell, with sizes from 0.5 to 2×, so stands no longer look evenly spaced. |
| Vegetation v5: olive blade tips and some dead blades; no clumps standing in the water (M6 round 26) | Round 25 was rejected (−0.14). Both critics found the lantern-lit grass "lemon-yellow, self-lit props", while ref02's lantern-lit plants are amber-olive. One also found the grass standing in the water "pasted on", hiding the lit pebble bed. So blade tips are darker and more olive, and about 10–15 % of blades are straw or dead brown, for the variety both asked for. Edge grass leans over the water from the bank as in round 24. The glossy soaked band and wet-moss sheen of round 25 stay, since neither critic objected. |
| M7 lantern: a paper toro nagashi lantern drawn by its own shader, not lit by its own candle | The glowing cube was the top giveaway in every panel. The lantern is now four slightly tapered paper panels (6.6 × 8.5 cm) in a wooden tray, open at the top, as in ref02. `lantern.fmat` paints the light passing through the paper: a deeper orange band where the base inside blocks the flame, a pale hot spot just above it, peach paper fading toward the rim, folded corners a little darker, paper fibre, and a column of brushed characters on each panel. The inner faces, seen through the open top, are paler and brighter. The candle's point light skips the lantern's own parts through a light channel: 2–3 cm from the flame it clipped the paper and frame to white even with emission off. The paper's glow is all emission, kept in the amber range under AgX. |
| M7 fireflies: one additive billboard batch, drawn after the water | Critics called the old unlit spheres hard, identical dots. Each firefly is now a soft glow (a 4–6 mm core in a faint 1.5 cm halo) with its own size and brightness, drawn out along its flight by a short exposure (velocity-stretched, ref06). It is one instanced draw. Sprites write no depth and the water draws in the same translucent pass, so the water painted over every firefly above it until the batch was pinned after it (`renderOrder` 1). The texture keeps its brightness in colour only: additive sprites multiply colour by alpha, and the same profile in both squared it to a 1 px core. |
| M7 leaves: cupped leaf meshes with a procedural texture, tinted per leaf | Critics called them flat orange squares. Each leaf is a 6 × 4 grid, cupped along the midrib, with an alpha-masked procedural texture: ovate outline, stalk, midrib, paired side veins, browner rim and decay spots. Per-instance tints run from rust and ochre to dull olive and soaked dark brown (refs 08, 12). A procedural texture is used because there is no licensing question and the leaves cover only a few pixels each. |
| M7 lantern v2: the water reflects the lantern's paper, not the candle's point light (round 28) | The round-27 critics' main lantern complaint was a bright blob at the waterline, brighter than the paper. It was the point light's specular on the water: a small sphere whose implied radiance is about 70 times the paper's drawn brightness, so even a 2.5 % reflection outshone the lantern. The paper is kept unclipped on purpose (amber, not white), so its true mirror image would be invisible. The water is now on a light channel the candle skips. Its shader intersects each pixel's reflected ray, tilted by the ripple and rain normal, with the lantern's paper box (yaw-aligned, 1.2–9.7 cm above its base, dark tray below). It adds the paper's glow profile at 13 times the Fresnel weight, standing in for a real candle-lit paper's radiance. Cost: one ray–box test per water pixel. |
| M7 lantern v3: a fragmented reflection, a visible flame tip, thin frame lines (round 29) | Round 28's critics found the reflection "an intact ghost copy" at 55–60 % of the paper and the lantern still "an evenly glowing cube". The reflection's gain is roughly halved (13 → 7) and its ray takes 3.5 times the ripple and rain tilt, so it breaks into ragged fragments, as on rain-roughened water. The flame sits on a 2.5 cm candle, so its tip shows over the near rim through the open top: a hot core seen from this camera. Thin dark lines mark the paper's folds over the corner posts and rim (ref11). Firefly streaks are three times longer. Leaves go back to rust and browns, since olive read as pale coins. |
| M7 stops at round 28 (stop rule; rounds 29 and 30 rejected) | Round 29's dimmer, more broken reflection split the panel ("broken by ripples" against "nearly empty"). Round 30's shorter, softer light split it too, and the wider shadow filter added a dark wedge beside the lantern, likely from a seam in the point light's cube shadow map. The ship state is round 28. It keeps the shader change that tells the paper's inside from its outside by the panel's outward normal, not `gl_FrontFacing`, so the phone's Vulkan cannot swap the faces. The unresolved bank crescents are a lighting question for later: an area-light approximation for the lantern, rather than more tuning of a point light. |
| M8 post: thin-lens depth of field on the lantern, a vignette, and phone-like sensor noise with noise reduction in the app's own present pass (rounds 31–33) | Critics since M6 had called the render "pin-sharp, noise-free, a screen grab". The engine's film grain is a flat linear add, which is strongest in near-black after display encoding, the opposite of a phone. So the noise lives in `shaders/upscale.frag` instead, on the display image at the render's pixel size. It is strongest in the dark mid-tones, nearly clean in near-black, mostly luma, and its level was checked against the references (round 33 measured 3.1–3.5 against 3.2–4.45; round 34's heavier, coloured noise lost). Dark areas also blend toward a small blur with no sharpening, as a phone's noise reduction smears shadows. Exposure is +0.4 EV. Fireflies flit on their own and streak over about 1/8 s. Depth of field is f/2.8, low tier (16 taps, the phone's budget). A wider bloom (round 35) lost: "a real lens gives a tight core" (ref02). The present-pass work costs one full-screen pass already paid for (upscale and sharpen) plus 4 texture reads in the shadows. |
| M9 grade: AgX contrast 1.6 with no colour grading, and the water carrying the dusk sky (rounds 37–38) | Lifting the frame lost twice: a global exposure, blue-shadow and warm-gain grade (round 36, "a game night filter") and more ambient light (round 39, "an olive-teal night LUT" that showed the grass carpet). The darkness that wins hides the weakest assets. A steeper AgX curve gave true neutral blacks and a deeper amber pool (round 37), and the water's sky reflection now outshines the banks (round 38, water 27 to banks 9 in shot 8). Do not use the engine's colour-grading contrast in this scene. It pivots on linear mid-grey (0.18) and clamped the 0.005–0.02 ambient to black. The tone critics' remaining asks (glints, a glitter path, a halo in wet air, the full range of a real night exposure) need bright content, not a grade. |
| M10 sound: every sound synthesised offline in `tools/audio/synth_audio.py`, played through flutter_scene's audio layer with the SoLoud backend | The plan allows CC0 assets only. Generated audio is CC0 by construction and needs no download. Two loops play underneath (light rain on the pool at 0.55, the stream's burble at 0.35). Four short cues mark the game's events: a firefly caught, a knock on rock or bank scaled by impact, a leaf landing on the lantern, and a short finale on reaching the pool. Each cue's pitch varies by ±6 % so repeats don't sound stamped. Sound is off on the web (the capture harness) and in diagnostic safe mode. If audio fails to start, the game stays silent instead of breaking. The engine pauses sound in the background by default. Settings: on / low / off (0.8 / 0.35 / 0). |
| M10 ship: the final release is plain "Lantern" (`dev.lantern.lantern`) with no test menu; test builds keep their tags | `LANTERN_FINAL=1 tools/build_apk.sh final` sets the `dev.lantern.bringup=false` manifest flag, and the launcher then opens straight into the game. The bring-up menu, auto test and diagnostics stay in the code for tagged test builds, but players never see them. The release is signed with the debug keystore, as the plan says; a store release needs a real key. The final captures (`captures/final/`) come from the shipping code and match round 38 to within 0.1 luma on every shot; the clock-seeded grain accounts for the difference. |
| M10: depth of field off | The m9 phone screenshots showed whole stretches of bank smeared to the maximum blur radius behind a hard edge: the right half of the inner screen and a strip down the left of the cover screen. The browser captures and the M7 phone screenshots have none. At a 5 m camera distance the true blur is under a pixel almost everywhere, so a blur that size means the effect's depth input is wrong on the phone in those areas; the exact trigger can't be found without the device. In the browser, turning it off changed nothing measurable: the difference matches two runs with different grain, and fine detail moved under 1 % (round 31's critics never noticed it either). Off by default from m10b; `?dof=2.8` turns it back on in the browser. |
| M11.0 captures: at the critic's image size with the phone's detail, three in parallel | The critic packets cap images at 1600 px, but captures were half the screen size (1128 px inner, 540 px cover) rendered at 0.7–0.8 of that inside. Full screen size took 11 min a shot (2.5 h a round). Now: 0.64 of the screen size (1444 × 1603 inner, 691 × 1613 cover, the packet size), with the 3D scene rendered at that full size (`?rscale=1`), close to the phone's own detail (0.7 of 2256 px). The browser's software GL renders on about one core, so `tools/capture/capture_par.sh` runs three captures at once (about 40 min a round). Round 40 is the M10 final re-captured this way, as the baseline. |
| M11.0 references unchanged for now | I looked for references that match the game's view (a small stream at night, a lantern, seen from the bank). Openverse had used up its anonymous daily quota for this machine's shared address (1000 a day, retry in about 5 h); Commons returned lantern photos, but none from a matching view (close spherical lanterns, a skyline, a daytime shot). I tried Openverse again after five hours: its daily allowance was still used up, and the few results (WordPress, CC0) were unrelated landscapes. The reference set stays as you approved it; the new camera brings the game's view closer to ref02's in any case. |
| M11.1 camera: 45° pitch, 46–50° lens, about 2.5 m away (was 55°, 24–28°, 5 m) | A high angle, a long lens and no near objects are what make real photos look like miniatures (the "diorama effect"); critics called the framing "map-like" from M3 on. Each screen profile keeps the same width of stream at the lantern, so the lantern sits where it did, and about the same stretch ahead stays in view (1.3–1.5 m on the cover screen), while the stream behind recedes. The camera stands about 1.6 m above the water, like a person on the bank. `?pitch=` and `?lens=` change it in the browser. |
| M11.1 lantern 1.5× bigger (your choice; retail lanterns are about 15 cm) | Paper 9.6–10.2 cm wide and 12.75 cm tall. The collision radius, the firefly pickup reach (radius + 3 cm), rock gaps, the water's mirror box and the light's size scale with it. The same candle lights 2.25× the paper, so each patch of paper glows at 0.75 of before (the phone showed it nearly white); the light's softness grows with the emitter. The paper is now a grid that bows outward a few millimetres, with small wrinkles and an uneven rim, two or three fold creases per panel, a wet band with a tide line above the tray, and raindrops beaded on the outside. The 3–5 minute run test still passes. |
| M11 feature switches | Every M11 feature is on by default and has a switch (`glitter`, `rainfine`, `wetcoat`, `mist`, `plantfmat`, `grassm11`, all `=0` to turn off). A critic round turns off the features later systems add, so each round judges only its own change. One leak: ground and rocks now use the engine's "physical" model (for the clear coat), which round 41 cannot switch off; with the coat at 0 it should look the same. |
| M11.3 wet film as a clear coat | The engine's physical material model has a clear coat: a thin glossy layer over the rough base, lit by the lantern with its shadows. Ground: thicker on soil than on moss, full at the soaked margin and in puddles, plus beads of water (2–3 mm domes on a quarter of 8 mm cells) that each catch the lantern. Rocks: full in the splash band, thinner on moss, beads on upward faces. Leaves and plants get a thin coat too. Phone risk: whether the physical shader variant builds on the phone (the custom-ambient variant once did not); a test build checks it. |
| M11.5 plants in plant.fmat with wind; seven grass clumps in patches | Wind bends each plant from its root (square of the height), with slow gusts rolling across the bank, each plant's own sway and a flutter at the tips: about 10 % of the plant's height in a full gust (sheltered bank, light rain). The critics see stills, so the motion is judged by you on the phone. Back faces are lit by view direction (not the phone's unreliable front-face flag). Colour varies in broad patches; thin leaves pass some lantern light from behind. Grass: the four M6 clumps plus a tall sparse one, a short dense tuft and a flattened, mostly dead one, chosen by a slow noise field so like clumps grow together; dead blades use a straw half of the texture. Plant shadows stay cached (a few centimetres of sway, and only ferns cast the lantern's shadow), to spare the phone. |
| M11.1 v2: the sky corridor, a soft tray shade, real characters (round 43, +1.45) | Round 41's lower camera exposed two old shortcuts. The reflected treeline turned every ray under about 52° into foliage, and the far water now reflects at 20–35°, so it went pitch black; the treeline now drops along the stream's direction, where a real corridor between the banks opens to the sky (refs 02, 15). The candle holder's cast shadow showed as hard black shapes beside the lantern; the bed now darkens softly under it, wider with depth (the tray blocks the candle's light downward). The made-up glyphs read as fake CJK once legible: 平和 ("peace", common on tōrō nagashi) and 心 ("heart") in brushed strokes. The paper glows at 0.6 of M10 per patch with a stronger hot spot, so it no longer clips to white. |
| M11.2 glitter: the lantern's mirror broken by fine ripples, not sparse glints | Round 42's glints (one random facet per 8 mm cell, a sub-pixel dot) lit where expected but too rarely a whole pixel, and were invisible. A real glitter path is the light's reflection broken by ripples into many short fragments, stretched sideways by the oblique view (ref02). So fine drifting ripple slopes are added to the tilt the lantern's mirror uses; it costs one texture tap pair instead of per-cell hashing. Round 44 (+0.06) split the critics between "fragments, as real water" and "confetti"; both asked for thin horizontal glints in a column toward the camera, so v2 stretches the ripples across the stream and fades them past 0.6 m. |
| M11.2: no meniscus line | The water brightened its reflection by 30 % where it meets stone (M2), a bright meniscus line. From the old steep camera it never showed; from the new one it traced every rock with a thin white line "like a sticker edge" (rounds 43–44). At this distance a real meniscus is far too small to see. |
| M11 critics and usage | One critic run paused at the account's 5-hour usage limit and was resumed after the reset, from its saved work. |

## 8. Risks I'm watching

- **Web vs device.** Captures render through WebGL2/SwiftShader; the phone runs Vulkan. Your device captures win.
- **Planar reflection cost.** It's an extra scene render. If it's too expensive I fall back to SSR plus the HDRI with lantern glints from the point light.
- **Point-light cube shadows** on many casters. Mitigated with static-cached casters and caster channel masks.
- **flutter_scene web/native differences** in custom `.fmat` shaders. Both backends are built and checked every milestone.
- **Thermal behaviour** of a 4.1 mm phone can't be simulated here. The governor's thresholds will be tuned from your perf CSVs.

### M11 decisions (rounds 49–52)

- Round 49 (air v2, +0.09) kept. M11.4 then moved to the banks, the giveaway both critics ranked first, without a third air round.
- Phone: m11f draws the lantern's whole water reflection in the water shader (the planar mirror skips the lantern's solid parts), since the phone drew the mirrored paper dim brown (the "dark box"). m11g keeps the paper's creases and tide line at least one pixel wide (the "black dots"). Both confirmed on the phone.
- M11.5 stopped after rounds 50 (−0.08) and 51 (−0.02). The wind and the round 51 bank variety ship anyway: the user asked for them and confirmed the wind on the phone; on stills they tie with round 49.
- Round 52: drizzle lit by the lantern, within about 40 cm of it (`?rainlit=0` off), judged against round 51 (the shipping banks). The drops are kept out of the water's mirror (in it, each drop hid the sky and showed as a dark bar).
- Round 52 (lit drizzle) −0.59: off by default (`?rainlit=1`).
- Round 53, the shipping candidate (round 51 banks, no drizzle, no wet film, the lantern's standing lean), tied round 51 (+0.00): final captures and final release. M11 shipped; awaiting the user's sign-off.

### After M11 (user reports, m11i)

- **Spin off the banks.** A glancing hit turned the lantern the wrong way: the kick in `_impact` was written for y up, but sim y runs down the screen. Sign flipped. Now it turns clockwise off the left bank and anticlockwise off the right one, the way friction at the contact point would turn it. A unit test pins the direction.
- **Plants give way to the lantern.** The plant shader leans a whole tuft away from the lantern when the tuft is tall enough to reach it (root within 10 cm plus 0.7 × the plant's height), bending from the root. Any part of a blade below the lantern's top and still within 10 cm of its centre is then moved out to that radius, so blades wrap round the box. The first version pushed only the upper half of blades within 10 cm, which left the lower blades crossing the paper in a clump. `?ppush=0` turns it off. This is a vertex-only effect, so it costs no extra pass. Not judged by the critics: it only shows in motion, and the user asked for it.
- Capture harness: `?bankx=-1|1` puts the lantern against the left or right bank at the shot's moment, for checking the push.
- **Standing instruction (user, after m11i):** "At the end do not create another apk." From now on, finishing a piece of work means commit and push only: no new test build and no rebuilt final release unless the user asks for one.

### M12: the five next steps (user: "When it comes to the improvements, do all 5")

The five items from FINAL_REPORT "What would raise the score next", done in order of cost, each judged by the blind paired panel against the best round so far, with the usual ratchet and stop rule. Each new feature sits behind a switch (off until its round is kept), so a lost round costs nothing.

1. **Lantern paper v3** (`?paper3=`, round 54): light that falls off with distance from the flame (cos/d², softened by scattering), cream at the core and amber at the rim, washi formation, shadows of the corner sticks and the folded cuff, greyer ink soaked into the fibres, and a small halation glow over the paper (`?halation=`).
2. **Soft candle light** (`?softlight=1`): the light 0.55 as strong near the lantern, reaching 1.1 m instead of being cut off at 0.65 m, a larger emitter and wider penumbrae.
3. **Rain carried by the water** (`?rain2=1`): rings 2.2 times as dense plus two more mid-size layers, crowns as rings that stand for only 0.03 s (the first preview, at 0.16 s, read as glitter), and streaky rippled wakes behind rocks.
4. **Wet features** (`?puddles=1`): still puddles in bank hollows that mirror the sky, each with a soaked rim; small pools on level stone tops.
5. **Bank content** (`?banks3=1`): scanned Poly Haven grass clumps (two sets, eight shapes) in patches, broad-leaved rosettes and nettles near the water, moss cushions with relief (lumpy domes shaded like the stones' moss), and fallen leaves lying on the ground. The phone budget is respected: the scanned clumps replace only a share of the procedural tufts, with the lighter variants.
- No APK at the end (user instruction).
- Round 54 (paper v3) lost −0.23: both critics saw salmon paper and faint ink ("a glowing decal"), and neither noticed the halation. Both now default off. Second attempt, **paper v3b** (round 56): cream paper that turns near-white only in the hot zone low in the box, the warm tone kept to the base band, and the ink as dark as before v3. Halation goes along at the same strength, since it cost nothing visible.
- Round 55 (soft light) lost −0.09: the critics split on its longer reach. Second attempt after the paper round: the same light with a 0.85 m reach (`&softlight=1&lrange=0.85`).
- Paired critic packets are built without `captures/device/` again (an empty folder in its place), as its README says; rounds 54 and 55 included it by mistake.
- Round 56 (paper v3b) lost −0.38: the halation read as a bloom filter and the whiter paper as flat. M12.1 stops by the rule; the paper ships as in round 53.
- Soft light v2 (round 57), from rounds 55 and 56: a steeper falloff (d^-3, the engine's `falloffExponent`) under a 0.75 m window, matched to the old light at 15 cm (strength 0.15; a preview matched at 22 cm barely changed the bank band 0.3 m out). Less light beyond 30 cm, and a soft tail to 0.7 m in place of the cut at 0.65 m. The critics asked for both "almost nothing on the far bank" and "no defined edge"; d^-3 gives both, where a longer d^-2 window (v1) gave the stripe on the far bank.
- Round 57 (soft light v2) +0.02, kept: on by default. M12.2 stops (rounds 55 and 57 both under +0.3). Later rounds build on it (`&softlight=1&lint=0.15` on the round 57 web build).
- Round 58 (rain carried by the water) lost −0.65: the dense rings and crowns read as stamped bubbles, and the wake grain as frosted glass. Second attempt (round 59, rain v2): only the fine pocking gets denser and a little stronger; v1's extra ring layers, crown rings and wakes are dropped (they stay in git history).
- Round 59 (rain v2) −0.05, rejected: M12.3 stops (rounds 58 and 59 under +0.3); `rain2` stays off. Critics now point at the lantern's reflection (a soft blob where photos show a broken column of glints), which belongs to the water's reflection model and is outside the five steps; noted for the report.
- Round 60 (wet features, M12.4): `?puddles=1` on round 57's base (soft light on, rain2 off).
- Round 60 (puddles) +0.30 (+0.297), kept: on by default. One more wet round allowed by the stop rule. The banks go first (round 61, `?banks3=1` on round 60's base) as the largest expected gain, then wet v2 (round 62): small sharp glints on stone edges and leaves that catch the lantern, rain rings in the puddles.
- Round 61 (banks) +0.06, kept: on by default. One more bank round (63) allowed. Round 62 is wet v2 (`?wet2=1`) on round 61's base.
- Round 62 (wet v2) +0.05, kept: on by default; M12.4 stops (rounds 60 and 62 under +0.3). Round 63 (banks v2, `?banks4=1`) on round 62's base; its first launch, before round 62 was scored, lacked wet v2 and was restarted.

- Round 63 (banks v2) +0.08, kept: on by default (`banks4`). M12.5 stops (rounds 61 and 63 under +0.3), so all five M12 steps are done. Kept in M12: soft light v2 (57), puddles and pools (60), the new bank content (61, 63) and wet v2 (62). Not kept: paper v3 and v3b, soft light v1, rain v1 and v2; their switches stay in the code, off. No APK, as asked: the M12 changes are in source and the web captures only.
- After M12 the user asked: "Give me the apk". The final release (`releases/lantern-final-release.apk`, plain "Lantern", no test menu) was rebuilt with all of M12; no tagged m12 test build, since only one APK was asked for. The previous final release (M11) is replaced; m11i in `releases/` is the M11 look for a side-by-side comparison.
- User report on the M12 final release (screenshots): "Artifacts around the lantern when the plants are 'bent'", and grass still going through the lantern's walls. Cause: m11i's push snapped every vertex inside 10 cm out to the circle, each in its own direction, folding the scanned grass cards; blade edges between unmoved vertices could still cross the box. Fix: a smooth per-tuft push (slide out from under the lantern, lean away, then a tanh compression of the tuft's lantern side toward its root so blades stop at an 8.5 cm circle, which clears the paper's corners). `?pmode=1` keeps the old snap. Checked in the browser with the lantern pressed 1.5 bank-widths into the grass (`?bankx=-1.5`): no blades on the paper, no torn cards. The stair-stepped edges in the screenshots also appear at a 45 % render scale in the browser, so part of what the user saw is the governor lowering resolution, likely under the denser M12 banks; not measured here. Final release rebuilt (the user is testing on the phone).

### M13: the phone fixes and the glint column (user: "Do those 4 and above")

1. Phone load: nettles, sorrel and rosettes simplified with `tools/bake/decimate_plants.py` (quadric collapse that keeps original vertices, so UVs and normals stay exact): about 4.9 M of the course's ~12 M plant triangles gone, silhouettes matching to 84–98 %. The look of the banks is unchanged (round 64 critics).
2. Bead glints: dim with distance like the light (d^-3, matched at 12 cm), 13 mm cells with 4–6 mm beads at 16 % within 45 cm, on stones only along the rims (`?glint3=0`: M12).
3. Puddles: where a puddle near the lantern looks back toward it, the engine's specular goes (it drew a broad pale disc, the 11 cm emitter widening the lobe) and the lantern's own box is mirrored there instead (`?pmirror=0`: M12).
- Round 64 (1–3 together, plus the smooth push) −0.05, spread 0.09: a tie. Kept: they are fixes for what the user saw on the phone, and the only cost a critic named is fewer far glints, which is the change intended (on the phone they read as dust).
4. The lantern's reflection as discrete glints (`?glints=1`): short-lived facets tilted at random round the ripple slope (Gaussian, `gsig2`), each drawing the lantern's box only when its reflected ray meets it; footprints merge near the lantern and thin out into sideways dashes further away. The smooth mirror image stays at 30 % beneath them. Judged by the panel against round 64.
- Round 65 (v4, cells) −0.27: rejected. The critics read the facets as "a particle system", "a regular lattice" and "sparks" fanned over dark water; they asked for a short streak joined to the lantern's base, broken by sideways squiggles along the ripples.
- Round 66 (v5c) +0.08, spread 0.16: **kept**, on by default (`?glints=0`: round 64). No cells: a continuous ripple field (3.6 × 11 and 6.2 × 19 per metre, stretched across the view, as differences of two samples so the phone's decoding cancels) tilts each point, four times more along the view than across it, and the lantern's box is mirrored wherever the tilted ray meets it. That breaks the column into horizontal bands with wavy edges and fragments trailing below it, while it stays the lantern's width. The smooth image is kept at 25 % beneath it. Two previews on the way showed what does not work: higher frequencies (47–76 per metre) sampled the texture below its mip detail, which averaged the tilt away and left a solid mirrored box. Critic b: "a brighter warm column the width of the lantern, running straight down from its base ... closer to [ref11], but still too soft and too short". Critic a saw no difference.
- M13.4 stopped by rule (rounds 65 and 66 both under +0.3). M13 done.

### M14: more lifelike (user: "Go and do all", plus "make the lantern disrupt the water as well")

Six steps, each a URL switch judged by the blind panel against the best round, kept only if it gains; each stops after two rounds in a row under +0.3. Order: the user's own ask first, then by the critics' expected gain.

1. **The lantern in the water** (`?lwake=1`): an 8 mm draft (the tray sat exactly at the surface, so every bob lifted it clear: the "hovering" the user saw); capillary rings shed as it bobs and as it moves through the water, a bow swell and stern dip, a meniscus round the tray. Decisions: the rings are computed in the shader from the lantern's current velocity *through the water* (velocity minus the current), not from a stored history, so the trail is the same on the phone and in captures and costs no state; a ring born a seconds ago is centred at -rel * a. Faster than the rings spread (~17 cm/s, a full nudge gives ~23 cm/s) their envelope is the V of a wake, as on real water. A lantern simply carried by the current makes no wake (as in reality); bobbing still sheds faint rings.
2. **Moving water**: current lines, V wakes behind rocks, foam where water piles against stone.
3. **Wet rocks**: sky sheen on upward faces, a dark waterline band, small edge highlights, nothing on the vertical faces (the M11 wet film lost as a uniform layer).
4. **Candle**: a hotter glow low in the box fading upward, a faint flicker; the paper itself unchanged.
5. **Rain rings**: varied size and age, overlapping; not denser (M12.3 lost twice on density).
6. **Grass mat**: mixed blades and dead stems, watching the phone's triangle count (M13.1).

The final APK is rebuilt at the end, as the user is testing on the phone.

**Results** (CRITIC_LOG, rounds 67–77; the final build is round 73):

| Step | Rounds | Outcome |
|---|---|---|
| 1. Lantern in the water | 67 +0.03, 68 +0.05 | **kept** (`lwake`, `lwv2` on) |
| 2. Moving water | 69 −0.11, 70 +0.00 | off (`flow2`, `wakev3`) |
| 3. Wet rocks | 71 +0.00, 72 −0.91 | off (`wet3`) |
| 4. Candle | 73 +0.01, 74 −0.16 | **kept** at round 73 (`candle` 1) |
| 5. Rain rings | 75 −0.04, 76 −0.08 | off (`rain3`) |
| 6. Grass mat | 77 −0.02 | off (`thatch`) |

Decisions:
- **Rock wakes v3** follow the current's heading averaged on a ring round each rock: the local direction bends round the stone and curled the trail into rings (first v3 preview). Still lost; the critics split on whether flow-aligned chop reads as current or as a tiled texture.
- **Wet rocks v2** at `wet3=2` was a deliberate overshoot after v1 was invisible at critic size. It read as foil, so the effect has no working middle at this view: the Fresnel term is 2–4 % looking down, and anything strong enough to see lights the ground textures' patterns too.
- **Grass mat: stopped after one round** rather than two. It costs about 1 M triangles. It lost by hiding the puddles' sky sheen, and a sparser retry would be cheaper but less visible. The critics' bank complaint is about the clumps' shape and spacing, not the bare ground between them.
- **All rejected switches stay in the code, off**, as with earlier milestones: `?flow2=1&wakev3=1`, `?wet3=1|2`, `?candle=2`, `?rain3=1|2`, `?thatch=1`.
- **The phone cost of what shipped:** the lantern waves add one loop of 8 rings plus a box distance per water pixel within 60 cm of the lantern. The candle is a few more ALU ops on the paper. Neither adds draws, textures or geometry.


### M15: the giveaways every M14 critic named (user: "Continue")

M14's additions over existing surfaces lost or tied; the critics' standing complaints point at replacing things instead. Order by how often they were named in rounds 67–77, same loop and stop rule as M14:

1. **Lantern sparkle** (`?sparkle=`): the lantern as a small light seen in many tiny facets, each lit only if its slope sends the eye's ray into the paper (within the paper's angular size of the half vector). A solid core under the lantern breaking into sparse, hard-edged, clipping dashes toward the camera. Decision: an analytic half-vector test, not a ray into the mirrored box (the M13 approach), because the box test only ever tilts a smooth image; the window here is a small fraction of the slope spread, so most of the water misses and the hits are sharp.
2. **See-through shallows**: at this steep view water reflects 2–4 %, so the bed should show through the dark reflections, the mirror strongest toward the far water (two M14 critics).
3. **New grass clumps**: fewer, more varied clumps with uneven spacing in place of the identical, evenly spaced ones (the mat between them lost in round 77).

The final APK is rebuilt at the end.

**M15 results** (CRITIC_LOG rounds 78–82):

- Sparkle kept at round 78 (+0.04; `sparkle` defaults to 6). The v3 area source (`?spw=0.05`, round 80, +0.00) is in the code, off.
- Shallows rejected twice: round 79 −0.22 (mirror cut and bed lift), round 81 −0.13 (absorption only). `clear` stays 0.
- Grass stands rejected: round 82 +0.00. `stands` stays 0; the two new clump shapes (tall wispy, broad sedge) are only used by it.

Decisions:
- Grass stopped after one round (not the rule): ±0.06 from both critics; their bank complaint moved to the ground texture and moss, and a denser try would cost triangles.
- Final build is round 78. Next candidates, in FINAL_REPORT: a camera look (grain, halation), a new ground texture and fibrous moss, rain in the air.
