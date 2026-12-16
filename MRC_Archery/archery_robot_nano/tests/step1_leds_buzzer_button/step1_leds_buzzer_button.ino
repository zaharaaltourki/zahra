/*
  STEP 1 TEST: 2 LEDs + buzzer + START button
  Board: Arduino Nano, USB cable only (no battery needed for this test).
  Open Tools > Serial Monitor at 115200 baud.

  Pins (same as the main robot code):
    D2  START button to GND
    D12 buzzer +   (buzzer - to GND)
    A0  LED 1 (through 220 ohm to GND)
    A1  LED 2 (through 220 ohm to GND)

  What you should see:
    1) At power-up: LED 1 on 0.5 s, LED 2 on 0.5 s, then one short beep.
    2) Press START: short beep, and the LEDs step through
       LED1 -> LED2 -> both -> off -> LED1 ...
       The Serial Monitor prints "Button pressed (n)".
    3) Hold START: the Serial Monitor prints "held" every second.
  This sketch does NOT move the stepper or the servo.
*/

const int PIN_BUTTON = 2;
const int PIN_BUZZER = 12;
const int PIN_LED1   = A0;
const int PIN_LED2   = A1;

// Pins of the parts we are NOT testing yet: held LOW so nothing moves.
const int OTHER_OUTPUTS[] = {4, 5, 6, 7, 9, 10};   // ULN2003 IN1-IN4, servo, TRIG

int presses = 0;

void beep(int ms) {
  digitalWrite(PIN_BUZZER, HIGH);
  delay(ms);
  digitalWrite(PIN_BUZZER, LOW);
}

void setLeds(bool a, bool b) {
  digitalWrite(PIN_LED1, a ? HIGH : LOW);
  digitalWrite(PIN_LED2, b ? HIGH : LOW);
}

void setup() {
  for (int p : OTHER_OUTPUTS) { pinMode(p, OUTPUT); digitalWrite(p, LOW); }
  pinMode(PIN_BUTTON, INPUT_PULLUP);
  pinMode(PIN_BUZZER, OUTPUT);
  pinMode(PIN_LED1, OUTPUT);
  pinMode(PIN_LED2, OUTPUT);
  Serial.begin(115200);
  Serial.println(F("STEP 1: LEDs + buzzer + button"));

  Serial.println(F("LED 1 on"));  setLeds(true, false);  delay(500);
  Serial.println(F("LED 2 on"));  setLeds(false, true);  delay(500);
  setLeds(false, false);
  Serial.println(F("Beep"));      beep(150);
  Serial.println(F("Now press START."));
}

void loop() {
  if (digitalRead(PIN_BUTTON) == LOW) {          // pressed (button pulls D2 to GND)
    delay(30);                                   // ignore contact bounce
    if (digitalRead(PIN_BUTTON) == LOW) {
      presses++;
      Serial.print(F("Button pressed (")); Serial.print(presses); Serial.println(F(")"));
      beep(60);
      switch (presses % 4) {
        case 1: setLeds(true,  false); break;
        case 2: setLeds(false, true);  break;
        case 3: setLeds(true,  true);  break;
        case 0: setLeds(false, false); break;
      }
      unsigned long t0 = millis();
      while (digitalRead(PIN_BUTTON) == LOW) {   // wait for release
        if (millis() - t0 >= 1000) { Serial.println(F("held")); t0 = millis(); }
        delay(5);
      }
      delay(30);                                 // bounce on release
    }
  }
}
