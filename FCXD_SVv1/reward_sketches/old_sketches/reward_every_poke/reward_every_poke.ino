// reward_every_poke.ino
// Runs the reward pump every time the IR beam is broken,
// at most once per second (LOCKOUT_MS).
//
// Same wiring and serial log format as reward_sketch.ino, minus the
// variable-interval timer. Pin 7 "interval_check" is held LOW and an
// "interval_check" state-0 line is logged after each reward, exactly like
// reward_sketch.ino, so the .txt log has the same lines.
// Each event goes to the Python program as one JSON line:
//   {"pin_name": "...", "pin": N, "state": 0/1, "time": <millis>}

// ---------- Pins ----------
const int IR_beam_check   = 3;   // IR break-beam receiver
const int reward_delivery = 4;   // pump driver
const int pin10           = 10;  // start TTL: rewards only while this is HIGH
const int interval_check  = 7;   // held LOW; logged after each reward to match reward_sketch's log

// ---------- Settings ----------
const int BEAM_BROKEN = LOW;   // beam reads LOW when broken; flip to HIGH if your sensor is the other way round
const int PUMP_ON     = LOW;   // pump driver is active-LOW
const int PUMP_OFF    = HIGH;

const unsigned long PUMP_MS     = 600;   // pump run time per reward
const unsigned long LOCKOUT_MS  = 1000;  // min time between reward starts; 0 = reward every break
const unsigned long DEBOUNCE_MS = 10;    // beam must hold a new state this long to count

const bool REQUIRE_START_TTL = true;     // false = ignore pin 10 (handy for bench testing)

// ---------- State ----------
bool pumpRunning = false;
unsigned long rewardStartMs = 0;
unsigned long rewardCount = 0;

int beamState;                 // debounced beam level
int beamLastRaw;
unsigned long beamChangedMs = 0;

bool first_ttl = true;

// Send one event to the Python program over serial
void send_to_python(const char *pinName, int pin, int state) {
  Serial.print("{\"pin_name\": \"");
  Serial.print(pinName);
  Serial.print("\", \"pin\": ");
  Serial.print(pin);
  Serial.print(", \"state\": ");
  Serial.print(state);
  Serial.print(", \"time\": ");
  Serial.print(millis());
  Serial.println("}");
}

void startPump(unsigned long now) {
  digitalWrite(reward_delivery, PUMP_ON);
  pumpRunning = true;
  rewardStartMs = now;
  rewardCount++;
  send_to_python("reward_delivery", reward_delivery, PUMP_ON);
}

void stopPump() {
  digitalWrite(reward_delivery, PUMP_OFF);
  pumpRunning = false;
  send_to_python("reward_delivery", reward_delivery, PUMP_OFF);
}

void setup() {
  // Set the pump pin's level before making it an output so the pump never blips on at boot
  digitalWrite(reward_delivery, PUMP_OFF);
  pinMode(reward_delivery, OUTPUT);

  pinMode(interval_check, OUTPUT);
  digitalWrite(interval_check, LOW);

  pinMode(IR_beam_check, INPUT_PULLUP);
  pinMode(pin10, INPUT);

  Serial.begin(9600);

  beamState = digitalRead(IR_beam_check);
  beamLastRaw = beamState;
}

void loop() {
  unsigned long now = millis();

  // ----- Start TTL gate -----
  bool active = !REQUIRE_START_TTL || digitalRead(pin10) == HIGH;
  if (active && REQUIRE_START_TTL && first_ttl) {
    send_to_python("start_ttl", pin10, HIGH);
    first_ttl = false;
  }

  // ----- Debounce the beam (always, so the state is current when the session starts) -----
  int raw = digitalRead(IR_beam_check);
  if (raw != beamLastRaw) {
    beamLastRaw = raw;
    beamChangedMs = now;
  }
  bool beamChanged = false;
  if (raw != beamState && now - beamChangedMs >= DEBOUNCE_MS) {
    beamState = raw;
    beamChanged = true;
  }

  if (!active) {
    // Session not running: make sure the pump is off and ignore the beam
    if (pumpRunning) stopPump();
    return;
  }

  // ----- Log beam changes and reward each new break -----
  if (beamChanged) {
    send_to_python("IR_beam_check", IR_beam_check, beamState);

    bool lockoutOver = (rewardCount == 0) || (now - rewardStartMs >= LOCKOUT_MS);
    if (beamState == BEAM_BROKEN && !pumpRunning && lockoutOver) {
      startPump(now);
    }
  }

  // ----- Turn the pump off once its time is up (non-blocking) -----
  if (pumpRunning && now - rewardStartMs >= PUMP_MS) {
    stopPump();
    // Same line reward_sketch.ino writes after every reward
    digitalWrite(interval_check, LOW);
    send_to_python("interval_check", interval_check, LOW);
  }
}
