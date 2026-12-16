//
//  GameModels.swift
//  Pagertron
//
//  Created by Tom Wentworth on 7/1/25.
//

import Foundation
import SwiftUI

struct GameConstants {
    static let playerSize: CGFloat = 30
    static let pagerSize: CGFloat = 30
    static let missileSize: CGFloat = 8
    static let konamiMissileSize: CGFloat = 40
    static let bugSize: CGFloat = 50
    static let collisionRadius: CGFloat = 20
    static let safeDistance: CGFloat = 150
    static let playerSpeed: CGFloat = 200
    static let missileSpeed: CGFloat = 300
    static let friction: CGFloat = 0.95
    static let thrustPower: CGFloat = 350
}

struct Player {
    var position: CGPoint
    var velocity: CGPoint
    var rotation: Double // in degrees
    var isThrusting: Bool
    var invulnerableTime: Double
    
    init(in bounds: CGSize = .zero, withInvulnerability: Bool = false) {
        self.position = CGPoint(x: bounds.width / 2, y: bounds.height / 2)
        self.velocity = CGPoint.zero
        self.rotation = 0
        self.isThrusting = false
        self.invulnerableTime = withInvulnerability ? 3.0 : 0
    }
    
    mutating func update(deltaTime: Double, bounds: CGSize) {
        // Update invulnerability
        if invulnerableTime > 0 {
            invulnerableTime -= deltaTime
            if invulnerableTime < 0 {
                invulnerableTime = 0
            }
        }
        
        // Apply friction
        velocity.x *= GameConstants.friction
        velocity.y *= GameConstants.friction
        
        // Update position
        position.x += velocity.x * deltaTime
        position.y += velocity.y * deltaTime
        
        // Wrap around the playfield. A zero size means layout has not arrived yet.
        if bounds.width > 0 {
            if position.x < 0 { position.x = bounds.width }
            if position.x > bounds.width { position.x = 0 }
        }
        if bounds.height > 0 {
            if position.y < 0 { position.y = bounds.height }
            if position.y > bounds.height { position.y = 0 }
        }
    }
    
    var isInvulnerable: Bool {
        return invulnerableTime > 0
    }
    
    mutating func thrust(deltaTime: Double) {
        let radians = rotation * .pi / 180
        let thrustX = sin(radians) * GameConstants.thrustPower * deltaTime
        let thrustY = -cos(radians) * GameConstants.thrustPower * deltaTime
        
        velocity.x += thrustX
        velocity.y += thrustY
    }
    
    mutating func rotate(by angle: Double) {
        rotation += angle
        while rotation >= 360 { rotation -= 360 }
        while rotation < 0 { rotation += 360 }
    }
}

struct Pager {
    let id: UUID
    var position: CGPoint
    var isExploding: Bool
    var explosionTime: Double
    var kind: PagerKind
    var hitsRemaining: Int
    var dashRemaining: Double
    var dashCooldown: Double
    var dashVelocity: CGPoint
    
    init(position: CGPoint, kind: PagerKind = .standard) {
        self.id = UUID()
        self.position = position
        self.isExploding = false
        self.explosionTime = 0
        self.kind = kind
        self.hitsRemaining = kind.hits
        self.dashRemaining = 0
        self.dashCooldown = 1.2
        self.dashVelocity = .zero
    }
    
    mutating func update(deltaTime: Double, playerPosition: CGPoint, level: Int, speedScale: CGFloat = 1) {
        if isExploding {
            explosionTime += deltaTime
        } else {
            // Move toward player
            let dx = playerPosition.x - position.x
            let dy = playerPosition.y - position.y
            let distance = sqrt(dx * dx + dy * dy)
            
            if kind == .vibrating {
                dashCooldown -= deltaTime
                if dashRemaining > 0 {
                    dashRemaining -= deltaTime
                    position.x += dashVelocity.x * deltaTime
                    position.y += dashVelocity.y * deltaTime
                } else if dashCooldown <= 0 {
                    dashVelocity = EnemyRules.dashVelocity(from: position, to: playerPosition)
                    dashRemaining = 0.35
                    dashCooldown = 1.8
                }
            }

            if distance > 0 && dashRemaining <= 0 {
                // Base speed starts slow, increases 10% per level
                let baseSpeed: CGFloat = 25
                let kindScale: CGFloat = kind == .boss ? 0.65 : (kind == .mini ? 1.25 : 1)
                let speedMultiplier = pow(1.1, Double(level - 1))
                let speed = baseSpeed * speedMultiplier * speedScale * kindScale
                
                let normalizedDx = dx / distance
                let normalizedDy = dy / distance
                
                position.x += normalizedDx * speed * deltaTime
                position.y += normalizedDy * speed * deltaTime
            }
        }
    }
    
    mutating func update(deltaTime: Double) {
        if isExploding {
            explosionTime += deltaTime
        }
    }
    
    var shouldRemove: Bool {
        return isExploding && explosionTime > 0.5
    }
}

