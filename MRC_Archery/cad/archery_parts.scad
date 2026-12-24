// MRC Archery robot: all 3D-printed parts (parametric, OpenSCAD 2021+)
// Every part is modelled in ROBOT coordinates, in mm:
//   X = toward the target, Y = left/right, Z = up, Z=0 = top of the base plate.
//   Parts that move with the bow are drawn at the HOME position.
// Export one part:  openscad -D 'PART="carriage"' -o carriage.stl archery_parts.scad
// The build script (make_stls.py) exports all parts and turns them to print orientation.

PART = "all";
$fn = 48;

// ---------------- main dimensions ----------------
A0     = 215;          // arrow axis height above base top, at home
CB     = A0 - 80;      // carriage bottom height at home (=135)
ROD_D  = 10;           // 10 mm aluminium tube (2 tubes, 480 mm)
SOCKET = 10.15;        // tight hole for rod ends
BORE   = 10.35;        // sliding bushing hole
R1 = [-90, -22];       // guide rod 1
R2 = [-90,  22];       // guide rod 2
R3 = [-106, 41];       // rack column position (no tube here any more: the one-piece rack is held by the foot and the top)
ROD_BOT = 5;  ROD_TOP = 485;      // rods are 480 mm long (anything from 410 mm works: the tower top slides along them)

// gear: module 1, pressure angle 20, pinion 14 teeth with +0.2 profile shift
// BACKUP "10-tooth" version (parts pinion_10t + carriage_10t): a smaller pinion pushes the rack
// 40 % harder with the same motor. Same rack, foot and tower top: only the motor sits 1.8 mm
// closer to the rack. Code: PINION_TEETH = 10.
G10 = (PART=="pinion_10t" || PART=="carriage_10t");
MOD = 1;  PA = 20;  ZP = G10 ? 10 : 14;  XSHIFT = G10 ? 0.4 : 0.2;  BACKLASH = 0.12;
TIPCUT = G10 ? 0.2 : 0;              // 10 teeth: tips 0.2 mm shorter so they are not pointed
XR  = -94.2;                         // rack pitch line (teeth face +X)
PX  = XR + MOD*ZP/2 + XSHIFT*MOD;    // pinion centre X (=-87; 10-tooth: -88.8)
PZL = 35;                            // pinion centre height in carriage (local)
RACK_Y = [35, 47];
RACK_BACK = -112;
SEG_TEETH = 32;  SEG_L = SEG_TEETH*PI*MOD;   // 100.5 mm per rack piece, 2 pieces (fit the 180 mm bed)
RACK_L = 2*SEG_L;                    // 201 mm rack, z 159..360
RACK_Z0 = 159;                       // rack only where the pinion travels (159..360)
RACK_J = RACK_Z0 + SEG_L;            // height of the joint between the 2 rack pieces

GRID = [-110,-90,-70,-50,-30,-10,10,30,50,70,90,110];  // M3 holes in the base

// ---------------- helpers ----------------
module cylz(r, z0, z1, x=0, y=0) translate([x,y,z0]) cylinder(r=r, h=z1-z0);
module cyly(r, y0, y1, x=0, z=0) translate([x,y1,z]) rotate([90,0,0]) cylinder(r=r, h=y1-y0);
module cylx(r, x0, x1, y=0, z=0) translate([x0,y,z]) rotate([0,90,0]) cylinder(r=r, h=x1-x0);
module box(x, y, z) translate([x[0],y[0],z[0]]) cube([x[1]-x[0], y[1]-y[0], z[1]-z[0]]);
module m3x(x0,x1,y,z) cylx(1.7, x0, x1, y, z);
module m3z(z0,z1,x,y) cylz(1.7, z0, z1, x, y);
module nutz(z0,z1,x,y) translate([x,y,z0]) cylinder(r=3.2, h=z1-z0, $fn=6);
// horizontal hole printable without support (teardrop pointing +Y)
module teardrop_z(r, z0, z1, x, y) translate([x,y,z0]) linear_extrude(z1-z0)
  union(){ circle(r); polygon([[-r*0.707, r*0.707],[0, r*1.414],[r*0.707, r*0.707]]); }

// ---------------- involute pinion ----------------
function inv(a) = tan(a) - a*PI/180;
module pinion_2d() {
  rp = MOD*ZP/2;  rb = rp*cos(PA);
  ra = rp + MOD*(1+XSHIFT) - TIPCUT;  rf = rp - MOD*(1.25-XSHIFT);
  s  = MOD*(PI/2 + 2*XSHIFT*tan(PA)) - BACKLASH/2;   // tooth thickness at pitch
  psi = s/(2*rp)*180/PI;                              // half-angle (deg)
  function half(r) = psi + (inv(PA) - inv(acos(min(1, rb/r))))*180/PI;
  N = 10;
  rs = [for (i=[0:N]) max(rb, rf) + (ra - max(rb,rf))*i/N];
  for (k=[0:ZP-1]) rotate(k*360/ZP) polygon(concat(
      [[rf*cos(-half(rb)), rf*sin(-half(rb))]],
      [for (r=rs) [r*cos(-half(r)), r*sin(-half(r))]],
      [for (i=[N:-1:0]) let(r=rs[i]) [r*cos(half(r)), r*sin(half(r))]],
      [[rf*cos(half(rb)), rf*sin(half(rb))]]));
  circle(r=rf+0.01, $fn=64);
}

// Generated pinion (used for the 10-tooth backup): the blank is "cut" by the rack itself rolled
// around it, like a gear-hobbing machine, so the small gear gets the right undercut near
// its root and never jams on the rack's tooth tips.
module pinion_gen_2d() {
  rp = MOD*ZP/2;  P = rp + XSHIFT*MOD;  ra = rp + MOD*(1+XSHIFT) - TIPCUT;
  t = PI*MOD/2 + BACKLASH/2;  ha = 1.25*MOD;  hr = 3;  ta = tan(PA);
  difference() {
    circle(r=ra, $fn=120);
    for (th=[-180:1:179]) rotate(-th) translate([0, rp*th*PI/180])
      for (k=[-10:9]) let(c=(k+0.5)*PI*MOD) polygon([
        [P-ha, c-t/2+ha*ta], [P-ha, c+t/2-ha*ta], [P+hr, c+t/2+hr*ta], [P+hr, c-t/2-hr*ta]]);
  }
}

// ---------------- rack profile (in XZ, teeth toward +X) ----------------
module rack_2d(n) {
  t = PI*MOD/2 - BACKLASH/2;  ha = MOD;  hf = 1.25*MOD;
  union() {
    translate([RACK_BACK, 0]) square([XR - hf - RACK_BACK + 0.01, n*PI*MOD]);
    for (k=[0:n-1]) let(c = (k+0.5)*PI*MOD) polygon([
      [XR - hf, c - t/2 - hf*tan(PA)], [XR + ha, c - t/2 + ha*tan(PA)],
      [XR + ha, c + t/2 - ha*tan(PA)], [XR - hf, c + t/2 + hf*tan(PA)]]);
  }
}

// =========================================================
// 1. BASE QUARTER (print 4). 120 x 120 lattice, ribs underneath, M3 grid every 20 mm.
module base_quarter() {
  difference() {
    union() {
      difference() {
        box([0,120],[0,120],[-1.6,0]);                                  // plate
        for (i=[1:5]) for (j=[1:5]) translate([20*i-7.5, 20*j-7.5, -3]) cube([15,15,4]);
      }
      for (x=[10:20:110]) for (y=[10:20:110]) cylz(3.6, -1.6, 0, x, y); // hole bosses
      box([0,3],[0,120],[-10,0]);  box([0,120],[0,3],[-10,0]);          // joint ribs
      box([118,120],[0,120],[-7,0]); box([0,120],[118,120],[-7,0]);     // outer ribs
    }
    for (x=[10:20:110]) for (y=[10:20:110]) m3z(-11, 1, x, y);
    for (p=[30,90]) { cylx(1.7,-1,4,p,-5); cyly(1.7,-1,4,p,-5); }       // joint bolts
  }
}

