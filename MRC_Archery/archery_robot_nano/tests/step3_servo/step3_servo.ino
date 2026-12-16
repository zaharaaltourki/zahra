/*
  STEP 3 TEST: MG90S trigger servo
  Board: Arduino Nano. Serial Monitor at 115200 baud, line ending "Newline".
  TAKE THE RUBBER BAND OFF before this test.

  Pins (same as the main robot code):
    D9  servo signal (orange/yellow wire), servo + to 5V, servo - to GND
    (D2 button, D12 buzzer, A0/A1 LEDs as in step 1)

  What it does:
    - At power-up the servo goes to LOCK (90 deg) and stays there.
    - Press START: one FIRE cycle exactly like the robot:
        FIRE (45 deg), wait 0.4 s, back to LOCK (90 deg). LED 2 lights while open.
    - Serial Monitor commands (type, then Enter):
        f        -> fire cycle (same as START)
        l        -> go to LOCK
        60       -> go to 60 deg and stay (any number 40..140)
      Angles are limited to 40..140 deg (LOCK +-50) so the arm can never hit
      the cradle (it touches at 60 deg away from LOCK).
  This sketch does NOT move the stepper.
*/

#include <Servo.h>

const int PIN_BUTTON = 2;
const int PIN_SERVO  = 9;
const int PIN_BUZZER = 12;
const int PIN_LED1   = A0;
const int PIN_LED2   = A1;

// Pins of the parts we are NOT testing yet: held LOW so nothing moves.
const int OTHER_OUTPUTS[] = {4, 5, 6, 7, 10};   // ULN2003 IN1-IN4, sonar TRIG

// Same values as the main robot code.
const int SERVO_LOCK_DEG = 90;
const int SERVO_FIRE_DEG = 45;
const int SERVO_MIN_DEG  = SERVO_LOCK_DEG - 50;
const int SERVO_MAX_DEG  = SERVO_LOCK_DEG + 50;

Servo trigger;
int fires = 0;

void beep(int ms) {
  digitalWrite(PIN_BUZZER, HIGH);
  delay(ms);
  digitalWrite(PIN_BUZZER, LOW);
}

void goTo(int deg) {
  deg = constrain(deg, SERVO_MIN_DEG, SERVO_MAX_DEG);
  trigger.write(deg);
  digitalWrite(PIN_LED1, deg == SERVO_LOCK_DEG ? HIGH : LOW);   // LED 1 = locked
  digitalWrite(PIN_LED2, deg == SERVO_LOCK_DEG ? LOW : HIGH);   // LED 2 = open
  Serial.print(F("Servo -> ")); Serial.print(deg); Serial.println(F(" deg"));
}

void fire() {
  fires++;
  Serial.print(F("FIRE #")); Serial.println(fires);
  beep(60);
  goTo(SERVO_FIRE_DEG);
  delay(400);                    // same as the robot
  goTo(SERVO_LOCK_DEG);
}

void setup() {
  for (int p : OTHER_OUTPUTS) { pinMode(p, OUTPUT); digitalWrite(p, LOW); }
  pinMode(PIN_BUTTON, INPUT_PULLUP);
  pinMode(PIN_BUZZER, OUTPUT);
  pinMode(PIN_LED1, OUTPUT);
  pinMode(PIN_LED2, OUTPUT);
  Serial.begin(115200);
  Serial.setTimeout(50);

  trigger.write(SERVO_LOCK_DEG);   // first pulse is already LOCK
  trigger.attach(PIN_SERVO);
  goTo(SERVO_LOCK_DEG);

  Serial.println(F("STEP 3: servo. Press START to fire, or type f / l / an angle."));
  beep(150);
}

void loop() {
  if (digitalRead(PIN_BUTTON) == LOW) {
    delay(30);
    if (digitalRead(PIN_BUTTON) == LOW) {
      while (digitalRead(PIN_BUTTON) == LOW) delay(5);
      fire();
    }
  }

  if (Serial.available()) {
    String s = Serial.readStringUntil('\n');
    s.trim();
    if (s.length() == 0) return;
    if (s == "f")      fire();
    else if (s == "l") goTo(SERVO_LOCK_DEG);
    else if (isDigit(s[0])) {
      int deg = s.toInt();
      if (deg < SERVO_MIN_DEG || deg > SERVO_MAX_DEG) {
        Serial.print(F("Limited to ")); Serial.print(SERVO_MIN_DEG);
        Serial.print(F("..")); Serial.println(SERVO_MAX_DEG);
      }
      goTo(deg);
    } else {
      Serial.println(F("Commands: f = fire, l = lock, 40..140 = angle"));
    }
  }
}
