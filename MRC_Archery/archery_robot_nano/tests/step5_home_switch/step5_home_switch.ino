/*
  STEP 5 TEST: home limit switch (+ homing with the stepper, on the bench)
  Board: Arduino Nano. Serial Monitor at 115200 baud, line ending "Newline".
  Library: AccelStepper.

  Pins (same as the main robot code):
    D3  home switch: COM to GND, NO ("normally open") to D3
    D4 D5 D6 D7 -> ULN2003 IN1 IN2 IN3 IN4
    (D2 button, D12 buzzer, A0/A1 LEDs as in step 1)

  The switch is read with a 5 ms filter: it must read "pressed" for 5 ms in a
  row before it counts. One short spike of electrical noise is ignored.

  Always on: Serial prints "PRESSED" / "released" when the switch changes,
  LED 1 = switch pressed, short beep on each press.

  Commands (type, then Enter):
    n -> NOISE TEST: the motor spins for 10 s, DON'T touch the switch.
         It counts how often the switch "looked pressed" without being pressed.
    h -> HOMING TEST, the same steps as the robot, but YOU press the switch by hand:
         1) motor turns "down" fast  -> TAP the switch (press and let go)
         2) motor backs off 3 mm     -> switch must be released by then
         3) motor turns "down" slowly (1 mm/s) -> TAP the switch again
         -> "Homed." or the same error messages as the robot.
    START during the homing test = emergency stop.
  This sketch does NOT move the servo.
*/

#include <AccelStepper.h>

const int PIN_BUTTON = 2;
const int PIN_HOME   = 3;
const int PIN_IN1    = 4;
const int PIN_IN2    = 5;
const int PIN_IN3    = 6;
const int PIN_IN4    = 7;
const int PIN_BUZZER = 12;
const int PIN_LED1   = A0;
const int PIN_LED2   = A1;

const int OTHER_OUTPUTS[] = {9, 10};   // servo, sonar TRIG: held LOW

// Same values as the main robot code.
const float STEPS_PER_MM   = 4076.0 / (PI * 1.0 * 14.0);   // about 92.7
const float SPEED_STEPS    = 800;
const float ACCEL_STEPS    = 1200;
const float MAX_TRAVEL_MM  = 180.0;
const float HOME_SEARCH_MM = MAX_TRAVEL_MM + 40.0;
const unsigned long SWITCH_FILTER_MS = 5;

AccelStepper lift(AccelStepper::HALF4WIRE, PIN_IN1, PIN_IN3, PIN_IN2, PIN_IN4);

void beep(int ms) {
  digitalWrite(PIN_BUZZER, HIGH);
  delay(ms);
  digitalWrite(PIN_BUZZER, LOW);
}

bool buttonDown() { return digitalRead(PIN_BUTTON) == LOW; }
bool homeRaw()    { return digitalRead(PIN_HOME) == LOW; }

// Filtered switch: true only after it has read "pressed" for 5 ms in a row.
// Call it often (every loop pass); it is cheap.
unsigned long lowSince = 0;
bool lowNow = false;
bool homeSwitch() {
  if (homeRaw()) {
    if (!lowNow) { lowNow = true; lowSince = millis(); }
    return millis() - lowSince >= SWITCH_FILTER_MS;
  }
  lowNow = false;
  return false;
}

long mmToSteps(float mm) { return lround(mm * STEPS_PER_MM); }

// ---------- noise test ----------
void noiseTest() {
  Serial.println(F("NOISE TEST: motor spins 10 s. Do NOT touch the switch."));
  lift.enableOutputs();
  lift.setMaxSpeed(SPEED_STEPS);
  lift.setSpeed(SPEED_STEPS);
  long rawHits = 0, filteredHits = 0;
  bool wasFiltered = false;
  unsigned long t0 = millis();
  while (millis() - t0 < 10000) {
    lift.runSpeed();
    if (homeRaw()) rawHits++;
    bool f = homeSwitch();
    if (f && !wasFiltered) filteredHits++;
    wasFiltered = f;
    if (buttonDown()) break;
  }
  lift.disableOutputs();
  Serial.print(F("Raw 'pressed' readings: ")); Serial.println(rawHits);
  Serial.print(F("Filtered false presses: ")); Serial.println(filteredHits);
  if (rawHits == 0)           Serial.println(F("PERFECT: no noise at all."));
  else if (filteredHits == 0) Serial.println(F("OK: some noise, but the 5 ms filter removes it."));
  else                        Serial.println(F("PROBLEM: noise looks like a press. See the notes."));
}