// =========================================================
// 2. TOWER FOOT: holds the 3 rods, carries the rack (on a tube) and the home switch.
FOOT_BOLTS = [[-110,-30],[-110,10],[-70,-30],[-70,50]];
module tower_foot() {
  rb = RACK_Z0;
  difference() {
    union() {
      for (r=[R1,R2]) cylz(8.5, 0, 35, r[0], r[1]);                    // rod sockets
      cylz(5.75, 0, rb, R3[0], R3[1]);                                  // solid pillar up to the rack seat
      box([RACK_BACK,-95.5],[RACK_Y[0],RACK_Y[1]],[rb-10,rb]);          // rack seat
      box([-91.5,-88.5],[-22,22],[0,35]);                               // web rod1-rod2
      hull(){ cylz(1.5,0,35,R2[0],R2[1]); cylz(1.5,0,35,R3[0],R3[1]); } // web rod2-rack rod
      // flange: bars from the sockets to the 4 bolt pads (4 mm)
      for (b=[[FOOT_BOLTS[0],R1],[FOOT_BOLTS[1],R1],[FOOT_BOLTS[1],R2],[FOOT_BOLTS[2],R1],[FOOT_BOLTS[3],R2],[R2,R3],[FOOT_BOLTS[1],R3]])
        hull(){ cylz(5,0,4,b[0][0],b[0][1]); cylz(5,0,4,b[1][0],b[1][1]); }
      for (r=[R1,R2]) hull(){ cylz(1.6,0,3,r[0]-26,r[1]); cylz(1.6,0,28,r[0],r[1]); }  // gussets
      for (r=[R1,R2]) hull(){ cylz(1.6,0,3,r[0]+22,r[1]); cylz(1.6,0,28,r[0],r[1]); }
      // home switch post (T-profile) + mounting tab
      box([-80,-66],[-12,-9.5],[0,128]); box([-74.5,-71.5],[-24,-9.5],[0,112]);
      hull(){ cylz(5,0,4,-73,-17); cylz(5,0,4,R1[0],R1[1]); }
    }
    for (r=[R1,R2]) cylz(SOCKET/2, ROD_BOT, 36, r[0], r[1]);
    for (r=[R1,R2]) cylx(1.4, r[0], r[0]+9, r[1], 20);                  // grub screws M3
    box([-101.3,-96.7],[37.7,44.3],[rb-3.3,rb+0.1]);                    // notch for rack tab
    for (p=FOOT_BOLTS) { m3z(-1,5,p[0],p[1]); nutz(2.4,5,p[0],p[1]); }
    for (x=[-76.75,-67.25]) hull(){ cyly(1.1,-13,-8,x-0.6,121.5); cyly(1.1,-13,-8,x+0.6,121.5); }
  }
}

// =========================================================
// 2b. SWITCH ADAPTER: holds a SUBMINIATURE lever switch (body 12.8 x 5.8 x 6.5 mm, pins 3.5 mm
//     below it = 10 mm in all) on the tower foot's switch post, whose 2 slots are 9.5 mm apart.
//     Screws: 2 x M2 x 12 pushed in from the ADAPTER side (heads sink into the plate, so nothing
//     sticks out next to the pins), nuts on the post's web side. Fit the adapter first, then the
//     switch. The switch drops into the pocket, pins down (they hang free between the 2 ledges,
//     with room for the solder joints), LEVER HINGE AT THE BACK (-X): the lever's free end must be
//     under the carriage, which only reaches over x -70..-65 here.
//     Measure your switch: change SW_L / SW_T / SW_H / SW_PIN if it differs.
SW_L = 12.8;  SW_T = 5.8;  SW_H = 6.5;  SW_PIN = 3.5;  SW_CL = 0.15;  SW_Z0 = 125;   // SW_Z0 = body bottom
module switch_adapter() {
  x0 = -72 - SW_L/2 - SW_CL;  x1 = -72 + SW_L/2 + SW_CL;  yb = -9.5 + 3;  yf = yb + SW_T + 2*SW_CL;
  top = SW_Z0 + SW_H - 1.5;
  difference() {
    union() {
      box([x0-2, x1+2], [-9.5, yb], [117, top]);                       // plate against the post's +Y face
      box([x0-2, x1+2], [yb, yb+1.1], [SW_Z0-1.4, SW_Z0]);             // back ledge (switch sits on it)
      box([x0-2, x1+2], [yf-1.1, yf+1.6], [SW_Z0-1.4, SW_Z0]);         // front ledge
      box([x0-2, x0], [yb, yf+1.6], [SW_Z0-1.4, top]);                  // side walls
      box([x1, x1+2], [yb, yf+1.6], [SW_Z0-1.4, top]);
      box([x0-2, x1+2], [yf, yf+1.6], [SW_Z0-1.4, top-1]);              // front wall
    }
    box([x0, x1], [yb-0.01, yf], [SW_Z0, top+5]);                       // pocket for the switch body
    for (x=[-76.75,-67.25]) {
      cyly(1.25, -10, yb+0.1, x, 121.5);                                // M2 clearance hole
      cyly(2.2, yb-1.8, yb+0.1, x, 121.5);                              // sink for the screw head
    }
  }
}

// =========================================================
// 3. TOWER TOP (simple + light): ONE printed piece, NO screws. The 2 tubes go right through it, so it
//    slides down them and sits on top of the rack; any tube length from 410 mm works (yours: 480).
//    A small sleeve wraps the rack's top end on 3 sides (back + both sides; the teeth side stays
//    open), so the rack can't lean away from the pinion. The holes are a snug slide (10.25 mm): if
//    they are tight, turn the 10 mm drill bit through by hand. If the pinion still shows a gap,
//    slip a strip of tape behind the rack inside the sleeve.
TT_Z0   = 390;     // bottom of the tube bosses: 5 mm above the carriage's top at full lift (180 mm)
TT_H    = 20;      // boss height: long bosses can't tilt on the tubes
TT_HOLE = 10.25;   // snug slide on the 10 mm tubes
TT_BACK_CL = 0.2;  // sleeve clearance behind the rack
TT_SIDE_CL = 0.5;  // sleeve clearance on each side of the rack
// the holes shared by the tower top and its fit test (so the test is exactly the real fit)
module tt_holes(z0, z1, sb) {
  rt = RACK_Z0 + RACK_L;  hr = TT_HOLE/2;
  box([RACK_BACK-TT_BACK_CL, -99], [RACK_Y[0]-TT_SIDE_CL, RACK_Y[1]+TT_SIDE_CL], [sb-1, rt+0.3]);   // the rack's top end
  hull() {                                                                   // 1 mm lead-in at the mouth
    box([RACK_BACK-TT_BACK_CL, -99], [RACK_Y[0]-TT_SIDE_CL, RACK_Y[1]+TT_SIDE_CL], [sb+1, sb+1.01]);
    box([RACK_BACK-TT_BACK_CL-1, -99], [RACK_Y[0]-TT_SIDE_CL-1, RACK_Y[1]+TT_SIDE_CL+1], [sb-0.01, sb]);
  }
  for (r=[R1,R2]) {                                                          // tubes go right through,
    cylz(hr, z0-1, z1+1, r[0], r[1]);                                        // with 0.6 mm lead-ins
    translate([r[0], r[1], z0-0.01]) cylinder(r1=hr+0.6, r2=hr, h=0.6);
    translate([r[0], r[1], z1-0.59]) cylinder(r1=hr, r2=hr+0.6, h=0.6);
  }
}
module tower_top() {
  rt = RACK_Z0 + RACK_L;                         // rack top (360)
  z0 = TT_Z0;  z1 = TT_Z0 + TT_H;                // bosses 390..410
  zb = z1 - 10;                                  // bars: 10 mm tall, flush with the top
  sb = rt - 12;                                  // sleeve wraps the top 12 mm of the rack
  bx = [-117, -100];  by = [RACK_Y[0]-3, RACK_Y[1]+3];   // sleeve outside (back wall 4.8, sides 2.5 mm)
  leg = [[-117,-107],[36,46]];                   // 10 x 10 leg from the sleeve up to the bars
  difference() {
    union() {
      for (r=[R1,R2]) cylz(8, z0, z1, r[0], r[1]);                            // tube bosses
      hull() { cylz(3, zb, z1, R1[0], R1[1]); cylz(3, zb, z1, R2[0], R2[1]); } // bar R1 - R2
      hull() { cylz(3, zb, z1, R2[0], R2[1]); box(leg[0], leg[1], [zb, z1]); } // arm R2 - leg
      box(leg[0], leg[1], [rt+3, z1]);                                         // leg
      hull() {                                                                 // sleeve, flaring into the leg at
        box(bx, by, [sb, rt+3]);                                               // 45 deg (prints upside down
        box(leg[0], leg[1], [rt+10, rt+10.01]);                                //  with no supports)
      }
    }
    tt_holes(z0, z1, sb);
  }
}

