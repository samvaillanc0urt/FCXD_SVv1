// reward_fcxd.ino  -  FCXD reward Arduino: both reward schedules in one sketch
// =============================================================================
// Upload this once. FCXD_SVv1 tells it which schedule to run at the start of
// every session, over the same USB cable it reads the log from, so switching
// schedules no longer means uploading another sketch.
//
//   vi          The original variable-interval schedule (reward_sketch.ino).
//               Intervals 1, 4, 8, 12, 18, 24, 31, 41, 57, 99 s, in this order,
//               then from the start again. When an interval is over, the pump
//               runs 600 ms as soon as the beam is broken (right away if the
//               mouse is already in the port). Then a 5 s timeout, then the
//               next interval.
// SV, December 8, 2026: I changed
//   every_poke  Same as reward_every_poke.ino: 600 ms of pump at every new
//               beam break, at most one reward start per second.
// to this (no 1 s limit any more, see LOCKOUT_MS below):
//   every_poke  600 ms of pump at every new beam break that starts after the
//               previous pump has stopped (a poke during the 600 ms is ignored).
// SV, December 8, 2026: and back to the first text (v1.7.8: the 1 s limit is back, see LOCKOUT_MS):
//   every_poke  Same as reward_every_poke.ino: 600 ms of pump at every new
//               beam break, at most one reward start per second.
//
//
// Default: until a SCHEDULE command arrives it runs DEFAULT_SCHEDULE (vi), so on
// its own it behaves like reward_sketch.ino. FCXD_SVv1 always sends a command
// and checks the answer.
//
// Rewards only while pin 10 (start TTL from FCXD_SVv1's control Arduino D10)
// is HIGH.
//
// Wiring (same as before): 3 = IR beam in (LOW = broken), 4 = pump out
// (on = LOW), 10 = start TTL in, 7 = interval_check out (not wired on the rig).
//
// Serial, 9600 baud
//   Arduino -> PC: one JSON line per event, the same lines as the old sketches:
//     {"pin_name": "reward_delivery", "pin": 4, "state": 0, "time": 101965}
//     "time" = millis() when the event happened. (The old sketches wrote the
//     time the line was printed, up to ~70 ms later.)
//   PC -> Arduino: one command per line, ending in \n or \r (any case):
//     SCHEDULE vi           run the VI schedule
//     SCHEDULE every_poke   run the every-poke schedule
//     SCHEDULE              only report the schedule in effect
//   Each command is answered with the schedule now in effect:
//     {"pin_name": "schedule_every_poke", "pin": 0, "state": 2, "time": 2047}
//   The same line is logged right after start_ttl, so every .txt says which
//   schedule ran. The schedule can only change while pin 10 is LOW.
//   At power-up/reset it sends {"pin_name": "reward_fcxd_ready", ...} once.
//   Full protocol, differences from the old sketches and the rig test plan:
//   SPEC.md (FCXD Pipeline\FCXD_SVv1\dev\reward_schedule).
// =============================================================================

// ---------- Pins ----------
const int IR_beam_check   = 3;   // IR break-beam receiver
const int reward_delivery = 4;   // pump driver
const int interval_check  = 7;   // status output (see VI_RAISE_INTERVAL_CHECK)
const int pin10           = 10;  // start TTL: rewards only while this is HIGH

// ---------- Settings ----------
const int BEAM_BROKEN = LOW;     // beam reads LOW when broken; flip to HIGH if your sensor is the other way round
const int PUMP_ON     = LOW;     // pump driver is active-LOW
const int PUMP_OFF    = HIGH;

const unsigned long PUMP_MS     = 600;   // pump run time per reward (both schedules)
const unsigned long DEBOUNCE_MS = 10;    // beam and pin 10 must hold a new level this long

