reward_sketches - programs for the REWARD Arduino (the one on COM8 on the rig)
=============================================================================

The reward Arduino runs one of these on its own; FCXD_SVv1 only listens to it (built-in
reward logger) and tells it when the session runs (control Arduino D10 -> its pin 10).
You only need these when setting up a new reward Arduino or switching sketches.

reward_fcxd\reward_fcxd.ino   (FCXD_SVv1 v1.4 and newer need this one)
    Both reward schedules in one sketch, so you upload it once. At Launch FCXD_SVv1
    sends the "Reward schedule" from the Design tab and the sketch confirms it:
      Every poke          600 ms pump at every new beam break, at most once per second
                          (SV, December 8, 2026: the 1.7.7 copy of the sketch had no 1 s limit;
                          from 1.7.8 it is back. Never upload the sketch from a 1.7.7 install.)
      Variable interval   the original VI schedule: intervals 1, 4, 8 ... 99 s, then
                          600 ms pump at the next beam break, then a 5 s timeout
    With no command (e.g. FCXD_SVv1 v1.3 or older) it runs Variable interval.
    Same pins and JSON log lines as the two below, plus one schedule_... line right
    after start_ttl. Protocol and tests: Materials & Methods\PMA Software\FCXD development\FCXD_SVv1\dev\
    reward_schedule\SPEC.md (Claude Projects).

old_sketches\   (SV, December 8, 2026: moved here so nobody uploads them by mistake. Sam asked.)
old_sketches\reward_every_poke\reward_every_poke.ino   (the rig used this one in Nov 2026, up to v1.3)
old_sketches\reward_sketch\reward_sketch.ino           (the original variable-interval schedule)
    Single-schedule sketches, kept for reference and for FCXD_SVv1 v1.3 or older.
    v1.4 does not start with them: they don't answer the schedule command.

Pins: 3 = IR beam (LOW = broken), 4 = pump (on = LOW), 10 = start TTL, 7 = interval_check.

Upload one (once):
  1. Get the Arduino IDE. It is in this app folder, no install needed:
     ..\third_party\ArduinoIDE\Arduino IDE 2.3.6.zip (unzip it to your Desktop, then
     double-click Arduino IDE.exe; see the README next to it). Or use an IDE you already
     have, or install one from https://www.arduino.cc/en/software
  2. Close FCXD_SVv1 (or any logger) so nothing holds the reward Arduino's port.
  3. Arduino IDE: File > Open > the .ino file (the IDE needs the folder and the file to
     have the same name, as here). Tools > Board: Arduino Uno. Tools > Port: COM8 (rig).
     (SV, December 8, 2026: from v1.7.7 the Design tab's "Open in Arduino IDE" button, next
     to Reward schedule, opens reward_fcxd.ino in the IDE for you.)
  4. Click Upload (the arrow). Wait for "Done uploading".
  5. reward_fcxd only, check it: Tools > Serial Monitor, 9600 baud, "Both NL & CR".
     The first line must be reward_fcxd_ready. Type SCHEDULE and press Enter: it answers
     schedule_vi. Close the Serial Monitor before starting FCXD_SVv1.
In FCXD_SVv1, set Rig > Reward Arduino to that port and "beam 0=broken".
Never upload while a session is running.