// TOWER TOP FIT TEST (not on the robot): the same 2 rings, the same ring spacing and the same
// rack sleeve as the real tower top, in one thin flat piece (about 6 g, 30 min). Print it with
// the same filament and settings, slide it down the tubes onto the rack: if the rings slide
// with a little friction and the rack top goes into the sleeve, print the real one.
// Its rings sit lower than the real ones: with it on, don't drive the carriage above h 140.
module tower_top_test() {
  rt = RACK_Z0 + RACK_L;
  zt = rt + 4.3;                                 // flat top (on the bed): 4 mm over the sleeve roof
  sb = rt - 12;                                  // sleeve as deep as the real one
  bx = [-117, -100];  by = [RACK_Y[0]-3, RACK_Y[1]+3];
  leg = [[-117,-107],[36,46]];
  difference() {
    union() {
      for (r=[R1,R2]) cylz(8, zt-8, zt, r[0], r[1]);                              // 8 mm rings
      hull() { cylz(3, zt-4, zt, R1[0], R1[1]); cylz(3, zt-4, zt, R2[0], R2[1]); } // bar R1 - R2
      hull() { cylz(3, zt-4, zt, R2[0], R2[1]); box(leg[0], leg[1], [zt-4, zt]); } // arm R2 - sleeve
      box(bx, by, [sb, zt]);                                                       // sleeve
    }
    tt_holes(zt-8, zt, sb);
  }
}

// =========================================================
// 4. RACK: 2 pieces of 32 teeth, no tube inside. The bottom piece's tab sits in the foot's
//    notch, the top piece's tab in the bottom piece's notch, the tower top's tab in the top
//    piece's notch. A printed splice plate on the back joins the 2 pieces with 4 screws.
RACK_SCREWS = [-25, -10, 10, 25];   // screw heights relative to the joint
module rack_segment(k=0, n=SEG_TEETH, screws=true) {
  z0 = RACK_Z0 + k*SEG_L;
  difference() {
    translate([0,0,z0]) difference() {
      union() {
        translate([0,RACK_Y[1],0]) rotate([90,0,0]) linear_extrude(RACK_Y[1]-RACK_Y[0]) rack_2d(n);
        box([-101,-97],[38,44],[-3,0]);                               // tab (bottom)
      }
      box([-101.3,-96.7],[37.7,44.3],[n*PI*MOD-3.3, n*PI*MOD+0.1]);    // notch (top)
    }
    if (screws) for (dz=RACK_SCREWS) cylx(1.25, RACK_BACK-1, RACK_BACK+8, 41, RACK_J+dz);  // M3 self-tapping pilots
  }
}
// splice plate on the back of the rack, across the joint
module rack_splice() {
  difference() {
    box([RACK_BACK-5,RACK_BACK],[RACK_Y[0],RACK_Y[1]],[RACK_J-32,RACK_J+32]);
    for (dz=RACK_SCREWS) cylx(1.7, RACK_BACK-6, RACK_BACK+1, 41, RACK_J+dz);
  }
}
// short test piece: print this first to check the gear mesh
module rack_test() rack_segment(0, 10, false);

// =========================================================
// 5. PINION for 28BYJ-48 (5 mm shaft with 3 mm flats)
module pinion() {
  // modelled on the carriage at home: axis along Y, centre (PX, CB+PZL)
  translate([PX, 0, CB+PZL]) rotate([0,180/ZP,0]) rotate([-90,0,0]) difference() {   // half a tooth = meshed with the rack
    union() {
      translate([0,0,36.5]) linear_extrude(9) if (G10) pinion_gen_2d(); else pinion_2d();
      translate([0,0,45.5]) cylinder(r=G10 ? 3.8 : 5, h=2.3);          // hub (10-tooth: thinner, clears the rack)
    }
    translate([0,0,35]) intersection() { cylinder(r=2.55, h=20); translate([-1.55,-3,0]) cube([3.1,6,20]); }
  }
}

// =========================================================
// 6. CARRIAGE: slides on rods R1/R2, carries 28BYJ-48 + boom.
module carriage() {
  z = CB;
  difference() {
    union() {
      for (r=[R1,R2]) cylz(8, z, z+70, r[0], r[1]);                   // long bushings
      for (zz=[z, z+67.5]) difference() {                              // bottom/top plates
        union(){ box([-92,-60],[-29,51],[zz,zz+2.5]); for (r=[R1,R2]) cylz(8, zz, zz+2.5, r[0], r[1]); }
        for (y=[-10,6]) box([-84,-70],[y,y+10],[zz-1,zz+4]);
      }
      box([-63,-60],[-29,51],[z,z+70]);                                // front plate
      for (y=[[-23,-21],[21,23]]) box([-86,-63],y,[z,z+70]);           // side walls
      box([-92,-62],[48,51],[z,z+70]);                                 // motor plate
      // ULN2003 board mount on the right side: the driver rides with its motor,
      // so the motor's own 24 cm lead reaches at every height.
      box([-96,-58],[-31,-28.5],[z,z+70]);                             // side plate
      for (x=[-89,-67]) box([x-1,x+1],[-34,-31],[z+8,z+62]);           // 3 mm standoff ribs
    }
    for (r=[R1,R2]) cylz(BORE/2, z-1, z+71, r[0], r[1]);
    cyly(4.9, 47, 52, PX, z+PZL);                                      // motor boss
    for (dz=[-17.5,17.5]) cyly(1.7, 47, 52, PX+8, z+PZL+dz);           // motor ears
    box([-96,-77],[33,47.9],[z+PZL-10, z+PZL+10]);                     // pinion + rack clearance
    for (y=[-16,16]) for (zz=[z+22, z+58]) m3x(-64,-59,y,zz);          // boom bolts (nuts fit inside the side walls)
    for (y=[-8,8,36]) cylx(7,-64,-59,y,z+40);                          // lightening
    for (y=[-8,8]) cylx(5,-64,-59,y,z+14);
    for (y=[-8,8]) cylx(5,-64,-59,y,z+62);
    for (zz=[z+12, z+58]) cylx(5,-87,-67,0,zz);
    cyly(9,-60,60,-76,z+35);                                           // window in side walls
    for (x=[-80,-66]) for (zz=[z+6, z+55]) box([x-1.8,x+1.8],[-32,-28],[zz-1,zz+1]);  // zip-tie slots
    for (x=[-85,-71]) for (zz=[z+18, z+45]) cyly(3.5,-32,-28,x,zz);    // lightening
  }
}