// every_poke
// SV, December 8, 2026: I changed
// const unsigned long LOCKOUT_MS = 1000;   // min time between reward starts
// to this (Sam on the rig, 12-08: "i selected reward delivered every poke but reward was not delivered every poke".
// Test3 had 25 pokes and 19 pumps; all 6 misses came 0.87-0.98 s after the previous pump started. Asked to keep the
// 1 s limit or remove it, his answer read as remove; no reply to the 5-minute check, so removed. 0 = no limit: a new
// beam break gets a reward as soon as the previous 600 ms pump has stopped. Set it back to 1000 to restore the limit):
// const unsigned long LOCKOUT_MS = 0;      // min time between reward starts (0 = none, the pump time still applies)
// SV, December 8, 2026: I changed it back to this (v1.7.8. Sam, asked whether Fib.PMA ran with the 1 s limit: "if so
// keep it. this is probably so the reward port doesn't overflow". It did: reward_every_poke.ino had it, and so did this
// sketch until 1.7.7):
const unsigned long LOCKOUT_MS = 1000;   // min time between reward starts
//

// vi
const unsigned int  VI_INTERVAL_S[] = {1, 4, 8, 12, 18, 24, 31, 41, 57, 99};
const unsigned int  VI_COUNT        = sizeof(VI_INTERVAL_S) / sizeof(VI_INTERVAL_S[0]);
const unsigned long VI_TIMEOUT_MS   = 5000;   // after each reward, before the next interval starts
// reward_sketch.ino meant to raise pin 7 when an interval was over, but a bug
// kept it LOW: its logs never have an "interval_check" state-1 line.
// false = same log as reward_sketch.ino.
// true  = pin 7 goes HIGH (+ a state-1 line) when a reward becomes available,
//         and LOW again after the reward.
const bool VI_RAISE_INTERVAL_CHECK = false;

// schedules (= "state" of the schedule_... line)
const int SCHED_VI         = 1;
const int SCHED_EVERY_POKE = 2;
const int DEFAULT_SCHEDULE = SCHED_VI;   // runs until a SCHEDULE command arrives
const int PROTOCOL_VERSION = 1;          // "state" of the reward_fcxd_ready line

// ---------- Log queue ----------
// Events go into a small queue with the time they happened, and are sent as
// fast as the 9600-baud port allows (~65 ms per line) without ever making the
// loop wait. The old sketches waited inside Serial.print, which stretched or
// shortened rewards and delayed the logged times.
// Beam lines may fill only BEAM_SLOTS of the queue, so pump and session lines
// always fit. If the beam changes faster than lines can be sent (~15/s for
// seconds on end, e.g. a flickering sensor), beam changes are merged: the log
// keeps the current beam level, followed by a "beam_merged" line saying how
// many changes were not logged one by one.
const uint8_t L_START_TTL = 0, L_BEAM = 1, L_PUMP = 2, L_INTERVAL = 3,
              L_SCHEDULE = 4, L_READY = 5, L_REJECTED = 6, L_MERGED = 7, L_OVERFLOW = 8;

struct LogLine {
  uint8_t kind;
  uint16_t state;
  unsigned long time;            // millis() when the event happened
};

const uint8_t QUEUE_LEN  = 32;
const uint8_t BEAM_SLOTS = 24;
LogLine logQueue[QUEUE_LEN];
uint8_t qHead = 0, qCount = 0;
uint16_t lostLines = 0;          // lines that found the queue full (should never happen; reported in a log_overflow line)
unsigned long lostSince = 0;
uint16_t beamChanges = 0;        // beam changes in this session since the last beam line

char outBuf[96];                 // the line being sent
uint8_t outLen = 0, outPos = 0;

// ---------- Commands from the PC ----------
char cmdBuf[32];
uint8_t cmdLen = 0;
bool cmdTooLong = false;
const uint16_t REJECT_UNKNOWN = 1, REJECT_SESSION_RUNNING = 2, REJECT_TOO_LONG = 3;

// ---------- Inputs (debounced) ----------
struct Input {
  uint8_t pin;
  uint8_t level;                 // debounced level
  uint8_t raw;                   // last raw reading
  unsigned long since;           // when 'raw' was first seen
};
Input beam = {IR_beam_check, HIGH, HIGH, 0};
Input ttl  = {pin10, LOW, LOW, 0};

