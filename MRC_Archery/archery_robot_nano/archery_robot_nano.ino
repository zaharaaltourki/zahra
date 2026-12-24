/*
  MRC Global Olympiad 2026: Archery robot ("Vertical-Lift Bow", printed rack version)
  Board: Arduino Nano (ATmega328P) or Arduino Uno. Everything runs on 5 V.
  Arduino IDE: Tools > Board > "Arduino Nano" (if upload fails, try
               Processor > "ATmega328P (Old Bootloader)").
  Libraries: AccelStepper (Mike McCauley) + Servo (built into the IDE)

  HOW IT WORKS
  - The bow sits on a carriage that slides on two 8 mm rods. A 28BYJ-48 stepper
    on the carriage turns a printed pinion that climbs a printed rack.
  - Power on -> the robot homes (carriage down to the home switch = 0 mm).
  - The technician loads the arrow and hooks the band into the latch.
  - START pressed -> 5 s countdown
      -> ultrasonic sensor measures the target distance -> picks 40/80/120/160
      -> bow moves to the height for that distance -> waits 0.8 s -> servo opens the latch.
  - Press START again at ANY time before the latch opens = STOP (shot cancelled,
    the counter does not move on, the bow stays where it is).
  - Sensor and shot counter (shots come in the order 40, 80, 120, 160):
      sensor agrees with the counter          -> shoot it
      sensor CLEARLY sees another distance    -> trust the sensor   (2 short beeps)
      sensor only weakly sees another distance-> trust the counter  (3 short beeps)
      sensor gets no good reading             -> trust the counter  (1 long beep)
  - Hold START for 2 s while idle -> reset to shot 1 and home again.

  The Nano has NO Wi-Fi and NO Bluetooth, so there is no wireless to worry about.
  ToF sensors (VL53L0X etc.) use a LASER -> banned. Ultrasonic is allowed.

  Parts used (rules: max 4 motors, 4 sensors):
    Motors : 1) 28BYJ-48 lift stepper  2) MG90S trigger servo
    Sensors: 1) start/stop button  2) home limit switch  3) HC-SR04 ultrasonic

  Bench tests for each part, one at a time: folder tests/ (step1 ... step5).
*/

#include <AccelStepper.h>
#include <Servo.h>

// =====================================================================
//  SETTINGS YOU MAY NEED TO CHANGE (from the bench tests)
// =====================================================================
// Step 4: if "up" moved the carriage DOWN (you had to type 'r'), set this to true.
const bool  LIFT_REVERSED = false;
// Step 4: fastest speed (steps/s) that never missed a step WITH the carriage fitted.
const float SPEED_STEPS   = 200;    // about 4.3 mm/s (full-step mode; tested on the robot)
// Step 3: angle where the latch arm points straight at the target.
const int   SERVO_LOCK_DEG = 90;
// Step 3: open angle. 45 if the blade swings LEFT, 135 if it swings RIGHT.
// Never more than 50 deg from LOCK: at 60 deg the arm touches the cradle.
// (30 deg from LOCK is NOT enough: the horn edge still catches the tail.)
const int   SERVO_FIRE_DEG = 45;
// Opening speed: the latch opens 1 deg at a time, waiting this long after each step.
// 20 ms -> 45 deg in about 0.9 s (the band lets go about 0.4 s in, at ~20 deg).
// Bigger = slower. 0 = open at full servo speed (the old behaviour).
const unsigned long OPEN_STEP_MS = 20;

// ---------------- PINS (Arduino Nano) ----------------
const int PIN_BUTTON = 2;    // button to GND
const int PIN_HOME   = 3;    // limit switch to GND (NO contact, pressed = LOW)
const int PIN_IN1    = 4;    // ULN2003 IN1..IN4
const int PIN_IN2    = 5;
const int PIN_IN3    = 6;
const int PIN_IN4    = 7;
const int PIN_SERVO  = 9;
const int PIN_TRIG   = 10;   // HC-SR04 TRIG
const int PIN_ECHO   = 11;   // HC-SR04 ECHO (5 V is fine on the Nano, no divider)
const int PIN_BUZZER = 12;
const int PIN_LED[2] = {A0, A1};   // 2 LEDs (analog pins work as digital outputs)
// Next shot:  1 = left LED   2 = right LED   3 = both on   4 = both blinking
// Error (homing failed / position lost): the 2 LEDs blink in turn

