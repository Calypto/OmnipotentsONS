"""Rebuild XMasWreathNull.psk with the stock ONS PowerNode skeleton.

Why: the shipped wreath was re-rooted on 'EnergyDome' with mis-oriented bones, so
ONSPowerNodeEnergySphere.Tick's face-the-player SetBoneRotation('EnergyDome')
rolled the whole wreath sideways, and its 'EnergyInducers' spin axis was 2.2 deg
off vertical and ~3 units off the wreath's center (wobble / orbit).

What this does:
  * skeleton  = the 5 stock PowerNode bones (names, hierarchy, orientations);
                positions x2 because stock uses MeshScale 2 and this mesh uses 1
  * weights   = every point 1.0 on EnergyInducers (spins upright, ignores the dome)
  * points    = translated (no scale/rotation) so the wreath ring's bbox center
                sits on the EnergyInducers pivot, the stock sphere's center
  * wedges / faces / materials copied unchanged

Usage: python -I make_wreath_psk.py <original_wreath.psk> <stock_powernode.psk> <out.psk>
"""
import math
import struct
import sys

SCALE = 2.0              # stock PowerNode MeshScale; ours is 1
SPIN_BONE = b'EnergyInducers'
RING_MATERIAL = 0        # section 0 is the wreath ring itself


def read_psk(path):
    data = open(path, 'rb').read()
    chunks, order, o = {}, [], 0
    while o < len(data):
        cid = data[o:o + 20].split(b'\0')[0]
        flags, size, count = struct.unpack_from('<iii', data, o + 20)
        body = data[o + 32:o + 32 + size * count]
        chunks[cid] = [data[o:o + 20], flags, size, count, body]
        order.append(cid)
        o += 32 + size * count
    return chunks, order


def quat_matrix(x, y, z, w):
    n = math.sqrt(x * x + y * y + z * z + w * w)
    x, y, z, w = x / n, y / n, z / n, w / n
    return [[1 - 2 * (y * y + z * z), 2 * (x * y - w * z), 2 * (x * z + w * y)],
            [2 * (x * y + w * z), 1 - 2 * (x * x + z * z), 2 * (y * z - w * x)],
            [2 * (x * z - w * y), 2 * (y * z + w * x), 1 - 2 * (x * x + y * y)]]


def mat_mul(a, b):
    return [[sum(a[i][k] * b[k][j] for k in range(3)) for j in range(3)] for i in range(3)]


def mat_vec(a, v):
    return [sum(a[i][k] * v[k] for k in range(3)) for i in range(3)]


def main(src_path, skel_path, out_path):
    src, order = read_psk(src_path)
    skel, _ = read_psk(skel_path)

    # Stock bones, positions scaled to MeshScale 1.
    sk = skel[b'REFSKELT']
    bones = []
    for i in range(sk[3]):
        rec = bytearray(sk[4][i * sk[2]:(i + 1) * sk[2]])
        px, py, pz = struct.unpack_from('<3f', rec, 92)
        struct.pack_into('<3f', rec, 92, px * SCALE, py * SCALE, pz * SCALE)
        bones.append(bytes(rec))

    # Mesh-space pivot of the spin bone (root quat as-is, children conjugated,
    # the convention that reproduces the stock dome's bind position).
    world = []
    spin_index = None
    for i, rec in enumerate(bones):
        name = rec[:64].split(b'\0')[0]
        parent = struct.unpack_from('<i', rec, 72)[0]
        qx, qy, qz, qw = struct.unpack_from('<4f', rec, 76)
        pos = list(struct.unpack_from('<3f', rec, 92))
        if i == 0:
            world.append((quat_matrix(qx, qy, qz, qw), pos))
        else:
            prot, ppos = world[parent]
            off = mat_vec(prot, pos)
            world.append((mat_mul(prot, quat_matrix(-qx, -qy, -qz, qw)),
                          [ppos[k] + off[k] for k in range(3)]))
        if name == SPIN_BONE:
            spin_index = i
    if spin_index is None:
        sys.exit('stock skeleton has no EnergyInducers bone')
    spin_rot, pivot = world[spin_index]
    axis = [spin_rot[k][2] for k in range(3)]

    # Ring center = bbox center of the points used by section 0.
    p = src[b'PNTS0000']
    pts = [list(struct.unpack_from('<3f', p[4], i * 12)) for i in range(p[3])]
    w = src[b'VTXW0000']
    wedge_point = [struct.unpack_from('<H', w[4], i * w[2])[0] for i in range(w[3])]
    f = src[b'FACE0000']
    ring = set()
    for i in range(f[3]):
        a, b, c, m = struct.unpack_from('<HHHB', f[4], i * f[2])
        if m == RING_MATERIAL:
            ring.update(wedge_point[x] for x in (a, b, c))
    lo = [min(pts[i][k] for i in ring) for k in range(3)]
    hi = [max(pts[i][k] for i in ring) for k in range(3)]
    center = [(lo[k] + hi[k]) * 0.5 for k in range(3)]
    shift = [pivot[k] - center[k] for k in range(3)]

    new_pts = b''.join(struct.pack('<3f', *(v[k] + shift[k] for k in range(3))) for v in pts)
    weights = b''.join(struct.pack('<fii', 1.0, i, spin_index) for i in range(len(pts)))

    replace = {
        b'PNTS0000': (12, len(pts), new_pts),
        b'REFSKELT': (sk[2], len(bones), b''.join(bones)),
        b'RAWWEIGHTS': (12, len(pts), weights),
    }
    out = bytearray()
    for cid in order:
        head, flags, size, count, body = src[cid]
        if cid in replace:
            size, count, body = replace[cid]
        out += head + struct.pack('<iii', flags, size, count) + body
    open(out_path, 'wb').write(out)

    print('spin pivot   %s' % [round(v, 3) for v in pivot])
    print('spin axis    %s' % [round(v, 4) for v in axis])
    print('ring center  %s -> shift %s' % ([round(v, 3) for v in center], [round(v, 3) for v in shift]))
    print('ring extent  %s' % [round(hi[k] - lo[k], 2) for k in range(3)])
    print('wrote %s (%d bytes)' % (out_path, len(out)))


if __name__ == '__main__':
    if len(sys.argv) != 4:
        sys.exit(__doc__)
    main(*sys.argv[1:])