// ---------- State ----------
int schedule = DEFAULT_SCHEDULE;
bool sessionActive = false;      // debounced pin 10
unsigned long sessionStart = 0;  // when pin 10 went HIGH
bool firstTTL = true;            // start_ttl is logged once per power-up/reset, like the old sketches
uint8_t beamLogged = (BEAM_BROKEN == LOW) ? HIGH : LOW;   // last beam level written to the log
bool pumpRunning = false;
unsigned long pumpStartMs = 0;
bool anyReward = false;
bool intervalHigh = false;       // pin 7 level

const uint8_t VI_IDLE = 0, VI_WAIT = 1, VI_ARMED = 2, VI_PUMP = 3, VI_TIMEOUT = 4;
uint8_t viState = VI_IDLE;
uint8_t viIndex = 0;             // next entry of VI_INTERVAL_S
unsigned long viT0 = 0;          // start of the current interval or timeout
unsigned long viWaitMs = 0;      // length of the current interval

// ---------- Log output ----------
void logLine(uint8_t kind, uint16_t state, unsigned long t) {
  if (qCount >= QUEUE_LEN) {               // queue full: count the line, report it later
    if (lostLines == 0) lostSince = t;
    if (lostLines < 65535) lostLines++;
    return;
  }
  LogLine &e = logQueue[(qHead + qCount) % QUEUE_LEN];
  e.kind = kind;
  e.state = state;
  e.time = t;
  qCount++;
}

void appendText(const char *s) {
  while (*s && outLen < sizeof(outBuf) - 1) outBuf[outLen++] = *s++;
}

void appendNumber(unsigned long v) {
  char digits[10];
  uint8_t n = 0;
  do {
    digits[n++] = '0' + (v % 10);
    v /= 10;
  } while (v > 0);
  while (n > 0 && outLen < sizeof(outBuf) - 1) outBuf[outLen++] = digits[--n];
}

const char *scheduleName(uint16_t s) {
  return (s == SCHED_EVERY_POKE) ? "every_poke" : "vi";
}

// Same text as the old sketches' send_to_python():
// {"pin_name": "...", "pin": N, "state": S, "time": T} + CR LF
void formatLine(const LogLine &e) {
  int pin = 0;
  outLen = 0;
  outPos = 0;
  appendText("{\"pin_name\": \"");
  switch (e.kind) {
    case L_START_TTL: appendText("start_ttl");       pin = pin10;           break;
    case L_BEAM:      appendText("IR_beam_check");   pin = IR_beam_check;   break;
    case L_PUMP:      appendText("reward_delivery"); pin = reward_delivery; break;
    case L_INTERVAL:  appendText("interval_check");  pin = interval_check;  break;
    case L_SCHEDULE:  appendText("schedule_"); appendText(scheduleName(e.state)); break;
    case L_READY:     appendText("reward_fcxd_ready"); break;
    case L_REJECTED:  appendText("command_rejected");  break;
    case L_MERGED:    appendText("beam_merged");       break;
    default:          appendText("log_overflow");      break;
  }
  appendText("\", \"pin\": ");
  appendNumber(pin);
  appendText(", \"state\": ");
  appendNumber(e.state);
  appendText(", \"time\": ");
  appendNumber(e.time);
  appendText("}\r\n");
}

// Hand Serial as much as fits in its buffer right now; never waits.
void serviceOutput() {
  while (true) {
    if (outPos >= outLen) {                // previous line fully handed over
      if (qCount == 0) return;
      formatLine(logQueue[qHead]);
      qHead = (qHead + 1) % QUEUE_LEN;
      qCount--;
      if (lostLines > 0) {                 // room again: say how many lines were lost
        uint16_t n = lostLines;
        lostLines = 0;
        logLine(L_OVERFLOW, n, lostSince);
      }
    }
    int room = Serial.availableForWrite();
    if (room <= 0) return;
    int n = outLen - outPos;
    if (n > room) n = room;
    Serial.write((const uint8_t *)(outBuf + outPos), n);
    outPos += n;
  }
}

