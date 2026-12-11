/*
  MRC Global Olympiad 2026: Archery robot ("Vertical-Lift Bow", printed rack version)
  Board: Arduino Nano (ATmega328P) or Arduino Uno. Everything runs on 5 V.
  Arduino IDE: Tools > Board > "Arduino Nano" (if upload fails, try
               Processor > "ATmega328P (Old Bootloader)").
  Libraries: AccelStepper (Mike McCauley) + Servo (built into the IDE)

  HOW IT WORKS
  - The bow sits on a carriage that slides on two 8 mm rods. A 28BYJ-48 stepper
    on the carriage turns a printed pinion that climbs a printed rack.
  - The technician loads the arrow and hooks the band into the latch.
  - START pressed -> 5 s countdown (press again = STOP)
      -> ultrasonic sensor measures the target distance -> picks 40/80/120/160
      -> bow moves to the height for that distance -> servo opens the latch.
  - If the sensor reading is not trustworthy, the robot uses its shot counter
    (shots always come in the order 40, 80, 120, 160) and beeps a warning.
  - Hold START for 2 s while idle -> reset to shot 1 and home again.

  The Nano has NO Wi-Fi and NO Bluetooth, so there is no wireless to worry about.
  ToF sensors (VL53L0X etc.) use a LASER -> banned. Ultrasonic is allowed.

  Parts used (rules: max 4 motors, 4 sensors):
    Motors : 1) 28BYJ-48 lift stepper  2) MG90S trigger servo
    Sensors: 1) start/stop button  2) home limit switch  3) HC-SR04 ultrasonic
*/

#include <AccelStepper.h>
#include <Servo.h>

// ---------------- PINS (Arduino Nano) ----------------
const int PIN_BUTTON = 2;    // button to GND
const int PIN_HOME   = 3;    // limit switch to GND (pressed = LOW)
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
// Error (homing failed): the 2 LEDs blink in turn

// ---------------- MECHANICS ----------------
// 28BYJ-48 in half-step mode: about 4076 steps per output turn.
// Printed pinion: module 1, 14 teeth -> pitch diameter 14 mm -> 43.98 mm per turn.
const float STEPS_PER_REV   = 4076.0;
const float PINION_TEETH    = 14.0;
const float MODULE_MM       = 1.0;
const float STEPS_PER_MM    = STEPS_PER_REV / (PI * MODULE_MM * PINION_TEETH);  // about 92.7
const float MAX_TRAVEL_MM   = 180.0;  // never go above this (protects the robot)
const float BACKLASH_MM     = 2.0;    // always arrive at the target from BELOW
const float SPEED_STEPS     = 800;    // about 8.6 mm/s (28BYJ-48 loses steps if faster)
const float ACCEL_STEPS     = 1200;

// ---------------- SERVO (trigger) ----------------
// The servo hangs upside down on the boom; the printed latch arm under its horn points
// at the target and its blade stands in front of the band. FIRE swings the blade 45 deg
// toward the robot's LEFT and the band slips off the blade's open (right-hand) end.
// The band lets go at ~20 deg, the rest is margin.
// If your servo swings the blade to the RIGHT instead, set FIRE to 135.
// Never more than 50 deg from LOCK: at 60 deg the arm touches the cradle.
const int SERVO_LOCK_DEG = 90;   // latch closed: arm points straight at the target
const int SERVO_FIRE_DEG = 45;   // latch open
                                 // (30 deg is NOT enough: the horn edge still catches the tail)

// ---------------- CALIBRATION TABLE ----------------
// Height of the carriage above the home switch, in mm, for each distance.
// Example: 25 mm = arrow exactly at target-centre height, plus the predicted drop
// from GUIDE.md section 7. These are STARTING values only: tune each one by shooting.
// Arrow hit 1 cm LOW  -> add 10 mm.   Arrow hit 1 cm HIGH -> subtract 10 mm.
const char* DIST_NAME[4] = {"40 cm", "80 cm", "120 cm", "160 cm"};
float HEIGHT_MM[4] = {35.0, 54.0, 85.0, 125.0};
float TRIM_MM = 0.0;     // one number that moves ALL four shots

// What the ultrasonic sensor reads (cm) for each target position.
// MEASURE THESE at home with the serial command 'd' and write them here.
// Default: target distance + 16 cm (sensor sits behind the black line).
float EXPECTED_CM[4] = {56.0, 96.0, 136.0, 176.0};
const float MATCH_TOLERANCE_CM = 15.0;   // positions are 40 cm apart, so +-15 is safe
const int   SONAR_SAMPLES      = 15;
const int   SONAR_MIN_GOOD     = 8;      // at least 8 of 15 readings must agree

// ---------------- TIMING ----------------
const unsigned long START_DELAY_MS = 5000;  // rule: robot starts 5 s after START
const unsigned long SETTLE_MS      = 800;   // let vibrations stop before firing
const unsigned long LONG_PRESS_MS  = 2000;

