# Pagertron

You play an on-call SRE. Pagers are closing in. Destroy them before they catch you.

The ship is the fire. Pagers drift toward you. You start with 3 lives. A hit sends you back to the middle, blinking and safe for about 2 seconds. The last hit ends the run. Squashing a bug earns an extra life, up to 5. Lives show under the score.

## How to play

The joystick sits at the bottom left. Push it to turn and thrust. Hold the right side of the screen to shoot.

Each pager you destroy is worth 100 points. A bug appears once per level. Shoot it for 500 points and a life. Every 10 pagers, your fire rate doubles for 10 seconds. Destroying a pager can also drop a pickup.

- **Rollback** (rewind mark) puts every ship, pager, bug, and missile back about 3 seconds. The screen says rolled back to the last good deploy.
- **shield_enabled** ignores hits for 8 seconds.
- **slow_pagers** slows the pagers for 8 seconds.
- **spread_shot** fires three shots for 8 seconds.
- **double_points** doubles points for 8 seconds.

Each flag shows as a switch on the left. Pause is under the score. The pause screen can declare an incident.

A run is a day, night, or weekend shift, chosen at random. Night darkens the screen. Weekend pagers are faster and points are worth 1.5 times as much. Levels are grouped SEV4, SEV3, SEV2, then SEV1, and a banner names the severity. Higher severities are faster on top of the usual per-level speed.

The next level brings more pagers. Every five levels the game pauses on an On-Call Engineer award and shows your shots, kills, bugs, hit rate, and a short escalation-policy line.

Swipe up, up, down, down, left, right, left, right on the title to arm the Konami code before you start. Shots are much bigger while it lasts.

**Declare incident** on the title opens a status page that says all systems are pagered.

When the run ends, the finale is a postmortem: the shift, a timeline, root cause pager fatigue, hit rate, and your score. If the score belongs in the top 10, enter three initials. The table is saved on the device. **Play again** starts a new run.

Score and level panels, the pause button, and the start button use Liquid Glass on iOS 26 and later, and a frosted material on iOS 18.5.

From level 2 a vibrating pager dashes at you. From level 3 a silent pager stays faint until you are close. From level 4, a few pager storms spawn extra pagers, then stop, so the level can still end. Every 5th level adds a Pagertron boss. It is larger, takes 6 hits, and spawns mini pagers.

## Game Center and the widget

If you are signed in to Game Center, a finished run submits the score and can unlock achievements. If you are not signed in, the game keeps going and nothing is sent.

Create these in App Store Connect:

- Leaderboard `tomwentworth.Pagertron.highscore` (classic, integer, higher is better)
- Achievement `tomwentworth.Pagertron.squashed100` — Squashed 100 bugs
- Achievement `tomwentworth.Pagertron.survivedWeekend` — Survived the weekend (reach level 5 on a weekend shift)
- Achievement `tomwentworth.Pagertron.reachedSEV1` — Reached SEV1
- Achievement `tomwentworth.Pagertron.firstRollback` — First rollback

The home screen widget shows your best score and on-call streak (days played in a row). The app and the widget share `group.tomwentworth.Pagertron`. The widget bundle id is `tomwentworth.Pagertron.widget`. Both the App Group and that bundle id need to be registered for the team, with the Game Center capability on the app, before the widget and the leaderboard work on a device. Until then, scores still stay on the phone.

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
  PowerUps.swift              rollback, flags, severity, shifts
  EnemyKinds.swift            vibrating, silent, storm, and boss pagers
  GameCenterClient.swift      leaderboard and achievements
  ScoreboardStore.swift       best score and streak for the widget
  CRTGlass.swift              Liquid Glass, or a frosted fallback
  Pagertron.entitlements      Game Center and the App Group
PagertronWidget/              home screen widget (`tomwentworth.Pagertron.widget`)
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