// ---------- Pump and pin 7 ----------
void setIntervalCheck(uint8_t level, unsigned long t) {
  digitalWrite(interval_check, level);
  intervalHigh = (level == HIGH);
  logLine(L_INTERVAL, level, t);
}

void startPump(unsigned long now) {
  digitalWrite(reward_delivery, PUMP_ON);
  pumpRunning = true;
  pumpStartMs = now;
  anyReward = true;
  logLine(L_PUMP, PUMP_ON, now);
}

void stopPump(unsigned long now) {
  digitalWrite(reward_delivery, PUMP_OFF);
  pumpRunning = false;
  logLine(L_PUMP, PUMP_OFF, now);
  setIntervalCheck(LOW, now);              // both old sketches log interval_check 0 after every reward
  if (schedule == SCHED_VI) {              // VI: 5 s timeout, then the next interval
    viState = VI_TIMEOUT;
    viT0 = now;
  }
}

// ---------- VI schedule ----------
void startNextInterval(unsigned long t0) {
  viWaitMs = (unsigned long)VI_INTERVAL_S[viIndex] * 1000UL;
  viIndex = (viIndex + 1) % VI_COUNT;
  viT0 = t0;
  viState = VI_WAIT;
}

void runVI(unsigned long now) {
  switch (viState) {
    case VI_IDLE:
      startNextInterval(now);
      break;
    case VI_WAIT:
      if (now - viT0 >= viWaitMs) {
        viState = VI_ARMED;
        if (VI_RAISE_INTERVAL_CHECK) setIntervalCheck(HIGH, viT0 + viWaitMs);
      }
      break;
    case VI_ARMED:
      if (VI_RAISE_INTERVAL_CHECK && !intervalHigh) setIntervalCheck(HIGH, now);   // after a pause
      if (beam.level == BEAM_BROKEN) {     // level, not edge: a mouse already in the port is rewarded at once
        startPump(now);
        viState = VI_PUMP;
      }
      break;
    case VI_PUMP:                          // stopPump() moves on to VI_TIMEOUT
      break;
    case VI_TIMEOUT:
      if (now - viT0 >= VI_TIMEOUT_MS) startNextInterval(viT0 + VI_TIMEOUT_MS);
      break;
  }
}

// ---------- every_poke schedule ----------
void runEveryPoke(bool beamChanged, unsigned long now) {
  if (beamChanged && beam.level == BEAM_BROKEN && !pumpRunning) {
    bool lockoutOver = !anyReward || (now - pumpStartMs >= LOCKOUT_MS);
    if (lockoutOver) startPump(now);
  }
}

// ---------- Commands ----------
bool sameText(const char *a, const char *b) {     // case-insensitive
  while (*a && *b) {
    char ca = *a++, cb = *b++;
    if (ca >= 'A' && ca <= 'Z') ca += 'a' - 'A';
    if (cb >= 'A' && cb <= 'Z') cb += 'a' - 'A';
    if (ca != cb) return false;
  }
  return *a == *b;
}

void setSchedule(int s) {
  schedule = s;
  viState = VI_IDLE;                       // a schedule that is set starts from its beginning
  viIndex = 0;
}

void reject(uint16_t why, unsigned long now) {
  logLine(L_REJECTED, why, now);
  logLine(L_SCHEDULE, schedule, now);
}

void handleCommand(char *s, unsigned long now) {
  char *words[3];
  uint8_t n = 0;
  while (*s && n < 3) {                    // split into words
    while (*s == ' ' || *s == '\t') s++;
    if (!*s) break;
    words[n++] = s;
    while (*s && *s != ' ' && *s != '\t') s++;
    if (*s) *s++ = '\0';
  }
  if (n == 0) return;                      // blank line
  if (n > 2 || !sameText(words[0], "SCHEDULE")) { reject(REJECT_UNKNOWN, now); return; }
  if (n == 1) { logLine(L_SCHEDULE, schedule, now); return; }      // query
  int want = 0;
  if (sameText(words[1], "vi")) want = SCHED_VI;
  else if (sameText(words[1], "every_poke")) want = SCHED_EVERY_POKE;
  if (want == 0) { reject(REJECT_UNKNOWN, now); return; }
  if (sessionActive) { reject(REJECT_SESSION_RUNNING, now); return; }
  setSchedule(want);
  logLine(L_SCHEDULE, schedule, now);
}

