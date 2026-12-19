import sys, trimesh, numpy as np
from shapely.geometry import Point, LineString, Polygon, box
from shapely.ops import unary_union
T=float(sys.argv[1]); TH=3.0; W=4.0
S=trimesh.load(f'spacer_{int(T)}mm.stl')
def sec(m,z):
    p,_=m.section(plane_origin=[0,0,z],plane_normal=[0,0,1]).to_2D(to_2D=np.eye(4)); return unary_union(list(p.polygons_full))
# material must exist on both sides through the whole clip height
mat=sec(S,T-0.2).intersection(sec(S,T-TH+0.2)).intersection(sec(S,T/2))
# stations: (point on route, direction of the cut across the corridor)
stations=[((-41,37),(1,0)),((-30,44),(0,1)),((-2,44),(0,1)),((12,44),(0,1)),((28,44),(0,1)),((48,44),(0,1))]
keep_out=[box(-21,39,-10,53), box(-46,16,-35,32)]   # buzzer, small part beside the riser (from your cut-away)
clips=[]
for (px,py),(dx,dy) in stations:
    p=Point(px,py)
    if mat.contains(p) or any(k.contains(p) for k in keep_out): print('skip',px,py,'blocked'); continue
    ln=LineString([(px-dx*30,py-dy*30),(px+dx*30,py+dy*30)])
    gap=ln.difference(mat)
    seg=[g for g in getattr(gap,'geoms',[gap]) if g.distance(p)<1e-6][0]
    if seg.length>20: print('skip',px,py,'too wide',round(seg.length,1)); continue
    (a,b)=np.array(seg.coords[0]),np.array(seg.coords[-1])
    a-= np.array([dx,dy])*1.0; b+= np.array([dx,dy])*1.0   # 1 mm into each wall
    strip=LineString([a,b]).buffer(W/2,cap_style=2)
    if any(strip.intersects(k) for k in keep_out): print('skip',px,py,'keep-out'); continue
    m=trimesh.creation.extrude_polygon(strip,TH); m.apply_translation([0,0,T-TH]); clips.append(m)
    print('clip at',px,py,'span',round(seg.length,1),'mm')
out=trimesh.boolean.union([S]+clips,engine='manifold')
parts=out.split(only_watertight=True)
print('dropped loose bits (mm3):',[round(p.volume) for p in parts if p.volume<100])
out=trimesh.util.concatenate([p for p in parts if p.volume>=100])
out.export(f'spacer_{int(T)}mm.stl')
print('watertight',out.is_watertight,'bodies',len(out.split()), 'bounds',out.bounds.round(2).tolist())