// HALF4WIRE pin order for 28BYJ-48 + ULN2003 is IN1, IN3, IN2, IN4
AccelStepper lift(AccelStepper::HALF4WIRE, PIN_IN1, PIN_IN3, PIN_IN2, PIN_IN4);
Servo trigger;
int shotIndex = 0;   // 0..3 = next distance according to the counter

// ======================================================
void beep(int ms) {
  digitalWrite(PIN_BUZZER, HIGH);
  delay(ms);
  digitalWrite(PIN_BUZZER, LOW);
}

const int LED_ERROR = 9;
int ledMode = 0;                 // 0..3 = next shot, LED_ERROR = homing failed

void updateLeds() {              // called all the time from loop() so blinking works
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

bool buttonDown() { return digitalRead(PIN_BUTTON) == LOW; }
bool homeSwitch() { return digitalRead(PIN_HOME) == LOW; }

long mmToSteps(float mm) { return lround(mm * STEPS_PER_MM); }

// ---------------- LIFT ----------------
void moveTo(float mm) {
  mm = constrain(mm, 0.0, MAX_TRAVEL_MM);
  lift.enableOutputs();
  lift.moveTo(mmToSteps(mm));
  while (lift.distanceToGo() != 0) {
    lift.run();
    if (homeSwitch() && lift.targetPosition() < lift.currentPosition()) {
      lift.setCurrentPosition(0);   // safety: hit bottom while going down
      break;
    }
  }
  lift.disableOutputs();            // 28BYJ gearbox holds the carriage; coils stay cool
}

// Anti-backlash: if we must go DOWN, go a bit below the target and come back UP.
// Printed gears have play; arriving from below always presses the same tooth flank.
void moveToPrecise(float mm) {
  float current = lift.currentPosition() / STEPS_PER_MM;
  if (mm < current) moveTo(max(0.0, mm - BACKLASH_MM));
  moveTo(mm);
}

// ---- Homing, with safety limits ----
// The stepper has no position sensor, so the home switch is the robot's "zero".
// If the switch is never reached (loose wire, broken switch, jammed carriage) the
// motor must NOT keep grinding: we stop after more travel than any real way down.
const float HOME_SEARCH_MM = MAX_TRAVEL_MM + 40.0;
bool homed = false;          // false = position unknown, the robot refuses to move or shoot

bool homeFailed(const __FlashStringHelper* why) {
  lift.disableOutputs();
  homed = false;
  Serial.print(F("HOMING FAILED: ")); Serial.println(why);
  Serial.println(F("Fix it, then hold START 2 s to try again."));
  ledMode = LED_ERROR; updateLeds();                            // LEDs blink in turn = error
  for (int i = 0; i < 5; i++) { beep(80); delay(80); }          // 5 quick beeps
  return false;
}

bool homeLift() {
  Serial.println(F("Homing..."));
  homed = false;
  lift.enableOutputs();
  lift.setMaxSpeed(SPEED_STEPS);
  lift.setCurrentPosition(0);
  lift.setSpeed(-SPEED_STEPS * 0.8);          // fast-ish down
  long limit = mmToSteps(HOME_SEARCH_MM);
  while (!homeSwitch()) {
    lift.runSpeed();
    if (-lift.currentPosition() > limit)
      return homeFailed(F("switch never pressed (wire loose? carriage jammed?)"));
  }
  lift.setCurrentPosition(0);
  lift.setAcceleration(ACCEL_STEPS);
  moveTo(3.0);                                // back off 3 mm
  delay(50);
  if (homeSwitch())                           // still pressed after moving away?
    return homeFailed(F("switch stays pressed (stuck switch lever or shorted wires?)"));
  lift.enableOutputs();
  lift.setSpeed(-STEPS_PER_MM * 1.0);         // re-approach at 1 mm/s
  while (!homeSwitch()) {
    lift.runSpeed();
    if (lift.currentPosition() < -mmToSteps(3.0))   // 6 mm down and no click
      return homeFailed(F("switch not found on the slow approach"));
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
float readDistanceCm(int &goodCount) {
  float v[SONAR_SAMPLES];
  int n = 0;
  for (int i = 0; i < SONAR_SAMPLES; i++) {
    float d = readOnceCm();
    if (d > 20 && d < 300) v[n++] = d;
    delay(60);                                           // let old echoes die out
  }
  goodCount = 0;
  if (n == 0) return -1;
  for (int i = 0; i < n; i++)                            // simple sort (n is small)
    for (int j = i + 1; j < n; j++)
      if (v[j] < v[i]) { float t = v[i]; v[i] = v[j]; v[j] = t; }
  float median = v[n / 2];
  for (int i = 0; i < n; i++) if (fabs(v[i] - median) <= 5) goodCount++;
  return median;
}

// Returns 0..3 for the target position the sensor sees, or -1 if unsure.
int detectTarget() {
  int good;
  float d = readDistanceCm(good);
  Serial.print(F("Sonar: ")); Serial.print(d, 1);
  Serial.print(F(" cm (")); Serial.print(good); Serial.println(F(" good readings)"));
  if (d < 0 || good < SONAR_MIN_GOOD) return -1;
  int best = -1;
  float bestErr = 1e9;
  for (int i = 0; i < 4; i++) {
    float err = fabs(d - EXPECTED_CM[i]);
    if (err < bestErr) { bestErr = err; best = i; }
  }
  if (bestErr > MATCH_TOLERANCE_CM) return -1;
  return best;
}

// Decide which distance to shoot: sensor first, counter as backup.
int chooseTarget() {
  int seen = detectTarget();
  if (seen < 0) {
    Serial.print(F("Sensor unsure -> using counter: "));
    Serial.println(DIST_NAME[shotIndex]);
    beep(600);                                  // long beep = fallback used
    return shotIndex;
  }
  if (seen != shotIndex) {
    Serial.print(F("Sensor says ")); Serial.print(DIST_NAME[seen]);
    Serial.print(F(", counter said ")); Serial.print(DIST_NAME[shotIndex]);
    Serial.println(F(" -> trusting sensor"));
    beep(80); delay(80); beep(80);
  }
  return seen;
}

// ---------------- SHOT ----------------
// 5 s countdown with a beep each second. Pressing START again cancels (STOP).
bool countdown() {
  while (buttonDown()) delay(5);
  unsigned long t0 = millis();
  int lastSecond = -1;
  while (millis() - t0 < START_DELAY_MS) {
    int s = (millis() - t0) / 1000;
    if (s != lastSecond) { lastSecond = s; beep(60); }
    if (buttonDown()) {
      delay(30);
      if (buttonDown()) {
        Serial.println(F("Cancelled."));
        beep(400);
        while (buttonDown()) delay(5);
        return false;
      }
    }
    delay(5);
  }
  return true;
}

void fire() {
  trigger.write(SERVO_FIRE_DEG);
  delay(400);                    // band and arrow are long gone after ~20 ms
  trigger.write(SERVO_LOCK_DEG); // back to closed, ready for the next band
}

void shoot() {
  int idx = chooseTarget();
  showShot(idx);
  float h = HEIGHT_MM[idx] + TRIM_MM;
  Serial.print(F("Shooting ")); Serial.print(DIST_NAME[idx]);
  Serial.print(F(": height ")); Serial.print(h, 1); Serial.println(F(" mm"));
  moveToPrecise(h);
  delay(SETTLE_MS);
  fire();
  shotIndex = (idx + 1) % 4;                    // counter follows what we really shot
  showShot(shotIndex);
}

// ---- Serial commands, ONLY for calibration at home (USB cable, 115200 baud) ----
//  h 52.5 -> move bow to 52.5 mm     f -> fire          d -> read ultrasonic
//  n 3    -> next shot = 3           p -> print table
void serialCommands() {
  if (!Serial.available()) return;
  char c = Serial.read();
  if (c == 'h') {
    float mm = Serial.parseFloat();
    if (!homed) { Serial.println(F("Not homed: send nothing, hold START 2 s.")); return; }
    moveToPrecise(mm);
    Serial.print(F("At ")); Serial.print(mm, 1); Serial.println(F(" mm"));
  } else if (c == 'f') {
    fire(); Serial.println(F("Fired."));
  } else if (c == 'd') {
    int i = detectTarget();
    Serial.print(F("-> ")); Serial.println(i < 0 ? "UNSURE" : DIST_NAME[i]);
  } else if (c == 'n') {
    int n = Serial.parseInt();
    if (n >= 1 && n <= 4) { shotIndex = n - 1; showShot(shotIndex); }
  } else if (c == 'p') {
    for (int i = 0; i < 4; i++) {
      Serial.print(DIST_NAME[i]);
      Serial.print(F(" : height ")); Serial.print(HEIGHT_MM[i], 1);
      Serial.print(F(" mm, sonar ")); Serial.print(EXPECTED_CM[i], 1); Serial.println(F(" cm"));
    }
    Serial.print(F("TRIM: ")); Serial.print(TRIM_MM, 1);
    Serial.print(F(" mm, next shot (counter): ")); Serial.println(shotIndex + 1);
  }
}

// ======================================================
void setup() {
  Serial.begin(115200);
  pinMode(PIN_BUTTON, INPUT_PULLUP);
  pinMode(PIN_HOME, INPUT_PULLUP);
  pinMode(PIN_TRIG, OUTPUT);
  pinMode(PIN_ECHO, INPUT);
  pinMode(PIN_BUZZER, OUTPUT);
  for (int i = 0; i < 2; i++) pinMode(PIN_LED[i], OUTPUT);

  lift.setMaxSpeed(SPEED_STEPS);
  lift.setAcceleration(ACCEL_STEPS);

  trigger.attach(PIN_SERVO);
  trigger.write(SERVO_LOCK_DEG);              // latch closed BEFORE anyone loads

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
      if (homeLift()) {
        shotIndex = 0;
        showShot(shotIndex);
      }
    } else if (millis() - t0 > 30) {          // short press -> shoot
      if (!homed) {                           // position unknown: never move
        Serial.println(F("Not homed. Hold START 2 s to home again."));
        for (int i = 0; i < 3; i++) { beep(80); delay(80); }
      } else if (countdown()) shoot();
    }
  }
}
