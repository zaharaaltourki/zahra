#!/usr/bin/env python3
"""Export every printed part of the archery robot to STL.

  stl/assembly/<part>.stl : the part in robot coordinates (for the 3D viewer / Blender)
  stl/print/<part>.stl    : the same part turned to its print orientation, on the bed

Needs: openscad (2021+) and python packages trimesh + numpy.
Run:   python3 make_stls.py
"""
import json, math, subprocess, sys
from pathlib import Path
import numpy as np
import trimesh

HERE = Path(__file__).resolve().parent
SCAD = HERE / "archery_parts.scad"
ASM = HERE / "stl" / "assembly"
PRN = HERE / "stl" / "print"
BED = 180.0

# part: (qty, material, print rotation as (axis, degrees) list, note)
PARTS = {
    "base_quarter":      (4, "PLA",  [("x", 180)], "Plate on the bed, ribs up. 4 identical pieces."),
    "tower_foot":        (1, "PETG", [],           "Flange on the bed."),
    "switch_adapter":    (1, "PLA",  [("x", 90)],  "Plate face on the bed. Holds the small (12.8 mm) home switch on the switch post."),
    "tower_top":         (1, "PETG", [("x", 180)], "Top face on the bed, no supports. One piece, no screws: slides down the tubes and sits on the rack."),
    "tower_top_test":    (1, "PETG", [("x", 180)], "Fit test, not on the robot. Top face on the bed, no supports. Print FIRST: same rings and sleeve as the tower top."),
    "rack_bottom":       (1, "PETG", [("x", 90)],  "On its side: tooth profile flat on the bed. 0.12 mm layers."),
    "rack_top":          (1, "PETG", [("x", 90)],  "On its side: tooth profile flat on the bed. 0.12 mm layers."),
    "rack_splice":       (1, "PETG", [("y", 90)],  "Flat. 100 % infill. Joins the 2 rack pieces with 4 x M3 x 12 self-tapping screws."),
    "rack_test":         (1, "PETG", [("x", 90)],  "Print FIRST with the pinion to check the mesh."),
    "pinion":            (1, "PETG", [("x", 90)],  "Flat, hub up. 0.12 mm layers, 100 % infill."),
    "carriage":          (1, "PETG", [],           "As modelled: bushings vertical for round holes."),
    "pinion_10t":        (1, "PETG", [("x", 90)],  "BACKUP (only with carriage_10t): 10-tooth pinion, 40 % more lifting force. Flat, hub up. 0.12 mm layers, 100 % infill."),
    "motor2_bracket":    (1, "PETG", [("y", 90)],  "ADD-ON for a 2nd lift motor: on its side (flat end on the bed), no supports. Sits on the carriage top, 2 zip ties. Print a 2nd pinion.stl with it."),
    "carriage_10t":      (1, "PETG", [],           "BACKUP (only with pinion_10t): same carriage, motor 1.8 mm closer to the rack. As modelled."),
    "boom":              (1, "PETG", [("y", -90)], "Standing on its flange (groove comes out perfect); no supports needed."),
    "latch_arm":         (1, "PETG", [("x", -90)], "On its side (drop-bar face down). 100 % infill."),
    "bow":               (1, "PETG", [("x", -90)], "Flat on its +Y face. 5 walls, 40 % infill."),
    "sensor_holder":     (1, "PLA",  [("y", -90)], "Open back on the bed, horns pointing up. No supports. Clips onto the dovetail on the boom (slide forward until it clicks)."),
    "control_panel":     (1, "PLA",  [("x", 180)], "Top face on the bed."),
    "battery_cradle":    (1, "PLA",  [("x", 180)], "Upside down (wall tops on the bed, hooks pointing up); the floor bridges between the walls. Clips into the base."),
    "nano_cradle":       (1, "PLA",  [("x", 180)], "Upside down (wall tops on the bed, hooks pointing up); the floor bridges between the walls. Clips into the base."),
    "base_cable_clip":   (4, "PLA",  [("x", 180)], "Upside down (lips on the bed, hooks pointing up). Clicks into any open square of the base."),
    "tube_cable_clip":   (2, "PETG", [],           "Flat as it is. PETG flexes better for the snap (PLA works too). Snaps onto a tube below the carriage."),
    "arrow_tail":        (10, "PLA", [("y", 90)],  "Standing up, nock on top, front end on the bed. 5 mm brim, 0.12 mm layers, 100 % infill, no supports. Nock + keel + 3 vanes in one piece."),
    "arrow_tip":         (10, "PLA", [("y", -90)], "Standing up, back end down. 0.12 mm layers, 100 % infill. The skewer goes right through; 4 side pockets take M3 nuts (optional front weight)."),
    "arrow_jig":         (1, "PLA",  [],           "Flat as it is. Cuts skewers to 162 mm and holds each arrow straight while the glue sets."),
    "arrow_sharp":       (4, "PLA",  [("z", -90)], "FULLY PRINTED arrow, LIGHT (3.4 g, 140 mm), sharp knife point (flat top + vertical sides: no layer staircase on the point). Lying down, vanes up, along the bed's front-back (Y) axis with the point toward you: don't rotate it. Seam BACK, Arachne walls, 0.08 mm layers, 100 % infill, 5 mm outer brim, no supports."),
    "arrow_round":       (2, "PLA",  [("z", -90)], "BACKUP of arrow_sharp (same light body) with a 2 mm rounded nose, in case the referees refuse the sharp point. Print it the same way."),
}
DENSITY = {"PLA": 1.24, "PETG": 1.27}