// SECOND LIFT MOTOR (add-on): a 2nd 28BYJ-48 + a 2nd copy of pinion.stl on the same rack,
// 45 mm above the first. The bracket sits on the carriage top plate and is held by 2 zip
// ties through the plate's slots (no drilling); a lip hooks over the motor plate. The motor is
// held by its boss in a slot + its RIGHT ear (M3 x 8 + nut); the slots let you slide it 1.6 mm up or
// down so its pinion drops into the rack teeth. Wire a 2nd ULN2003 to the same D4..D7 pins.
// Max lift with it: 135 mm (the 2nd pinion must stay on the rack): set MAX_TRAVEL_MM = 135.
M2_D = 45.2;                            // 2nd pinion centre above the 1st (its teeth clear the carriage top)
module motor2_bracket() {
  z = CB + 70;                          // carriage top (205)
  sz = CB + PZL + M2_D;                 // 2nd motor shaft height (215.2)
  difference() {
    union() {
      box([-98,-62],[48,51],[z, sz+8+9]);              // upright plate (motor face at y = 51)
      box([-92,-62],[-12,51],[z, z+3]);                // foot on the carriage top plate
      box([-77,-62],[51,53.5],[z-9, z+3]);             // lip over the motor plate's outer face
      for (x=[-75,-64]) hull(){ box([x-1,x+1],[30,48],[z+3,z+3.01]); box([x-1,x+1],[47,48],[z+14,z+14.01]); } // gussets
    }
    hull() for (dz=[-1.6,1.6]) cyly(5.1, 47, 52, PX, sz+dz);       // motor boss slot (1.6 mm up/down = half a tooth)
    box([-97,-77],[33,47.9],[z-1, sz+11]);                          // room for the 2nd pinion
    hull() for (dz=[-1.6,1.6]) cyly(1.7, 47, 52, PX+17.5, sz+8+dz); // right ear slot (M3)
    cylz(6, z-1, z+4, R2[0], R2[1]);                                // the tube passes through
    for (y=[[-10,0],[6,16]]) box([-84,-70], y, [z-1, z+4]);         // zip-tie slots (= the carriage's)
  }
}
module motor2_dummy() translate([0,0,M2_D]) { pinion(); }

// =========================================================
// 7. BOOM: two rails with arrow groove, servo cradle on top, fork to the bow.
//    The rails are split by a 2.6 mm slot from the latch to the front: when the
//    band fires, its lower strand sweeps forward through the beam and must not hit it.
TRIG_AX = -16;                       // latch servo shaft axis (x), on the arrow line (y=0)
// MG90S + single-arm horn, upside down. MEASURE yours: with the horn pressed on, the distance
// from the underside of the mounting tabs (the face toward the horn) to the underside of the
// horn's arm. Typical MG90S: about 11 mm. The servo plate height follows from it, so the
// latch (screwed under the horn) always hangs at the same height above the arrow.
SERVO_D = 11.0;
SERVO_PT = A0 + 15 + SERVO_D;        // top of the servo plate (tabs rest here)
module boom() {
  a = A0;  ax = TRIG_AX;
  difference() {
    union() {
      box([-60,-56],[-26,26],[a-64,a-2]);                              // flange to carriage
      box([-56,78],[-8,8],[a-14,a-2]);                                 // beam
      hull(){ box([-56,-55],[-8,8],[a-40,a-2]); box([-36,-35],[-8,8],[a-14,a-13]); } // gusset
      box([78,96],[-18,-5],[a-30,a-2]);                                // fork prong to riser
      box([70,80],[-18,-5],[a-14,a-2]);                                // prong root
      // servo cradle: MG90S hangs upside down, shaft pointing down at x = ax
      box([-60,-18],[-10,10],[a-2,a+1]);                               // pad on the beam
      for (s=[-1,1]) box([-60,-20],s>0?[7.5,10]:[-10,-7.5],[a-2,SERVO_PT]);   // side walls
      box([-60,-3.5],[-10,10],[SERVO_PT-2.5,SERVO_PT]);                  // servo plate
      for (s=[-1,1]) box([-60,-3.5],s>0?[8,10]:[-10,-8],[SERVO_PT,SERVO_PT+3.9]);  // stiffening ribs
    }
    translate([-6,0,a-2]) rotate([0,90,0]) cylinder(r=2.4, h=90, $fn=4);   // arrow V-groove
    box([-6,80],[-1.3,1.3],[a-15,a+1]);                                 // band slot (rails)
    box([-50,-12],[-6,6],[a-12,a-5.5]);                                 // hollow beam
    box([-55,-22],[-5.5,5.5],[a+1.5,SERVO_PT-4.1]);                     // lighten cradle
    box([ax-17.6,ax+6.8],[-6.4,6.4],[SERVO_PT-5,SERVO_PT+5]);           // MG90S body (22.8 x 12.2 + clearance)
    for (x=[ax-19.3, ax+8.5]) cylz(0.9, SERVO_PT-5, SERVO_PT+5, x, 0);  // MG90S tab screws, 27.8 apart (M2 self-tapping)
    for (y=[-16,16]) for (zz=[a-58, a-22]) m3x(-61,-55,y,zz);           // flange bolts
    box([-61,-55],[-11,11],[a-52,a-28]);                                // flange lightening
    for (zz=[a-24, a-12]) { m3x(77,97,-11.5,zz); box([82,85],[-19,-11.5],[zz-2.85,zz+2.85]); translate([82,-11.5,zz]) rotate([0,90,0]) rotate([0,0,30]) cylinder(r=3.3,h=3,$fn=6); }  // nut slides in from -Y
  }
  sensor_dovetail();
}

// =========================================================
// 8. LATCH ARM: screws under the servo horn. Its blade stands in front of the band;
//    the band's pull points straight at the servo shaft, so holding needs ~no torque.
//    The servo turns 45 deg toward +Y and the blade slides sideways out of the band.
// Your single-arm horn (from your photo, MG90S plastic horn). Check with a ruler; if a number
// differs by more than 0.3 mm, change it here and export again.
HORN_HUB_D = 7.5;     // hub outside diameter
HORN_W1    = 5.6;     // arm width next to the hub
HORN_W2    = 4.4;     // arm width at the tip
HORN_L     = 16.25;   // shaft centre to the end of the arm (yours: 20 mm overall - half the hub)
HORN_H1    = 5.0;     // shaft centre to the first (nearest) hole
HORN_H5    = 14.0;    // shaft centre to the last hole (the horn has 5 holes)
HORN_CL    = 0.35;    // play around the horn in the recess
module latch_arm() {
  a = A0;  ax = TRIG_AX;
  difference() {
    union() {
      hull() {
        cylz(6, a+13, a+16, ax, 0);
        box([ax,2],[2,8],[a+13,a+16]);
        box([-4,2],[-3.5,8],[a+13,a+16]);
      }
      box([-2,2],[4.5,8],[a+4.5,a+16]);                                 // drop bar
      hull() {                                                          // blade (band wraps its rounded back)
        cyly(1.2, -5, 8, -0.8, a+5.7);
        cyly(1.2, -5, 8, -0.8, a+8.3);
        box([1,2],[-5,8],[a+4.5,a+9.5]);
      }
    }
    hull() {                                                            // tapered recess shaped like your horn's arm, 1 mm deep
      cylz(HORN_W1/2+HORN_CL, a+15, a+17, ax, 0);
      box([ax+HORN_L-1, ax+HORN_L+6], [-(HORN_W2/2+HORN_CL), HORN_W2/2+HORN_CL], [a+15, a+17]);   // open past the tip
    }
    cylz(HORN_HUB_D/2+HORN_CL, a+12, a+17, ax, 0);                       // hub hole goes right through: a raised hub can't
                                                                        // lift the horn, and the horn screwdriver goes in here
    hull() for (x=[ax+HORN_H1, min(ax+HORN_H5, 1)]) cylz(1.1, a+12, a+17, x, 0);   // slot under the horn's holes: M2 into any 2
  }
}

