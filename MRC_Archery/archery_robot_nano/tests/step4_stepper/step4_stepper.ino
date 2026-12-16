/*
  STEP 4 TEST: 28BYJ-48 lift stepper + ULN2003 (rack and pinion)
  Board: Arduino Nano. Serial Monitor at 115200 baud, line ending "Newline".
  Library: AccelStepper (Sketch > Include Library > Manage Libraries > "AccelStepper").

  Pins (same as the main robot code):
    D4 D5 D6 D7 -> ULN2003 IN1 IN2 IN3 IN4
    (D2 button, D12 buzzer, A0/A1 LEDs as in step 1)

  THE HOME SWITCH IS NOT USED HERE, so the robot does not know where the bottom
  or top is. Position 0 = wherever the carriage is at power-up.
  -> Start with the carriage somewhere in the MIDDLE of the rods.
  -> Moves are limited to 50 mm per command.
  -> Press START at any time during a move = EMERGENCY STOP.

  Commands (type, then Enter):
    u 10   -> move UP 10 mm        (u alone = 5 mm)
    d 10   -> move DOWN 10 mm      (d alone = 5 mm)
    t      -> ruler test: UP 50 mm, wait 3 s, DOWN 50 mm (back to the same mark)
    s 600  -> set top speed in steps/s (100..1200, robot uses 800)
    r      -> reverse direction (use it if "u" moves the carriage DOWN)
    k      -> keep the coils powered after a move ON/OFF (robot: OFF)
    p      -> print position, speed and settings
  This sketch does NOT move the servo.
*/

#include <AccelStepper.h>

const int PIN_BUTTON = 2;
const int PIN_IN1    = 4;
const int PIN_IN2    = 5;
const int PIN_IN3    = 6;
const int PIN_IN4    = 7;
const int PIN_BUZZER = 12;
const int PIN_LED1   = A0;
const int PIN_LED2   = A1;

// Pins of the parts we are NOT testing here: held LOW.
const int OTHER_OUTPUTS[] = {9, 10};   // servo, sonar TRIG

// Same mechanics as the main robot code.
const float STEPS_PER_REV = 4076.0;
const float PINION_TEETH  = 14.0;
const float MODULE_MM     = 1.0;
const float STEPS_PER_MM  = STEPS_PER_REV / (PI * MODULE_MM * PINION_TEETH);  // about 92.7
const float ACCEL_STEPS   = 1200;
const float MAX_MOVE_MM   = 50.0;

// HALF4WIRE pin order for 28BYJ-48 + ULN2003 is IN1, IN3, IN2, IN4
AccelStepper lift(AccelStepper::HALF4WIRE, PIN_IN1, PIN_IN3, PIN_IN2, PIN_IN4);

float speedSteps = 800;
bool  reversed   = false;
bool  keepPower  = false;

void beep(int ms) {
  digitalWrite(PIN_BUZZER, HIGH);
  delay(ms);
  digitalWrite(PIN_BUZZER, LOW);
}

bool buttonDown() { return digitalRead(PIN_BUTTON) == LOW; }

float positionMm() { return (reversed ? -1 : 1) * lift.currentPosition() / STEPS_PER_MM; }

void printStatus() {
  Serial.print(F("Position: ")); Serial.print(positionMm(), 1);
  Serial.print(F(" mm (from power-up)   speed: ")); Serial.print(speedSteps, 0);
  Serial.print(F(" steps/s = ")); Serial.print(speedSteps / STEPS_PER_MM, 1);
  Serial.print(F(" mm/s   reversed: ")); Serial.print(reversed ? F("yes") : F("no"));
  Serial.print(F("   keep power: ")); Serial.println(keepPower ? F("ON") : F("OFF"));
}

// Relative move in mm (+ = up). Returns false if stopped with the button.
bool moveMm(float mm) {
  mm = constrain(mm, -MAX_MOVE_MM, MAX_MOVE_MM);
  long steps = lround(mm * STEPS_PER_MM) * (reversed ? -1 : 1);
  Serial.print(mm >= 0 ? F("UP ") : F("DOWN ")); Serial.print(fabs(mm), 1);
  Serial.println(F(" mm ... (press START to stop)"));

  lift.setMaxSpeed(speedSteps);
  lift.setAcceleration(ACCEL_STEPS);
  lift.enableOutputs();
  lift.move(steps);
  digitalWrite(PIN_LED2, HIGH);                 // LED 2 = moving
  unsigned long t0 = millis();
  bool stopped = false;
  while (lift.distanceToGo() != 0) {
    lift.run();
    if (buttonDown()) { stopped = true; break; }
  }
  digitalWrite(PIN_LED2, LOW);
  if (stopped) {
    lift.setCurrentPosition(lift.currentPosition());   // stop right here, no ramp
    Serial.println(F("STOPPED by button."));
    beep(400);
    while (buttonDown()) delay(5);
  } else {
    Serial.print(F("Done in ")); Serial.print((millis() - t0) / 1000.0, 1); Serial.println(F(" s"));
  }
  if (!keepPower) lift.disableOutputs();         // coils off, gearbox holds the carriage
  printStatus();
  return !stopped;
}

void setup() {
  for (int p : OTHER_OUTPUTS) { pinMode(p, OUTPUT); digitalWrite(p, LOW); }
  pinMode(PIN_BUTTON, INPUT_PULLUP);
  pinMode(PIN_BUZZER, OUTPUT);
  pinMode(PIN_LED1, OUTPUT);
  pinMode(PIN_LED2, OUTPUT);
  digitalWrite(PIN_LED1, HIGH);                  // LED 1 = sketch running
  Serial.begin(115200);
  Serial.setTimeout(50);

  lift.disableOutputs();
  Serial.println(F("STEP 4: stepper. NO home switch: start with the carriage in the MIDDLE."));
  Serial.println(F("Try 'u 5' first. START = emergency stop during a move."));
  printStatus();
  beep(150);
}

void loop() {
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
  else if (c == 's') {
    if (n >= 100 && n <= 1200) speedSteps = n;
    else Serial.println(F("Speed must be 100..1200"));
    printStatus();
  }
  else if (c == 'r') { reversed = !reversed; printStatus(); }
  else if (c == 'k') {
    keepPower = !keepPower;
    if (keepPower) lift.enableOutputs(); else lift.disableOutputs();
    printStatus();
  }
  else if (c == 'p') printStatus();
  else Serial.println(F("Commands: u N, d N, t, s N, r, k, p"));
}
