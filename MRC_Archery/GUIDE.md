# MRC Global Olympiad: Archery (Teens), robot design and strategy

Competition: **24 December 2026**. Rules version: 09/12/2026 (the website is always the valid version, so re-check it before you leave!).
3D view of the design: `robot_3d.html` (also published as an artifact).

---

## 0. The rules that drive the design (summary)

| Rule | What it means for us |
|---|---|
| 25 × 25 cm footprint (+2 mm), **≤ 800 g**, height unlimited | Design the base at **24 × 24 cm**. Weigh every part. Tall is OK. |
| Robot + arrow, fully drawn, **≤ 30 cm** in shot direction | Arrow tip may stick out max ~5 cm in front of the base. |
| **Vertical bow** (not crossbow), common rubber band **≤ 4 mm wide** | Limbs point up/down, band runs vertically. Use #32/#33 bands (~3 mm). |
| 1 microcontroller · **4 motors · 4 sensors** max | We use 2 motors and 3 sensors. |
| No vision sensors, **no lasers** | **No ToF sensors.** VL53L0X, VL53L1X, TF-Luna and TFmini all use a laser. We use an **ultrasonic** sensor. |
| No pneumatics, no pullback motors, no remote control, **no Wi-Fi/BT during match** | Use an Arduino Nano: it has no radio at all. |
| Robot stays still; target moves: **40 / 80 / 120 / 160 cm** from the black line | The robot **measures** which position the target is at (ultrasonic), with a shot counter as backup. |
| Height adjusted "after the start button is pressed **or by using a sensor**" | Using a sensor is explicitly allowed. |
| Target Ø 40 cm, 10 rings, centre **35 cm above the surface** | Each ring is only **2 cm** wide → the 10-zone is a **4 cm** circle. |
| Technician may only **reload the arrow** and **press start** | Each shot: load → press → 5 s delay → robot measures, aims, fires. |
| Best single attempt counts (max 40) | Many attempts, so a bad attempt costs nothing. Keep improving. |
| Must explain the code or **−20 %** | Every team member must understand `archery_robot.ino`. |

### ⚠️ Email the organizers TODAY (Rule Zero: "if unsure, it's not allowed")
1. *"May the Technician draw the rubber band by hand onto the robot's release latch as part of reloading the arrow? Or must the robot draw the band itself? What exactly is a 'pullback motor'?"*
2. *"Our robot raises and lowers the whole bow on a vertical rack to adjust its height, using an ultrasonic sensor to detect the target distance. Is that compliant?"*
3. *"Is the target centre 35 cm above the mat, or above the 10 cm robot platform?"*

The design assumes **hand-cocking onto a latch + robot release**. There is a Plan B in section 9.

---

## 1. The design: "Vertical-Lift Bow", made from printed parts + common parts

### Why lift instead of tilt
| Method | Error at 160 cm | Verdict |
|---|---|---|
| **Tilt** the bow (change angle) | 1° error → ~3 cm miss (grows with distance) | Misses the 4 cm 10-zone easily |
| **Lift** the bow (change height, angle fixed) | 1 mm error → 1 mm miss (does NOT grow) | ✅ Precise, and it matches the rule's word "height" |

### Only common parts, no lead screws or linear rails
| Job | Part | Where to get it |
|---|---|---|
| Lift motor | **28BYJ-48 stepper + ULN2003 board** | In almost every Arduino starter kit |
| Up/down movement | **3D-printed rack + pinion** (module 1, 14-tooth pinion) | Your A1 mini |
| Guide | **2 × 10 mm aluminium tubes** + printed long bushings | Hardware/DIY store (aluminium rod or tube). Steel is too heavy. |
| Trigger | MG90S (or SG90) micro servo | Kit / hobby shop |
| Target finder | **HC-SR04 ultrasonic** (or 3.3 V HC-SR04P / RCWL-1601) | Kit |

Precision from printed parts comes from three tricks:
* **Lift error is 1:1.** 0.3 mm of play in the gears = 0.3 mm on the target. Printed gears are good enough.
* **Gravity + "arrive from below".** The carriage's weight always presses the pinion on the same tooth side. The code always finishes a move going **up**, so the play is the same every time.
* **Long bushings (70 mm).** Play in the bushings would tilt the boom, and tilt is what hurts. Long bushings + the bow's weight hanging forward always push the carriage the same way, so any tilt is repeatable and the calibration absorbs it.

### Side view (sketch)

```
            ┌┐  printed tower top                  HC-SR04 rides on the boom,
            ││  ║ ║ rack + 2 × 10 mm tubes         beside the bow, so it always
  upper limb││  ║ ║                                looks along the arrow's path
      ║     ││  ║ ║        ((o o))──►  measures target distance
 arrow╬═[latch]─╫─╢◄─ carriage with 28BYJ-48 + pinion
      ║     ││  ║ ║
  lower limb││  ║ ║
            ││  ╚═╝  home switch
 ───────────┴┴───────────── base 24 × 24 cm (battery + electronics low)
 ← target                                   back →
```

* The **tower** stands at the back: printed foot + 2 rods + the printed rack. The **tower top** (one piece, no screws) slides down the rods (they go right through it), sits on the rack and holds the rack's top end in a small sleeve, so the rack can't lean away from the pinion.
* The **carriage** slides on the rods. It carries the 28BYJ-48, whose pinion climbs the rack. It also carries the horizontal **boom**: arrow V-groove on top, latch + servo at the back, the **vertical bow** at the front.
* The **ultrasonic sensor** sits in a printed holder (with horns) that **clips onto a dovetail rail** on the side of the boom: slide it forward until it clicks, no screws. It moves up and down with the bow, always level, always beside the arrow, and the bow never blocks it.
* The latch sits ~9 cm behind the band's rest position (**draw length**, fixed).

