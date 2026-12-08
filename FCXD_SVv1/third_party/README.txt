third_party - software FCXD_SVv1 carries with it, so nothing here has to be installed
===================================================================================

FCXD_SVv1 puts the first three on MATLAB's path by itself (fcxd_add_analysis_paths, fcxd_find_tools).
If a computer already has its own Psychtoolbox or TDT SDK, that one is used instead.

Psychtoolbox\     Psychtoolbox 3.0.19.16, ONLY the sound part (PsychPortAudio + 16 helper
                  files, same folder layout as the full Psychtoolbox). Plays the tones and
                  sweeps with exact timing (Windows WASAPI). Same version as the rig.
                  Doesn't need GStreamer (that is only for Psychtoolbox's Screen/video).
                  From: github.com/Psychtoolbox-3/Psychtoolbox-3/releases/tag/3.0.19.16

ffmpeg\           ffmpeg 8.1.1 "essentials" build (gyan.dev): bin\ffmpeg.exe + bin\ffprobe.exe.
                  Makes the small _preprocessed.mp4 with the info bar after each session.

TDTMatlabSDK\     TDT MATLAB SDK (TDTbin2mat): reads TDT photometry blocks in the analysis.
                  Without its rms.m (2026-11-11): in the installed app it came before MATLAB's
                  own rms. Only TDTfft used it, and MATLAB's rms does the same for a vector.
                  The full SDK is in PMA Software\TDTMatlabSDK-master.

ArduinoIDE\       Arduino IDE 2.3.6, zipped (one 202 MB file instead of 6,379). Not used by
                  the app: it is for putting reward_fcxd.ino on the reward Arduino.
                  Unzip it outside Box first; steps in ArduinoIDE\README.txt.
                  Kept in this folder only: FCXD_SVv1.mlappinstall leaves it out.

Not here, because they come with each person's MATLAB license (FCXD_SVv1's "Setup check"
lists what is missing and how to get it): MATLAB R2020b or newer, Image Acquisition
Toolbox + Point Grey support package (camera), MATLAB Support Package for Arduino Hardware,
Signal Processing, Image Processing, Statistics and Machine Learning Toolboxes, and
(optional, faster tracking) Parallel Computing Toolbox.

How these were chosen and how to update them: ..\FCXD_SVv1_GUIDE_FOR_CLAUDE.md