// =========================================================
// 9. BOW: riser with arrow window + 2 rigid limbs (band loops on M3 pins).
module bow() {
  a = A0;
  module limb(s) hull() {
    box([99,109],[-10,10],[s>0 ? a+28 : a-38, s>0 ? a+38 : a-28]);
    cyly(4, -10, 10, 88, a + s*85);
  }
  difference() {
    union() {
      box([97,111],[-18,10],[a-38,a+38]);                              // riser
      limb(1); limb(-1);
    }
    box([95,113],[-8,11],[a-7,a+8]);                                    // arrow window
    for (zz=[a+20,a-30]) cyly(4,-19,11,104,zz);                          // lightening
    for (zz=[a-24, a-12]) m3x(95,113,-11.5,zz);                         // bolts to boom prong
    for (s=[1,-1]) {                                                    // band slot + pin hole
      cyly(1.7, -11, 11, 88, a+s*85);
      translate([88,0,a+s*85]) cube([12,5,14], center=true);
    }
  }
}

// =========================================================
// 10. ULTRASONIC SENSOR HOLDER: slides onto a dovetail on the side of the boom and clicks in
//     (no screws), moves with the bow.
// Dovetail on the boom's left rail (x SD_X0..SD_X1, under the arrow path so the vanes stay clear).
// The holder is pushed on from behind, sliding forward; its slot is open at the front and closed at the back (= stop); a flexible tongue in its arm drops its bump into the notch.
// To take it off: lift the tongue's free end (front face of the arm) outward with a small
// screwdriver and slide the holder backward.
SD_X0 = 53;  SD_X1 = 64;  SD_ZC = A0 - 8;  SD_NOTCH = 62;
module sd_profile(c=0) polygon([[7.9, SD_ZC-3-c],[10.5+c, SD_ZC-4-c],[10.5+c, SD_ZC+4+c],[7.9, SD_ZC+3+c]]);   // in (y, z)
module sensor_dovetail() difference() {
  hull() {                                                              // lead-in chamfer at the back end (the holder comes from behind)
    translate([SD_X0,0,0]) rotate([90,0,90]) linear_extrude(0.1) polygon([[7.9,SD_ZC-3],[9.8,SD_ZC-3.7],[9.8,SD_ZC+3.7],[7.9,SD_ZC+3]]);
    translate([SD_X0+1,0,0]) rotate([90,0,90]) linear_extrude(SD_X1-SD_X0-1) sd_profile();
  }
  translate([SD_NOTCH,10.5,SD_ZC]) rotate([0,0,45]) cube([1.6,1.6,10],center=true);   // V notch for the snap bump
}
//     HC-SR04 board slides in from +Y; printed horns narrow the beam.
// HC-SR04 sizes (measure yours with a caliper and change these if they differ)
HC_L = 45;  HC_W = 20;  HC_T = 1.6;   // PCB length, height, thickness
HC_CAN_D = 16;  HC_CAN_H = 12;        // transducer can diameter, height above the PCB
HC_PITCH = 26;                        // centre-to-centre distance of the 2 cans
module sensor_holder() {
  a = A0;  zc = a - 8;  yc = 63;      // board centre
  pf = 66;                            // PCB front face = back of the front plate
  pb = pf - HC_T;                     // PCB back face
  y0 = yc - HC_L/2;  y1 = yc + HC_L/2;
  h  = HC_W/2 + 0.3;                  // half the gap between top and bottom walls
  fp = pf + 4.6;                      // front of the front plate
  cans = [yc - HC_PITCH/2, yc + HC_PITCH/2];
  fingers = [y0 + 5.5, y1 - 5.5];
  difference() {
    union() {
      box([52,66],[8,40],[a-14,a-2]);                                   // arm against the boom
      box([pf,fp],[y0-2.5,y1+2.5],[zc-h-2,zc+h+2]);                     // front plate
      box([52,fp],[y0-2.5,y1+2.5],[zc+h,zc+h+2]);                       // top wall
      box([52,fp],[y0-2.5,y1+2.5],[zc-h-2,zc-h]);                       // bottom wall
      box([52,fp],[y0-4.5,y0-0.3],[zc-h-2,zc+h+2]);                     // side wall (-Y), joins the arm
      box([60,fp],[y1+0.5,y1+2.5],[zc-h-2,zc+h+2]);                     // side wall (+Y)
      for (y=cans) cylx(HC_CAN_D/2+2.2, fp, pf+HC_CAN_H+2.5, y, zc);    // short horns: 2.5 mm past the cans
    }
    translate([SD_X0-0.2,0,0]) rotate([90,0,90]) linear_extrude(15) sd_profile(0.2);   // dovetail slot, open at the front, closed at the back (stop)
    box([54,64],[14,34],[a-12,a-4]);                                    // lighten arm
    // snap tongue: 1.6 mm thick, root at the back (x 52..53.5), free end at the arm's front face (x 66)
    box([53.5,67],[10.4,14.5],[SD_ZC+2.5,SD_ZC+3.1]);                     // slit above
    box([53.5,67],[10.4,14.5],[SD_ZC-3.1,SD_ZC-2.5]);                     // slit below
    box([53.5,67],[12.3,14.5],[SD_ZC-3.1,SD_ZC+3.1]);                     // room behind it to bend into
    for (y=cans) cylx(HC_CAN_D/2+0.3, pf-1, pf+HC_CAN_H+3, y, zc);      // can holes
    box([pf-0.1,pf+3.8],[yc-6,yc+6],[zc-HC_W/2-0.3,zc+HC_W/2+0.3]);    // pocket for the crystal between the cans
    box([51,66],[yc-7,yc+7],[zc-h-2.5,zc-h+0.1]);                       // slot for the 4 header pins + jumper plugs
    for (y=fingers) for (sz=[1,-1]) {                                   // free the 4 clip fingers from the walls
      box([53,pf+0.1],[y-3.6,y-3],sz>0?[zc+h-0.1,zc+h+2.5]:[zc-h-2.5,zc-h+0.1]);
      box([53,pf+0.1],[y+3,y+3.6],sz>0?[zc+h-0.1,zc+h+2.5]:[zc-h-2.5,zc-h+0.1]);
      box([pb-0.1,pf+0.1],[y-3.6,y+3.6],sz>0?[zc+h-0.1,zc+h+2.5]:[zc-h-2.5,zc-h+0.1]);
    }
  }
  // snap bump on the tongue (ramps on both sides), sits in the boom's notch
  intersection() {
    translate([SD_NOTCH,10.75,SD_ZC]) rotate([0,0,45]) cube([1.3,1.3,4.8],center=true);
    box([50,70],[9,10.75],[SD_ZC-2.4,SD_ZC+2.4]);
  }
  // clip hooks at the finger tips: the board is pushed in from the back, cans first,
  // the fingers bend out and their hooks click behind the board's back face.
  for (y=fingers) for (sz=[1,-1]) hull() {
    box([pb-0.4,pb-0.1],[y-3,y+3], sz>0?[zc+h-1.0,zc+h]:[zc-h,zc-h+1.0]);
    box([pb-1.8,pb-0.1],[y-3,y+3], sz>0?[zc+h-0.1,zc+h]:[zc-h,zc-h+0.1]);
  }
}