struct Missile {
    let id: UUID
    var position: CGPoint
    var velocity: CGPoint
    var isKonami: Bool
    var timeAlive: Double
    
    init(position: CGPoint, direction: Double, isKonami: Bool = false) {
        self.id = UUID()
        self.position = position
        self.isKonami = isKonami
        self.timeAlive = 0
        
        let radians = direction * .pi / 180
        let speed = GameConstants.missileSpeed
        self.velocity = CGPoint(
            x: sin(radians) * speed,
            y: -cos(radians) * speed
        )
    }
    
    mutating func update(deltaTime: Double) {
        position.x += velocity.x * deltaTime
        position.y += velocity.y * deltaTime
        timeAlive += deltaTime
    }
    
    func shouldRemove(in bounds: CGSize) -> Bool {
        return timeAlive > 3.0 ||
               position.x < -50 || position.x > bounds.width + 50 ||
               position.y < -50 || position.y > bounds.height + 50
    }
}

struct Explosion {
    let id: UUID
    var position: CGPoint
    var time: Double
    let duration: Double
    
    init(position: CGPoint, duration: Double = 0.5) {
        self.id = UUID()
        self.position = position
        self.time = 0
        self.duration = duration
    }
    
    mutating func update(deltaTime: Double) {
        time += deltaTime
    }
    
    var shouldRemove: Bool {
        return time >= duration
    }
    
    var scale: CGFloat {
        let progress = time / duration
        return 1.0 + progress * 2.0
    }
    
    var opacity: Double {
        let progress = time / duration
        return 1.0 - progress
    }
}

struct Bug {
    let id: UUID
    var position: CGPoint
    var velocity: CGPoint
    var timeAlive: Double
    
    init(position: CGPoint) {
        self.id = UUID()
        self.position = position
        self.timeAlive = 0
        
        // Random diagonal movement
        let speed: CGFloat = 100
        let angle = Double.random(in: 0...(2 * .pi))
        self.velocity = CGPoint(
            x: cos(angle) * speed,
            y: sin(angle) * speed
        )
    }
    
    mutating func update(deltaTime: Double, bounds: CGSize) {
        position.x += velocity.x * deltaTime
        position.y += velocity.y * deltaTime
        timeAlive += deltaTime
        
        // Bounce off the playfield. Skip an axis the bug cannot fit on, or it would reverse forever.
        let limitX = bounds.width - GameConstants.bugSize
        if limitX > 0 && (position.x <= 0 || position.x >= limitX) {
            velocity.x = -velocity.x
            position.x = max(0, min(limitX, position.x))
        }
        let limitY = bounds.height - GameConstants.bugSize
        if limitY > 0 && (position.y <= 0 || position.y >= limitY) {
            velocity.y = -velocity.y
            position.y = max(0, min(limitY, position.y))
        }
    }
    
    var shouldRemove: Bool {
        return timeAlive > 10.0 // Remove after 10 seconds if not killed
    }
}

struct FloatingScore {
    let id: UUID
    let text: String
    var position: CGPoint
    var time: Double
    let duration: Double
    let isBugScore: Bool
    
    init(score: Int, position: CGPoint, isBugScore: Bool = false) {
        self.init(text: isBugScore ? "SQUASHED THE BUG +\(score)" : "+\(score)", position: position, isBugScore: isBugScore)
    }

    init(text: String, position: CGPoint, isBugScore: Bool = false) {
        self.id = UUID()
        self.text = text
        self.position = position
        self.time = 0
        self.duration = 1.5
        self.isBugScore = isBugScore
    }
    
    mutating func update(deltaTime: Double) {
        time += deltaTime
        position.y -= 50 * deltaTime // Float upward
    }
    
    var shouldRemove: Bool {
        return time >= duration
    }
    
    var opacity: Double {
        let progress = time / duration
        return 1.0 - progress
    }
}

enum PickupKind: Equatable {
    case rollback
    case flag(FeatureFlag)
}

struct Pickup {
    let id: UUID
    var position: CGPoint
    var velocity: CGPoint
    var kind: PickupKind

    init(position: CGPoint, kind: PickupKind) {
        self.id = UUID()
        self.position = position
        self.kind = kind
        let angle = Double.random(in: 0...(2 * .pi))
        let speed: CGFloat = 40
        self.velocity = CGPoint(x: CGFloat(cos(angle)) * speed, y: CGFloat(sin(angle)) * speed)
    }

    mutating func update(deltaTime: Double, bounds: CGSize) {
        position.x += velocity.x * deltaTime
        position.y += velocity.y * deltaTime
        if bounds.width > 40, position.x < 20 || position.x > bounds.width - 20 {
            velocity.x = -velocity.x
            position.x = min(max(20, position.x), bounds.width - 20)
        }
        if bounds.height > 40, position.y < 20 || position.y > bounds.height - 20 {
            velocity.y = -velocity.y
            position.y = min(max(20, position.y), bounds.height - 20)
        }
    }
}

enum GameState {
    case menu
    case playing
    case transitioning
    case interstitial
    case gameOver
    case finale
}