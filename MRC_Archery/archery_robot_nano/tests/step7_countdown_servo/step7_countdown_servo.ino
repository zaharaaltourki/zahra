/*
  STEP 7 TEST: button -> red LED blinks 5 s -> servo to 0 deg + green LED
  Board: Arduino Nano. The stepper is NOT used: the bow stays at its height.

  Pins (same as the main robot code):
    D2  START button to GND
    D9  servo signal
    A0  red LED   (through 220 ohm to GND)
    A1  green LED (through 220 ohm to GND)
    If the colours are the other way round, swap PIN_RED and PIN_GREEN below.

  What it does:
    Power on      -> servo at 90 deg (latch closed), both LEDs off.
    Press START   -> red LED blinks for 5 s, then the green LED lights and the
                     servo opens SLOWLY from 90 to 0 deg (1 deg every
                     OPEN_STEP_MS, about 1.8 s). It stays there.
    Press again   -> servo back to 90 deg, green LED off (ready for the next try).

  !! 0 deg is 90 deg away from 90 deg. On the current latch arm the arm touches
  !! the cradle at about 60 deg from 90 (that is 30 deg). Check by hand that the
  !! arm is free all the way to 0 deg before you run this, or set SERVO_FIRE_DEG
  !! to 45 (the robot's safe value).
*/

#include <Servo.h>

const int PIN_BUTTON = 2;
const int PIN_SERVO  = 9;
const int PIN_RED    = A0;
const int PIN_GREEN  = A1;

const int SERVO_LOCK_DEG = 90;
const int SERVO_FIRE_DEG = 0;

const unsigned long COUNTDOWN_MS = 5000;
const unsigned long BLINK_MS     = 250;   // red LED on 0.25 s, off 0.25 s
// Opening speed: wait this long after each 1 deg step.
// 20 ms -> 90 deg in about 1.8 s. Bigger = slower (40 ms -> about 3.6 s).
const unsigned long OPEN_STEP_MS = 20;

// Stepper (D4-D7), sonar TRIG (D10) and buzzer (D12) held LOW: nothing else moves.
const int OTHER_OUTPUTS[] = {4, 5, 6, 7, 10, 12};

Servo trigger;
bool fired = false;

// Waits for one clean press and release of the button.
bool pressed() {
  if (digitalRead(PIN_BUTTON) != LOW) return false;
  delay(30);                                   // ignore contact bounce
  if (digitalRead(PIN_BUTTON) != LOW) return false;
  while (digitalRead(PIN_BUTTON) == LOW) delay(5);
  delay(30);                                   // bounce on release
  return true;
}

void setup() {
  for (int p : OTHER_OUTPUTS) { pinMode(p, OUTPUT); digitalWrite(p, LOW); }
  pinMode(PIN_BUTTON, INPUT_PULLUP);
  pinMode(PIN_RED, OUTPUT);
  pinMode(PIN_GREEN, OUTPUT);
  digitalWrite(PIN_RED, LOW);
  digitalWrite(PIN_GREEN, LOW);

  trigger.write(SERVO_LOCK_DEG);               // first pulse is already 90 deg
  trigger.attach(PIN_SERVO);
}

void loop() {
  if (!pressed()) return;

  if (fired) {                                 // second press: back to closed
    trigger.write(SERVO_LOCK_DEG);
    digitalWrite(PIN_GREEN, LOW);
    fired = false;
    return;
  }

  // 5 s of red blinking
  unsigned long t0 = millis();
  while (millis() - t0 < COUNTDOWN_MS) {
    bool on = ((millis() - t0) / BLINK_MS) % 2 == 0;
    digitalWrite(PIN_RED, on ? HIGH : LOW);
  }
  digitalWrite(PIN_RED, LOW);

  // green LED on, then open SLOWLY, 1 deg at a time, from LOCK to FIRE
  digitalWrite(PIN_GREEN, HIGH);
  int stepDir = (SERVO_FIRE_DEG < SERVO_LOCK_DEG) ? -1 : 1;
  for (int a = SERVO_LOCK_DEG; a != SERVO_FIRE_DEG; a += stepDir) {
    trigger.write(a);
    delay(OPEN_STEP_MS);
  }
  trigger.write(SERVO_FIRE_DEG);
  fired = true;
}