### Heights
* Target centre = 35 cm above the mat → **25 cm above the robot's base** if the robot stands on the 10 cm platform (confirm with question 3).
* The arrow drops at long range, so the bow must go higher for far shots. The design gives **~180 mm of travel** (arrow height ~21 to 40 cm above the base).
* Give the bow 2 or 3 sets of mounting holes on the carriage, so you can shift it if the platform answer is different.

---

## 2. Parts list (target total ≤ 750 g, estimate 705–815 g depending on your tubes: weigh them!)

| Part | Qty | ≈ g | Notes |
|---|---|---|---|
| **Arduino Nano** (or Uno) | 1 | 7 | The 1 microprocessor. Bring a spare. |
| 28BYJ-48 stepper (5 V) + ULN2003 board | 1 | 47 | Motor 1, lift |
| MG90S metal-gear micro servo | 1 | 14 | Motor 2, trigger |
| HC-SR04 ultrasonic sensor | 1 | 9 | Sensor 3. Plugs straight into the Nano. |
| Small micro limit switch with lever (12.8 × 5.8 × 6.5 mm) | 1 | 1 | Sensor 2, home (bottom). Sits in the printed switch adapter. |
| Start/stop push button | 1 | 3 | Sensor 1 (count it as a sensor to be safe) |
| 10 mm **aluminium tube**, **480 mm** (any length from 410 mm works) | 2 | 40–152 | The 2 guide rods. Must be straight! They go right through the tower top, which slides along them, so the exact length doesn't matter. Weigh one: the weight depends on the wall (0.5 mm wall ≈ 20 g, 5 mm hole ≈ 76 g per 480 mm). Over 800 g? Cut them shorter (415 mm is enough). |
| 2S LiPo 7.4 V ~1000 mAh with a plug (unplug = off; or a slim 5 V power bank) | 1 | 60 | LOW in the base |
| Buck converter 7.4 → 5 V, ≥ 2 A + 470 µF capacitor | 1 | 6 | Powers Nano, stepper, servo. Not needed with a power bank. |
| 2 LEDs + 2 × 220 Ω, buzzer | | 4 | Show which shot is next (LED code below) |
| M3 screws/nuts, wires | | 50 | |
| 3D-printed parts | | ~420 | See section 3: real STL files, weights from the models |
| Rubber bands #32/#33 (~3 mm) | 1 pack | | All from the SAME pack |
| Bamboo skewers 3 mm (≥ 17 cm), super glue, sandpaper or a nail file | | | Arrows (with the printed tail and tip) |

**Weigh as you build.** Over 800 g = disqualified.

---

## 3. 3D printing: the real parts (folder `cad/`)

Every printed part is modelled, sized for this robot, and exported as an STL you can drop straight into **Bambu Studio** (or open in **Blender**: File → Import → STL).

* `cad/archery_parts.scad`: the source. One parametric OpenSCAD file; change a number (rod size, gear clearance, arrow height) and re-export.
* `cad/make_stls.py`: re-exports everything (`python3 cad/make_stls.py`, needs OpenSCAD + `pip install trimesh manifold3d`).
* `cad/stl/print/`: **print these.** Each part is already turned to its best print orientation and centred on a 180 mm bed.
* `cad/stl/assembly/`: the same parts in their place on the robot (for Blender or the 3D viewer). Import all of them into one Blender scene and they assemble themselves.
* `cad/stl/parts.json`: sizes and weights.

Units are mm. Axes: X toward the target, Y sideways, Z up; Z = 0 is the top of the base.

### Print table (all fit the A1 mini, all checked watertight)

