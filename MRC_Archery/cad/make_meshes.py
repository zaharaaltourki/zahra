"""Pack the assembly STLs as JSON (base64 float32 triangles) for the web pages.
The artifact host does not serve .stl files, so the pages load these instead.
Usage: python3 cad/make_meshes.py viewer/mesh assembly/mesh"""
import base64, json, shutil, sys
from pathlib import Path
import trimesh

HERE = Path(__file__).resolve().parent
for out in map(Path, sys.argv[1:]):
    out.mkdir(parents=True, exist_ok=True)
    for f in sorted((HERE / "stl" / "assembly").glob("*.stl")):
        m = trimesh.load(f)
        p = m.triangles.astype("<f4").reshape(-1)
        json.dump({"part": f.stem, "triangles": len(m.faces),
                   "positions_f32_b64": base64.b64encode(p.tobytes()).decode()},
                  open(out / f"{f.stem}.json", "w"))
    shutil.copy(HERE / "stl" / "parts.json", out / "parts.json")
    print("wrote", out)
