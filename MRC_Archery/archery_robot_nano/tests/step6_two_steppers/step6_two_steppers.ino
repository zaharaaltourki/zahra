/*
  STEP 6 TEST: TWO 28BYJ-48 lift motors on the same rack (motor 2 on the
  motor2 bracket, 45 mm above motor 1). Both ULN2003 boards get the SAME
  signals from D4..D7, so both motors always get the same steps.
  Board: Arduino Nano. Serial Monitor at 115200 baud, line ending "Newline".
  Library: AccelStepper.

  Pins (same as the main robot code):
    D4 D5 D6 D7 -> ULN2003 board 1 IN1 IN2 IN3 IN4
                -> ULN2003 board 2 IN1 IN2 IN3 IN4 (jumpers from board 1)
    D3  home switch (only used as a safety stop here)
    (D2 button, D12 buzzer, A0/A1 LEDs as in step 1)

  !! FIRST test each motor ALONE (unplug the other motor's white plug from its
  !! board). Both must move the carriage UP with "u 5". If they turn opposite
  !! ways they fight each other and can strip the printed pinions.

  Position 0 = wherever the carriage is at power-up. Start in the MIDDLE.
  Max 50 mm per command. START during a move = EMERGENCY STOP.
  The home switch, if pressed while going down, also stops the motors.

  Serial commands (type, then Enter):
    u 10   -> UP 10 mm          (u alone = 5 mm)
    d 10   -> DOWN 10 mm        (d alone = 5 mm)
    t      -> ruler test: UP 50 mm, wait 3 s, DOWN 50 mm (back to the same mark)
    c      -> climb test: UP 10 mm at a time, 5 times, short pause each
    s 250  -> top speed in steps/s (50..600; robot uses 200)
    r      -> reverse direction (if "u" moves the carriage DOWN)
    k      -> keep coils powered after a move ON/OFF (robot: OFF)
    p      -> print position and settings

  Without a computer (battery only): each short press of START moves
  UP 20 mm, the next press DOWN 20 mm, and so on.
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
const float STEPS_PER_REV = 2038.0;    // full-step mode
const float PINION_TEETH  = 14.0;
const float MODULE_MM     = 1.0;
const float STEPS_PER_MM  = STEPS_PER_REV / (PI * MODULE_MM * PINION_TEETH);  // about 46.3
const float ACCEL_STEPS   = 1200;
const float MAX_MOVE_MM   = 50.0;
const float BUTTON_MOVE_MM = 20.0;

// FULL4WIRE pin order for 28BYJ-48 + ULN2003 is IN1, IN3, IN2, IN4
AccelStepper lift(AccelStepper::FULL4WIRE, PIN_IN1, PIN_IN3, PIN_IN2, PIN_IN4);

float speedSteps = 200;
bool  reversed   = false;
bool  keepPower  = false;
bool  nextButtonUp = true;

void beep(int ms) {
  digitalWrite(PIN_BUZZER, HIGH);
  delay(ms);
  digitalWrite(PIN_BUZZER, LOW);
}

bool buttonDown() { return digitalRead(PIN_BUTTON) == LOW; }

// Filtered inputs: must read LOW for a few ms in a row (motor noise is ignored).
unsigned long btnLowSince = 0, homeLowSince = 0;
bool btnLow = false, homeLow = false;
bool filtered(int pin, bool &low, unsigned long &since, unsigned long ms) {
  if (digitalRead(pin) == LOW) {
    if (!low) { low = true; since = millis(); }
    return millis() - since >= ms;
  }
  low = false;
  return false;
}
bool stopPressed() { return filtered(PIN_BUTTON, btnLow, btnLowSince, 30); }
bool homePressed() { return filtered(PIN_HOME, homeLow, homeLowSince, 5); }

float positionMm() { return (reversed ? -1 : 1) * lift.currentPosition() / STEPS_PER_MM; }

void printStatus() {
  Serial.print(F("Position: ")); Serial.print(positionMm(), 1);
  Serial.print(F(" mm (from power-up)   speed: ")); Serial.print(speedSteps, 0);
  Serial.print(F(" steps/s = ")); Serial.print(speedSteps / STEPS_PER_MM, 1);
  Serial.print(F(" mm/s   reversed: ")); Serial.print(reversed ? F("yes") : F("no"));
  Serial.print(F("   keep power: ")); Serial.println(keepPower ? F("ON") : F("OFF"));
}

// Relative move in mm (+ = up). Returns false if stopped (button or home switch).
bool moveMm(float mm) {
  mm = constrain(mm, -MAX_MOVE_MM, MAX_MOVE_MM);
  long steps = lround(mm * STEPS_PER_MM) * (reversed ? -1 : 1);
  Serial.print(mm >= 0 ? F("UP ") : F("DOWN ")); Serial.print(fabs(mm), 1);
  Serial.println(F(" mm ... (press START to stop)"));

  lift.setMaxSpeed(speedSteps);
  lift.setAcceleration(ACCEL_STEPS);
  lift.enableOutputs();
  lift.move(steps);
  btnLow = false; homeLow = false;
  digitalWrite(PIN_LED2, HIGH);                 // LED 2 = moving
  unsigned long t0 = millis();
  const __FlashStringHelper* why = NULL;
  while (lift.distanceToGo() != 0) {
    lift.run();
    if (stopPressed()) { why = F("STOPPED by button."); break; }
    if (mm < 0 && homePressed()) { why = F("STOPPED: home switch pressed (bottom reached)."); break; }
  }
  digitalWrite(PIN_LED2, LOW);
  if (why) {
    lift.setCurrentPosition(lift.currentPosition());   // stop right here
    Serial.println(why);
    beep(400);
    while (buttonDown()) delay(5);
    delay(50);
  } else {
    Serial.print(F("Done in ")); Serial.print((millis() - t0) / 1000.0, 1); Serial.println(F(" s"));
  }
  if (!keepPower) lift.disableOutputs();
  printStatus();
  return why == NULL;
}

void setup() {
  for (int p : OTHER_OUTPUTS) { pinMode(p, OUTPUT); digitalWrite(p, LOW); }
  pinMode(PIN_BUTTON, INPUT_PULLUP);
  pinMode(PIN_HOME, INPUT_PULLUP);
  pinMode(PIN_BUZZER, OUTPUT);
  pinMode(PIN_LED1, OUTPUT);
  pinMode(PIN_LED2, OUTPUT);
  digitalWrite(PIN_LED1, HIGH);                  // LED 1 = sketch running
  Serial.begin(115200);
  Serial.setTimeout(50);

  lift.disableOutputs();
  Serial.println(F("STEP 6: two lift motors. Start with the carriage in the MIDDLE."));
  Serial.println(F("Test each motor ALONE first (unplug the other one). Try 'u 5'."));
  printStatus();
  beep(150);
}

void loop() {
  // Button only (no computer needed): up 20, down 20, up 20 ...
  if (buttonDown()) {
    delay(30);
    if (buttonDown()) {
      while (buttonDown()) delay(5);
      delay(50);
      moveMm(nextButtonUp ? BUTTON_MOVE_MM : -BUTTON_MOVE_MM);
      nextButtonUp = !nextButtonUp;
      return;
    }
  }

  if (!Serial.available()) return;
  String s = Serial.readStringUntil('\n');
  s.trim();
  if (s.length() == 0) return;
  char c = s[0];
  String rest = s.substring(1); rest.trim();
  float n = rest.length() ? rest.toFloat() : 0;

  if (c == 'u')      moveMm(n > 0 ? n : 5);
  else if (c == 'd') moveMm(-(n > 0 ? n : 5));
  else if (c == 't') {
    Serial.println(F("Ruler test: mark the carriage position now."));
    if (moveMm(50)) {
      Serial.println(F("Measure: it should be exactly 50 mm higher. Going back in 3 s."));
      delay(3000);
      moveMm(-50);
      Serial.println(F("It should be back on the first mark."));
    }
  }
  else if (c == 'c') {
    Serial.println(F("Climb test: 5 x 10 mm up. Listen for clicking (= lost steps)."));
    for (int i = 0; i < 5; i++) {
      if (!moveMm(10)) break;
      delay(500);
    }
    Serial.println(F("Climb test done. Type 'd 50' to come back down."));
  }
  else if (c == 's') {
    if (n >= 50 && n <= 600) speedSteps = n;
    else Serial.println(F("Speed must be 50..600"));
    printStatus();
  }
  else if (c == 'r') { reversed = !reversed; printStatus(); }
  else if (c == 'k') {
    keepPower = !keepPower;
    if (keepPower) lift.enableOutputs(); else lift.disableOutputs();
    printStatus();
  }
  else if (c == 'p') printStatus();
  else Serial.println(F("Commands: u N, d N, t, c, s N, r, k, p"));
}