// ---------------- MECHANICS ----------------
// 28BYJ-48 in FULL-step mode (stronger than half-step): about 2038 steps per output turn.
// Printed pinion: module 1, 14 teeth -> pitch diameter 14 mm -> 43.98 mm per turn.
const float STEPS_PER_REV   = 2038.0;
const float PINION_TEETH    = 14.0;
const float MODULE_MM       = 1.0;
const float STEPS_PER_MM    = STEPS_PER_REV / (PI * MODULE_MM * PINION_TEETH);  // about 46.3
const float MAX_TRAVEL_MM   = 180.0;  // never go above this (protects the robot)
const float BACKLASH_MM     = 2.0;    // always arrive at the target from BELOW
const float ACCEL_STEPS     = 1200;
const float HOME_SPEED      = SPEED_STEPS * 0.8;  // fast part of homing
const unsigned long HOME_FILTER_MS   = 5;   // switch must read "pressed" 5 ms in a row
const unsigned long BUTTON_FILTER_MS = 30;  // START must read "pressed" 30 ms in a row
// If the home switch clicks while going down within this distance of 0 mm, that is
// just the bottom: re-zero. Higher up it means the position is wrong -> error.
const float HOME_ZERO_WINDOW_MM = 3.0;

// ---------------- CALIBRATION TABLE ----------------
// Height of the carriage above the home switch, in mm, for each distance.
// Example: 25 mm = arrow exactly at target-centre height, plus the predicted drop
// from GUIDE.md section 7. These are STARTING values only: tune each one by shooting.
// Arrow hit 1 cm LOW  -> add 10 mm.   Arrow hit 1 cm HIGH -> subtract 10 mm.
const char* DIST_NAME[4] = {"40 cm", "80 cm", "120 cm", "160 cm"};
float HEIGHT_MM[4] = {35.0, 54.0, 85.0, 125.0};
float TRIM_MM = 0.0;     // one number that moves ALL four shots

// What the ultrasonic sensor reads (cm) for each target position.
// MEASURE THESE at home with the serial command 'd' (or the step 2 test) and write them here.
// Default: target distance + 16 cm (sensor sits behind the black line).
float EXPECTED_CM[4] = {56.0, 96.0, 136.0, 176.0};
const float MATCH_TOLERANCE_CM = 15.0;   // positions are 40 cm apart, so +-15 is safe
const float SURE_TOLERANCE_CM  = 8.0;    // "clearly sees": within 8 cm of a position ...
const int   SONAR_SAMPLES      = 15;
const int   SONAR_MIN_GOOD     = 8;      // at least 8 of 15 readings must agree
const int   SONAR_STRONG_GOOD  = 11;     // ... AND at least 11 of 15 readings agree

// ---------------- TIMING ----------------
const unsigned long START_DELAY_MS = 5000;  // rule: robot starts 5 s after START
const unsigned long SETTLE_MS      = 800;   // let vibrations stop before firing
const unsigned long LONG_PRESS_MS  = 2000;

// FULL4WIRE pin order for 28BYJ-48 + ULN2003 is IN1, IN3, IN2, IN4.
// Giving the pins in the opposite order (IN4, IN2, IN3, IN1) reverses the motor.
AccelStepper lift(AccelStepper::FULL4WIRE,
                  LIFT_REVERSED ? PIN_IN4 : PIN_IN1,
                  LIFT_REVERSED ? PIN_IN2 : PIN_IN3,
                  LIFT_REVERSED ? PIN_IN3 : PIN_IN2,
                  LIFT_REVERSED ? PIN_IN1 : PIN_IN4);
Servo trigger;
int shotIndex = 0;   // 0..3 = next distance according to the counter

// Types are defined here, before the first function, because the Arduino IDE
// puts its automatic function prototypes just above the first function.
// Filtered input: only counts as pressed after reading LOW for filterMs in a row.
struct FilteredInput {
  uint8_t pin;
  unsigned long filterMs;
  bool lowNow;
  unsigned long lowSince;
};
FilteredInput homeIn   = {PIN_HOME,   HOME_FILTER_MS,   false, 0};
FilteredInput buttonIn = {PIN_BUTTON, BUTTON_FILTER_MS, false, 0};

// Result of a lift move.
enum MoveResult { MOVE_OK, MOVE_STOPPED, MOVE_HIT_HOME };

// ======================================================
void beep(int ms) {
  digitalWrite(PIN_BUZZER, HIGH);
  delay(ms);
  digitalWrite(PIN_BUZZER, LOW);
}

const int LED_ERROR = 9;
int ledMode = 0;                 // 0..3 = next shot, LED_ERROR = homing failed / position lost

