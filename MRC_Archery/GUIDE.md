# MRC Global Olympiad: Archery (Teens), robot design and strategy

Competition: **24 December 2026**. Rules version: 09/12/2026 (website = always valid, re-check it before you leave!).

---

## 0. The rules that drive the design (summary)

| Rule | What it means for us |
|---|---|
| 25 × 25 cm footprint (+2 mm), **≤ 800 g**, height unlimited | Design the base at **24 × 24 cm**. Weigh every part. Tall is OK. |
| Robot + arrow, fully drawn, **≤ 30 cm** in shot direction | Arrow tip may stick out max ~5 cm in front of the base. |
| **Vertical bow** (not crossbow), common rubber band **≤ 4 mm wide** | Limbs point up/down, band runs vertically. Use #32/#33 bands (~3 mm). |
| 1 microcontroller · **4 motors · 4 sensors** max | We use 2 motors and 2 to 3 sensors. |
| No vision, **no lasers** | Do **not** use VL53L0X/VL53L1X ToF sensors: they are lasers! |
| No pneumatics, no pullback motors, no remote control, **no Wi-Fi/BT during match** | ESP32 radio is switched OFF in code. |
| Robot stays still; target moves: **40 / 80 / 120 / 160 cm** from the black line | Robot must know which shot it is → shot counter. |
| Target Ø 40 cm, 10 rings, centre **35 cm above the surface** | Each ring is only **2 cm** wide → the 10-zone is a **4 cm** circle. |
| Bow **height** adjusted autonomously after start | Our robot literally moves the bow **up and down**. |
| Technician may only **reload the arrow** and **press start** | Each shot: load → press → 5 s delay → robot aims → fires. |
| Best single attempt counts (max 40) | Many attempts, so a bad attempt costs nothing. Keep improving. |
| Must explain the code or **−20 %** | Every team member must understand `archery_robot.ino`. |

### ⚠️ Email the organizers TODAY (Rule Zero: "if unsure, it's not allowed")
Ask these two questions in writing and keep the answer to show the judges:
1. *"May the Technician draw the rubber band by hand onto the robot's release latch as part of reloading the arrow, with the robot releasing it after the start button? Or must the robot draw the band itself? What exactly is a 'pullback motor'?"*
2. *"Our robot raises and lowers the whole bow on a vertical lead screw to adjust its height. Is that compliant?"* (Also ask whether a **tilting** bow counts as "height adjustment".)
3. *"Is the target centre 35 cm above the mat, or above the 10 cm robot platform?"*

The design below assumes **hand-cocking onto a latch + robot release** (most likely meaning of the rules). There is a Plan B at the end if they say the robot must draw.

---

## 1. Why this design: "Vertical-Lift Bow"

There are two ways to aim at the 4 distances:

| Method | Error at 160 cm | Verdict |
|---|---|---|
| **Tilt** the bow (change angle) | 1° error → ~3 cm miss (grows with distance) | Servo repeatability ~0.5° → misses the 10-zone |
| **Lift** the bow (change height, angle fixed) | 1 mm error → 1 mm miss (does NOT grow) | ✅ Precise, and it matches the rule's word "height" |

Lift is also the **easiest to calibrate**. If the arrow lands 2.3 cm low, raise the bow 23 mm. That's all.

Other precision choices:
* **Fixed draw length** (latch at a fixed spot) → same arrow speed every shot. Battery level does not affect the shot.
* **Lead screw + stepper** → 0.01 mm resolution, holds position, no drift.
* **Arrow guide rail** → no left/right wobble at release.
* **Always approach the target height from below** (anti-backlash, done in code).

### Side view (sketch)

```
                       ┌─┐  NEMA17 pancake stepper (top) or bottom-mounted
                       │ │
          upper limb   │ │  ← MGN9 linear rail + T8 lead screw (vertical tower)
              ║        │ │
  arrow ══════╬═══[latch]┤  ← carriage + horizontal "boom" (arrow rail on top)
   (tip)      ║        │ │     servo-released latch holds the band at full draw
          lower limb   │ │
              ║        │ │
                       │ │  home limit switch at the bottom
   ────────────────────┴─┴──────────  base 24 × 24 cm (battery + electronics low)
   ← target side                    back →
```

