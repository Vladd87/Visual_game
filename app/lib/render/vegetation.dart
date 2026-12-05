import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import '../sim/course.dart';
import '../sim/vec2.dart';
import 'rock_layout.dart';
import 'terrain.dart';

/// M6 vegetation: CC0 plant scans (Poly Haven fern_02 and shrub_sorrel_01,
/// baked by tools/bake/bake_plants.py) and procedural grass clumps,
/// scattered over the banks so they are no longer a flat, tiled carpet and
/// the waterline is broken by plants (critics, every panel since M3).

/// One baked plant (see tools/bake/bake_plants.py for the format).
class PlantModel {
  PlantModel(this.kind, this.radius, this.height, this.geometry);

  /// Source index: 0 = fern_02 (four variants), 1 = shrub_sorrel_01 (clump).
  final int kind;

  /// Horizontal half-extent and height, metres, as baked.
  final double radius, height;
  final MeshGeometry geometry;
}

/// Loads assets/plants/plants.bin.
Future<List<PlantModel>> loadPlants() async {
  final data = await rootBundle.load('assets/plants/plants.bin');
  final bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  final buf = Uint8List.fromList(bytes).buffer;
  final bd = ByteData.view(buf);
  if (String.fromCharCodes(bytes.sublist(0, 4)) != 'LPL1') {
    throw StateError('plants.bin: bad magic');
  }
  final count = bd.getUint32(4, Endian.little);
  var o = 8;
  Float32List floats(int n) {
    final v = Float32List.fromList(Float32List.view(buf, o, n));
    o += n * 4;
    return v;
  }

  final out = <PlantModel>[];
  for (var i = 0; i < count; i++) {
    final kind = bd.getUint32(o, Endian.little);
    final nv = bd.getUint32(o + 4, Endian.little);
    final ni = bd.getUint32(o + 8, Endian.little);
    final r = bd.getFloat32(o + 12, Endian.little);
    final h = bd.getFloat32(o + 16, Endian.little);
    o += 20;
    final pos = floats(nv * 3);
    final nrm = floats(nv * 3);
    final uv = floats(nv * 2);
    final idx = List<int>.from(Uint16List.view(buf, o, ni));
    o += ni * 2;
    o += (-ni * 2) % 4;
    out.add(PlantModel(kind, r, h, MeshGeometry.fromArrays(positions: pos, normals: nrm, texCoords: uv, indices: idx)));
  }
  return out;
}

/// A clump of grass blades rising from a small base and arching outward,
/// each a tapering strip of three segments. UV v runs base (0) to tip (1)
/// for a darker base and paler tip; u runs across the blade.
/// M11: seven clump shapes instead of four, so the banks are no longer one
/// tuft repeated (critics' top giveaway since M6): the four M6 clumps, a tall
/// sparse one, a short dense tuft and a flattened, mostly dead one. Dead
/// blades are shorter, droop more and use the straw half of the texture.
/// M15.3: two more, used only by grass stands (`?stands=1`): a tall wispy
/// grass and a broad-bladed sedge.
const int grassClumpVariants = 9;

MeshGeometry buildGrassClumpVariant(int s) => switch (s) {
      0 || 1 || 2 || 3 => buildGrassClump(101 + s, blades: 16 + 4 * s, height: 0.09 + 0.02 * s, dead: 0.12),
      4 => buildGrassClump(211, blades: 10, height: 0.2, dead: 0.2, leanMin: 0.35),
      5 => buildGrassClump(223, blades: 28, height: 0.07, dead: 0.05, spread: 0.012),
      6 => buildGrassClump(237, blades: 14, height: 0.08, dead: 0.7, leanMin: 0.6),
      7 => buildGrassClump(241, blades: 9, height: 0.27, dead: 0.25, leanMin: 0.15, width: 0.7),
      8 => buildGrassClump(257, blades: 12, height: 0.14, dead: 0.1, leanMin: 0.3, width: 2.2, spread: 0.01),
      // M14.6: thatch, the low mat of short, mostly dead and flattened
      // blades that fills the ground between stands (refs 03, 04).
      _ => buildGrassClump(311, blades: 16, height: 0.04, dead: 0.6, leanMin: 0.8, spread: 0.035),
    };