def export(part: str, out: Path) -> None:
    out.parent.mkdir(parents=True, exist_ok=True)
    r = subprocess.run(["openscad", "-q", "-D", f'PART="{part}"', "-o", str(out), str(SCAD)],
                       capture_output=True, text=True)
    if r.returncode != 0 or not out.exists():
        sys.exit(f"OpenSCAD failed for {part}:\n{r.stderr}")


def fill_factor(mesh: trimesh.Trimesh) -> float:
    """Rough share of the solid volume that is really plastic (walls + infill)."""
    shell = mesh.area * 1.6 / 1000.0          # ~4 perimeters / top-bottom layers, cm^3
    solid = mesh.volume / 1000.0
    return min(1.0, (shell + 0.3 * max(0.0, solid - shell)) / solid) if solid > 0 else 1.0


def main() -> None:
    rows = []
    for part, (qty, mat, rot, note) in PARTS.items():
        asm = ASM / f"{part}.stl"
        export(part, asm)
        m = trimesh.load(asm, force="mesh")
        m.export(asm)                      # re-save as compact binary STL
        p = m.copy()
        for axis, deg in rot:
            v = {"x": [1, 0, 0], "y": [0, 1, 0], "z": [0, 0, 1]}[axis]
            p.apply_transform(trimesh.transformations.rotation_matrix(math.radians(deg), v))
        lo, hi = p.bounds
        p.apply_translation([-(lo[0] + hi[0]) / 2, -(lo[1] + hi[1]) / 2, -lo[2]])
        PRN.mkdir(parents=True, exist_ok=True)
        p.export(PRN / f"{part}.stl")
        size = p.extents
        fits = bool(size[0] <= BED and size[1] <= BED and size[2] <= BED)
        vol = abs(m.volume) / 1000.0
        grams = vol * DENSITY[mat] * fill_factor(m)
        rows.append({"part": part, "qty": qty, "material": mat,
                     "size_mm": [round(float(s), 1) for s in size], "fits_bed": fits,
                     "watertight": bool(m.is_watertight),
                     "solid_cm3": round(vol, 1), "est_g_each": round(grams, 1), "note": note})
        print(f"{part:18s} x{qty} {mat:4s} {size[0]:6.1f} x {size[1]:6.1f} x {size[2]:6.1f} mm "
              f"{'fits' if fits else 'TOO BIG'}  watertight={m.is_watertight}  ~{grams:5.1f} g")
    total = sum(r["qty"] * r["est_g_each"] for r in rows)
    print(f"Total printed parts: ~{total:.0f} g")
    (HERE / "stl" / "parts.json").write_text(json.dumps({"parts": rows, "total_g": round(total)}, indent=1))


if __name__ == "__main__":
    main()