// ---------- homing test (same logic as the robot) ----------
bool homeFailed(const __FlashStringHelper* why) {
  lift.disableOutputs();
  Serial.print(F("HOMING FAILED: ")); Serial.println(why);
  for (int i = 0; i < 5; i++) { beep(80); delay(80); }
  return false;
}

bool stopPressed() {
  if (!buttonDown()) return false;
  lift.disableOutputs();
  Serial.println(F("STOPPED by button."));
  beep(400);
  while (buttonDown()) delay(5);
  return true;
}

bool homeTest() {
  Serial.println(F("1) Fast down. TAP the switch when you are ready."));
  digitalWrite(PIN_LED2, HIGH);
  lift.enableOutputs();
  lift.setMaxSpeed(SPEED_STEPS);
  lift.setCurrentPosition(0);
  lift.setSpeed(-SPEED_STEPS * 0.8);
  long limit = mmToSteps(HOME_SEARCH_MM);
  while (!homeSwitch()) {
    lift.runSpeed();
    if (stopPressed()) return false;
    if (-lift.currentPosition() > limit)
      return homeFailed(F("switch never pressed (wire loose? carriage jammed?)"));
  }
  Serial.println(F("   switch hit."));
  lift.setCurrentPosition(0);

  Serial.println(F("2) Back off 3 mm."));
  lift.setAcceleration(ACCEL_STEPS);
  lift.moveTo(mmToSteps(3.0));
  while (lift.distanceToGo() != 0) {
    lift.run();
    if (stopPressed()) return false;
  }
  delay(50);
  if (homeRaw())
    return homeFailed(F("switch stays pressed (stuck switch lever or shorted wires?)"));

  Serial.println(F("3) Slow down at 1 mm/s. TAP the switch again (within 6 s)."));
  lift.setSpeed(-STEPS_PER_MM * 1.0);
  while (!homeSwitch()) {
    lift.runSpeed();
    if (stopPressed()) return false;
    if (lift.currentPosition() < -mmToSteps(3.0))
      return homeFailed(F("switch not found on the slow approach"));
  }
  lift.setCurrentPosition(0);
  lift.disableOutputs();
  Serial.println(F("Homed."));
  beep(150);
  return true;
}

void setup() {
  for (int p : OTHER_OUTPUTS) { pinMode(p, OUTPUT); digitalWrite(p, LOW); }
  pinMode(PIN_BUTTON, INPUT_PULLUP);
  pinMode(PIN_HOME, INPUT_PULLUP);
  pinMode(PIN_BUZZER, OUTPUT);
  pinMode(PIN_LED1, OUTPUT);
  pinMode(PIN_LED2, OUTPUT);
  Serial.begin(115200);
  Serial.setTimeout(50);
  lift.disableOutputs();

  Serial.println(F("STEP 5: home switch. Press it by hand and watch the messages."));
  Serial.println(F("Commands: n = noise test, h = homing test"));
  delay(20);
  if (homeRaw())
    Serial.println(F("WARNING: switch reads PRESSED at rest. Use the NO contact, not NC."));
  beep(150);
}

bool lastState = false;

void loop() {
  bool now = homeSwitch();
  if (now != lastState) {
    lastState = now;
    Serial.println(now ? F("PRESSED") : F("released"));
    digitalWrite(PIN_LED1, now ? HIGH : LOW);
    if (now) beep(40);
  }

  if (Serial.available()) {
    String s = Serial.readStringUntil('\n');
    s.trim();
    if (s == "n")      noiseTest();
    else if (s == "h") { homeTest(); digitalWrite(PIN_LED2, LOW); }
    else if (s.length()) Serial.println(F("Commands: n = noise test, h = homing test"));
    lastState = !homeSwitch();   // print the state again after a test
  }
}