// =========================================================
// 12. CONTROL PANEL: 1 START/STOP push button + 2 shot LEDs. 2 x M3x12 self-tapping from under the base.
//     (no power switch: the robot turns on when you plug in the LiPo)
CP_BTN  = [-97, 76];                 // 12 mm push button (its nut is up to 16 mm wide)
CP_LED  = [[-97, 97], [-97, 88]];    // LED 1 (A0, left) and LED 2 (A1, right), 5 mm
CP_POST = [[-110, 70], [-110, 90]];  // on base grid holes
module control_panel() {
  difference() {
    union() {
      difference() { box([-120,-86],[62,104],[0,30]); box([-118.4,-87.6],[63.6,102.4],[-1,28]); }
      for (p=CP_POST) cylz(4, 0, 27.6, p[0], p[1]);
    }
    cylz(6.1, 26, 31, CP_BTN[0], CP_BTN[1]);                            // push button
    for (p=CP_LED) cylz(2.55, 26, 31, p[0], p[1]);                      // 5 mm LEDs
    for (p=CP_POST) cylz(1.4, -1, 22, p[0], p[1]);                      // self-tap M3 from below
    box([-87,-85],[66,78],[-1,8]);                                      // cable exit (toward the Nano)
  }
}

// =========================================================
// 13. CABLE MANAGEMENT
// a) base_cable_clip: clicks into ANY open square of the base grid (no screws).
//    The wires press in from the top between the 2 lips. Turn it 90 deg before you push it in
//    to have the channel run the other way.
CC_W = 8;  CC_H = 7;  CC_GAP = 4;    // channel inside width, height, opening between the lips
module base_cable_clip(cx=0, cy=0) {
  top = 10;  hw = CC_W/2 + 1.6;
  translate([cx,cy,0]) {
    box([-7,7],[-hw,hw],[top-2,top]);                                   // plate over the square
    for (sx=[-1,1]) box(sx>0?[8,12]:[-12,-8],[-4,4],[0,top]);           // feet on the 2 bars
    for (sx=[-1,1]) box(sx>0?[7,12]:[-12,-7],[-4,4],[top-2,top]);
    base_hook(0,  7.5,  90, top, 6, barb=0.6);
    base_hook(0, -7.5, -90, top, 6, barb=0.6);
    for (sy=[-1,1]) {                                                   // channel walls along X + lips
      box([-7,7], sy>0?[CC_W/2,hw]:[-hw,-CC_W/2], [top, top+CC_H+1.6]);
      hull() {
        box([-7,7], sy>0?[CC_GAP/2,hw]:[-hw,-CC_GAP/2], [top+CC_H, top+CC_H+1.6]);
        box([-7,7], sy>0?[CC_W/2,hw]:[-hw,-CC_W/2], [top+CC_H-2, top+CC_H+1.6]);
      }
    }
  }
}
// b) tube_cable_clip: snaps onto a 10 mm tube BELOW the carriage (z < 130) and holds the wires
//    that go up to the carriage. Use 2: one low, one high; the wires make a loose loop above the top one.
//    ang = direction the channel points (the open side of the C points the other way).
module tube_cable_clip(r=R1, z=110, ang=-90) {
  h = 8;
  translate([r[0],r[1],z]) rotate([0,0,ang]) difference() {
    union() {
      cylz(7, 0, h);                                                    // C ring
      box([5,15.6],[-4.6,4.6],[0,h]);                                   // channel block
    }
    cylz(ROD_D/2 + 0.05, -1, h+1);                                      // tube (10 mm)
    translate([0,0,-1]) linear_extrude(h+2)                             // C opening 8.5 mm (tube 10): snaps on
      polygon([[0,-4.25],[-5.5,-4.25],[-7.5,-5.6],[-7.5,5.6],[-5.5,4.25],[0,4.25]]);
    translate([0,0,-1]) box([8,14],[-3,3],[0,h+2]);                     // wire channel 6 x 6
    translate([0,0,-1]) box([13,16],[-1.5,1.5],[0,h+2]);                // 3 mm slot to press wires in
  }
}

// =========================================================
// SNAP HOOK into an open square of the base grid (plate 1.6 mm, z -1.6..0).
// (x,y) = the edge of the bar it catches, ang = direction from the opening into the bar.
// The hook flexes toward the part as it goes through, then its barb clicks under the bar.
// To remove: lift the robot and push the barb back from under the base.
module base_hook(x, y, ang, top, arm, w=6, barb=0.8, t=1.5) {
  translate([x,y,0]) rotate([0,0,ang]) {
    box([-0.2-t,-0.2],[-w/2,w/2],[-3,top]);                            // flexing beam
    box([-0.2-arm,-0.2],[-w/2,w/2],[top-2,top]);                        // arm back to the part
    hull() {                                                            // barb with lead-in
      box([-0.2,barb],[-w/2,w/2],[-2.2,-1.75]);
      box([-0.2,-0.1],[-w/2,w/2],[-3,-2.9]);
    }
  }
}

// =========================================================
// 13. BATTERY CRADLE (2S LiPo up to 75 x 36 x 20) with strap slots. Clips into the base.
module battery_cradle() {
  difference() {
    union() {
      box([10,90],[-21,21],[0,2]);
      box([10,90],[-21,-19],[0,12]); box([10,90],[19,21],[0,12]);
      box([10,12],[-21,21],[0,12]);
    }
    for (x=[22,58]) box([x,x+10],[-22,22],[4,7]);                       // strap slots in walls
    box([84,91],[-12,12],[-1,13]);                                      // connector exit
  }
  // 4 hooks, out past the side walls, into the base squares at x 40 / 80
  for (x=[40,80]) for (sg=[1,-1]) base_hook(x, sg*27.5, sg>0?90:-90, 12, 6.5);
}

// =========================================================
// 14. ARDUINO NANO CRADLE (PCB slides into side rails). Clips into the base.
module nano_cradle() {
  difference() {
    union() {
      box([-52,0],[42.5,65.2],[0,2]);
      box([-52,0],[42.5,44.5],[0,11.5]); box([-52,0],[63.2,65.2],[0,11.5]);
      box([-52,-50],[42.5,65.2],[0,6]);                                 // end stop
    }
    box([-50,1],[43.6,64.1],[8,9.8]);                                   // PCB slot (Nano 18.5 wide, 1.6 thick)
    box([-49,1],[45,62.7],[2,8.1]);                                     // room for header pins
  }
  // 2 hooks on each side; the +Y side has little room, so its barbs are shallower
  for (x=[-20,-40]) {
    base_hook(x, 32.5, -90, 11.5, 10.1);
    base_hook(x, 67.5, 90, 11.5, 2.5, barb=0.5, t=1.3);
  }
}