| File | Qty | Material | Print size (mm) | ≈ g each | How to print |
|---|---|---|---|---|---|
| `base_quarter.stl` | 4 | PLA | 120 × 120 × 10 | 27.1 | Plate on the bed, ribs up. 4 identical pieces. |
| `tower_foot.stl` | 1 | PETG | 53 × 90 × 159 | 57.7 | Flange on the bed. |
| `tower_top.stl` | 1 | PETG | 35 × 80 × 62 | 18.8 | Top face on the bed, **no supports**. One piece, **no screws**: the 2 tubes go right through its rings, it sits on top of the rack, and its small sleeve holds the rack's top end against the pinion. Holes are a snug slide (ream with the 10 mm bit if tight). 0.2 mm layers, 3 walls, 15 % infill. |
| `tower_top_test.stl` | 1 | PETG | 35 × 80 × 16 | 7.5 | **Fit test, not on the robot. Print it before the tower top**, with the same filament and settings (about 30 min). It has the same 2 rings, the same ring spacing and the same rack sleeve as the real one, in one thin flat piece. Top face on the bed, no supports. How to use it: see "Tower top fit test" below. |
| `rack_bottom.stl`, `rack_top.stl` | 1 + 1 | PETG | 19 × 104 × 12 | 19.2 | On its side: tooth profile flat on the bed. 0.12 mm layers. |
| `rack_splice.stl` | 1 | PETG | 64 × 12 × 5 | 4.6 | Flat, 100 % infill. Joins the 2 rack pieces at the back (4 × M3 × 12). |
| `rack_test.stl` | 1 | PETG | 19 × 34 × 12 | 6.1 | Print FIRST with the pinion to check the mesh. |
| `pinion.stl` | 1 | PETG | 16 × 16 × 11 | 1.8 | Flat, hub up. 0.12 mm layers, 100 % infill. |
| `carriage.stl` | 1 | PETG | 40 × 85 × 70 | 67.6 | As modelled: bushings vertical for round holes. |
| `pinion_10t.stl` + `carriage_10t.stl` | 1 + 1 | PETG | 12 × 12 × 11 / 40 × 85 × 70 | 0.9 / 67.6 | **BACKUP only, print them together** if the motor can't lift the carriage (see "If the carriage won't go up"). Same print settings as the pinion and carriage. |
| `boom.stl` | 1 | PETG | 93 × 52 × 156 | 59.6 | Standing on its flange (groove comes out perfect); no supports needed. |
| `latch_arm.stl` | 1 | PETG | 24 × 12 × 14 | 1.2 | On its side (drop-bar face down). 100 % infill. |
| `bow.stl` | 1 | PETG | 27 × 178 × 28 | 37.7 | Flat on its +Y face. 5 walls, 40 % infill. |
| `sensor_holder.stl` | 1 | PLA | 25 × 80 × 29 | 14.9 | Open back on the bed, horns pointing up. No supports. The HC-SR04 pushes in from the back and 4 printed clips hold it. Clips onto the boom's dovetail rail with a snap tongue. |
| `control_panel.stl` | 1 | PLA | 34 × 42 × 30 | 14.2 | Top face on the bed. Push button + 2 LEDs, 2 × M3 × 12 from under the base. |
| `switch_adapter.stl` | 1 | PLA | 17 × 11 × 12 | 1.2 | Plate face on the bed. Holds the small home switch (10 mm tall with its pins) on the switch post. 2 × M2 × 12 + nut, heads in the adapter, nuts on the web side. |
| `battery_cradle.stl` | 1 | PLA | 80 × 57 × 15 | 13.6 | Upside down, hooks up. Clips into the base (no screws). |
| `nano_cradle.stl` | 1 | PLA | 52 × 36 × 15 | 6.3 | Upside down, hooks up. Clips into the base (no screws). |
| `base_cable_clip.stl` | 4 | PLA | 24 × 16 × 22 | 2.2 | Upside down (lips on the bed). Clicks into any open square of the base; wires press in between the lips. |
| `tube_cable_clip.stl` | 2 | PETG | 14 × 21 × 8 | 1.0 | Flat. Snaps onto the right tube (away from the rack) below 130 mm (the carriage comes down to 135) and holds the wire bundle going up to the carriage. |
| `arrow_tail.stl` | 10 | PLA | 11 × 11 × 48 | 0.8 | Standing up, nock on top. 0.12 mm layers, 100 % infill, 5 mm brim. Nock + keel + 3 vanes in one piece. |
| `arrow_tip.stl` | 10 | PLA | 11 × 8 × 28 | 1.7 | Standing up, back end down. 0.12 mm layers, 100 % infill (it is the front weight). The skewer goes through; 4 pockets for optional M3 nuts. |
| `arrow_jig.stl` | 1 | PLA | 169 × 20 × 17 | 31 | Flat. Cuts skewers to 162 mm and holds each arrow straight while the glue sets. |
| `arrow_sharp.stl` | 4 | PLA | 11 × 140 × 11 | 3.4 | **Fully printed arrow, light (same weight as the skewer arrow), sharp knife point** (flat top + vertical sides: no layer staircase). Lying down, vanes up, pointing at the front of the bed: don't rotate it. Seam **Back**, Arachne walls, 0.08 mm layers, ironing on top surfaces, 100 % infill, 5 mm outer brim, no supports. |
| `arrow_round.stl` | 2 | PLA | 11 × 140 × 11 | 3.4 | Backup of `arrow_sharp` with a 2 mm rounded nose, in case the referees refuse the sharp one. Print it the same way. |

Printed parts on the robot: about **457 g**. Plus bought parts without the tubes (~208 g) and the 2 tubes of 480 mm (40–152 g) = **705–817 g**. The limit is 800 g: with thin-wall tubes you're fine; with thick-wall ones you can be over, so weigh one tube. The tower top works with any tube length from 410 mm, so cutting the tubes to 415 mm is the easiest way to save up to 20 g. If the tubes are the heavy kind, print the base quarters and cradles with 10 % infill. Weigh everything as you go!

### Print settings
| Part group | Layer | Walls | Infill |
|---|---|---|---|
| Rack, pinion, rack test | **0.12 mm** | 4 | 60 % (pinion 100 %) |
| Carriage, boom, tower | 0.16 mm | 4 | 40 % gyroid |
| Bow | 0.2 mm | 5 | 40 % |
| Latch arm | 0.12 mm | 4 | 100 % |
| Base, panel, cradles, sensor holder | 0.2 mm | 3 | 20 % gyroid |

### Tower top fit test (before you print the real tower top)
Print `tower_top_test.stl` (7.5 g, about 30 min) with the **same PETG and settings** as the tower top: 0.2 mm layers, 3 walls, 15 % infill, top face on the bed, no supports. Its rings, ring spacing and rack sleeve are made by exactly the same lines of the .scad as the real tower top's, so if the test fits, the real one fits.
1. Take the old tower top off. Hold the test piece the way it sits on the robot (sleeve down, open side toward the target) and slide it down both tubes until the top of the rack goes into the sleeve and the piece sits on the rack.
2. **Rings:** they slide down with a little friction and don't wobble. Too tight: turn the 10 mm drill bit through by hand (you will do the same on the real one). Wobbly: make `TT_HOLE` smaller (10.25 → 10.15).
3. **Sleeve:** the top of the rack goes in without forcing. Push the rack's top away from the pinion: it should barely move. Too tight: make `TT_SIDE_CL` (0.5) or `TT_BACK_CL` (0.2) 0.1 bigger. Moves a lot: make `TT_BACK_CL` 0.1 smaller, or put a strip of tape behind the rack inside the sleeve.
4. **Mesh:** send `h 40`, `h 100` and `h 140`, and look at the pinion from the side: its teeth sit all the way in the rack's teeth. **With the test piece on, never go above `h 140` and don't run a shot:** its rings sit lower than the real ones, and the carriage hits them at about 151 mm.
5. All good: print `tower_top.stl`. If you changed a number, export again (`python3 make_stls.py`): both pieces change together.