* The tower stands at the **back** of the base. The boom points **forward** toward the target.
* The bow (riser + 2 limbs) is at the **front** of the boom. The band runs vertically between the limb tips (**vertical bow**).
* The latch sits ~10 cm behind the band's rest position. That is your **draw length**.
* The arrow lies in a V-groove on the boom. Its nock sits on the band, held in the latch.

### Heights
* Target centre = 35 cm above the mat. If the robot stands on the 10 cm platform, the target centre is **25 cm above the robot's base**. (Confirm this! See question 3.)
* The arrow will drop at long range, so the bow must go **higher** for far shots. Plan an arrow height range of about **22 to 40 cm above the base**: **~180 mm of lift travel**.
* Make the bow's mounting on the carriage use **2 or 3 sets of bolt holes**. If the platform question turns out differently, you just move the bow up one set at home.

---

## 2. Parts list (target total ≤ 750 g)

| Part | Qty | ≈ g | Notes |
|---|---|---|---|
| ESP32 DevKit (or Arduino Nano) | 1 | 10 | The 1 microprocessor |
| NEMA17 **pancake** stepper (e.g. 17HS4023, 20 to 23 mm) | 1 | 140 | Motor 1, lift |
| TMC2209 (or TMC2208/A4988) driver | 1 | 8 | TMC works from 7.4 V. A4988 needs ≥ 8 V. |
| T8 lead screw, 8 mm lead, 200 to 250 mm + brass nut + 5→8 mm coupler | 1 | 80 | |
| MGN9 linear rail 200 to 250 mm + carriage (or 2 × 8 mm rods + LM8UU) | 1 | 85 | Stiffness = accuracy |
| MG90S metal-gear micro servo | 1 | 14 | Motor 2, trigger release |
| Micro limit switch | 1 to 2 | 5 | Sensor 1 = home (bottom), optional sensor 2 = top |
| Start/stop push button | 1 | 3 | Sensor 3 (count it as a sensor to be safe) |
| 2S LiPo 7.4 V 800 to 1000 mAh (or 2 × 18650) + switch | 1 | 50 to 110 | Put it LOW in the base |
| Buck converter 7.4 V → 5 V (≥ 2 A) | 1 | 10 | Powers ESP32 + servo |
| 4 LEDs + resistors, small buzzer | | 5 | Show which shot is next (LEDs are not sensors) |
| 100 µF capacitor across driver power | 1 | 2 | |
| Rubber bands #32/#33 (~3 mm wide) | **1 big pack** | | All from the SAME pack |
| Bamboo skewers 3 mm, round-head nails/pins, tape | | | Arrows |
| 3D-printed parts | | ~250 | See section 3 |

**Weigh as you build.** If you go over 800 g, the robot is disqualified. If weight gets tight, use a 28BYJ-48 stepper instead of the NEMA17 (35 g, much slower), and a 2S LiPo instead of 18650s.

**Shopping:** only 13 days left, so buy locally if you can. If you can't get the rail/lead screw in time, use Plan B (section 9).

---

## 3. 3D printing on the Bambu A1 mini (bed 180 × 180 × 180 mm)

The 24 × 24 cm base **does not fit** on the bed. Pick one:
* Print the base in **4 quarters** (12 × 12 cm each; halves would still be 24 cm long) joined with overlapping tabs and M3 bolts, or
* Cut the base from **5 mm plywood/acrylic** (lighter and stiffer) and print only the brackets.

| Part | Material | Settings |
|---|---|---|
| Base quarters / brackets | PLA | 0.2 mm, 3 walls, 20 % gyroid, skeleton/ribbed design |
| Tower motor mount + bottom bracket | PLA or PETG | 4 walls, 40 % |
| Carriage + boom with arrow V-groove | PETG preferred | 4 walls, 40 %. Print groove **facing up** for a smooth surface. |
| Bow riser + limbs (rigid; the band stores the energy) | PETG | 100 % infill, **print lying flat** so layers run along the limb |
| Latch claw + band hooks at limb tips | PETG | 100 %. Round all edges so the band doesn't cut. |
| Arrow nocks | PLA | Tiny, print 10 at once |

CAD: Onshape (free, browser) or Fusion 360. Tinkercad is OK for simple parts.

**Design rules for accuracy**
* The arrow must sit in the exact **centre of the band** ("centre-shot"). Cut a window through the riser so the arrow passes straight.
* The latch must hold the band **exactly** in the arrow's line. If the band is off-centre, the arrow flies sideways.
* Add a **yaw trim**: mount the boom to the carriage with one pivot bolt + one slotted bolt. You then fix left/right aim once, at 160 cm.
* Make everything stiff. Any flex = random misses.
* Use a spirit level (or phone level app) to set the boom **level**.