// =========================================================
// 15. CUSTOM ARROW: 3 mm bamboo skewer + printed tail (nock, keel, 3 vanes in ONE piece)
//     + printed tip that slides over the front of the skewer and holds 2 M3 nuts as front weight.
//     The skewer itself sticks out 9 mm at the front as the nose, its end sanded to a round dome:
//     the manual's "toothpick with its point removed and rounded". No nail needed.
// Drawn in ARROW coordinates: X = along the arrow (0 = rear of the nock), axis at Y=0, Z=0,
// Z up as it lies on the boom. On the robot (loaded) the arrow's X=0 is at robot x = AR_X0 and
// its axis is AR_DZ below A0 (the 3 mm shaft rests on the edges of the 2.6 mm slot in the V-groove).
AR_L     = 165;     // rear of nock to the end of the nose (the skewer's rounded end)
AR_SK0   = 3;       // the skewer starts here (butts against the solid nock)
AR_SK_L  = AR_L - AR_SK0;  // skewer length 162 mm: CUT TO THIS (the jig has a knife slot there)
AR_HOLE  = 1.6;     // skewer hole radius (3.0 mm skewer + glue)
AR_TAIL  = 48;      // tail length
AR_KEEL  = 4.0;     // keel goes this far below the axis (bow window bottom is 4.65 below)
AR_NTOP  = 4.5;     // nock top above the axis (latch blade bottom is 6.85 above)
AR_TIP0  = 128;     // tip rear
AR_TIP1  = 156;     // tip front: the skewer comes out here and sticks out AR_L - AR_TIP1 = 9 mm
AR_NUT_X = [135.5, 143.5];   // nut pockets (each side); use the 2 FRONT ones, all 4 for a heavier nose
AR_DZ    = 2.35;    // arrow axis below A0
AR_X0    = 7.5;     // robot x of the arrow's rear when loaded (nock keel touching the band)

// cross-section helpers: polygons given as [y, z] points, extruded along +X
module along_x(x0, x1) translate([x0,0,0]) rotate([0,90,0]) linear_extrude(x1-x0) mirror([1,0,0]) rotate(-90) children();
// region that clears the boom's V-groove by 0.4 mm (groove walls are 45 deg, apex 2.05 below the axis)
module groove_clear_2d() polygon([[-7,8],[-7,5.35],[-0.75,-0.9],[0.75,-0.9],[7,5.35],[7,8]]);

module arrow_vane(phi, rtip, r0=2.2, t=0.8) rotate([phi,0,0]) rotate([90,0,0])
  linear_extrude(t, center=true) polygon([[8,r0],[16,rtip],[36,rtip],[44,r0]]);

module arrow_tail(hole=true, sr=2.8, vr=2.2, vt=0.8) {
  difference() {
    union() {
      // C-shaped sleeve: open at the bottom so it never touches the groove
      along_x(AR_SK0, AR_TAIL) intersection() { circle(sr); groove_clear_2d(); }
      // nock block (solid behind the skewer)
      along_x(1, AR_SK0+0.5) intersection() { circle(2.8); groove_clear_2d(); }
      hull() {                                                          // keel: 2 mm thin, rides in the slot
        cyly(1, -1, 1, 2, -AR_KEEL+1);  cyly(1, -1, 1, 2, AR_NTOP-1);
        box([2, AR_SK0+0.5], [-1, 1], [-AR_KEEL, AR_NTOP]);
        box([AR_SK0+3.6, AR_SK0+3.7], [-1, 1], [-1, AR_NTOP-2]);           // 45 deg underside: prints without support
      }
      hull() {                                                          // upper nock, band face at X=1
        cyly(1, -2.8, 2.8, 2, AR_NTOP-1);
        box([1, AR_SK0+0.5], [-2.8, 2.8], [1.2, 1.5]);
        box([AR_SK0, AR_SK0+0.5], [-2.8, 2.8], [1.2, AR_NTOP]);
        box([AR_SK0+3, AR_SK0+3.1], [-1.5, 1.5], [1.2, 2.3]);              // taper into the sleeve (no overhang)
      }
      for (s=[-1,1]) hull() {                                           // channel walls keep the band centred
        box([0, 1.5], s>0 ? [1.4, 2.8] : [-2.8, -1.4], [1.2, AR_NTOP-1.5]);
        cyly(0.8, s>0 ? 1.4 : -2.8, s>0 ? 2.8 : -1.4, 0.8, AR_NTOP-1.5);
      }
      arrow_vane(0, 7, vr, vt);                                         // top vane
      for (s=[-1,1]) arrow_vane(s*55, 6.5, vr, vt);                     // 2 side vanes, 35 deg above level
    }
    if (hole) cylx(AR_HOLE, AR_SK0, AR_TAIL+1);                         // skewer
  }
}

module arrow_tip() difference() {
  hull() {
    cylx(3.5, AR_TIP0, AR_TIP0+1);
    for (y=[-4.15,4.15]) for (z=[-2.5,2.5]) cylx(1.5, AR_TIP0+3, AR_TIP0+20, y, z);   // 11.3 x 8 body
    cylx(2.2, AR_TIP1-0.1, AR_TIP1);
  }
  cylx(AR_HOLE, AR_TIP0-1, AR_TIP1+1);                                  // the skewer goes right through
  for (x=AR_NUT_X) for (s=[-1,1])                                       // M3 nut pockets, nut on its edge,
    box([x-3.33, x+3.33], s>0 ? [2.4, 5.05] : [-5.05, -2.4], [-2.9, 6]); // dropped in from the top
}
// the skewer, with its front end sanded into a short taper and a round dome (drawn for checks and pictures)
module arrow_shaft() {
  cylx(1.5, AR_SK0, AR_L-6);
  hull() { cylx(1.5, AR_L-6.1, AR_L-6); translate([AR_L-0.8,0,0]) sphere(0.8); }
}

// Jig: same groove and slot as the boom, a stop for the nock, a stop for the tip (with a hole for the nose) and a
// second groove with a knife slot to cut every skewer to exactly AR_SK_L.
module arrow_jig() {
  zt = 10;  ax = zt - AR_DZ + 2;   // the jig's top is the boom top: axis 0.35 mm under it
  difference() {
    union() {
      box([-5, AR_TIP1+8], [-10, 10], [0, zt]);
      box([-5, 0], [-10, 10], [zt, zt+7]);                              // nock stop
      box([AR_TIP1, AR_TIP1+8], [-3.5, 3.5], [zt, zt+7]);               // tip stop (leaves the cutting groove free)
    }
    translate([0,0,zt]) rotate([0,90,0]) cylinder(r=2.4, h=AR_TIP1, $fn=4);  // V-groove like the boom
    box([0, AR_TIP1], [-1.3, 1.3], [zt-7, zt+1]);                       // 2.6 mm slot for the keel
    box([AR_TIP0-2, AR_TIP1], [-6.3, 6.3], [ax-4.7, zt+1]);            // room for the tip
    cylx(1.9, AR_TIP1-1, AR_TIP1+9, 0, ax);                             // hole for the nose
    translate([0,6.5,zt]) rotate([0,90,0]) cylinder(r=2.4, h=AR_SK_L+10, $fn=4);  // cutting groove
    box([AR_SK_L-0.5, AR_SK_L+0.5], [3.5, 10.5], [zt-5, zt+1]);         // knife slot at AR_SK_L
    translate([AR_SK_L-14, -7.5, zt-0.6]) linear_extrude(1) text(str(AR_SK_L), size=4, halign="left", valign="center");
  }
}
module arrow_on_robot() translate([AR_X0, 0, A0-AR_DZ]) { arrow_tail(); arrow_tip(); arrow_shaft(); }