void updateLeds() {              // called all the time so blinking works
  bool ph = (millis() / 250) % 2;
  bool a = false, b = false;
  switch (ledMode) {
    case 0: a = true;  break;
    case 1: b = true;  break;
    case 2: a = b = true; break;
    case 3: a = b = ph;  break;
    case LED_ERROR: a = ph; b = !ph; break;
  }
  digitalWrite(PIN_LED[0], a ? HIGH : LOW);
  digitalWrite(PIN_LED[1], b ? HIGH : LOW);
}

void showShot(int idx) {
  ledMode = idx;
  updateLeds();
}

// ---------------- INPUTS (with noise filter) ----------------
// A filtered input only counts as pressed after it has read LOW for filterMs in a
// row, so one spike of electrical noise from the motor wires is ignored.
// The filtered functions must be called often (every pass of a loop).

bool pressedFiltered(FilteredInput &in) {
  if (digitalRead(in.pin) == LOW) {
    if (!in.lowNow) { in.lowNow = true; in.lowSince = millis(); }
    return millis() - in.lowSince >= in.filterMs;
  }
  in.lowNow = false;
  return false;
}
void resetFilter(FilteredInput &in) { in.lowNow = false; }

bool homeSwitch()  { return pressedFiltered(homeIn); }     // filtered
bool stopPressed() { return pressedFiltered(buttonIn); }   // filtered START = STOP
bool buttonDown()  { return digitalRead(PIN_BUTTON) == LOW; }   // raw

// true if the home switch reads pressed for the whole of ms
bool homeHeld(unsigned long ms) {
  unsigned long t0 = millis();
  while (millis() - t0 < ms)
    if (digitalRead(PIN_HOME) == HIGH) return false;
  return true;
}

// Waits ms (LEDs keep blinking). Returns true if START was pressed = STOP.
bool waitOrStop(unsigned long ms) {
  unsigned long t0 = millis();
  while (millis() - t0 < ms) {
    if (stopPressed()) return true;
    updateLeds();
  }
  return false;
}

long mmToSteps(float mm) { return lround(mm * STEPS_PER_MM); }
float positionMm() { return lift.currentPosition() / STEPS_PER_MM; }

// ---------------- LIFT ----------------
bool homed = false;          // false = position unknown, the robot refuses to move or shoot

// Moves to an absolute height. The coils stay POWERED afterwards (so the bow is
// held firmly while it settles and fires); call lift.disableOutputs() when done.
MoveResult moveTo(float mm, bool allowStop) {
  mm = constrain(mm, 0.0, MAX_TRAVEL_MM);
  lift.setMaxSpeed(SPEED_STEPS);
  lift.setAcceleration(ACCEL_STEPS);
  lift.enableOutputs();
  lift.moveTo(mmToSteps(mm));
  resetFilter(homeIn);
  unsigned long lastLed = 0;
  while (lift.distanceToGo() != 0) {
    lift.run();
    bool hit = homeSwitch();
    if (hit && lift.targetPosition() < lift.currentPosition()) {
      if (lift.currentPosition() <= mmToSteps(HOME_ZERO_WINDOW_MM)) {
        lift.setCurrentPosition(0);     // reached the bottom: re-zero, harmless
        return MOVE_OK;
      }
      lift.setCurrentPosition(lift.currentPosition());   // stop now
      return MOVE_HIT_HOME;             // switch pressed far above 0 mm: position is wrong
    }
    if (allowStop && stopPressed()) {
      lift.setCurrentPosition(lift.currentPosition());   // stop now, position still known
      return MOVE_STOPPED;
    }
    if (millis() - lastLed > 20) { lastLed = millis(); updateLeds(); }
  }
  return MOVE_OK;
}

// Anti-backlash: if we must go DOWN, go a bit below the target and come back UP.
// Printed gears have play; arriving from below always presses the same tooth flank.
MoveResult moveToPrecise(float mm, bool allowStop) {
  if (mm < positionMm()) {
    float below = (mm - BACKLASH_MM > 0) ? mm - BACKLASH_MM : 0.0;
    MoveResult r = moveTo(below, allowStop);
    if (r != MOVE_OK) return r;
  }
  return moveTo(mm, allowStop);
}

void errorSignal() {
  lift.disableOutputs();
  homed = false;
  ledMode = LED_ERROR; updateLeds();                            // LEDs blink in turn = error
  for (int i = 0; i < 5; i++) { beep(80); delay(80); }          // 5 quick beeps
  Serial.println(F("Fix it, then hold START 2 s to home again."));
}

