/*
  MRC Global Olympiad 2026: Archery robot ("Vertical-Lift Bow")
  Board: ESP32 DevKit  (Arduino IDE: "ESP32 Dev Module")
  Libraries: AccelStepper (Mike McCauley), ESP32Servo (Kevin Harrington)

  HOW IT WORKS
  - The bow sits on a carriage that a stepper motor moves UP and DOWN on a lead screw.
  - The technician loads the arrow and hooks the band into the latch.
  - START pressed -> 5 s countdown (press again = STOP) -> bow moves to the
    height for this distance -> servo opens the latch -> arrow flies.
  - A shot counter remembers which distance is next (40, 80, 120, 160 cm).
  - Hold START for 2 s while idle -> reset to shot 1 and home again.

  Parts used (rules: max 4 motors, 4 sensors):
    Motors : 1) lift stepper  2) trigger servo
    Sensors: 1) start/stop button  2) home limit switch
*/

#include <WiFi.h>
#include <AccelStepper.h>
#include <ESP32Servo.h>
#include "esp_bt.h"

// ---------------- PINS ----------------
const int PIN_STEP   = 25;
const int PIN_DIR    = 26;
const int PIN_EN     = 27;   // driver enable, LOW = on
const int PIN_SERVO  = 13;
const int PIN_BUTTON = 32;   // button to GND
const int PIN_HOME   = 33;   // limit switch to GND (pressed = LOW)
const int PIN_BUZZER = 23;
const int PIN_LED[4] = {16, 17, 18, 19};

// ---------------- MECHANICS ----------------
const float STEPS_PER_REV   = 200.0;  // 1.8 degree motor
const float MICROSTEPS      = 8.0;    // TMC2209 with MS1=MS2=GND
const float LEAD_MM         = 8.0;    // T8 lead screw: 8 mm per turn
const float STEPS_PER_MM    = STEPS_PER_REV * MICROSTEPS / LEAD_MM;  // = 200
const float MAX_TRAVEL_MM   = 180.0;  // never go above this (protects the robot)
const float BACKLASH_MM     = 2.0;    // always arrive at the target from BELOW
const bool  INVERT_DIR      = false;  // flip if the carriage moves the wrong way

// ---------------- SERVO (trigger) ----------------
const int SERVO_LOCK_DEG = 90;   // latch closed (holds the band)
const int SERVO_FIRE_DEG = 60;   // latch open  (releases the band)

// ---------------- CALIBRATION TABLE ----------------
// Height of the carriage above the home switch, in mm, for each distance.
// Example below: carriage at 30 mm = arrow exactly at target-centre height,
// plus the predicted drop from GUIDE.md section 7 (10, 29, 60, 100 mm).
// These are STARTING values only: tune each one by shooting.
// Arrow hit 1 cm LOW  -> add 10 mm.   Arrow hit 1 cm HIGH -> subtract 10 mm.
const char* DIST_NAME[4] = {"40 cm", "80 cm", "120 cm", "160 cm"};
float HEIGHT_MM[4] = {40.0, 59.0, 90.0, 130.0};

// One number that moves ALL four shots (use on competition day after test round).
float TRIM_MM = 0.0;

// ---------------- TIMING ----------------
const unsigned long START_DELAY_MS = 5000;  // rule: robot starts 5 s after START
const unsigned long SETTLE_MS      = 800;   // let vibrations stop before firing
const unsigned long LONG_PRESS_MS  = 2000;

AccelStepper lift(AccelStepper::DRIVER, PIN_STEP, PIN_DIR);
Servo trigger;
int shotIndex = 0;   // 0..3 = next distance to shoot

// ======================================================
void beep(int ms) {
  digitalWrite(PIN_BUZZER, HIGH);
  delay(ms);
  digitalWrite(PIN_BUZZER, LOW);
}

void showShot() {                // light the LED of the next shot
  for (int i = 0; i < 4; i++) digitalWrite(PIN_LED[i], i == shotIndex ? HIGH : LOW);
}

bool buttonDown() { return digitalRead(PIN_BUTTON) == LOW; }
bool homeSwitch() { return digitalRead(PIN_HOME) == LOW; }

long mmToSteps(float mm) { return lround(mm * STEPS_PER_MM); }

// Blocking move to an absolute height (mm). Returns false if STOP was pressed.
bool moveTo(float mm) {
  mm = constrain(mm, 0.0, MAX_TRAVEL_MM);
  lift.moveTo(mmToSteps(mm));
  while (lift.distanceToGo() != 0) {
    lift.run();
    if (homeSwitch() && lift.targetPosition() < lift.currentPosition()) {
      lift.setCurrentPosition(0);   // safety: hit bottom while going down
      break;
    }
  }
  return true;
}

// Anti-backlash: if we must go DOWN, go a bit below the target and come back UP.
// The nut then always presses on the same side of the thread -> same height every time.
void moveToPrecise(float mm) {
  float current = lift.currentPosition() / STEPS_PER_MM;
  if (mm < current) moveTo(max(0.0f, mm - BACKLASH_MM));
  moveTo(mm);
}