**Order:** print `rack_test` + `pinion` first. Push them together: they should mesh smoothly with a tiny bit of play. If too tight, change `BACKLASH` in the .scad from 0.12 to 0.2 and re-export. Then print the carriage and test-fit it on your tubes: if the bushings are tight, ream them with a 10 mm drill bit by hand; if loose, change `BORE` (10.35) to 10.25. Before the tower top, print `tower_top_test` and try it (see above).

### If the carriage won't go up (motor turns, carriage stays)
The 28BYJ-48 is near its limit lifting ~300 g. Try these in order:
1. **Slower speed:** in the step 4 test send `s 400`, then `s 300`, and `u 20`. A slower stepper is much stronger. Put the speed that works in `SPEED_STEPS` (code chat).
2. **Full 5 V:** the ULN2003 board's + and − come from the buck converter (5.0–5.2 V), never from the Nano.
3. **Less friction:** with the gear out of the rack, the carriage must slide up the tubes with one finger. Ream the bushings with the 10 mm bit; rub a candle on the tubes; make sure the tower top doesn't squeeze the tubes together or apart.
4. **Gentle rubber band:** long and weak, taking about half the weight (the carriage must still sink slowly by itself). A short strong band makes going down hard.
5. **Lighter moving parts:** reprint the boom (and carriage) with 2 walls and 10 % infill: about 30 g less to lift.
6. **Backup, 40 % more force:** print `pinion_10t` + `carriage_10t` and swap them in (same rack, foot, tower top, boom and screws; the motor sits 1.8 mm closer to the rack). In BOTH sketches set `PINION_TEETH = 10` (code chat). The carriage then moves 29 % slower per step, so 400 steps/s ≈ 6 mm/s.

### Add-on: a 2nd lift motor (if one 28BYJ-48 can't lift the carriage)
Print `motor2_bracket.stl` (7 g, PETG, flat end on the bed, no supports) and a **2nd `pinion.stl`**. You also need a 2nd 28BYJ-48, a 2nd ULN2003 board, 1 × M3 × 8 + nut + washer and 2 zip ties.
1. Put the bracket on top of the carriage: its foot on the top plate, its lip hooked over the outside of the motor plate, the right tube through its round hole. Pass 2 zip ties down through the bracket's slots and the carriage's slots and back up; pull tight.
2. Push the 2nd pinion onto the 2nd motor's shaft exactly like the first one. Put the motor on the bracket's outer face, motor body UP and the boss in the big slot, and its RIGHT ear (toward the target) in the small slot. Fit the M3 × 8 + nut loosely. The left ear stays free.
3. Slide the motor up or down in the slots until its pinion drops fully into the rack teeth, then tighten the screw.
4. Wiring: the 2nd ULN2003 board's IN1..IN4 go to the SAME Nano pins D4..D7 (jumper from the first board's pins); its + and − to the 5 V buck. Plug the 2nd motor into it. Both motors now get the same steps and push together; the code stays the same.
5. In the code set `MAX_TRAVEL_MM = 135` (the 2nd pinion must stay on the rack; 135 mm puts the arrow at the target centre height). It adds about 60 g: weigh the robot.

### Hardware and assembly
**Step-by-step assembly with a 3D model of every step:** `assembly/index.html` (also published as a page). Short version of the screw list:

| Size | Qty | Used in |
|---|---|---|
| M3 × 12 + nut | 12 | Base joints (8), boom to carriage (4) |
| M3 × 12 screw | 6 | Control panel posts (2), rack splice (4) |
| M3 × 10 + nut | 4 | Tower foot to base |
| M3 × 8 + nut + washer | 2 | Motor ears |
| M3 × 25 + nut | 2 | Band pins at the limb tips |
| M3 × 30 + nut | 2 | Bow to boom (nuts slide into side slots) |
| M2 × 12 + nut | 2 | Home switch |
| M2 × 6 self-tapping | 2 | Latch arm to the servo horn |
| Servo screws (MG90S bag) | 2 | Servo tabs to the cradle |
| M3 × 6 set screw | 2 | Optional: lock the 2 tubes in the foot |

