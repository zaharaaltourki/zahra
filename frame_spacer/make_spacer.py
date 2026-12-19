import sys, trimesh, numpy as np
from shapely.geometry import box, Polygon
from shapely.ops import unary_union
T = float(sys.argv[1]) if len(sys.argv) > 1 else 15.0
H = 12.5          # depth copied from the left half (pin sockets ~11 mm, servo/barrel captures)
L = trimesh.load('in/585702e3-frame_left.stl')
R = trimesh.load('in/a0b1e053-frame_right.stl')
ENG = 'manifold'

def section(m, z):
    s = m.section(plane_origin=[0, 0, z], plane_normal=[0, 0, 1])
    p, _ = s.to_2D(to_2D=np.eye(4))
    return unary_union(list(p.polygons_full))

F = section(R, 15.9)                       # mating face of the frames
sil = unary_union([Polygon(g.exterior) for z in (1, 4, 8, 12, 13.5) for g in getattr(section(L, z), 'geoms', [section(L, z)])])
sil = sil.buffer(0.05).buffer(-0.05)
sil = unary_union([Polygon(g.exterior) for g in getattr(sil, 'geoms', [sil])])

def ext(poly, z0, z1):
    parts = getattr(poly, 'geoms', [poly])
    ms = [trimesh.creation.extrude_polygon(p, z1 - z0) for p in parts if p.area > 1e-3]
    m = trimesh.util.concatenate(ms) if len(ms) > 1 else ms[0]
    m.apply_translation([0, 0, z0]); return m

# pins of the right half -> their xy footprints
top = R.slice_plane([0, 0, 16.2], [0, 0, 1])
pins = [c for c in top.split(only_watertight=False)]
pin_xy = []
for c in pins:
    (x0, y0, _), (x1, y1, _) = c.bounds; pin_xy.append(((x0 + x1) / 2, (y0 + y1) / 2))
pin_boxes = [box(x - 3.5, y - 4.5, x + 3.5, y + 4.5) for x, y in pin_xy]

capture = unary_union([
    box(-101, 14, -47, 86),     # servo + catch + top button
    box(-47, 60, 101, 86),      # pusher rod + barrel bore
    box(79, 26, 101, 38.5),     # laser bore
] + pin_boxes).intersection(sil).buffer(0)
capture = unary_union([g for g in getattr(capture, 'geoms', [capture]) if g.area > 0.5])

E = ext(F.difference(capture), 0, T)                       # straight walls = extra room
leftcopy = trimesh.boolean.intersection([L, ext(capture, 0, H)], engine=ENG)
cap_top = ext(capture, H - 0.01, T)
pinregion = ext(unary_union(pin_boxes), 15.0, 28.0)
newpins = trimesh.boolean.intersection([R, pinregion], engine=ENG)
newpins.apply_translation([0, 0, T - 16])
sp = trimesh.boolean.union([E, leftcopy, cap_top, newpins], engine=ENG)
sp.export(f'spacer_{int(T)}mm.stl')
print('T', T, 'pins', len(pin_xy), 'watertight', sp.is_watertight, 'vol', round(sp.volume), 'bounds', sp.bounds.round(2).tolist())
