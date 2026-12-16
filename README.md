# Pagertron

You play an on-call SRE. Pagers are closing in. Destroy them before they catch you.

The ship is the fire. Pagers drift toward you. You start with 3 lives. A hit sends you back to the middle, blinking and safe for about 2 seconds. The last hit ends the run. Squashing a bug earns an extra life, up to 5. Lives show under the score.

## How to play

The joystick sits at the bottom left. Push it to turn and thrust. Hold the right side of the screen to shoot.

Each pager you destroy is worth 100 points. A bug appears once per level. Shoot it for 500 points and a life. Every 10 pagers, your fire rate doubles for 10 seconds. The next level brings more pagers, and they move a little faster. Every five levels the game pauses on an On-Call Engineer award and shows your shots, kills, bugs, hit rate, and a short escalation-policy line.

Swipe up, up, down, down, left, right, left, right on the title to arm the Konami code before you start. Shots are much bigger while it lasts.

**Declare incident** on the title opens a status page that says all systems are pagered.

When the run ends, the finale shows your score. If it belongs in the top 10, enter three initials. The table is saved on the device. **Play again** starts a new run.

**Mute** on the title, or Mute in the Settings app, silences the music and the sound effects. A buzz plays when pagers spawn, a crunch on each kill, and a thud when you lose the last life. The phone haptics match those moments. **Invert Movement Controls** is in Settings too. If another app is already playing audio, Pagertron starts quiet.

## iPhone Duo

The playfield is one continuous area, including across the hinge. Text and controls stay off the hinge, the cameras, and the Dynamic Island.

- **Book fold** (hinge taller than it is wide): Score is at the top of the left half, Level at the top of the right half. The joystick is at the bottom of the left half. The shoot control is at the bottom of the right half.
- **Laptop fold** (hinge wider than it is tall): Score and Level stay in the top band. Both controls sit in the lower half.
- **Closed, the outer screen, or a normal iPhone:** the usual joystick and shoot control, inset from the safe area.

Fold, unfold, or rotate and the run keeps going. Everything on screen scales into the new size.

To fake an unfolded phone in the simulator, set the scheme environment variable `PAGERTRON_FORCE_SPLIT` to `1` (book) or `laptop`. A real fold wins when the device reports one.

## Requirements

- Xcode 16.4 or later. That is the version this project was last updated with.
- iOS 18.5 or later. The app runs on iPhone and iPad.
- The hinge and camera layout uses iOS 27.1 APIs. Those calls are behind availability checks, so they do nothing on older systems, but the SDK you compile with has to include them.

## Build and run

1. Open `Pagertron/Pagertron.xcodeproj` in Xcode.
2. Choose an iPhone or iPad simulator, or a device.
3. Press Run.

Signing is automatic. Unit tests are in `Pagertron/PagertronTests`. Use Product > Test.

## Project structure

```
Pagertron/Pagertron.xcodeproj
Pagertron/Pagertron/          SwiftUI app
  PagertronApp.swift          app entry
  ContentView.swift           title, game over, and closing screens
  GameView.swift              drawing, score, level, controls, award
  GameViewModel.swift         game loop
  GameModels.swift            ship, pagers, missiles, bugs
  GameRules.swift             lives, fire rate, Konami sequence
  HighScoreBoard.swift        top 10 scores on the device
  SoundEffects.swift          synthesized sounds and haptics
  StatusPageView.swift        "All systems pagered"
  Duo.swift                   fold, camera, and hinge padding
  PlayfieldLayout.swift       resize math and where controls sit
  AudioManager.swift
  Settings.bundle             invert movement, mute
Pagertron/PagertronTests/
Pagertron/PagertronUITests/
src/                          original React web game
```

## Web game

This repo also holds the original React web version. Its source is in `src/`. From the repo root, `npm install` and `npm run dev` start it.