Order: base → tower foot → home switch → tubes → rack → electronics → carriage with motor → carriage onto the tower (the robot's own homing walks the pinion onto the rack) → tower top → boom → servo + latch → bow + band → sensor → arrow.

### Other design rules
* The arrow must sit in the exact **centre of the band** (centre-shot). The bow riser has a window so the arrow passes straight.
* Keep the tubes **parallel**: check the carriage slides from bottom to top without binding before you mount the motor.
* A drop of PTFE dry lube / silicone spray on the tubes and rack. No grease that collects dust.
* If the 28BYJ-48 stalls going up, add a light **rubber-band counterweight** from the tower top to the carriage.

### Latch (trigger)
The MG90S hangs **upside down** in a cradle on top of the boom, shaft pointing down, right on the arrow line. The printed **latch arm** (`latch_arm.stl`) screws under its single-arm horn and points at the target; its small **blade** hangs in front of the band, just above the nock. The band is hooked behind the blade, so its pull points straight at the servo shaft: the servo holds it without effort. To shoot, the servo swings the latch 45° to the left; at about 20° the blade's open (right-hand) end passes the band and the band slips off. No lever, spring or pivot bolt.

**Measure your servo before printing the boom:** press the horn on, then measure from the underside of the mounting tabs (the face toward the horn) to the underside of the horn's arm. Put that number in `SERVO_D` at the top of `archery_parts.scad` (default 11 mm) and export again. The servo plate moves to match, so the latch always hangs at the right height above the arrow. The latch's top recess is shaped like the black single-arm MG90S horn (measured: hub Ø7.5, 20 mm long overall; arm 5.6 → 4.4 mm wide, 5 holes from 5 to 14 mm from the shaft). The hub hole goes right through, so a raised hub can't lift the horn, and the screw slot sits under all 5 holes: use any 2. If your horn measures differently, change the `HORN_…` numbers above `latch_arm()` and export again.

It must release **identically** every time, so test it 50 times. 3D close-up: `trigger/index.html`.

**Slot in the boom:** with a vertical bow the band's lower strand sweeps forward *through* the beam when it fires. The beam is therefore split into two rails by a 2.6 mm slot from the latch to the front. The 3 mm skewer rides on the slot edges; the band passes between them. Check from behind that the band runs in the middle of the slot and doesn't rub its walls.

---

## 4. The custom arrow (makes or breaks your score)

3D step-by-step: `arrow/index.html`. The arrow is shaped around this robot: its groove, the 2.6 mm band slot, the latch and the bow window.

**What the manual says (Arrow):** each team makes its own arrow; under **30 g**; a **rounded, non-sharp tip**, safe to use; it "may be made from a nail with a rounded tip, a toothpick with its point removed and rounded, or a thick embroidery needle with a rounded tip"; the robot with the arrow loaded and the bow drawn is **≤ 30 cm** long. This arrow follows all of it: the skewer's own end with the point removed and rounded (like the manual's toothpick) as the nose, 3.4 g, 292.5 mm. A thin rounded nose still sticks in the styrofoam target; a sharp point would break the rules and could get the robot disqualified. Nothing to buy: skewers, printed parts, glue, sandpaper.

