//
//  GameViewModel.swift
//  Pagertron
//
//  Created by Tom Wentworth on 7/1/25.
//

import Foundation
import SwiftUI
import Combine

class GameViewModel: ObservableObject {
    @Published var gameState: GameState = .menu
    @Published var player = Player()
    @Published var pagers: [Pager] = []
    @Published var missiles: [Missile] = []
    @Published var explosions: [Explosion] = []
    @Published var floatingScores: [FloatingScore] = []
    @Published var bug: Bug? = nil
    /// Canvas size in points. Spawning, wrapping, and culling all use this, never UIScreen.
    @Published var playfield: CGSize = .zero
    
    @Published var level: Int = 1
    @Published var score: Int = 0
    @Published var lives: Int = GameRules.startingLives
    @Published var killCount: Int = 0
    @Published var weaponUpgraded = false
    @Published var weaponUpgradeRemaining: Double = 0
    @Published var shift: OnCallShift = .day
    @Published var flags: [FeatureFlag: Double] = [:]
    @Published var pickups: [Pickup] = []
    @Published var banner: String?
    @Published var isPaused = false
    @Published var timeline: [RunEvent] = []
    let rootCause = ShiftRules.rootCause
    
    @Published var konamiActive = false
    @Published var konamiInput: [String] = []
    @Published var invertControls: Bool = false
    
    // Galaga-style stats tracking
    @Published var totalMissilesFired: Int = 0
    @Published var totalPagersKilled: Int = 0
    @Published var totalBugsKilled: Int = 0
    
    var hitRate: Double {
        if totalMissilesFired == 0 { return 0.0 }
        return Double(totalPagersKilled + totalBugsKilled) / Double(totalMissilesFired) * 100.0
    }
    
    private var gameTimer: Timer?
    private var lastUpdateTime: Date = Date()
    private var rotationDirection: Int = 0 // -1 for left, 1 for right, 0 for none
    private var isShooting: Bool = false
    private var lastShotTime: Date = Date()
    private var bugSpawnTimer: Timer?
    private var bugHasAppearedThisLevel: Bool = false
    private var awaitingPlayfieldSpawn = false
    private var runTime: TimeInterval = 0
    private var framesSinceSample = 0
    private var history = SnapshotRing()
    private var stormWavesLeft = 0
    private var stormTimer = 15.0
    private var bossMiniTimer = 4.0
    
    init() {
        setupGame()
        loadSettings()
        // Start with intro music
        AudioManager.shared.playIntroMusic()
    }
    
    func startGame() {
        let armed = konamiActive
        setupGame()
        konamiActive = armed
        shift = OnCallShift.allCases.randomElement() ?? .day
        record("Started a \(shift.label.lowercased())")
        gameState = .playing
        if playfield.width > 1, playfield.height > 1 {
            setupLevel()
        } else {
            awaitingPlayfieldSpawn = true
        }
        startGameLoop()
        // Switch to gameplay music
        AudioManager.shared.playGameplayMusic()
    }

    /// The canvas reports its size here. The first real size places the player.
    /// Later changes (fold, unfold, rotate, multitasking) scale every object and keep the run going.
    func resizePlayfield(to newSize: CGSize) {
        guard newSize.width > 1, newSize.height > 1 else { return }
        let old = playfield
        if PlayfieldMath.shouldRescale(from: old, to: newSize) {
            player.position = PlayfieldMath.scaled(player.position, from: old, to: newSize)
            pagers = pagers.map { pager in
                var copy = pager
                copy.position = PlayfieldMath.scaled(copy.position, from: old, to: newSize)
                return copy
            }
            missiles = missiles.map { missile in
                var copy = missile
                copy.position = PlayfieldMath.scaled(copy.position, from: old, to: newSize)
                return copy
            }
            explosions = explosions.map { explosion in
                var copy = explosion
                copy.position = PlayfieldMath.scaled(copy.position, from: old, to: newSize)
                return copy
            }
            floatingScores = floatingScores.map { floatingScore in
                var copy = floatingScore
                copy.position = PlayfieldMath.scaled(copy.position, from: old, to: newSize)
                return copy
            }
            if var currentBug = bug {
                currentBug.position = PlayfieldMath.scaled(currentBug.position, from: old, to: newSize)
                bug = currentBug
            }
            pickups = pickups.map { pickup in
                var copy = pickup
                copy.position = PlayfieldMath.scaled(copy.position, from: old, to: newSize)
                return copy
            }
            playfield = newSize
        } else if old.width <= 1 || old.height <= 1 {
            playfield = newSize
            player.position = CGPoint(x: newSize.width / 2, y: newSize.height / 2)
        }

        if awaitingPlayfieldSpawn, playfield.width > 1, playfield.height > 1 {
            awaitingPlayfieldSpawn = false
            setupLevel()
        }
    }
    
