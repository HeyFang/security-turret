#include <Servo.h>

// --- Pin Definitions ---
#define PIR_PIN     7
#define TRIG_PIN    10
#define ECHO_PIN    11
#define SERVO_PIN   9
#define LED_PIN     6

// --- Config ---
#define MAX_RANGE   50    // cm — alert threshold
#define SCAN_STEP   5     // degrees per step
#define STEP_DELAY  80    // ms between steps

Servo scanServo;

bool systemAwake = false;
int  currentAngle = 0;
int  scanDir = 1;  // 1 = forward, -1 = reverse

// --- Ultrasonic read ---
long readDistanceCM() {
  digitalWrite(TRIG_PIN, LOW);
  delayMicroseconds(2);
  digitalWrite(TRIG_PIN, HIGH);
  delayMicroseconds(10);
  digitalWrite(TRIG_PIN, LOW);
  long duration = pulseIn(ECHO_PIN, HIGH, 30000); // 30ms timeout
  if (duration == 0) return 999; // out of range
  return duration / 58;
}

void setup() {
  Serial.begin(9600);
  pinMode(PIR_PIN, INPUT);
  pinMode(TRIG_PIN, OUTPUT);
  pinMode(ECHO_PIN, INPUT);
  pinMode(LED_PIN, OUTPUT);
  scanServo.attach(SERVO_PIN);
  scanServo.write(90); // center position
  delay(500);
  Serial.println("BOOT");
}

void loop() {
  bool pirTriggered = digitalRead(PIR_PIN);

  if (!systemAwake && pirTriggered) {
    systemAwake = true;
    // Blink LED twice to signal wake
    for (int i = 0; i < 2; i++) {
      digitalWrite(LED_PIN, HIGH); delay(150);
      digitalWrite(LED_PIN, LOW);  delay(150);
    }
    currentAngle = 0;
    scanDir = 1;
    Serial.println("WAKE");
  }

  if (systemAwake) {
    scanServo.write(currentAngle);
    delay(STEP_DELAY);

    long dist = readDistanceCM();

    // Send data to Processing: "angle,distance"
    Serial.print(currentAngle);
    Serial.print(",");
    Serial.println(dist);

    if (dist < MAX_RANGE) {
      // Lock on — servo stays, LED on
      digitalWrite(LED_PIN, HIGH);
      Serial.print("ALERT,");
      Serial.print(currentAngle);
      Serial.print(",");
      Serial.println(dist);
      delay(2000); // hold for 2 seconds
      digitalWrite(LED_PIN, LOW);
    }

    // Advance angle
    currentAngle += (SCAN_STEP * scanDir);

    // Bounce at edges — sweep back and forth
    if (currentAngle >= 180) { currentAngle = 180; scanDir = -1; }
    if (currentAngle <= 0)   { currentAngle = 0;   scanDir = 1;
      // One full sweep done — check if PIR still active
      if (!digitalRead(PIR_PIN)) {
        systemAwake = false;
        scanServo.write(90);
        Serial.println("IDLE");
      }
    }
  }
}