| Part | What | Mass |
|---|---|---|
| Tail | `arrow_tail.stl`: nock + keel + 3 vanes in one printed piece | 0.8 g |
| Shaft + nose | 3 mm bamboo skewer cut to **162 mm**; its front end sticks out 9 mm from the tip and is sanded round: that is the nose | 0.9 g |
| Tip | `arrow_tip.stl`, 100 % infill, slides over the skewer: the front weight | 1.7 g |
| Optional | 2 M3 nuts (same as the robot's) in the tip's front side pockets | +0.8 g |
| **Arrow** | **165 mm** long, balance point 97 mm from the back (9 % ahead of the middle); with 2 nuts 106 mm (14 %) | **3.4 g** |

**Why it looks like this**
* **Flat back face with 2 small walls:** the band pushes on the whole flat back and stays in the middle.
* **Keel:** a 2 mm plate under the nock that runs in the boom's 2.6 mm slot. It keeps the back of the arrow on the centre line. Its rounded bottom edge is where the band touches when you load.
* **Open sleeve:** the tail only covers the top of the skewer, so the skewer is the only thing that touches the groove (0.4 mm clearance everywhere else).
* **Vanes:** one up and two 35° above level. Nothing points down into the boom, and all three clear the bow window (window 15 × 19 mm; the arrow needs 11 × 11 mm).
* The nock's top stays 2 mm under the latch blade. All of this was checked in the CAD: the arrow touches nothing loaded, while the latch swings, or on its way out through the bow.
* Length: loaded, the nock's back is 7.5 mm in front of the latch and the nose is at 172.5 mm, so the robot is **292.5 mm** long (rule ≤ 300 mm). Don't let the nose stick out more than 9 mm.

**Making them** (the jig does the measuring)
1. Cut the point off a skewer, push that end against the jig's back wall in the **side groove**, and cut through the slot marked 162.
2. **Nose:** sand the end that was against the wall into a short pencil-like taper and round the point off into a smooth dome about 1.5 mm across (no sharp point: test it on your fingertip).
3. Slide the tip on from the cut end (the skewer goes right through it) and glue the tail onto the cut end until the skewer touches the solid nock.
4. Lay the arrow in the jig's **middle groove** (same shape as the boom): top vane up, keel in the slot, nock against the back wall, nose in the front wall's hole. Slide the tip against the front wall and glue it. Wait 2 minutes.
5. Make **10**, weigh them (keep ±0.2 g), number them, roll them on the table (throw out wobbly ones). Bring at least 4.

**Loading:** tip first through the bow window, lay it in the groove (top vane up, keel in the slot), slide back until the bottom of the keel just touches the band. Don't push the band.

**Tuning:** if the arrows wobble in flight, drop an M3 nut into each of the tip's 2 front pockets (always both sides), glue or tape over them. If an arrow doesn't stick, sand the nose taper a little longer, but keep the end rounded. A bamboo nose wears: make spares and re-sand when it gets fuzzy. If a skewer is too tight or loose in the printed parts, change `AR_HOLE` (1.55 to 1.65). Every `AR_*` number at the top of section 15 in `archery_parts.scad` can be changed; the jig follows.

### Fully printed arrow (`arrow_sharp.stl`, backup `arrow_round.stl`)

One printed piece: no skewer, no glue, no jig. **3.4 g, the same weight as the skewer arrow** (the first version was 5.6 g and fell short: the band gives every arrow about the same push, so a heavier arrow leaves slower and drops more on its way). Same nock and keel as the skewer arrow, so it loads and fires the same way; it is 140 mm long instead of 165, which saves weight at the back (checked in the CAD: it touches nothing loaded, while the latch swings, or on its way out through the bow).

* **Print it lying down**, exactly as it sits on the boom: vanes up, the flat spine and the head on the bed. The file already lies along the bed's front-back (Y) axis with the point toward you: import it and **don't rotate it**. The A1 mini's bed moves front-back, so it pushes the arrow along its length and never sideways.
* **Bambu Studio settings:** PLA · process preset **0.08 mm Extra Fine** (0.12 mm also works: the point has no sloped tops, so the layers don't show as steps either way) · **Wall generator: Arachne** (draws the narrowing point with thinner and thinner lines; "Classic" can leave the end off) · **Seam position: Back** (keeps the seam at the nock end; with "Aligned" it can land on the point and leave a blob) · **Ironing: Top surfaces** (makes the flat top of the point and head smooth) · sparse infill 100 % · **Brim: Outer brim only, 5 mm**, brim-object gap 0.1 mm · supports off. Afterwards peel the brim and scrape the spine's edges clean so it slides in the boom slot. 4 fit side by side; the slicer estimates about 50 min each at 0.08 mm.
* **Checked in a slicer (PrusaSlicer, same settings):** no supports needed; no overhanging lines at all; no seam within 20 mm of the point; with a 3 mm brim it warns "low bed adhesion" (the tall tail stands on the 2 mm keel), with 5 mm the warning is gone.
* **Layer lines run along the arrow**, like the grain in wood. A hit pushes along them, so the shaft and the point are strong. Standing up, the layers would lie across the arrow and it would snap at the first hit.
* **Shaft and spine:** a 3 mm round shaft (it rests on the edges of the boom slot like the skewer) with 45° shoulders under it and a 1.2 mm spine down to the keel line. That is what the arrow prints on, it stiffens the shaft, and it runs in the boom's 2.6 mm slot. The vanes grow straight out of the shaft (no sleeve) and are 0.6 mm thick.
* **Head:** a small solid block (8 mm wide, 7 mm tall, 23 mm long): it is the front weight that keeps the arrow flying point first. Balance point 81 mm from the back (8 % ahead of the middle). If it still wobbles in flight, make the head longer (`APR_HEAD_0` smaller, about +0.06 g per mm); if it still falls short, the weight is not the problem any more: it is the band's pull or the aim.
* **Sharp point, smooth:** a knife point built only from surfaces that print without a staircase: a **flat top** exactly on the arrow's axis (one top layer, ironed), **two vertical sides** that meet at a 28° point (the nozzle draws the point itself) and a 45° ramp underneath, down to the bed. The head behind it is a plain block (flat top, vertical sides, a 3 mm shoulder). A round cone or rounded head lying down shows every layer as a step; these shapes don't. The very end comes out about 0.4 mm wide, because the nozzle can't draw a line thinner than that. For an even smoother, harder point: rub on one drop of thin super glue, let it dry, then touch it up with 800 grit sandpaper.
* **Rules:** the manual asks for a "rounded, non-sharp tip", and the referees look at the arrow at the initial inspection. Bring `arrow_round` too: same arrow with a 2 mm rounded nose. Point arrows only at the target, and wear the safety glasses.

After changing anything on the arrow, calibrate the heights again (section 7).

---

## 5. Electronics wiring (Arduino Nano, recommended)

Code: **`archery_robot_nano/archery_robot_nano.ino`** (libraries: **AccelStepper** + the built-in **Servo**).
Everything is 5 V, so all parts plug in directly. The Nano has no Wi-Fi/Bluetooth, so there's nothing wireless for the judges to question.

| Nano pin | Connects to |
|---|---|
| D2 | Start/stop button → GND |
| D3 | Home limit switch → GND (use the NO contact) |
| D4, D5, D6, D7 | ULN2003 IN1, IN2, IN3, IN4 |
| D4, D5, D6, D7 (again) | 2nd ULN2003 IN1, IN2, IN3, IN4, only with the 2nd lift motor: jumpers from the 1st board's IN pins. Test each motor alone first with `tests/step6_two_steppers`; if motor 2 turns the wrong way, wire this board D4→IN4, D5→IN3, D6→IN2, D7→IN1 |
| D9 | Servo signal (orange/yellow wire) |
| D10 | HC-SR04 TRIG |
| D11 | HC-SR04 ECHO (direct, no divider needed) |
| D12 | Buzzer + (buzzer − to GND) |
| A0, A1 | LED 1, LED 2 (each through 220 Ω to GND) |
| 5V pin | Buck converter 5 V out (also feeds both ULN2003 +, servo +, HC-SR04 VCC) |
| GND | **All grounds together**: buck −, ULN2003 −, servo −, sensor GND, home switch, button |

Power notes:
* Feed the servo and the ULN2003 **directly from the buck converter's 5 V**, not through the Nano's 5V pin, so motor current doesn't pass through the board. Just connect the Nano's 5V pin to the same buck 5 V.
* Add a **470 µF capacitor** across 5 V and GND near the servo. It stops servo spikes from resetting the Nano.
* **Unplug the battery while USB is connected** for uploading (or use a diode), so two 5 V sources don't fight.
* Arduino IDE: Board "Arduino Nano". If upload fails, choose Processor "ATmega328P (Old Bootloader)" (common on clone Nanos with a CH340 USB chip, which may need the CH340 driver on your laptop).

**Moving wires:** the ULN2003 board rides on the carriage's right-hand side plate (2 cable ties), next to its motor, so the motor's own 24 cm lead reaches at every height. Only jumper wires go down to the base: ULN IN1–IN4 + power (6), servo (3) and HC-SR04 (4), each about 45 cm. Tie them into one bundle on the carriage's right side, press it into the 2 **tube cable clips** on the right tube (about 40 and 110 mm high) and leave a loose loop between the carriage and the top clip. From the bottom clip, run the bundle to the Nano through **base cable clips**. Run the carriage from 0 to 180 mm and check nothing pulls or touches the rack.

**Home switch:** the stepper has no position sensor, so the switch is the robot's zero. At every power-up (and on a 2 s START press) it drives down until the switch clicks, backs off 3 mm, and comes back at 1 mm/s; every height in the code is measured from that point. The switch only counts after it reads "pressed" for 5 ms in a row, so a spike of noise from the motor wires is ignored (check it with the noise test in `tests/step5_home_switch`). Safety limits: if the switch isn't reached within 220 mm, if it stays pressed after backing off, if the slow approach misses it, or if you press START during homing, the motor stops, the 2 LEDs blink in turn, it beeps 5 times and the robot refuses to move or shoot until it homes correctly. The same error happens if the switch clicks during a normal move more than 3 mm above zero ("position lost"): the robot no longer trusts its height, so it stops instead of shooting at the wrong height.

**Trigger angles:** `SERVO_LOCK_DEG = 90` (latch points at the target), `SERVO_FIRE_DEG = 45`. The band lets go at about 20°; the rest is margin. If your servo swings the latch to the right instead of the left, use 135. Don't go past 50° from LOCK: at 60° the arm touches the cradle.

**Settings at the top of the code:** `LIFT_REVERSED` (true if "up" moved the carriage down in the stepper test), `SPEED_STEPS` (fastest speed that never missed a step with the carriage fitted), `SERVO_LOCK_DEG` and `SERVO_FIRE_DEG`.

**Bench tests:** `archery_robot_nano/tests/` has one small sketch per part, to run in order before the full code: `step1_leds_buzzer_button`, `step2_ultrasonic`, `step3_servo`, `step4_stepper` (no home switch needed, max 50 mm per move, START = emergency stop) and `step5_home_switch` (switch, noise test, homing by hand). Each one prints what it is doing in the Serial Monitor (115200 baud, line ending "Newline").

---

## 6. How the robot runs a shot

1. Power on → robot **homes** (carriage down to the switch). LED 1 on = next shot is shot 1.

   **LED code (next shot):** LED 1 = shot 1 · LED 2 = shot 2 · both on = shot 3 · both blinking = shot 4 · blinking in turn = homing failed. There is no power switch: plug in the LiPo to switch on, unplug it to switch off.
2. Technician loads the arrow, hooks the band in the latch, presses **START**, and steps back **behind** the robot (keep out of the sensor's view).
3. **5 s countdown** with beeps. Press START again = **STOP/cancel**. STOP works at any moment until the latch opens (countdown, sensor reading, bow moving, settling): the shot is cancelled, the bow stays where it is and the counter does not move on.
4. The **ultrasonic sensor takes 15 readings** and uses the median. It compares that to the 4 known positions (`EXPECTED_CM`) and picks the closest one, within ±15 cm.
   * Sensor agrees with the shot counter → shoots that distance.
   * Sensor **clearly** sees a different distance (within 8 cm of it, and at least 11 of 15 readings agree) → **2 short beeps**, **trusts the sensor**.
   * Sensor only weakly sees a different distance → **3 short beeps**, **trusts the counter**. A stray echo (a person, a barrier) can't override a correct counter.
   * Not sure (no echo / readings disagree) → **long beep**, uses the **shot counter** (order 40 → 80 → 120 → 160).
5. The bow moves to the height for that distance, coming up from below. The motor stays powered while it waits 0.8 s and fires, so the bow is held firmly. The latch opens **slowly**, 1° every 20 ms (`OPEN_STEP_MS`; 45° in about 0.9 s, the band lets go about 0.4 s in), then snaps back closed; then the motor is switched off (the gearbox holds it) and the counter moves on.
6. **Hold START 2 s** while idle → reset to shot 1 + re-home.

Why both the sensor and the counter: the sensor protects you if the referee does the distances in a different order or you lose count. The counter protects you if the sensor gets a bad echo. You can only lose if **both** fail.

### Making the ultrasonic reading reliable
* It rides on the boom beside the bow, so it is always level with the arrow and points **straight** at the target. Check it is level when you bolt it on.
* Put **printed horns** (short tubes, 2.5 mm past the transducer cans) on the transducers. The holder is drawn for a standard HC-SR04 (board 45 × 20 × 1.6 mm, cans Ø16 × 12 mm, 26 mm apart). Check yours with a ruler; if anything differs, change `HC_L`, `HC_W`, `HC_T`, `HC_CAN_D`, `HC_CAN_H` or `HC_PITCH` at the top of the sensor holder in `archery_parts.scad` and export again. They narrow the beam so the sensor doesn't see the floor, side barriers or the target stand.
* Positions are 40 cm apart and the code accepts ±15 cm, so a few cm of error doesn't matter.
* **Calibrate `EXPECTED_CM` at home:** put the target at each distance, send `d` in the Serial Monitor (115200 baud, line ending "Newline"), and write the readings into the code.
* Test with people standing near the field. A body close to the beam can cause a wrong echo, which is why the counter backup exists.

---

## 7. Calibration: the precise strategy

**Golden rule: first make it CONSISTENT, then make it ACCURATE.**

### Step A: build the real field at home
* Target: 40 cm styrofoam disk, 10 rings **2 cm apart**, centre **35 cm above the floor**.
* Robot on a **10 cm** block. Mark the black line and 40/80/120/160 cm with tape.
* Measure how far behind the black line your release point is (`OFFSET`, e.g. 15 cm).
* Calibrate the sonar table (`d` command) as in section 6.

### Step B: consistency test (the most important test!)
At 160 cm, fixed height, shoot **10 arrows** without changing anything.
* All inside a **4 cm** circle → go to step C.
* Bigger spread → fix the mechanics, not the code: band centring, latch, arrows, carriage play, boom stiffness, robot sliding.

### Step C: find your arrow speed with one measurement
Set the arrow at target-centre height (command `h`). Shoot 5 arrows at **160 cm** and measure the average **drop**. The drop grows with distance², so:

```
D = distance + OFFSET           (release point to target)
drop(D) = drop160 × (D / D160)²
```

Example: OFFSET = 15 cm, drop160 = 10 cm → D160 = 175 cm

| Shot | D (cm) | predicted drop | raise the bow by |
|---|---|---|---|
| 40 cm | 55 | 1.0 cm | +10 mm |
| 80 cm | 95 | 2.9 cm | +29 mm |
| 120 cm | 135 | 6.0 cm | +60 mm |
| 160 cm | 175 | 10.0 cm | +100 mm |

Put these into `HEIGHT_MM[]` **plus the height where the arrow is level with the centre**. In the model that is 25 mm above home (base on its 10 mm ribs), so the code starts with {35, 54, 85, 125}. Measure your real level height with a ruler and the `h`/`p` serial commands.

### Step D: fine-tune each distance
5 arrows per distance. `new height = old height − average miss` (1 cm = 10 mm). Repeat until within ±0.5 cm. There is no left/right setting in the code: fix a sideways miss once at 160 cm mechanically (centre the band at the limb tips, or put a thin shim behind one side of the bow riser).

### Step E: logbook
Date, band, arrow number, height, hit position. It also helps you explain your program to the judges.

### Rubber band care
Pre-stretch each new band (20 pulls). Find out how many shots a band lasts, replace it before then, and re-check 160 cm. Bring 10+ pre-stretched bands from the same pack.

---

## 8. Competition-day strategy

1. **Test round**: shoot 160 and 40. Watch the serial log / beeps to see whether the sensor detected the right positions on **their** field. If it can't, it falls back to the counter automatically. If the whole group is high/low, change `TRIM_MM` only.
2. **Attempt 1, bank a safe score.** Don't change what worked at home.
3. **Between attempts** (code changes allowed, no testing): correct each distance by **half** of its miss, and only if it missed 9/10.
4. Best attempt counts, so after a good score small corrections are risk-free.
5. Bring: laptop with the code **open**, USB cable, spare servo, spare 28BYJ-48 + ULN2003, spare Nano with the program already uploaded (only electronics may be swapped, with the judges' permission), spare HC-SR04, charged battery, bands, arrows, tools, tape, **safety glasses**, logbook.
6. Unplug USB before each attempt. The Nano has no wireless at all.
7. Be there for the first attempt (inspection). Absent = disqualified.
8. **Code questions:** every member should be able to explain homing, the countdown, the **median filter + nearest-position matching**, the counter fallback, `HEIGHT_MM`, anti-backlash, and the release.

### Pre-inspection checklist
- [ ] Fits a 25 × 25 cm cardboard box without pressure (make one!)
- [ ] ≤ 800 g on a kitchen scale
- [ ] Robot + drawn arrow ≤ 30 cm long
- [ ] Vertical bow, band ≤ 4 mm wide, arrow < 30 g with a rounded, non-sharp tip (check every nose)
- [ ] Start/stop button + 5 s delay work
- [ ] No laser/ToF sensor, no camera, no wireless
- [ ] Nothing falls off or extends out of the box during the shot

---

## 9. Plan B

* **Robot must draw the band itself:** add an MG996R servo (motor 3) with a draw arm pulling the latch back to a fixed stop (limit switch = sensor 4). Draw before lifting.
* **28BYJ-48 too weak/slow:** use an MG996R servo with a printed **crank + connecting rod** to lift the carriage (fast, strong, but less precise), or add the counterweight band.
* **No aluminium rods:** use a fully printed **dovetail slide** in the tower (longer carriage, ~100 mm, + PTFE spray). It has more play, so rely even more on gravity preload and "arrive from below".

---

## 10. 13-day plan

| Days | Task |
|---|---|
| Dec 11 to 12 | Email organizers. Buy rods, 28BYJ-48, HC-SR04, servo. Build home target + field. CAD rack/pinion test piece. |
| Dec 12 to 14 | Print + test the rack/pinion mesh. Print the bow + latch, make arrows. **Bench test the shooting consistency** (Step B). |
| Dec 15 to 17 | Print tower + carriage, assemble, wire, upload code. Homing + sonar detection working. |
| Dec 18 to 21 | Calibrate sonar + heights (Steps C to E), band life, weight/size checks. |
| Dec 22 | **Freeze the design.** Full 4-shot runs only. Practise explaining the code. |
| Dec 23 | Pack the checklist, charge batteries, rest. |