void serviceInput(unsigned long now) {
  while (Serial.available() > 0) {
    char c = (char)Serial.read();
    if (c == '\n' || c == '\r') {
      if (cmdTooLong) {
        reject(REJECT_TOO_LONG, now);
      } else if (cmdLen > 0) {
        cmdBuf[cmdLen] = '\0';
        handleCommand(cmdBuf, now);
      }
      cmdLen = 0;
      cmdTooLong = false;
    } else if (cmdLen < sizeof(cmdBuf) - 1) {
      cmdBuf[cmdLen++] = c;
    } else {
      cmdTooLong = true;
    }
  }
}

// ---------- Inputs ----------
// Returns true when the debounced level changes; in.since = when the new level began.
bool debounce(Input &in, unsigned long now) {
  uint8_t raw = digitalRead(in.pin);
  if (raw != in.raw) {
    in.raw = raw;
    in.since = now;
  }
  if (raw != in.level && now - in.since >= DEBOUNCE_MS) {
    in.level = raw;
    return true;
  }
  return false;
}

// ---------- Main ----------
void setup() {
  // Set the pump pin's level before making it an output so the pump never blips on at boot
  digitalWrite(reward_delivery, PUMP_OFF);
  pinMode(reward_delivery, OUTPUT);
  digitalWrite(interval_check, LOW);
  pinMode(interval_check, OUTPUT);
  pinMode(IR_beam_check, INPUT_PULLUP);
  pinMode(pin10, INPUT);

  Serial.begin(9600);

  unsigned long now = millis();
  beam.raw = digitalRead(IR_beam_check);
  beam.level = beam.raw;
  beam.since = now;
  logLine(L_READY, PROTOCOL_VERSION, now); // tells FCXD_SVv1 the sketch runs and takes commands
}

void loop() {
  unsigned long now = millis();

  serviceInput(now);

  bool ttlChanged  = debounce(ttl, now);
  bool beamChanged = debounce(beam, now);

  if (ttlChanged && ttl.level == HIGH) {             // session starts
    sessionActive = true;
    sessionStart = ttl.since;
    beamChanges = 0;
    if (firstTTL) {
      logLine(L_START_TTL, HIGH, sessionStart);
      logLine(L_SCHEDULE, schedule, sessionStart);   // so the .txt says which schedule ran
      firstTTL = false;
    }
    if (schedule == SCHED_VI && viState == VI_IDLE) startNextInterval(sessionStart);
  } else if (ttlChanged) {                           // session over: no more rewards
    sessionActive = false;
    if (pumpRunning) stopPump(now);
    if (intervalHigh) setIntervalCheck(LOW, now);
  }

  if (sessionActive) {
    if (beamChanged) beamChanges++;
    if ((beam.level != beamLogged || beamChanges > 0) && qCount < BEAM_SLOTS) {   // log every beam change during the session
      unsigned long t = beam.since;
      if ((long)(t - sessionStart) < 0) t = sessionStart;   // changed before the session: log it at the start
      if (beam.level != beamLogged) {
        logLine(L_BEAM, beam.level, t);
        beamLogged = beam.level;
        if (beamChanges > 0) beamChanges--;                  // this change is logged
      }
      if (beamChanges > 0) logLine(L_MERGED, beamChanges, t);   // changes that came too fast to log one by one
      beamChanges = 0;
    }
    if (schedule == SCHED_VI) runVI(now);
    else runEveryPoke(beamChanged, now);
  }

  if (pumpRunning && now - pumpStartMs >= PUMP_MS) stopPump(now);

  serviceOutput();
}
