/*
 * AURORA-VX physical HIL fault and annunciation panel.
 *
 * This Arduino is support equipment, not the flight controller. It sends
 * human-readable panel events to the MATLAB host over a separate USB serial
 * connection. The host decides which versioned binary HIL fault command to
 * send to the avionics target.
 */

const uint8_t GNSS_BUTTON = 2;
const uint8_t ROTOR_BUTTON = 3;
const uint8_t RESET_BUTTON = 4;
const uint8_t SAFE_LAND_BUTTON = 5;
const uint8_t NOMINAL_LED = 8;
const uint8_t CAUTION_LED = 9;
const uint8_t FAULT_LED = 10;

bool previousState[4] = {true, true, true, true};
uint32_t lastChangeMs[4] = {0, 0, 0, 0};
const uint8_t buttons[4] = {GNSS_BUTTON, ROTOR_BUTTON, RESET_BUTTON, SAFE_LAND_BUTTON};
const char *events[4] = {"GNSS_LOSS", "ROTOR_DEGRADE", "TARGET_RESET", "SAFE_LAND"};

void setup() {
  Serial.begin(115200);
  for (uint8_t index = 0; index < 4; ++index) {
    pinMode(buttons[index], INPUT_PULLUP);
  }
  pinMode(NOMINAL_LED, OUTPUT);
  pinMode(CAUTION_LED, OUTPUT);
  pinMode(FAULT_LED, OUTPUT);
  digitalWrite(NOMINAL_LED, HIGH);
  Serial.println("AURORA_PANEL,1,READY");
}

void loop() {
  const uint32_t now = millis();
  for (uint8_t index = 0; index < 4; ++index) {
    const bool current = digitalRead(buttons[index]);
    if (current != previousState[index] && now - lastChangeMs[index] >= 30) {
      lastChangeMs[index] = now;
      previousState[index] = current;
      if (!current) {
        Serial.print("PANEL_EVENT,");
        Serial.print(events[index]);
        Serial.print(",");
        Serial.println(now);
      }
    }
  }
  if (Serial.available()) {
    const char command = Serial.read();
    if (command == 'N') {
      digitalWrite(NOMINAL_LED, HIGH); digitalWrite(CAUTION_LED, LOW); digitalWrite(FAULT_LED, LOW);
    } else if (command == 'C') {
      digitalWrite(NOMINAL_LED, LOW); digitalWrite(CAUTION_LED, HIGH); digitalWrite(FAULT_LED, LOW);
    } else if (command == 'F') {
      digitalWrite(NOMINAL_LED, LOW); digitalWrite(CAUTION_LED, LOW); digitalWrite(FAULT_LED, HIGH);
    }
  }
}