MeshGeometry buildGrassClump(int seed,
    {int blades = 14, double height = 0.13, double dead = 0.0, double leanMin = 0.25, double spread = 0.018, double width = 1.0}) {
  final rnd = math.Random(seed);
  const segs = 3;
  final pos = <double>[];
  final nrm = <double>[];
  final uv = <double>[];
  final idx = <int>[];
  for (var b = 0; b < blades; b++) {
    final az = rnd.nextDouble() * math.pi * 2;
    final dir = vm.Vector3(math.cos(az), 0, math.sin(az));
    final side = vm.Vector3(-dir.z, 0, dir.x);
    final base = dir * (rnd.nextDouble() * spread);
    final isDead = rnd.nextDouble() < dead;
    final h = height * (0.55 + 0.6 * rnd.nextDouble()) * (isDead ? 0.8 : 1.0);
    // How far the tip arches out, x height; dead blades droop further.
    final lean = leanMin + 0.55 * rnd.nextDouble() + (isDead ? 0.35 : 0.0);
    final w0 = (0.0028 + 0.0022 * rnd.nextDouble()) * width;
    final first = pos.length ~/ 3;
    for (var s = 0; s <= segs; s++) {
      final t = s / segs;
      // Arch: rises, then bends outward more toward the tip.
      final p = base + dir * (lean * h * t * t) + vm.Vector3(0, h * (t - 0.25 * t * t * lean), 0);
      final w = w0 * (1 - t * 0.92);
      final tangent = (dir * (2 * lean * t) + vm.Vector3(0, 1 - 0.5 * t * lean, 0))..normalize();
      final n = side.cross(tangent)..normalize();
      for (final k in const [-1.0, 1.0]) {
        final q = p + side * (w * k);
        pos.addAll([q.x, q.y, q.z]);
        nrm.addAll([n.x, n.y, n.z]);
        // Living blades sample the left half of the texture, dead the right.
        uv.addAll([isDead ? (k < 0 ? 0.6 : 0.9) : (k < 0 ? 0.1 : 0.4), t]);
      }
    }
    for (var s = 0; s < segs; s++) {
      final a = first + s * 2;
      idx.addAll([a, a + 1, a + 2, a + 1, a + 3, a + 2]);
    }
  }
  return MeshGeometry.fromArrays(
    positions: Float32List.fromList(pos),
    normals: Float32List.fromList(nrm),
    texCoords: Float32List.fromList(uv),
    indices: idx,
  );
}

/// What a placement draws.
/// M12.5 banks v3: scanned grass clumps (Poly Haven grass_medium_01/02),
/// dock-like rosettes (weed_plant_02), nettles, moss cushions with relief and
/// fallen leaves on the ground.
enum PlantKind { fern, sorrel, grass, edgeGrass, scanGrass, weed, nettle, moss, litter }

class PlantPlacement {
  PlantPlacement(this.kind, this.variant, this.d, this.transform, this.tint);
  final PlantKind kind;

  /// Fern model 0-3, grass clump 0-3 (sorrel has one).
  final int variant;

  /// Stream distance, for chunking.
  final double d;
  final vm.Matrix4 transform;
  final vm.Vector4 tint;
}

double _hash(int a, int b, int s) {
  var h = (a * 73856093) ^ (b * 19349663) ^ (s * 83492791);
  h = (h ^ (h >> 13)) * 1274126177;
  h = h ^ (h >> 16);
  return (h & 0xffffff) / 0x1000000;
}

/// Smooth value noise in [0, 1] at [p] (metres) with cells of [cell] m.
double _noise(V2 p, double cell, int salt) {
  final x = p.x / cell, y = p.y / cell;
  final ix = x.floor(), iy = y.floor();
  final fx = x - ix, fy = y - iy;
  final ux = fx * fx * (3 - 2 * fx), uy = fy * fy * (3 - 2 * fy);
  final a = _hash(ix, iy, salt), b = _hash(ix + 1, iy, salt);
  final c = _hash(ix, iy + 1, salt), d = _hash(ix + 1, iy + 1, salt);
  return (a + (b - a) * ux) * (1 - uy) + (c + (d - c) * ux) * uy;
}

/// Patchiness: grass grows in clumped stands with bare gaps, not as an
/// even sprinkle (PLAN.md: never "regularly spaced").
double _patch(V2 p, int salt) => 0.65 * _noise(p, 0.7, salt) + 0.35 * _noise(p, 0.23, salt + 1);