    func setupGame() {
        level = 1
        score = 0
        lives = GameRules.startingLives
        killCount = 0
        weaponUpgraded = false
        weaponUpgradeRemaining = 0
        flags = [:]
        pickups = []
        banner = nil
        isPaused = false
        timeline = []
        runTime = 0
        framesSinceSample = 0
        history = SnapshotRing()
        player = Player(in: playfield)
        pagers = []
        missiles = []
        explosions = []
        floatingScores = []
        bug = nil
        konamiActive = false
        konamiInput = []
        bugHasAppearedThisLevel = false
        bugSpawnTimer?.invalidate()
        
        // Reset stats tracking
        totalMissilesFired = 0
        totalPagersKilled = 0
        totalBugsKilled = 0
    }
    
    func setupLevel() {
        guard playfield.width > 1, playfield.height > 1 else {
            awaitingPlayfieldSpawn = true
            return
        }
        awaitingPlayfieldSpawn = false
        history = SnapshotRing()
        let pagerCount = 5 + level
        let severity = Severity.forLevel(level)
        let text = severity.banner
        banner = text
        record("Level \(level) is \(severity.rawValue.uppercased())")
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
            if self.banner == text { self.banner = nil }
        }
        pagers = generateRandomPagers(count: pagerCount)
        stormWavesLeft = EnemyRules.stormWaves(forLevel: level)
        stormTimer = 15
        bossMiniTimer = 4
        if shift == .weekend, level >= 5 {
            GameCenterClient.unlock(GameCenterIDs.survivedWeekend)
        }
        if level >= 10 {
            GameCenterClient.unlock(GameCenterIDs.reachedSEV1)
        }
        pickups = []
        missiles = []
        explosions = []
        floatingScores = []
        bug = nil
        bugHasAppearedThisLevel = false
        bugSpawnTimer?.invalidate()
        scheduleBugSpawn()
        if pagerCount > 0 {
            Feel.pagerBuzz()
        }
        print("Setup level \(level) with \(pagerCount) pagers")
    }
    
    private func generateRandomPagers(count: Int) -> [Pager] {
        var newPagers: [Pager] = []
        let bounds = playfield
        guard bounds.width > 1, bounds.height > 1 else { return [] }
        let center = CGPoint(x: bounds.width / 2, y: bounds.height / 2)
        let maxX = max(0, bounds.width - GameConstants.pagerSize)
        let maxY = max(0, bounds.height - GameConstants.pagerSize)
        
        for kind in EnemyRules.roster(level: level, count: count) {
            var position = center
            var attempts = 0
            repeat {
                position = CGPoint(
                    x: CGFloat.random(in: 0...maxX),
                    y: CGFloat.random(in: 0...maxY)
                )
                attempts += 1
            } while distance(from: position, to: center) < GameConstants.safeDistance && attempts < 40
            
            newPagers.append(Pager(position: position, kind: kind))
        }
        
        return newPagers
    }
    
    private func distance(from: CGPoint, to: CGPoint) -> CGFloat {
        let dx = from.x - to.x
        let dy = from.y - to.y
        return sqrt(dx * dx + dy * dy)
    }
    
    func startGameLoop() {
        gameTimer?.invalidate()
        lastUpdateTime = Date()
        
        gameTimer = Timer.scheduledTimer(withTimeInterval: 1.0/60.0, repeats: true) { _ in
            DispatchQueue.main.async {
                self.updateGame()
            }
        }
    }
    
    func stopGameLoop() {
        gameTimer?.invalidate()
        bugSpawnTimer?.invalidate()
    }
    
    private func scheduleBugSpawn() {
        guard !bugHasAppearedThisLevel else { return }
        
        let spawnDelay = Double.random(in: 3.0...8.0)
        bugSpawnTimer = Timer.scheduledTimer(withTimeInterval: spawnDelay, repeats: false) { _ in
            DispatchQueue.main.async {
                self.spawnBug()
            }
        }
    }
    
    private func spawnBug() {
        guard !bugHasAppearedThisLevel && bug == nil && gameState == .playing else { return }
        
        let bounds = playfield
        guard bounds.width > 1, bounds.height > 1 else { return }
        let center = CGPoint(x: bounds.width / 2, y: bounds.height / 2)
        let maxX = max(0, bounds.width - GameConstants.bugSize)
        let maxY = max(0, bounds.height - GameConstants.bugSize)
        
        var position = center
        var attempts = 0
        repeat {
            position = CGPoint(
                x: CGFloat.random(in: 0...maxX),
                y: CGFloat.random(in: 0...maxY)
            )
            attempts += 1
        } while distance(from: position, to: center) < GameConstants.safeDistance && attempts < 40
        
        bug = Bug(position: position)
        bugHasAppearedThisLevel = true
        print("Bug spawned at level \(level)")
    }
    
    private func updateGame() {
        let currentTime = Date()
        let deltaTime = currentTime.timeIntervalSince(lastUpdateTime)
        lastUpdateTime = currentTime
        
        guard gameState == .playing else { return }
        guard playfield.width > 1, playfield.height > 1 else { return }
        if isPaused { return }
        
        runTime += deltaTime
        framesSinceSample += 1
        if framesSinceSample >= 6 {
            framesSinceSample = 0
            history.record(currentSample())
        }

        let nextFlags = ShiftRules.tickFlags(flags, delta: deltaTime)
        if nextFlags != flags { flags = nextFlags }
        
        // Update player
        if player.isThrusting {
            player.thrust(deltaTime: deltaTime)
        }
        
        // Handle continuous rotation (only for button-based controls)
        // Virtual joystick sets rotation directly, so skip this for joystick input
        if rotationDirection != 0 {
            let rotationSpeed = 180.0 // degrees per second
            player.rotate(by: Double(rotationDirection) * rotationSpeed * deltaTime)
        }
        
        let weapon = GameRules.weaponTick(
            upgraded: weaponUpgraded,
            remaining: weaponUpgradeRemaining,
            delta: deltaTime
        )
        if weapon.upgraded != weaponUpgraded || weapon.remaining != weaponUpgradeRemaining {
            weaponUpgraded = weapon.upgraded
            weaponUpgradeRemaining = weapon.remaining
        }

        // Handle continuous shooting (after initial shot)
        if isShooting {
            let shotInterval = GameRules.shotInterval(upgraded: weaponUpgraded)
            if Date().timeIntervalSince(lastShotTime) >= shotInterval {
                fireMissiles()
            }
        }
        
        player.update(deltaTime: deltaTime, bounds: playfield)
        
        // Update missiles
        missiles = missiles.compactMap { missile in
            var updatedMissile = missile
            updatedMissile.update(deltaTime: deltaTime)
            return updatedMissile.shouldRemove(in: playfield) ? nil : updatedMissile
        }
        
        // Update pagers
        pagers = pagers.compactMap { pager in
            var updatedPager = pager
            updatedPager.update(
                deltaTime: deltaTime,
                playerPosition: player.position,
                level: level,
                speedScale: ShiftRules.pagerSpeedScale(level: level, shift: shift, slow: flags[.slowPagers] != nil)
            )
            return updatedPager.shouldRemove ? nil : updatedPager
        }
        
        // Update explosions
        explosions = explosions.compactMap { explosion in
            var updatedExplosion = explosion
            updatedExplosion.update(deltaTime: deltaTime)
            return updatedExplosion.shouldRemove ? nil : updatedExplosion
        }
        
        // Update floating scores
        floatingScores = floatingScores.compactMap { floatingScore in
            var updatedScore = floatingScore
            updatedScore.update(deltaTime: deltaTime)
            return updatedScore.shouldRemove ? nil : updatedScore
        }
        
        // Update bug
        pickups = pickups.map { pickup in
            var copy = pickup
            copy.update(deltaTime: deltaTime, bounds: playfield)
            return copy
        }
        collectPickups()
        updateWaves(deltaTime: deltaTime)

        if var currentBug = bug {
            currentBug.update(deltaTime: deltaTime, bounds: playfield)
            if currentBug.shouldRemove {
                bug = nil
            } else {
                bug = currentBug
            }
        }
        
        // Check collisions
        checkCollisions()
        
        // Check level completion
        if pagers.isEmpty {
            // Clear the bug when level is complete
            bug = nil
            // Use async to avoid publishing changes during view updates
            DispatchQueue.main.async {
                self.nextLevel()
            }
        }
    }
    
    private func checkCollisions() {
        // Missile-Pager collisions
        for (missileIndex, missile) in missiles.enumerated().reversed() {
            for (pagerIndex, pager) in pagers.enumerated().reversed() {
                let hitRadius = pager.kind == .boss ? GameConstants.collisionRadius * 2 : GameConstants.collisionRadius
                if !pager.isExploding &&
                   distance(from: missile.position, to: pager.position) < hitRadius {
                    
                    // Remove missile
                    missiles.remove(at: missileIndex)
                    
                    if EnemyRules.hitsAfterShot(pagers[pagerIndex].hitsRemaining) > 0 {
                        pagers[pagerIndex].hitsRemaining = EnemyRules.hitsAfterShot(pagers[pagerIndex].hitsRemaining)
                        break
                    }

                    // Explode pager
                    pagers[pagerIndex].isExploding = true
                    pagers[pagerIndex].hitsRemaining = 0
                    explosions.append(Explosion(position: pager.position))
                    
                    // Add score
                    let base = (konamiActive && pager.kind == .standard) ? 200 : pager.kind.score
                    let points = ShiftRules.points(base: base, double: flags[.doublePoints] != nil, shift: shift)
                    score += points
                    floatingScores.append(FloatingScore(score: points, position: pager.position))
                    maybeDropPickup(at: pager.position)
                    
                    // Track pager kill
                    totalPagersKilled += 1
                    killCount += 1
                    if GameRules.shouldStartWeaponUpgrade(killCount: killCount, alreadyUpgraded: weaponUpgraded) {
                        weaponUpgraded = true
                        weaponUpgradeRemaining = GameRules.weaponDuration
                        floatingScores.append(FloatingScore(text: "2x FIRE RATE", position: pager.position))
                        record("Fire rate doubled")
                    }
                    Feel.crunch()
                    
                    break
                }
            }
        }
        
        // Missile-Bug collisions
        if let currentBug = bug {
            for (missileIndex, missile) in missiles.enumerated().reversed() {
                let bugRadius = GameConstants.bugSize / 2
                let missileRadius = missile.isKonami ? GameConstants.konamiMissileSize / 2 : GameConstants.missileSize / 2
                let bugCenter = CGPoint(x: currentBug.position.x + bugRadius, y: currentBug.position.y + bugRadius)
                
                if distance(from: missile.position, to: bugCenter) < bugRadius + missileRadius {
                    // Remove missile
                    missiles.remove(at: missileIndex)
                    
                    // Add explosion
                    explosions.append(Explosion(position: bugCenter))
                    
                    // Award 500 points for bug kill
                    let points = ShiftRules.points(base: 500, double: flags[.doublePoints] != nil, shift: shift)
                    score += points
                    floatingScores.append(FloatingScore(score: points, position: bugCenter, isBugScore: true))
                    record("Squashed a bug")
                    
                    // Track bug kill
                    totalBugsKilled += 1
                    let lifetime = UserDefaults.standard.integer(forKey: "pagertron.lifetimeBugs") + 1
                    UserDefaults.standard.set(lifetime, forKey: "pagertron.lifetimeBugs")
                    if lifetime >= 100 {
                        GameCenterClient.unlock(GameCenterIDs.squashed100)
                    }
                    lives = GameRules.livesAfterBug(lives)
                    Feel.crunch()
                    
                    // Remove bug
                    bug = nil
                    
                    print("Bug killed! +500 points")
                    break
                }
            }
        }
        
        // Player-Pager collisions - only if game is playing and player is not invulnerable
        if gameState == .playing && !player.isInvulnerable && flags[.shieldEnabled] == nil {
            for pager in pagers {
                if !pager.isExploding &&
                   distance(from: player.position, to: pager.position) < GameConstants.collisionRadius {
                    playerHit()
                    break
                }
            }
        }
    }
    
    private func playerHit() {
        // Prevent multiple hits in the same frame
        guard gameState == .playing else { return }
        
        // Add explosion at player position
        explosions.append(Explosion(position: player.position, duration: 1.5))

        if GameRules.survivesHit(lives) {
            lives = GameRules.livesAfterHit(lives)
            player.position = CGPoint(x: playfield.width / 2, y: playfield.height / 2)
            player.velocity = .zero
            player.isThrusting = false
            player.invulnerableTime = GameRules.respawnInvulnerability
            return
        }

        lives = 0
        record("Lost the last life")
        // Use async to avoid publishing changes during view updates
        DispatchQueue.main.async {
            self.gameOver()
        }
    }
    
    private func gameOver() {
        gameState = .finale
        Feel.thud()
        ScoreboardStore.recordAndSave(score: score)
        GameCenterClient.submit(score: score)
        stopGameLoop()
        // Switch back to intro music
        AudioManager.shared.playIntroMusic()
    }
    
    private func nextLevel() {
        level += 1
        
        // Always clear all game objects at level end for clean transition
        missiles = []
        explosions = []
        floatingScores = []
        bug = nil
        
        // Show interstitial every 5 levels
        if level % 5 == 1 && level > 1 {
            gameState = .interstitial
            
            DispatchQueue.main.asyncAfter(deadline: .now() + 10.0) {
                self.gameState = .transitioning
                
                DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                    self.setupLevel()
                    self.gameState = .playing
                }
            }
        } else {
            gameState = .transitioning
            
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                self.setupLevel()
                self.gameState = .playing
            }
        }
    }
    
    // MARK: - Input Handling
    
    func thrustPlayer() {
        guard gameState == .playing else { return }
        player.thrust(deltaTime: 1.0/60.0)
    }
    
    func setThrusting(_ isThrusting: Bool) {
        guard gameState == .playing, !isPaused else {
            player.isThrusting = false
            return
        }
        player.isThrusting = isThrusting
    }
    
    func setRotating(_ direction: Int) {
        guard gameState == .playing else { return }
        rotationDirection = direction
    }
    
    func setPaused(_ paused: Bool) {
        isPaused = paused
        if paused {
            isShooting = false
            player.isThrusting = false
        }
    }

    func setShooting(_ isShooting: Bool) {
        guard gameState == .playing, !isPaused else { return }
        self.isShooting = isShooting
        if isShooting {
            fireMissiles()
        }
    }

    private func fireMissiles() {
        let spread = flags[.spreadShot] != nil
        for direction in ShiftRules.shotDirections(facing: player.rotation, spread: spread) {
            missiles.append(Missile(position: player.position, direction: direction, isKonami: konamiActive))
            totalMissilesFired += 1
        }
        lastShotTime = Date()
    }

    private func currentSample() -> MotionSample {
        MotionSample(
            t: runTime,
            player: player.position,
            velocity: player.velocity,
            rotation: player.rotation,
            pagers: Dictionary(uniqueKeysWithValues: pagers.map { ($0.id, $0.position) }),
            bug: bug?.position,
            missiles: Dictionary(uniqueKeysWithValues: missiles.map { ($0.id, $0.position) })
        )
    }

    private func maybeDropPickup(at origin: CGPoint) {
        guard pickups.count < 2 else { return }
        let roll = Double.random(in: 0...1)
        let kind: PickupKind
        if roll < ShiftRules.rollbackOdds {
            kind = .rollback
        } else if roll < ShiftRules.rollbackOdds + ShiftRules.flagOdds, let flag = FeatureFlag.allCases.randomElement() {
            kind = .flag(flag)
        } else {
            return
        }
        let spot = CGPoint(x: min(max(30, origin.x + 36), playfield.width - 30), y: min(max(30, origin.y), playfield.height - 30))
        pickups.append(Pickup(position: spot, kind: kind))
    }

    private func collectPickups() {
        var kept: [Pickup] = []
        for pickup in pickups {
            if distance(from: player.position, to: pickup.position) < GameConstants.collisionRadius + 16 {
                switch pickup.kind {
                case .rollback:
                    applyRollback()
                case .flag(let flag):
                    flags[flag] = flag.duration
                    record("Enabled \(flag.rawValue)")
                    floatingScores.append(FloatingScore(text: flag.rawValue, position: pickup.position))
                }
            } else {
                kept.append(pickup)
            }
        }
        if kept.count != pickups.count { pickups = kept }
    }

    private func applyRollback() {
        guard let sample = history.rewind(now: runTime, seconds: 3) else {
            floatingScores.append(FloatingScore(text: "Nothing to roll back", position: player.position))
            return
        }
        player.position = sample.player
        player.velocity = sample.velocity
        player.rotation = sample.rotation
        for index in pagers.indices {
            if let position = sample.pagers[pagers[index].id] {
                pagers[index].position = position
            }
        }
        for index in missiles.indices {
            if let position = sample.missiles[missiles[index].id] {
                missiles[index].position = position
            }
        }
        if var current = bug, let position = sample.bug {
            current.position = position
            bug = current
        }
        floatingScores.append(FloatingScore(text: "Rolled back to last good deploy", position: player.position))
        record("Rolled back to last good deploy")
        GameCenterClient.unlock(GameCenterIDs.firstRollback)
    }

    private func updateWaves(deltaTime: Double) {
        if pagers.contains(where: { $0.kind == .boss && !$0.isExploding }) {
            bossMiniTimer -= deltaTime
            if bossMiniTimer <= 0 {
                bossMiniTimer = 4
                spawnEdgePager(kind: .mini)
            }
        }
        guard stormWavesLeft > 0 else { return }
        stormTimer -= deltaTime
        guard stormTimer <= 0 else { return }
        stormWavesLeft -= 1
        stormTimer = 15
        for _ in 0..<4 {
            spawnEdgePager(kind: .standard)
        }
        record("Pager storm")
    }

    private func spawnEdgePager(kind: PagerKind) {
        let bounds = playfield
        guard bounds.width > 1, bounds.height > 1 else { return }
        let edge = Int.random(in: 0..<4)
        let position: CGPoint
        switch edge {
        case 0: position = CGPoint(x: CGFloat.random(in: 0...bounds.width), y: 20)
        case 1: position = CGPoint(x: CGFloat.random(in: 0...bounds.width), y: bounds.height - 20)
        case 2: position = CGPoint(x: 20, y: CGFloat.random(in: 0...bounds.height))
        default: position = CGPoint(x: bounds.width - 20, y: CGFloat.random(in: 0...bounds.height))
        }
        pagers.append(Pager(position: position, kind: kind))
    }

    private func record(_ text: String) {
        timeline.append(RunEvent(time: runTime, text: text))
    }
    
    func setPlayerRotation(_ degrees: Double) {
        guard gameState == .playing else { return }
        player.rotation = degrees
    }
    
    func rotatePlayer(by angle: Double) {
        guard gameState == .playing else { return }
        player.rotate(by: angle)
    }
    
    func shootMissile() {
        guard gameState == .playing else { return }
        
        let missile = Missile(
            position: player.position,
            direction: player.rotation,
            isKonami: konamiActive
        )
        missiles.append(missile)
        totalMissilesFired += 1
    }
    
    func handleKonamiInput(_ input: String) {
        let step = GameRules.konamiProgress(konamiInput + [input])
        konamiInput = step.buffer
        guard step.activated else { return }
        konamiActive = true

        // Deactivate after 30 seconds
        DispatchQueue.main.asyncAfter(deadline: .now() + 30.0) {
            self.konamiActive = false
        }
    }
    
    private func loadSettings() {
        invertControls = UserDefaults.standard.bool(forKey: "invert_movement_controls")
        
        // Listen for settings changes
        NotificationCenter.default.addObserver(
            forName: UserDefaults.didChangeNotification,
            object: nil,
            queue: .main
        ) { _ in
            DispatchQueue.main.async {
                self.invertControls = UserDefaults.standard.bool(forKey: "invert_movement_controls")
            }
        }
    }
    
    deinit {
        stopGameLoop()
        bugSpawnTimer?.invalidate()
        NotificationCenter.default.removeObserver(self)
    }
}