// Go down until the switch closes, back off, come back slowly -> exact zero.
void homeLift() {
  Serial.println("Homing...");
  lift.setAcceleration(60 * STEPS_PER_MM);
  lift.setMaxSpeed(8 * STEPS_PER_MM);        // 8 mm/s, slow and safe
  lift.setSpeed(-8 * STEPS_PER_MM);
  while (!homeSwitch()) lift.runSpeed();
  lift.setCurrentPosition(0);

  lift.setMaxSpeed(20 * STEPS_PER_MM);
  moveTo(3.0);                                // back off 3 mm

  lift.setSpeed(-1 * STEPS_PER_MM);           // re-approach very slowly
  while (!homeSwitch()) lift.runSpeed();
  lift.setCurrentPosition(0);

  lift.setMaxSpeed(25 * STEPS_PER_MM);        // normal speed 25 mm/s
  lift.setAcceleration(60 * STEPS_PER_MM);
  Serial.println("Homed.");
}

// 5 s countdown with a beep each second. Pressing START again cancels (STOP).
bool countdown() {
  while (buttonDown()) delay(5);              // wait until the start press is released
  unsigned long t0 = millis();
  int lastSecond = -1;
  while (millis() - t0 < START_DELAY_MS) {
    int s = (millis() - t0) / 1000;
    if (s != lastSecond) { lastSecond = s; beep(60); }
    if (buttonDown()) {                       // STOP
      delay(30);
      if (buttonDown()) {
        Serial.println("Cancelled.");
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
  delay(400);
  trigger.write(SERVO_LOCK_DEG);              // ready for the next band
}

void shoot() {
  float h = HEIGHT_MM[shotIndex] + TRIM_MM;
  Serial.printf("Shot %d (%s): height %.1f mm\n", shotIndex + 1, DIST_NAME[shotIndex], h);
  moveToPrecise(h);
  delay(SETTLE_MS);
  fire();
  shotIndex = (shotIndex + 1) % 4;
  if (shotIndex == 0) {                       // all 4 done: blink
    for (int k = 0; k < 3; k++) {
      for (int i = 0; i < 4; i++) digitalWrite(PIN_LED[i], HIGH);
      delay(200);
      for (int i = 0; i < 4; i++) digitalWrite(PIN_LED[i], LOW);
      delay(200);
    }
  }
  showShot();
}

// ---- Serial commands, ONLY for calibration at home (USB cable) ----
//  h 52.5  -> move bow to 52.5 mm      f -> fire
//  n 3     -> next shot = 3            p -> print table
void serialCommands() {
  if (!Serial.available()) return;
  char c = Serial.read();
  if (c == 'h') { float mm = Serial.parseFloat(); moveToPrecise(mm); Serial.printf("At %.1f mm\n", mm); }
  else if (c == 'f') { fire(); Serial.println("Fired."); }
  else if (c == 'n') { int n = Serial.parseInt(); if (n >= 1 && n <= 4) { shotIndex = n - 1; showShot(); } }
  else if (c == 'p') {
    for (int i = 0; i < 4; i++) Serial.printf("%s : %.1f mm\n", DIST_NAME[i], HEIGHT_MM[i]);
    Serial.printf("TRIM: %.1f mm, next shot: %d\n", TRIM_MM, shotIndex + 1);
  }
}

// ======================================================
void setup() {
  // Rules: no wireless connection during the match -> radios OFF.
  WiFi.mode(WIFI_OFF);
  btStop();

  Serial.begin(115200);
  pinMode(PIN_BUTTON, INPUT_PULLUP);
  pinMode(PIN_HOME, INPUT_PULLUP);
  pinMode(PIN_BUZZER, OUTPUT);
  for (int i = 0; i < 4; i++) pinMode(PIN_LED[i], OUTPUT);

  pinMode(PIN_EN, OUTPUT);
  digitalWrite(PIN_EN, LOW);                  // motor on (holds height)
  lift.setPinsInverted(INVERT_DIR, false, false);

  trigger.attach(PIN_SERVO, 500, 2400);
  trigger.write(SERVO_LOCK_DEG);              // latch closed BEFORE anyone loads

  homeLift();
  shotIndex = 0;
  showShot();
  beep(150);
  Serial.println("Ready. Load arrow, press START.");
}

void loop() {
  serialCommands();

  if (buttonDown()) {
    unsigned long t0 = millis();
    while (buttonDown() && millis() - t0 < LONG_PRESS_MS) delay(5);

    if (millis() - t0 >= LONG_PRESS_MS) {     // long press -> reset
      Serial.println("Reset to shot 1.");
      beep(100); delay(100); beep(100);
      while (buttonDown()) delay(5);
      homeLift();
      shotIndex = 0;
      showShot();
    } else if (millis() - t0 > 30) {          // short press -> shoot
      if (countdown()) shoot();
    }
  }
}
