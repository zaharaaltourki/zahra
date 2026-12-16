/*
  STEP 2 TEST: HC-SR04 ultrasonic sensor
  Board: Arduino Nano, USB cable only. Serial Monitor at 115200 baud.

  Pins (same as the main robot code):
    D10 HC-SR04 TRIG
    D11 HC-SR04 ECHO
    HC-SR04 VCC to 5V, GND to GND
    (D2 button, D12 buzzer, A0/A1 LEDs are used too, as in step 1)

  What it does:
    - Live mode: prints one reading every 0.2 s ("no echo" if nothing comes back).
      LED 1 on = a reading came back, LED 2 on = no echo.
    - Press START: takes 15 readings exactly like the robot will (median of the
      good ones), prints the result and which target position it matches
      (40/80/120/160) using the EXPECTED_CM table, and beeps:
        1 short beep  = sure, matched a position
        1 long beep   = unsure (robot would use the shot counter)
  This sketch does NOT move the stepper or the servo.
*/

const int PIN_BUTTON = 2;
const int PIN_TRIG   = 10;
const int PIN_ECHO   = 11;
const int PIN_BUZZER = 12;
const int PIN_LED1   = A0;
const int PIN_LED2   = A1;

// Pins of the parts we are NOT testing yet: held LOW so nothing moves.
const int OTHER_OUTPUTS[] = {4, 5, 6, 7, 9};   // ULN2003 IN1-IN4, servo

// Same values as the main robot code.
const char* DIST_NAME[4] = {"40 cm", "80 cm", "120 cm", "160 cm"};
float EXPECTED_CM[4] = {56.0, 96.0, 136.0, 176.0};
const float MATCH_TOLERANCE_CM = 15.0;
const int   SONAR_SAMPLES      = 15;
const int   SONAR_MIN_GOOD     = 8;

void beep(int ms) {
  digitalWrite(PIN_BUZZER, HIGH);
  delay(ms);
  digitalWrite(PIN_BUZZER, LOW);
}

float readOnceCm() {
  digitalWrite(PIN_TRIG, LOW);  delayMicroseconds(3);
  digitalWrite(PIN_TRIG, HIGH); delayMicroseconds(10);
  digitalWrite(PIN_TRIG, LOW);
  unsigned long us = pulseIn(PIN_ECHO, HIGH, 30000UL);   // 30 ms timeout (~5 m)
  if (us == 0) return -1;                                // no echo
  return us / 58.3;
}

// Same as the robot: 15 readings, keep 20..300 cm, return the median.
float readDistanceCm(int &goodCount, int &validCount) {
  float v[SONAR_SAMPLES];
  int n = 0;
  for (int i = 0; i < SONAR_SAMPLES; i++) {
    float d = readOnceCm();
    Serial.print(d < 0 ? F("  -") : F("  ")); if (d >= 0) Serial.print(d, 1);
    if (d > 20 && d < 300) v[n++] = d;
    delay(60);
  }
  Serial.println();
  validCount = n;
  goodCount = 0;
  if (n == 0) return -1;
  for (int i = 0; i < n; i++)
    for (int j = i + 1; j < n; j++)
      if (v[j] < v[i]) { float t = v[i]; v[i] = v[j]; v[j] = t; }
  float median = v[n / 2];
  for (int i = 0; i < n; i++) if (fabs(v[i] - median) <= 5) goodCount++;
  return median;
}

void fullMeasurement() {
  Serial.println(F("--- 15 readings (cm, '-' = no echo) ---"));
  int good, valid;
  float d = readDistanceCm(good, valid);
  Serial.print(F("Median: ")); Serial.print(d, 1);
  Serial.print(F(" cm   in range 20-300 cm: ")); Serial.print(valid);
  Serial.print(F("/15   within 5 cm of median: ")); Serial.println(good);

  if (d < 0 || good < SONAR_MIN_GOOD) {
    Serial.println(F("RESULT: UNSURE (too few agreeing readings)"));
    beep(600);
    return;
  }
  int best = -1; float bestErr = 1e9;
  for (int i = 0; i < 4; i++) {
    float err = fabs(d - EXPECTED_CM[i]);
    if (err < bestErr) { bestErr = err; best = i; }
  }
  if (bestErr > MATCH_TOLERANCE_CM) {
    Serial.print(F("RESULT: UNSURE (closest is ")); Serial.print(DIST_NAME[best]);
    Serial.print(F(" but ")); Serial.print(bestErr, 1); Serial.println(F(" cm off)"));
    beep(600);
  } else {
    Serial.print(F("RESULT: target at ")); Serial.print(DIST_NAME[best]);
    Serial.print(F(" (")); Serial.print(bestErr, 1); Serial.println(F(" cm from expected)"));
    beep(80);
  }
  Serial.println();
}

void setup() {
  for (int p : OTHER_OUTPUTS) { pinMode(p, OUTPUT); digitalWrite(p, LOW); }
  pinMode(PIN_BUTTON, INPUT_PULLUP);
  pinMode(PIN_TRIG, OUTPUT);
  pinMode(PIN_ECHO, INPUT);
  pinMode(PIN_BUZZER, OUTPUT);
  pinMode(PIN_LED1, OUTPUT);
  pinMode(PIN_LED2, OUTPUT);
  Serial.begin(115200);
  Serial.println(F("STEP 2: ultrasonic sensor. Live readings below."));
  Serial.println(F("Press START for a full 15-reading measurement."));
  beep(150);
}

void loop() {
  if (digitalRead(PIN_BUTTON) == LOW) {
    delay(30);
    if (digitalRead(PIN_BUTTON) == LOW) {
      while (digitalRead(PIN_BUTTON) == LOW) delay(5);
      fullMeasurement();
      return;
    }
  }
  float d = readOnceCm();
  if (d < 0) Serial.println(F("no echo"));
  else { Serial.print(d, 1); Serial.println(F(" cm")); }
  digitalWrite(PIN_LED1, d >= 0 ? HIGH : LOW);
  digitalWrite(PIN_LED2, d <  0 ? HIGH : LOW);
  delay(200);
}