// The home switch clicked while the carriage was well above 0 mm.
void positionLost() {
  Serial.print(F("POSITION LOST: home switch pressed at "));
  Serial.print(positionMm(), 1); Serial.println(F(" mm (noise? something under the carriage?)"));
  errorSignal();
}

// ---- Homing, with safety limits ----
// The stepper has no position sensor, so the home switch is the robot's "zero".
// If the switch is never reached (loose wire, broken switch, jammed carriage) the
// motor must NOT keep grinding: we stop after more travel than any real way down.
const float HOME_SEARCH_MM = MAX_TRAVEL_MM + 40.0;

bool homeFailed(const __FlashStringHelper* why) {
  Serial.print(F("HOMING FAILED: ")); Serial.println(why);
  errorSignal();
  return false;
}

bool homeLift() {
  Serial.println(F("Homing... (START = stop)"));
  homed = false;
  resetFilter(buttonIn);

  // 1) down with a smooth speed ramp until the switch clicks
  lift.enableOutputs();
  lift.setMaxSpeed(HOME_SPEED);
  lift.setAcceleration(ACCEL_STEPS);
  lift.setCurrentPosition(0);
  lift.moveTo(-mmToSteps(HOME_SEARCH_MM));
  resetFilter(homeIn);
  while (!homeSwitch()) {
    if (lift.distanceToGo() == 0)
      return homeFailed(F("switch never pressed (wire loose? carriage jammed?)"));
    if (stopPressed()) return homeFailed(F("stopped with START"));
    lift.run();
  }
  lift.setCurrentPosition(0);

  // 2) back off 3 mm, the switch must let go
  moveTo(3.0, false);
  delay(50);
  if (homeHeld(20))
    return homeFailed(F("switch stays pressed (stuck switch lever or shorted wires?)"));

  // 3) come back slowly (1 mm/s) for an exact zero
  lift.enableOutputs();
  lift.setSpeed(-STEPS_PER_MM * 1.0);
  resetFilter(homeIn);
  while (!homeSwitch()) {
    lift.runSpeed();
    if (lift.currentPosition() < -mmToSteps(3.0))   // 6 mm down and no click
      return homeFailed(F("switch not found on the slow approach"));
    if (stopPressed()) return homeFailed(F("stopped with START"));
  }
  lift.setCurrentPosition(0);
  lift.disableOutputs();
  homed = true;
  Serial.println(F("Homed."));
  return true;
}

// ---------------- ULTRASONIC ----------------
float readOnceCm() {
  digitalWrite(PIN_TRIG, LOW);  delayMicroseconds(3);
  digitalWrite(PIN_TRIG, HIGH); delayMicroseconds(10);
  digitalWrite(PIN_TRIG, LOW);
  unsigned long us = pulseIn(PIN_ECHO, HIGH, 30000UL);   // 30 ms timeout (~5 m)
  if (us == 0) return -1;                                // no echo
  return us / 58.3;                                      // speed of sound, there and back
}

// Takes many readings and returns the MEDIAN (ignores odd echoes).
// goodCount = how many readings were within 5 cm of the median.
// stopped = true if START was pressed during the readings (only when allowStop).
float readDistanceCm(int &goodCount, bool allowStop, bool &stopped) {
  float v[SONAR_SAMPLES];
  int n = 0;
  stopped = false;
  goodCount = 0;
  for (int i = 0; i < SONAR_SAMPLES; i++) {
    float d = readOnceCm();
    if (d > 20 && d < 300) v[n++] = d;
    if (allowStop) {                                     // let old echoes die out
      if (waitOrStop(60)) { stopped = true; return -1; }
    } else delay(60);
  }
  if (n == 0) return -1;
  for (int i = 0; i < n; i++)                            // simple sort (n is small)
    for (int j = i + 1; j < n; j++)
      if (v[j] < v[i]) { float t = v[i]; v[i] = v[j]; v[j] = t; }
  float median = v[n / 2];
  for (int i = 0; i < n; i++) if (fabs(v[i] - median) <= 5) goodCount++;
  return median;
}

const int SONAR_UNSURE  = -1;
const int SONAR_STOPPED = -2;

