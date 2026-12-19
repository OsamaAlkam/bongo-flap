# Bongo Flap (iOS — SwiftUI + SpriteKit)

A native iPhone Flappy Bird–style arcade game built with **SwiftUI**, **SpriteKit**, **UIKit Haptics**, and **AVAudioEngine** (zero external assets required).

## How to Run in Xcode

### Option A: Using XcodeGen (fastest)
```bash
brew install xcodegen
cd BongoFlap
xcodegen generate
open BongoFlap.xcodeproj
```
Select an iPhone simulator (or your connected iPhone) and press **Cmd + R**.

### Option B: Manual Xcode Setup
1. Open Xcode → **File → New → Project → iOS App** (Interface: **SwiftUI**, Language: **Swift**).
2. Name it `BongoFlap`.
3. Replace `BongoFlapApp.swift` and `ContentView.swift`, and add `GameScene.swift` from `BongoFlap/`.
4. In Target → **General → Deployment Info**, lock orientation to **Portrait**.
5. Press **Cmd + R** to run.