### Latch (trigger)
Simplest reliable version: a printed **claw** (a hook pivoting on an M3 bolt) holds the band. The servo arm blocks the claw's tail. The servo turns ~30°, the claw is free, the band pulls it open and goes. The release must be **clean and identical every time**. Test it 50 times.

---

## 4. Arrow making (makes or breaks your score)

* Body: 3 mm bamboo skewer, ~16 to 18 cm (check the 30 cm total-length rule when fully drawn).
* Tip: a **round-head** nail/pin glued into the front. It must be **rounded, not sharp**: file it smooth. The front weight makes the arrow fly straight.
* Rear: printed or cut **nock** slot for the band + 3 small paper/tape **vanes** (fletching).
* Weight: ~5 to 10 g (limit < 30 g). Lighter = faster = less drop, but it must still stick in styrofoam. Test both!
* Make **8 to 10 identical arrows**. Weigh them and keep those within ±0.2 g. Number them. Throw away the ones that group badly.
* You bring your own arrow to the competition. Bring **at least 4 tested ones**.

---

## 5. Electronics wiring (ESP32)

| ESP32 pin | Connects to |
|---|---|
| GPIO 25 | TMC2209 STEP |
| GPIO 26 | TMC2209 DIR |
| GPIO 27 | TMC2209 EN (LOW = enabled) |
| GPIO 13 | Servo signal (servo powered from the 5 V buck, common GND!) |
| GPIO 32 | Start/stop button → GND (internal pull-up) |
| GPIO 33 | Home limit switch (bottom) → GND, use the NO contact |
| GPIO 16, 17, 18, 19 | LEDs for shot 1 to 4 (with 220 Ω to GND) |
| GPIO 23 | Buzzer |
| VIN / 5V | Buck converter 5 V |

TMC2209: VM = battery 7.4 V, VIO = 3.3 V. Set the motor current with the potentiometer (start low). MS1/MS2 to GND = 1/8 microstep (matches the code).

Code: `archery_robot/archery_robot.ino` (libraries: **AccelStepper**, **ESP32Servo**).

---

## 6. How the robot runs a shot

1. Power on → robot **homes** (goes down to the limit switch). LED 1 lights = "next shot is 40 cm".
2. Technician loads the arrow and hooks the band into the latch.
3. Press **START** → buzzer beeps for **5 seconds** (step back!). Pressing again during the countdown = **STOP/cancel**.
4. The robot moves the bow to the height for this distance, waits for vibrations to settle, and fires.
5. The shot counter moves to the next distance (LED 2, 3, 4).
6. After shot 4, the counter goes back to shot 1 (LEDs blink).
7. **Hold START for 2 s** while idle → reset to shot 1 and re-home. Use this if you get out of order.

The robot works out its own height from the shot number. This is "height adjustment after the start button", which the rules allow. An ultrasonic sensor (HC-SR04) could measure the distance too, but at 1.6 m it often hears the walls/floor instead of a 40 cm target. The counter is more reliable.

---

## 7. Calibration: the precise strategy

**Golden rule: first make it CONSISTENT, then make it ACCURATE.**
*Grouping* (how close shots land to each other) comes from the mechanics. *Centering* (where the group is) comes from the numbers in the code.

### Step A: build the real field at home
* Target: 40 cm styrofoam disk, draw 10 rings **2 cm apart**. Put its centre **35 cm above the floor**.
* Put the robot on a **10 cm** high block, as in the real field.
* Mark the black line, then 40/80/120/160 cm from it with tape.
* Measure **how far behind the black line your release point is** (call it `OFFSET`, e.g. 15 cm).

### Step B: consistency test (most important test of the whole project!)
At 160 cm, fix one height and shoot **10 arrows** without changing anything. Measure where each lands.
* All 10 inside a **4 cm** circle → great, go to step C.
* Spread bigger → fix the mechanics, not the code: band centring, latch release, arrow straightness/weight, boom stiffness, robot sliding on release.

### Step C: find your arrow speed with one measurement
Set the arrow exactly at target-centre height. Shoot 5 arrows at **160 cm** and measure the average **drop** below centre (in cm).
Because drop grows with distance², the other distances can be **predicted**:

```
D = distance + OFFSET      (from release point to target)
drop(D) = drop160 × (D / D160)²
```

Example: OFFSET = 15 cm, drop160 = 10 cm → D160 = 175 cm

| Shot | D (cm) | predicted drop | raise the bow by |
|---|---|---|---|
| 40 cm | 55 | 1.0 cm | +10 mm |
| 80 cm | 95 | 2.9 cm | +29 mm |
| 120 cm | 135 | 6.0 cm | +60 mm |
| 160 cm | 175 | 10.0 cm | +100 mm |

(Arrow speed: v = D × √(g / (2·drop)) ≈ 12 m/s in this example.)
Put these numbers in `HEIGHT_MM[]` as the starting point.

### Step D: fine-tune each distance
For each distance: shoot **5 arrows**, measure the average vertical miss (+ = high, − = low).
`new height = old height − average miss` (1 cm miss = 10 mm). Repeat until the average is within ±0.5 cm.
Fix left/right **once** at 160 cm with the yaw trim screw, then check 40 cm.

### Step E: keep a logbook
Record date, band, arrow number, height, hit position. This is gold on competition day, and it helps you explain your program to the judges.

### Rubber band care
* Rubber gets weaker with use and temperature. **Pre-stretch** each new band (pull it 20 times) before calibrating.
* Replace the band after N shots (find N in testing). Re-check 160 cm after each change.
* Bring 10+ pre-stretched bands from the **same pack** you calibrated with.

---

## 8. Competition-day strategy

1. **Test round**: shoot 160 cm and 40 cm. If the whole group is high/low, change only `TRIM_MM` (one number shifts all four distances).
2. **Attempt 1, bank a safe score.** Don't change anything that worked at home.
3. **Between attempts** you may change the code but **not test**. Use the hit positions the referee records:
   * Correct each distance by **half** of the miss (one arrow is noisy, so don't over-correct).
   * Only change a distance if it missed the 9/10 zones.
4. Best attempt counts, so after a good score you can try small corrections without risk.
5. Bring: laptop with the code **open**, USB cable, spare servo, spare ESP32 (only electronics may be swapped, with judges' permission), charged spare battery, bands, arrows, screwdriver/hex keys, tape, **safety glasses**, logbook.
6. Unplug USB before each attempt. Wi-Fi/Bluetooth are OFF in the code. Show the judges `WiFi.mode(WIFI_OFF)` if asked.
7. Be at the first attempt (initial inspection). Absent = disqualified.
8. **Code questions:** every member should be able to explain homing, the countdown, the shot counter, `HEIGHT_MM`, anti-backlash, and the release.

### Pre-inspection checklist
- [ ] Fits a 25 × 25 cm cardboard box without pressure (make one!)
- [ ] ≤ 800 g on a kitchen scale
- [ ] Robot + drawn arrow ≤ 30 cm long
- [ ] Bow is vertical. Band ≤ 4 mm wide. Arrow < 30 g, tip rounded.
- [ ] Start/stop button works, 5 s delay works
- [ ] No lasers, no camera, no wireless
- [ ] Nothing falls off or extends out of the box during the shot

---

## 9. Plan B (if parts or rules force a change)

* **Robot must draw the band itself:** add a draw arm or rack driven by an MG996R servo (motor 3) that pulls the latch carriage back to a fixed end stop (limit switch = sensor 4). The rest stays the same. Draw before lifting, so the draw force doesn't affect the aim.
* **Can't get rail/lead screw in time:** tilt the whole bow with an MG996R servo on a long lever (servo moves the boom's back end up/down ~5 cm away from the pivot). Add an MPU6050 IMU to read the real angle (closed loop). It is less precise than the lift, but it can be built in a weekend.

---

## 10. 13-day plan

| Days | Task |
|---|---|
| Dec 11 to 12 | Email organizers. Buy parts. Build home target + field. CAD the bow + latch. |
| Dec 12 to 14 | Print the bow module, make arrows. **Bench test the shooting consistency at fixed height** (Step B). |
| Dec 15 to 17 | Build the lift tower + electronics, upload code, homing works. |
| Dec 18 to 21 | Calibration (Steps C to E), band life test, weight/size checks. |
| Dec 22 | **Freeze the design.** Full 4-shot runs only. Practise explaining the code. |
| Dec 23 | Pack the checklist, charge batteries, rest. |
