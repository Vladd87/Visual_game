"""Simplify chosen meshes in plants.bin in place (M13: phone load).

The M12 nettles carry 3,592-5,664 triangles for a stem 6-10 cm tall, and
the M6 sorrel patch 3,319; across the course they are most of the banks'
triangles. Quadric edge collapse with each surviving vertex kept where it
was (no optimal placement), so its UV and normal stay valid; leaf
boundaries are preserved, so each alpha-cut card keeps its outline.

Usage: python3 -I tools/bake/decimate_plants.py <plants.bin> <out.bin> idx:ratio ...
  e.g. 15:0.2 16:0.25:free   (ratio = target fraction of triangles; 'free'
  lets the collapse move card outlines too)
"""
import struct
import sys

import numpy as np
import pymeshlab


def read(path):
    b = open(path, 'rb').read()
    assert b[:4] == b'LPL1'
    n = struct.unpack_from('<I', b, 4)[0]
    o = 8
    plants = []
    for _ in range(n):
        kind, vc, ic = struct.unpack_from('<III', b, o)
        radius, height = struct.unpack_from('<ff', b, o + 12)
        o += 20
        pos = np.frombuffer(b, np.float32, vc * 3, o).reshape(-1, 3).copy(); o += vc * 12
        nrm = np.frombuffer(b, np.float32, vc * 3, o).reshape(-1, 3).copy(); o += vc * 12
        uv = np.frombuffer(b, np.float32, vc * 2, o).reshape(-1, 2).copy(); o += vc * 8
        idx = np.frombuffer(b, np.uint16, ic, o).reshape(-1, 3).copy(); o += ic * 2
        o += (-o) % 4
        plants.append(dict(kind=kind, radius=radius, height=height, pos=pos, nrm=nrm, uv=uv, idx=idx))
    return plants


def write(path, plants):
    out = bytearray(b'LPL1' + struct.pack('<I', len(plants)))
    for p in plants:
        vc, ic = len(p['pos']), p['idx'].size
        out += struct.pack('<IIIff', p['kind'], vc, ic, p['radius'], p['height'])
        out += p['pos'].astype('<f4').tobytes() + p['nrm'].astype('<f4').tobytes() + p['uv'].astype('<f4').tobytes()
        out += p['idx'].astype('<u2').tobytes()
        out += b'\0' * ((-len(out)) % 4)
    open(path, 'wb').write(out)


def decimate(p, ratio, keep_boundary=True):
    # Carry UV in the vertex colour (r, g) so it survives the collapse: with
    # optimalplacement off, every surviving vertex is an original one.
    col = np.zeros((len(p['pos']), 4))
    col[:, 0:2] = p['uv']
    col[:, 3] = 1.0
    m = pymeshlab.Mesh(vertex_matrix=p['pos'].astype(np.float64), face_matrix=p['idx'].astype(np.int32),
                       v_normals_matrix=p['nrm'].astype(np.float64), v_color_matrix=col)
    ms = pymeshlab.MeshSet()
    ms.add_mesh(m)
    target = max(16, int(len(p['idx']) * ratio))
    ms.meshing_decimation_quadric_edge_collapse(targetfacenum=target, optimalplacement=False,
                                                preserveboundary=keep_boundary, boundaryweight=2.0 if keep_boundary else 1.0,
                                                preservenormal=True, preservetopology=False, autoclean=True)
    r = ms.current_mesh()
    pos = r.vertex_matrix().astype(np.float32)
    idx = r.face_matrix().astype(np.uint16)
    # Original vertices only: look them up to recover exact UV and normal.
    key = {tuple(np.round(v, 6)): i for i, v in enumerate(p['pos'])}
    src = np.array([key[tuple(np.round(v, 6))] for v in pos])
    return dict(p, pos=p['pos'][src], nrm=p['nrm'][src], uv=p['uv'][src], idx=idx)


def main(src, dst, specs):
    plants = read(src)
    for s in specs:
        parts = s.split(':')
        i, ratio = int(parts[0]), float(parts[1])
        keep = not (len(parts) > 2 and parts[2] == 'free')
        before = len(plants[i]['idx'])
        plants[i] = decimate(plants[i], ratio, keep)
        print(f'plant {i} (kind {plants[i]["kind"]}): {before} -> {len(plants[i]["idx"])} triangles')
    write(dst, plants)


if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2], sys.argv[3:])