double _smooth(double e0, double e1, double x) {
  final t = ((x - e0) / (e1 - e0)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

/// Deterministic scatter over the banks of [c].
///
/// Zones by distance [out] outside the (noisy) water's edge:
///  - 0-12 cm: dense grass leaning over the water, which breaks the
///    knife-cut edge critics flagged (refs 01, 09, 13);
///  - 10 cm-1.2 m: ferns in loose groups (ref 04);
///  - 5 cm-2 m: low sorrel patches as ground cover;
///  - 12 cm-2.5 m: scattered grass clumps.
/// Nothing grows inside a rock's footprint.
List<PlantPlacement> vegetationPlacements(Course c, List<RockPlacement> rocks,
    {int fernVariants = 4,
    int grassVariants = 4,
    bool banks2 = false,
    bool banks3 = false,
    bool banks4 = false,
    int scanGrassVariants = 0,
    int weedVariants = 0,
    int nettleVariants = 0,
    bool thatch = false,
    bool stands = false}) {
  final out = <PlantPlacement>[];
  const span = 2.6;

  bool clearOfRocks(V2 p, double r) {
    for (final pl in placementsNear(rocks, p.y - 1.0, p.y + 1.0)) {
      final dx = p.x - pl.rock.pos.x, dy = p.y - pl.rock.pos.y;
      final lim = pl.reach * 1.05 + r;
      if (dx * dx + dy * dy < lim * lim) return false;
    }
    return true;
  }

  double outside(V2 p) => -(c.clearance(p) + shoreNoise(p));

  // M11 banks v2 (round 51): critics still saw "copies of one tuft at an
  // even spacing, all the same height" (round 50). Grass now grows taller
  // in some stretches and short in others (zones about half a metre
  // across), every tuft leans its own way, and in dense stands tufts merge
  // into clusters with more bare ground between stands.
  double heightZone(V2 p) => banks2 ? 0.55 + 0.9 * _noise(p, 0.45, 23) : 1.0;

  // M11: clump shapes grow in patches, as real grass does: dry, flattened
  // clumps gather in some places, tall sparse or short dense tufts in
  // others, the four M6 clumps between.
  int grassVariant(V2 p, int i, int j, double r) {
    if (grassVariants < grassClumpVariants) return (r * 97).floor() % grassVariants;
    final vn = _noise(p, 0.9, 17);
    final k = _hash(i, j, 8);
    if (vn > 0.66 && k < 0.6) return 6;
    if (vn < 0.32 && k < 0.5) return k < 0.25 ? 4 : 5;
    return (r * 97).floor() % 4;
  }

  void place(PlantKind kind, int variant, V2 p, double scale, double yaw,
      {double tiltX = 0, double tiltZ = 0, double sink = 0.004, vm.Vector3? scale3, vm.Vector4? tintOverride}) {
    final y = groundHeight(c, p) - sink;
    final q = vm.Quaternion.axisAngle(vm.Vector3(0, 1, 0), yaw);
    if (tiltX != 0 || tiltZ != 0) {
      q.setFrom(vm.Quaternion.axisAngle(vm.Vector3(1, 0, 0), tiltX) * vm.Quaternion.axisAngle(vm.Vector3(0, 0, 1), tiltZ) * q);
    }
    final hue = _hash((p.x * 1000).round(), (p.y * 1000).round(), 7);
    final lum = 0.78 + 0.4 * _hash((p.x * 1000).round(), (p.y * 1000).round(), 11);
    final tint = vm.Vector4(lum * (0.96 + 0.1 * hue), lum, lum * (1.04 - 0.1 * hue), 1);
    out.add(PlantPlacement(kind, variant, p.y,
        vm.Matrix4.compose(vm.Vector3(p.x, y, -p.y), q, scale3 ?? vm.Vector3.all(scale)), tintOverride ?? tint));
  }

  // M12.5: a share of the procedural tufts become scanned clumps.
  final useScan = banks3 && scanGrassVariants > 0;
  bool scanHere(int i, int j, double share) => useScan && _hash(i, j, 21) < share;
  int scanVariant(int i, int j) => (_hash(i, j, 22) * scanGrassVariants).floor() % scanGrassVariants;

  final dEnd = c.endD + 2.0;
  // Fine grid: grass.
  const g = 0.07;
  for (var i = (-2.5 / g).floor(); i * g < dEnd; i++) {
    final d0 = i * g;
    final cx = c.centerX(d0.clamp(0.0, c.length));
    for (var j = (-span / g).floor(); j * g <= span; j++) {
      final jx = _hash(i, j, 1), jy = _hash(i, j, 2);
      final p = V2(cx + (j + jx) * g, d0 + jy * g);
      final o = outside(p);
      if (o < -0.01) continue;
      final r = _hash(i, j, 3);
      final patch = _patch(p, 5);
      if (o < 0.12) {
        // Dense along the waterline, with gaps where the bank is bare mud.
        if (r > 0.25 + 0.65 * _smooth(0.3, 0.6, patch)) continue;
        if (!clearOfRocks(p, 0.03)) continue;
        // Lean toward the water: tilt about the bank's tangent.
        final e = 0.02;
        final gx = c.clearance(V2(p.x + e, p.y)) - c.clearance(V2(p.x - e, p.y));
        final gy = c.clearance(V2(p.x, p.y + e)) - c.clearance(V2(p.x, p.y - e));
        final len = math.sqrt(gx * gx + gy * gy) + 1e-9;
        final wx = gx / len, wz = -gy / len; // world x/z toward the water
        final lean = 0.25 + 0.3 * _hash(i, j, 4);
        if (scanHere(i, j, 0.25)) {
          place(PlantKind.scanGrass, scanVariant(i, j), p, (0.9 + 0.5 * _hash(i, j, 5)) * heightZone(p),
              _hash(i, j, 6) * math.pi * 2,
              tiltX: wz * lean, tiltZ: -wx * lean);
          continue;
        }
        place(PlantKind.edgeGrass, grassVariant(p, i, j, r), p, (1.1 + 0.7 * _hash(i, j, 5)) * heightZone(p),
            _hash(i, j, 6) * math.pi * 2,
            tiltX: wz * lean, tiltZ: -wx * lean);
      } else if (o < 2.5) {
        // M15.3: grass in stands instead (below); a few loners between.
        if (stands) {
          if (r > 0.012 || !clearOfRocks(p, 0.03)) continue;
          place(PlantKind.grass, grassVariant(p, i, j, r), p, (0.6 + 0.6 * _hash(i, j, 5)) * heightZone(p),
              _hash(i, j, 6) * math.pi * 2);
          continue;
        }
        // Stands of grass (up to most cells) separated by bare patches.
        final density = banks2
            ? 0.75 * _smooth(0.5, 0.68, patch) * (1 - 0.4 * (o / 2.5)) + 0.015
            : 0.85 * _smooth(0.45, 0.7, patch) * (1 - 0.4 * (o / 2.5)) + 0.02;
        if (r > density) continue;
        if (!clearOfRocks(p, 0.03)) continue;
        final variant = grassVariant(p, i, j, r);
        final size = (0.8 + 0.7 * _hash(i, j, 5)) * heightZone(p);
        if (!banks2) {
          place(PlantKind.grass, variant, p, size, _hash(i, j, 6) * math.pi * 2);
          continue;
        }
        // M12.5: scanned clumps grow in their own patches, not sprinkled.
        if (scanHere(i, j, 0.5 * _smooth(0.35, 0.6, _noise(p, 0.7, 29)))) {
          final a = _hash(i, j, 13) * math.pi * 2;
          final lean = 0.05 + 0.15 * _hash(i, j, 12);
          place(PlantKind.scanGrass, scanVariant(i, j), p, (0.8 + 0.6 * _hash(i, j, 5)) * heightZone(p),
              _hash(i, j, 6) * math.pi * 2,
              tiltX: math.cos(a) * lean, tiltZ: math.sin(a) * lean);
          continue;
        }
        // Each tuft leans its own way; dry, flattened clumps lean far.
        final a = _hash(i, j, 13) * math.pi * 2;
        final lean = (variant == 6 ? 0.35 : 0.06) + 0.22 * _hash(i, j, 12);
        place(PlantKind.grass, variant, p, size, _hash(i, j, 6) * math.pi * 2,
            tiltX: math.cos(a) * lean, tiltZ: math.sin(a) * lean);
        // Dense stands: a second, smaller tuft grown into the first.
        if (patch > 0.6 && _hash(i, j, 14) < 0.45) {
          final b = _hash(i, j, 15) * math.pi * 2;
          final off = 0.015 + 0.02 * _hash(i, j, 16);
          final q = V2(p.x + math.cos(b) * off, p.y + math.sin(b) * off);
          final v2 = (variant + 1 + (_hash(i, j, 17) * 3).floor()) % 7;  // the M11 shapes only
          final l2 = 0.1 + 0.25 * _hash(i, j, 18);
          place(PlantKind.grass, grassVariants < grassClumpVariants ? v2 % grassVariants : v2, q, size * (0.55 + 0.3 * _hash(i, j, 19)),
              _hash(i, j, 20) * math.pi * 2,
              tiltX: math.cos(b) * l2, tiltZ: math.sin(b) * l2);
        }
      }
    }
  }
  if (stands) _grassStands(c, place, clearOfRocks, outside, heightZone, dEnd, span, scanGrassVariants: useScan ? scanGrassVariants : 0);
  // Coarse grids: ferns and sorrel.
  for (final (kind, cell, oMin, oMax, prob) in const [
    (PlantKind.fern, 0.42, 0.08, 1.4, 0.55),
    (PlantKind.sorrel, 0.22, 0.04, 2.2, 0.75),
  ]) {
    final salt = kind.index * 31;
    for (var i = (-2.5 / cell).floor(); i * cell < dEnd; i++) {
      final d0 = i * cell;
      final cx = c.centerX(d0.clamp(0.0, c.length));
      for (var j = (-span / cell).floor(); j * cell <= span; j++) {
        final p = V2(cx + (j + _hash(i, j, salt + 1)) * cell, d0 + _hash(i, j, salt + 2) * cell);
        final o = outside(p);
        if (o < oMin || o > oMax) continue;
        // Ferns favour the moist ground near the water and grow in groups;
        // sorrel carpets the gaps between grass stands.
        final pr = kind == PlantKind.fern
            ? prob * (1.2 - 0.6 * (o / oMax)) * _smooth(0.35, 0.65, _noise(p, 1.1, 9))
            : prob * (1 - _smooth(0.4, 0.62, _patch(p, 5)));
        if (_hash(i, j, salt + 3) > pr) continue;
        if (kind == PlantKind.fern) {
          final v = (_hash(i, j, salt + 4) * fernVariants).floor() % fernVariants;
          if (!clearOfRocks(p, 0.12)) continue;
          place(kind, v, p, 0.45 + 0.45 * _hash(i, j, salt + 5), _hash(i, j, salt + 6) * math.pi * 2, sink: 0.01);
        } else {
          if (!clearOfRocks(p, 0.08)) continue;
          place(kind, 0, p, 1.0 + 0.8 * _hash(i, j, salt + 5), _hash(i, j, salt + 6) * math.pi * 2, sink: 0.002);
        }
      }
    }
  }
  if (banks3) _banks3Extras(c, out, place, clearOfRocks, outside, dEnd, span, weedVariants, nettleVariants, v2: banks4);
  // M14.6: the thatch mat between the grass stands (variant
  // grassClumpVariants), so no bare ground shows between clumps (critics:
  // "evenly spaced clumps over a clover-like ground"). Mostly in the gaps
  // the stands leave; out to 1.3 m from the water, where the camera sees.
  if (thatch) {
    const g = 0.085;
    for (var i = (-2.5 / g).floor(); i * g < dEnd; i++) {
      final d0 = i * g;
      final cx = c.centerX(d0.clamp(0.0, c.length));
      for (var j = (-span / g).floor(); j * g <= span; j++) {
        final p = V2(cx + (j + _hash(i, j, 601)) * g, d0 + _hash(i, j, 602) * g);
        final o = outside(p);
        if (o < 0.02 || o > 1.3) continue;
        final gap = 1 - _smooth(0.5, 0.68, _patch(p, 5));
        final pr = 0.25 + 0.55 * gap;
        if (_hash(i, j, 603) > pr || !clearOfRocks(p, 0.02)) continue;
        final a = _hash(i, j, 604) * math.pi * 2;
        final lean = 0.1 + 0.2 * _hash(i, j, 605);
        place(PlantKind.grass, grassClumpVariants, p, 0.8 + 0.7 * _hash(i, j, 606), _hash(i, j, 607) * math.pi * 2,
            tiltX: math.cos(a) * lean, tiltZ: math.sin(a) * lean, sink: 0.006);
      }
    }
  }
  return out;
}

/// M15.3: grass grows in stands (tussocks), not one tuft per grid cell:
/// critics kept seeing "evenly spaced clumps" (rounds 50-77). Stand centres
/// on a coarse jittered grid, most cells empty; each stand has one character
/// (lush and tall, short and dense, dry and flattened, sedge, scanned) and
/// 3-14 tufts packed toward its middle, the tallest at the centre, so the
/// banks show clusters of very different sizes with bare ground between.
void _grassStands(Course c, _Place place, bool Function(V2, double) clearOfRocks, double Function(V2) outside,
    double Function(V2) heightZone, double dEnd, double span,
    {int scanGrassVariants = 0}) {
  const cell = 0.3;
  for (var i = (-2.5 / cell).floor(); i * cell < dEnd; i++) {
    final d0 = i * cell;
    final cx = c.centerX(d0.clamp(0.0, c.length));
    for (var j = (-span / cell).floor(); j * cell <= span; j++) {
      final ctr = V2(cx + (j + _hash(i, j, 701)) * cell, d0 + _hash(i, j, 702) * cell);
      final o = outside(ctr);
      if (o < 0.1 || o > 2.5) continue;
      final patch = _patch(ctr, 5);
      // Stands crowd where the ground is grassy, thin out further back.
      final pr = (0.2 + 0.75 * _smooth(0.4, 0.7, patch)) * (1 - 0.35 * (o / 2.5));
      if (_hash(i, j, 703) > pr) continue;
      final k = _hash(i, j, 704);
      final kn = _noise(ctr, 0.9, 17);
      // Character: (variants, size, tuft count, radius, lean).
      final List<int> vs;
      double size, radius, lean;
      int n;
      if (scanGrassVariants > 0 && k < 0.2) {
        vs = const [-1];
        size = 0.9; n = 2 + (_hash(i, j, 705) * 3).floor(); radius = 0.07; lean = 0.12;
      } else if (kn > 0.62 && k < 0.7) {
        vs = const [6, 6, 3];
        size = 0.9; n = 4 + (_hash(i, j, 705) * 6).floor(); radius = 0.12; lean = 0.4;
      } else if (kn < 0.35 && k < 0.55) {
        vs = const [7, 4, 2];
        size = 1.0; n = 3 + (_hash(i, j, 705) * 5).floor(); radius = 0.08; lean = 0.08;
      } else if (k > 0.85) {
        vs = const [8, 8, 1];
        size = 1.0; n = 3 + (_hash(i, j, 705) * 5).floor(); radius = 0.06; lean = 0.1;
      } else {
        vs = const [5, 0, 1, 2, 3];
        size = 0.85 + 0.4 * _hash(i, j, 706); n = 5 + (_hash(i, j, 705) * 10).floor(); radius = 0.06 + 0.1 * _hash(i, j, 707); lean = 0.12;
      }
      final hz = heightZone(ctr);
      for (var t = 0; t < n; t++) {
        // Packed toward the middle: radius ~ u^0.7 leaves a dense core.
        final u = _hash(i * 31 + t, j, 710);
        final rr = radius * math.pow(u, 0.7);
        final a = _hash(i * 31 + t, j, 711) * math.pi * 2;
        final p = V2(ctr.x + math.cos(a) * rr, ctr.y + math.sin(a) * rr);
        if (outside(p) < 0.08 || !clearOfRocks(p, 0.03)) continue;
        // Tallest at the centre, shorter toward the rim.
        final sc = size * hz * (1.25 - 0.55 * (rr / radius)) * (0.8 + 0.4 * _hash(i * 31 + t, j, 712));
        final la = _hash(i * 31 + t, j, 713) * math.pi * 2;
        // Rim tufts lean outward, away from the stand's middle.
        final l = lean + 0.25 * (rr / radius) * _hash(i * 31 + t, j, 714);
        final tx = math.cos(a) * l * 0.7 + math.cos(la) * l * 0.3;
        final tz = math.sin(a) * l * 0.7 + math.sin(la) * l * 0.3;
        final v = vs[(_hash(i * 31 + t, j, 715) * vs.length).floor() % vs.length];
        if (v < 0) {
          place(PlantKind.scanGrass, (_hash(i * 31 + t, j, 716) * scanGrassVariants).floor() % scanGrassVariants, p,
              sc, _hash(i * 31 + t, j, 717) * math.pi * 2,
              tiltX: tz, tiltZ: -tx);
        } else {
          place(PlantKind.grass, v, p, sc, _hash(i * 31 + t, j, 717) * math.pi * 2, tiltX: tz, tiltZ: -tx);
        }
      }
    }
  }
}

typedef _Place = void Function(PlantKind kind, int variant, V2 p, double scale, double yaw,
    {double tiltX, double tiltZ, double sink, vm.Vector3? scale3, vm.Vector4? tintOverride});

/// M12.5: what the banks lacked (critics, rounds 48-53: "one tuft repeated
/// on a flat, bare, matte ground, no moss cushions, no leaf litter"):
/// dock-like rosettes and nettles near the water, moss cushions with real
/// relief, and fallen leaves lying on the ground.
void _banks3Extras(Course c, List<PlantPlacement> out, _Place place, bool Function(V2, double) clearOfRocks,
    double Function(V2) outside, double dEnd, double span, int weedVariants, int nettleVariants,
    {bool v2 = false}) {
  // v2 (round 61 critics): lone tall nettles read as "cut-out flags"
  // against the water; moss cushions as "flat round pads ... stamps";
  // leaves "all one size ... evenly spread".
  void grid(double cell, int salt, void Function(V2 p, double o, int i, int j) f) {
    for (var i = (-2.5 / cell).floor(); i * cell < dEnd; i++) {
      final d0 = i * cell;
      final cx = c.centerX(d0.clamp(0.0, c.length));
      for (var j = (-span / cell).floor(); j * cell <= span; j++) {
        final p = V2(cx + (j + _hash(i, j, salt + 1)) * cell, d0 + _hash(i, j, salt + 2) * cell);
        f(p, outside(p), i, j);
      }
    }
  }

  // Rosettes: low, broad leaves in damp ground near the water, in groups.
  if (weedVariants > 0) {
    grid(0.26, 401, (p, o, i, j) {
      if (o < 0.04 || o > 1.3) return;
      final pr = 0.45 * (1.1 - 0.6 * o / 1.3) * _smooth(0.45, 0.7, _noise(p, 0.8, 41));
      if (_hash(i, j, 403) > pr || !clearOfRocks(p, 0.08)) return;
      place(PlantKind.weed, (_hash(i, j, 404) * weedVariants).floor() % weedVariants, p,
          1.1 + 0.8 * _hash(i, j, 405), _hash(i, j, 406) * math.pi * 2, sink: 0.003);
    });
  }
  // Nettles: small upright stands a little back from the water.
  if (nettleVariants > 0) {
    grid(v2 ? 0.42 : 0.34, 431, (p, o, i, j) {
      // v2: set back from the water, in dense stands of 5-8 shorter stems
      // whose leaves overlap, never one stalk on its own.
      if (o < (v2 ? 0.3 : 0.12) || o > 1.8) return;
      final pr = (v2 ? 0.4 : 0.5) * _smooth(0.55, 0.75, _noise(p, 1.3, 43));
      if (_hash(i, j, 433) > pr || !clearOfRocks(p, 0.06)) return;
      // Two or three stems together.
      final n = v2 ? 5 + (_hash(i, j, 434) * 4).floor() : 2 + (_hash(i, j, 434) * 2).floor();
      for (var k = 0; k < n; k++) {
        final a = _hash(i, j, 440 + k) * math.pi * 2;
        final r = v2 ? 0.015 + 0.06 * math.sqrt(_hash(i, j, 450 + k)) : 0.03 + 0.05 * _hash(i, j, 450 + k);
        final q = V2(p.x + math.cos(a) * r, p.y + math.sin(a) * r);
        place(PlantKind.nettle, (_hash(i, j, 460 + k) * nettleVariants).floor() % nettleVariants, q,
            v2 ? 0.8 + 0.5 * _hash(i, j, 470 + k) : 1.4 + 1.0 * _hash(i, j, 470 + k), _hash(i, j, 480 + k) * math.pi * 2,
            tiltX: 0.12 * (_hash(i, j, 490 + k) - 0.5), tiltZ: 0.12 * (_hash(i, j, 495 + k) - 0.5), sink: 0.005);
      }
    });
  }
  // Moss cushions: low lumpy domes 6-24 cm across, clustered, most on the
  // level ground near the water (refs 04, 09, 13).
  grid(0.14, 501, (p, o, i, j) {
    if (o < -0.005 || o > 1.2) return;
    // Mostly near the water and in tight groups (the first version dotted
    // the far bank with round dark spots).
    final pr = 0.75 * (1.0 - 0.85 * o / 1.2) * _smooth(0.5, 0.66, _noise(p, 0.55, 51));
    if (_hash(i, j, 503) > pr || !clearOfRocks(p, 0.02)) return;
    final rad = 0.03 + 0.09 * _hash(i, j, 504) * _hash(i, j, 505) + 0.02;
    final ax = rad * (0.6 + 0.9 * _hash(i, j, 506));
    final h = rad * (0.25 + 0.3 * _hash(i, j, 507));
    place(PlantKind.moss, (_hash(i, j, 508) * 4).floor() % 4, p, 1, _hash(i, j, 509) * math.pi * 2,
        sink: 0.004, scale3: vm.Vector3(ax, h, rad));
    // v2: each cushion merges with 2-3 smaller, taller lobes, so a group
    // has an irregular outline instead of reading as one round pad.
    if (v2) {
      final m = 2 + (_hash(i, j, 510) * 2).floor();
      for (var k = 0; k < m; k++) {
        final a = _hash(i, j, 511 + k) * math.pi * 2;
        final d = rad * (0.55 + 0.4 * _hash(i, j, 515 + k));
        final q = V2(p.x + math.cos(a) * d, p.y + math.sin(a) * d);
        if (!clearOfRocks(q, 0.02)) continue;
        final r2 = rad * (0.4 + 0.35 * _hash(i, j, 519 + k));
        place(PlantKind.moss, (_hash(i, j, 523 + k) * 4).floor() % 4, q, 1, _hash(i, j, 527 + k) * math.pi * 2,
            sink: 0.004, scale3: vm.Vector3(r2 * (0.7 + 0.6 * _hash(i, j, 531 + k)), r2 * (0.4 + 0.3 * _hash(i, j, 535 + k)), r2));
      }
    }
  });
  // Leaf litter: fallen leaves lying flat, soaked dark, gathered in drifts
  // between the plants (refs 01, 08).
  const litter = [
    [0.30, 0.16, 0.07],
    [0.38, 0.22, 0.09],
    [0.24, 0.13, 0.06],
    [0.42, 0.30, 0.10],
    [0.20, 0.12, 0.06],
  ];
  grid(0.075, 531, (p, o, i, j) {
    if (o < 0.0 || o > 2.4) return;
    // v2: tighter drifts (sharper edges to the noise), denser inside.
    final pr = v2 ? 0.8 * _smooth(0.6, 0.72, _noise(p, 0.6, 53)) : 0.55 * _smooth(0.5, 0.72, _noise(p, 0.6, 53));
    if (_hash(i, j, 533) > pr || !clearOfRocks(p, 0.01)) return;
    final c0 = litter[(_hash(i, j, 534) * litter.length).floor() % litter.length];
    final k = 0.75 + 0.5 * _hash(i, j, 535);
    final sz = v2 ? 0.45 + 1.3 * _hash(i, j, 536) * _hash(i, j, 540) + 0.3 * _hash(i, j, 541) : 0.7 + 0.6 * _hash(i, j, 536);
    place(PlantKind.litter, 0, p, sz, _hash(i, j, 537) * math.pi * 2,
        tiltX: 0.25 * (_hash(i, j, 538) - 0.5), tiltZ: 0.25 * (_hash(i, j, 539) - 0.5), sink: 0.0,
        tintOverride: vm.Vector4(c0[0] * k, c0[1] * k, c0[2] * k, 1));
  });
}

/// M12.5: a moss cushion: a lumpy dome of unit radius and height, its rim
/// tucked just below the ground. Four shapes ([seed] 0-3).
MeshGeometry mossCushionGeometry(int seed) {
  const rings = 5, segs = 14;
  final pos = <double>[], nrm = <double>[], uv = <double>[];
  final idx = <int>[];
  double height(double r, double a) {
    final lump = 1.0 +
        0.16 * math.sin(a * 3 + seed * 1.7) * r +
        0.1 * math.sin(a * 5 + seed * 2.9 + r * 4) +
        0.08 * math.sin(r * 9 + a * 2 + seed);
    final dome = math.pow(math.max(0.0, 1 - r * r), 0.55).toDouble();
    return dome * lump - 0.12 * r * r;
  }

  double rimR(double a) => 1.0 + 0.12 * math.sin(a * 2 + seed * 3.1) + 0.07 * math.sin(a * 5 + seed);
  vm.Vector3 at(double r, double a) {
    final rr = r * rimR(a);
    return vm.Vector3(rr * math.cos(a), height(r, a), rr * math.sin(a));
  }

  // Centre vertex, then rings.
  pos.addAll([0, height(0, 0), 0]);
  nrm.addAll([0, 1, 0]);
  uv.addAll([0.5, 0.5]);
  for (var i = 1; i <= rings; i++) {
    final r = i / rings;
    for (var k = 0; k < segs; k++) {
      final a = k / segs * math.pi * 2;
      final v = at(r, a);
      const e = 0.01;
      final dr = at(math.min(r + e, 1.0), a) - at(math.max(r - e, 0.0), a);
      final da = at(r, a + e) - at(r, a - e);
      final n = da.cross(dr)..normalize();
      if (n.y < 0) n.negate();
      pos.addAll([v.x, v.y, v.z]);
      nrm.addAll([n.x, n.y, n.z]);
      uv.addAll([0.5 + 0.5 * v.x, 0.5 + 0.5 * v.z]);
    }
  }
  for (var k = 0; k < segs; k++) {
    idx.addAll([0, 1 + (k + 1) % segs, 1 + k]);
  }
  for (var i = 1; i < rings; i++) {
    final a0 = 1 + (i - 1) * segs, b0 = 1 + i * segs;
    for (var k = 0; k < segs; k++) {
      final k1 = (k + 1) % segs;
      idx.addAll([a0 + k, a0 + k1, b0 + k, a0 + k1, b0 + k1, b0 + k]);
    }
  }
  return MeshGeometry.fromArrays(
    positions: Float32List.fromList(pos),
    normals: Float32List.fromList(nrm),
    texCoords: Float32List.fromList(uv),
    indices: idx,
  );
}