// Returns 0..3 for the target position the sensor sees, SONAR_UNSURE, or SONAR_STOPPED.
// errOut = how far the reading is from that position, goodOut = agreeing readings.
int detectTarget(float &errOut, int &goodOut, bool allowStop) {
  bool stopped;
  float d = readDistanceCm(goodOut, allowStop, stopped);
  if (stopped) return SONAR_STOPPED;
  Serial.print(F("Sonar: ")); Serial.print(d, 1);
  Serial.print(F(" cm (")); Serial.print(goodOut); Serial.println(F(" good readings)"));
  errOut = 1e9;
  if (d < 0 || goodOut < SONAR_MIN_GOOD) return SONAR_UNSURE;
  int best = SONAR_UNSURE;
  for (int i = 0; i < 4; i++) {
    float err = fabs(d - EXPECTED_CM[i]);
    if (err < errOut) { errOut = err; best = i; }
  }
  if (errOut > MATCH_TOLERANCE_CM) return SONAR_UNSURE;
  return best;
}

// Decide which distance to shoot: sensor and counter must agree, or the sensor
// must be very sure, before the counter is overruled.
int chooseTarget() {
  float err; int good;
  int seen = detectTarget(err, good, true);
  if (seen == SONAR_STOPPED) return SONAR_STOPPED;
  if (seen == SONAR_UNSURE) {
    Serial.print(F("Sensor unsure -> using counter: "));
    Serial.println(DIST_NAME[shotIndex]);
    beep(600);                                  // 1 long beep = no good reading
    return shotIndex;
  }
  if (seen == shotIndex) return seen;           // both agree

  bool strong = (err <= SURE_TOLERANCE_CM) && (good >= SONAR_STRONG_GOOD);
  Serial.print(F("Sensor says ")); Serial.print(DIST_NAME[seen]);
  Serial.print(F(", counter says ")); Serial.print(DIST_NAME[shotIndex]);
  if (strong) {
    Serial.println(F(" -> sensor is very sure, trusting SENSOR"));
    beep(80); delay(80); beep(80);              // 2 short beeps
    return seen;
  }
  Serial.println(F(" -> sensor not sure enough, trusting COUNTER"));
  beep(80); delay(80); beep(80); delay(80); beep(80);   // 3 short beeps
  return shotIndex;
}

// ---------------- SHOT ----------------
// 5 s countdown with a beep each second. Pressing START again cancels (STOP).
bool countdown() {
  while (buttonDown()) delay(5);
  delay(50);                                     // ignore the bounce of the release
  resetFilter(buttonIn);
  unsigned long t0 = millis();
  int lastSecond = -1;
  while (millis() - t0 < START_DELAY_MS) {
    int s = (millis() - t0) / 1000;
    if (s != lastSecond) { lastSecond = s; beep(60); }
    if (stopPressed()) {
      Serial.println(F("Cancelled."));
      beep(400);
      while (buttonDown()) delay(5);
      return false;
    }
    updateLeds();
  }
  return true;
}

void fire() {
  // open SLOWLY, 1 deg at a time, from LOCK to FIRE
  int stepDir = (SERVO_FIRE_DEG < SERVO_LOCK_DEG) ? -1 : 1;
  for (int a = SERVO_LOCK_DEG; a != SERVO_FIRE_DEG; a += stepDir) {
    trigger.write(a);
    delay(OPEN_STEP_MS);
  }
  trigger.write(SERVO_FIRE_DEG);
  delay(400);                    // fully open: band and arrow are long gone
  trigger.write(SERVO_LOCK_DEG); // back to closed (at full speed), ready for the next band
}

void cancelShot() {
  lift.disableOutputs();
  Serial.print(F("STOPPED. Shot cancelled, bow at "));
  Serial.print(positionMm(), 1); Serial.println(F(" mm, counter unchanged."));
  beep(400);
  while (buttonDown()) delay(5);
  delay(50);
  showShot(shotIndex);
}

void shoot() {
  resetFilter(buttonIn);
  int idx = chooseTarget();
  if (idx == SONAR_STOPPED) { cancelShot(); return; }
  showShot(idx);
  float h = HEIGHT_MM[idx] + TRIM_MM;
  Serial.print(F("Shooting ")); Serial.print(DIST_NAME[idx]);
  Serial.print(F(": height ")); Serial.print(h, 1); Serial.println(F(" mm"));

  MoveResult r = moveToPrecise(h, true);
  if (r == MOVE_STOPPED)  { cancelShot(); return; }
  if (r == MOVE_HIT_HOME) { positionLost(); return; }

  if (waitOrStop(SETTLE_MS)) { cancelShot(); return; }   // coils still powered = bow held
  fire();
  lift.disableOutputs();         // 28BYJ gearbox holds the carriage between shots
  shotIndex = (idx + 1) % 4;     // counter follows what we really shot
  showShot(shotIndex);
}