// =========================================================
// 16. FULLY PRINTED ARROW: one piece, no skewer, no glue. Printed LYING DOWN, vanes up, exactly as it sits
//     on the boom. Same nock and keel as the skewer arrow, so it loads and fires the same way.
//   - LIGHT: 3.4 g, the same as the skewer arrow (the first version was 5.6 g and fell short of the target).
//     140 mm long, no sleeve at the tail, 0.6 mm vanes, a 3 mm shaft with 45 deg shoulders over a 1.2 mm
//     spine down to the keel line (4 mm below the axis): the flat it prints on, and it rides in the 2.6 mm slot.
//   - A small solid head is the front weight: balance point 8 % ahead of the middle.
//   - arrow_sharp: a knife point made only of surfaces that print without a staircase: a FLAT TOP on the
//     arrow's axis (one smooth top layer, can be ironed), two VERTICAL SIDES that meet at the point in plan
//     view (28 deg: the nozzle draws the point itself, as sharp as FDM gets) and a 45 deg ramp underneath down
//     to the bed. The head behind it is a plain block (flat top, vertical sides). A round cone or rounded
//     head, lying down, shows every layer as a step; these shapes don't.
//     NOTE: the manual asks for a "rounded, non-sharp tip"; arrow_round is the same arrow with a 2 mm dome.
APR_L      = 140;    // printed arrow length (the skewer arrow is 165): shorter = lighter, and less tail to balance
APR_T1     = APR_L-9;// head shoulder; the point sticks out 9 mm in front of it
APR_SPINE  = 0.6;    // spine half width: 1.2 mm (3 lines). The keel at the nock stays 2 mm.
APR_VANE_T = 0.6;    // vane thickness (skewer arrow 0.8)
APR_CHIN   = 0.9;    // chin half width under the round nose
APR_NOSE   = 1.0;    // arrow_round: nose dome radius (2 mm across, like a rounded toothpick)
APR_HEAD_W = 4.0;    // head half width (7 mm; the bow window is 19 mm wide)
APR_HEAD_T = 3.0;    // head top above the axis (6.5 mm tall, bottom on the bed; window top is 10 mm above the axis)
APR_HEAD_0 = 108;    // head rear: the head is the front weight; move this to tune the balance
// LIGHT version: no sleeve at the tail (the vanes grow straight out of the shaft), thin vanes, a 1.2 mm spine
// with 45 deg shoulders under the shaft (no overhang), and a head just big enough to keep the balance forward.
module arrow_printed(sharp=true) {
  L = APR_L;  T1 = APR_T1;
  arrow_tail(hole=false, sr=1.5, vr=1.2, vt=APR_VANE_T);                  // nock, keel, 3 vanes on the bare shaft
  hull() {                                                                // taper from the nock block into the shaft: holds up the upper nock's underside
    along_x(AR_SK0+0.4, AR_SK0+0.5) intersection() { circle(2.8); groove_clear_2d(); }
    along_x(AR_SK0+4.4, AR_SK0+4.5) intersection() { circle(1.5); groove_clear_2d(); }
  }
  // the band-channel walls would hang 1 mm in the air behind the nock: 45 deg ramps under them
  intersection() {
    for (s=[-1,1]) hull() {
      box([0, 1.5], s>0 ? [1.4, 2.8] : [-2.8, -1.4], [1.2, 1.3]);
      box([1.0, 1.5], s>0 ? [1.4, 2.8] : [-2.8, -1.4], [0.2, 0.3]);
    }
    along_x(-0.1, 1.6) groove_clear_2d();
  }
  cylx(1.5, AR_SK0, APR_HEAD_0+1);                                        // shaft (rests on the slot edges like the skewer)
  hull() { cylx(1.5, AR_SK0, APR_HEAD_0+1); box([AR_SK0, APR_HEAD_0+1], [-0.01, 0.01], [-2.13, -2.11]); }   // 45 deg shoulders (teardrop): no overhang under the shaft
  box([AR_SK0, APR_HEAD_0+1], [-APR_SPINE, APR_SPINE], [-AR_KEEL, -1]);   // spine down to the bed
  // head: a block (flat top, vertical sides) tapering in plan view to a 3 mm shoulder
  box([APR_HEAD_0, T1-3], [-APR_HEAD_W, APR_HEAD_W], [-AR_KEEL, APR_HEAD_T]);
  hull() { box([T1-3.1, T1-3], [-APR_HEAD_W, APR_HEAD_W], [-AR_KEEL, APR_HEAD_T]); box([T1-0.1, T1], [-1.5, 1.5], [-AR_KEEL, APR_HEAD_T]); }
  if (sharp) {
    hw = 1.5;  tl = 6;  w4 = hw*AR_KEEL/tl;                               // 3 mm wide, sides meet over 6 mm (28 deg)
    hull() {                                                              // knife point: flat top at the axis, vertical sides
      box([T1-2, L-tl], [-hw, hw], [-AR_KEEL, 0]);
      box([L-AR_KEEL-0.01, L-AR_KEEL], [-w4, w4], [-AR_KEEL, -AR_KEEL+0.01]);   // 45 deg ramp starts on the bed
      box([L-0.01, L], [-0.005, 0.005], [-0.01, 0]);                     // the point, on the axis
    }
  } else {
    hull() { cylx(1.5, T1-1, L-6); translate([L-APR_NOSE, 0, 0]) sphere(APR_NOSE, $fn=32); }   // nose
    hull() {                                                              // chin: carries the nose on the bed
      box([T1-2, L-3.4], [-APR_CHIN, APR_CHIN], [-AR_KEEL, -AR_KEEL+0.1]);
      box([T1-2, T1-1.9], [-APR_CHIN, APR_CHIN], [-AR_KEEL, -1.0]);
      box([L-1.3, L-1.2], [-APR_CHIN, APR_CHIN], [-0.9, -0.6]);
    }
  }
}
module arrow_printed_on_robot() translate([AR_X0, 0, A0-AR_DZ]) arrow_printed(true);

// ---------------- select ----------------
if (PART=="base_quarter")      base_quarter();
if (PART=="tower_foot")        tower_foot();
if (PART=="switch_adapter")    switch_adapter();
if (PART=="tower_top")         tower_top();
if (PART=="tower_top_test")    tower_top_test();
if (PART=="rack_bottom")       rack_segment(0);
if (PART=="rack_top")          rack_segment(1);
if (PART=="rack_splice")       rack_splice();
if (PART=="rack_test")         rack_test();
if (PART=="pinion")            pinion();
if (PART=="pinion_10t")        pinion();       // backup set: print both
if (PART=="carriage_10t")      carriage();
if (PART=="motor2_bracket")    motor2_bracket();
if (PART=="pinion2_on_robot")  motor2_dummy();
if (PART=="carriage")          carriage();
if (PART=="boom")              boom();
if (PART=="latch_arm")         latch_arm();
if (PART=="bow")               bow();
if (PART=="sensor_holder")     sensor_holder();
if (PART=="control_panel")     control_panel();
if (PART=="battery_cradle")    battery_cradle();
if (PART=="nano_cradle")       nano_cradle();
if (PART=="arrow_tail")        arrow_tail();
if (PART=="arrow_tip")         arrow_tip();
if (PART=="arrow_jig")         arrow_jig();
if (PART=="arrow_on_robot")    arrow_on_robot();
if (PART=="arrow_sharp")       arrow_printed(true);
if (PART=="arrow_round")       arrow_printed(false);
if (PART=="arrow_printed_on_robot") arrow_printed_on_robot();
if (PART=="base_cable_clip")   base_cable_clip(-60, 80);     // example spot; fits any open square
if (PART=="tube_cable_clip")   tube_cable_clip(R1, 110, -90); // right tube (away from the rack), channel outward (-Y)
if (PART=="all") {
  for (r=[0:90:270]) rotate(r) base_quarter();
  tower_foot(); switch_adapter(); tower_top(); rack_segment(0); rack_segment(1); rack_splice();
  pinion(); carriage(); boom(); latch_arm(); bow();
  sensor_holder(); control_panel(); battery_cradle(); nano_cradle();
}