// ---- Serial commands, ONLY for calibration at home (USB cable, 115200 baud,
//      Serial Monitor line ending "Newline") ----
//  h 52.5 -> move bow to 52.5 mm     f -> fire          d -> read ultrasonic
//  n 3    -> next shot = 3           p -> print table
void serialCommands() {
  if (!Serial.available()) return;
  String s = Serial.readStringUntil('\n');
  s.trim();
  if (s.length() == 0) return;
  char c = s[0];
  String rest = s.substring(1); rest.trim();

  if (c == 'h') {
    if (!homed) { Serial.println(F("Not homed: hold START 2 s first.")); return; }
    if (rest.length() == 0) { Serial.println(F("Give a height, e.g. h 52.5")); return; }
    float mm = rest.toFloat();
    MoveResult r = moveToPrecise(mm, true);
    lift.disableOutputs();
    if (r == MOVE_HIT_HOME) { positionLost(); return; }
    if (r == MOVE_STOPPED) { Serial.println(F("Stopped.")); while (buttonDown()) delay(5); }
    Serial.print(F("At ")); Serial.print(positionMm(), 1); Serial.println(F(" mm"));
  } else if (c == 'f') {
    fire(); Serial.println(F("Fired."));
  } else if (c == 'd') {
    float err; int good;
    int i = detectTarget(err, good, false);
    Serial.print(F("-> ")); Serial.println(i < 0 ? "UNSURE" : DIST_NAME[i]);
  } else if (c == 'n') {
    int n = rest.toInt();
    if (n >= 1 && n <= 4) { shotIndex = n - 1; showShot(shotIndex); }
    Serial.print(F("Next shot: ")); Serial.println(shotIndex + 1);
  } else if (c == 'p') {
    for (int i = 0; i < 4; i++) {
      Serial.print(DIST_NAME[i]);
      Serial.print(F(" : height ")); Serial.print(HEIGHT_MM[i], 1);
      Serial.print(F(" mm, sonar ")); Serial.print(EXPECTED_CM[i], 1); Serial.println(F(" cm"));
    }
    Serial.print(F("TRIM: ")); Serial.print(TRIM_MM, 1);
    Serial.print(F(" mm, next shot (counter): ")); Serial.print(shotIndex + 1);
    Serial.print(F(", bow at ")); Serial.print(positionMm(), 1);
    Serial.println(homed ? F(" mm, homed") : F(" mm, NOT homed"));
  } else {
    Serial.println(F("Commands: h <mm>, f, d, n <1-4>, p"));
  }
}

// ======================================================
void setup() {
  Serial.begin(115200);
  Serial.setTimeout(50);
  pinMode(PIN_BUTTON, INPUT_PULLUP);
  pinMode(PIN_HOME, INPUT_PULLUP);
  pinMode(PIN_TRIG, OUTPUT);
  pinMode(PIN_ECHO, INPUT);
  pinMode(PIN_BUZZER, OUTPUT);
  for (int i = 0; i < 2; i++) pinMode(PIN_LED[i], OUTPUT);

  lift.setMaxSpeed(SPEED_STEPS);
  lift.setAcceleration(ACCEL_STEPS);
  lift.disableOutputs();

  trigger.write(SERVO_LOCK_DEG);              // first pulse is already LOCK
  trigger.attach(PIN_SERVO);                  // latch closed BEFORE anyone loads

  if (homeLift()) {
    shotIndex = 0;
    showShot(shotIndex);
    beep(150);
    Serial.println(F("Ready. Load arrow, press START."));
  }
}

void loop() {
  serialCommands();
  updateLeds();

  if (buttonDown()) {
    unsigned long t0 = millis();
    while (buttonDown() && millis() - t0 < LONG_PRESS_MS) delay(5);

    if (millis() - t0 >= LONG_PRESS_MS) {     // long press -> reset
      Serial.println(F("Reset to shot 1."));
      beep(100); delay(100); beep(100);
      while (buttonDown()) delay(5);
      delay(50);
      if (homeLift()) {
        shotIndex = 0;
        showShot(shotIndex);
        beep(150);
      }
    } else if (millis() - t0 > 30) {          // short press -> shoot
      if (!homed) {                           // position unknown: never move
        Serial.println(F("Not homed. Hold START 2 s to home again."));
        for (int i = 0; i < 3; i++) { beep(80); delay(80); }
      } else if (countdown()) shoot();
    }
  }
}
