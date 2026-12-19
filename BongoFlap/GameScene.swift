import SpriteKit
import AVFoundation
import UIKit

final class SoundSynth {
    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private let format = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 1)!

    init() {
        engine.attach(player)
        engine.connect(player, to: engine.mainMixerNode, format: format)
        try? engine.start()
    }

    func playTone(startFreq: Double, endFreq: Double, duration: Double, volume: Float = 0.2) {
        let sampleRate = format.sampleRate
        let frameCount = AVAudioFrameCount(sampleRate * duration)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount) else { return }
        buffer.frameLength = frameCount

        let channelData = buffer.floatChannelData![0]
        var phase: Double = 0
        for i in 0..<Int(frameCount) {
            let t = Double(i) / Double(frameCount)
            let freq = startFreq + (endFreq - startFreq) * t
            phase += 2.0 * .pi * freq / sampleRate
            let env = Float(1.0 - t)
            channelData[i] = Float(sin(phase)) * volume * env
        }

        if !engine.isRunning {
            try? engine.start()
        }
        player.scheduleBuffer(buffer, at: nil, options: [], completionHandler: nil)
        if !player.isPlaying {
            player.play()
        }
    }

    func flap(level: Int) {
        let boost = Double(level - 1) * 30
        playTone(startFreq: 190 + boost, endFreq: 420 + boost, duration: 0.08, volume: 0.22)
    }
    func score(level: Int) {
        let base = 520 + Double(level - 1) * 65
        playTone(startFreq: base, endFreq: base * 1.4, duration: 0.11, volume: 0.20)
    }
    func banana() {
        playTone(startFreq: 660, endFreq: 1568, duration: 0.16, volume: 0.24)
    }
    func levelUp() {
        playTone(startFreq: 392, endFreq: 1046, duration: 0.26, volume: 0.26)
    }
    func hit() {
        playTone(startFreq: 220, endFreq: 42, duration: 0.28, volume: 0.30)
    }
}

final class GameScene: SKScene, SKPhysicsContactDelegate {
    weak var gameState: GameState?
    var isMuted: Bool = false

    private struct LevelConfig {
        let num: Int
        let name: String
        let minScore: Int
        let speed: CGFloat
        let gap: CGFloat
        let spawnInterval: TimeInterval
        let moveAmp: CGFloat
    }

    private let levels: [LevelConfig] = [
        LevelConfig(num: 1, name: "SUNNY CANOPY",  minScore: 0,  speed: 140, gap: 184, spawnInterval: 1.95, moveAmp: 0),
        LevelConfig(num: 2, name: "VINE VALLEY",   minScore: 8,  speed: 170, gap: 164, spawnInterval: 1.70, moveAmp: 0),
        LevelConfig(num: 3, name: "TREETOP RUSH",  minScore: 18, speed: 200, gap: 148, spawnInterval: 1.50, moveAmp: 22),
        LevelConfig(num: 4, name: "MONSOON DASH",  minScore: 30, speed: 230, gap: 134, spawnInterval: 1.35, moveAmp: 34),
        LevelConfig(num: 5, name: "JUNGLE FRENZY", minScore: 45, speed: 260, gap: 122, spawnInterval: 1.20, moveAmp: 44)
    ]
    private var currentLevelIndex = 0
    private var currentLevel: LevelConfig { levels[currentLevelIndex] }

    private enum Category {
        static let monkey: UInt32   = 1 << 0
        static let obstacle: UInt32 = 1 << 1
        static let score: UInt32    = 1 << 2
        static let banana: UInt32   = 1 << 3
    }

    private let synth = SoundSynth()
    private let flapHaptic = UIImpactFeedbackGenerator(style: .light)
    private let bananaHaptic = UIImpactFeedbackGenerator(style: .medium)
    private let hitHaptic = UINotificationFeedbackGenerator()

    private let groundHeight: CGFloat = 92
    private let pipeWidth: CGFloat = 66

    private var monkeyNode = SKNode()
    private var frontArm = SKShapeNode()
    private var normalEyes = SKNode()
    private var dizzyEyes = SKNode()
    private var worldLayer = SKNode()
    private var groundNodes: [SKNode] = []
    private var lastUpdateTime: TimeInterval = 0
    private var isPlaying = false
    private var isGameOver = false

    override func didMove(to view: SKView) {
        physicsWorld.gravity = CGVector(dx: 0, dy: -16.5)
        physicsWorld.contactDelegate = self

        setupBackground()
        addChild(worldLayer)
        setupGround()
        setupMonkey()
        resetGame()
    }

    private func setupBackground() {
        backgroundColor = UIColor(red: 0.31, green: 0.78, blue: 0.96, alpha: 1)

        // Tropical sun
        let sunGlow = SKShapeNode(circleOfRadius: 48)
        sunGlow.fillColor = UIColor.yellow.withAlphaComponent(0.28)
        sunGlow.strokeColor = .clear
        sunGlow.position = CGPoint(x: size.width * 0.80, y: size.height * 0.82)
        sunGlow.zPosition = -10
        addChild(sunGlow)

        let sun = SKShapeNode(circleOfRadius: 30)
        sun.fillColor = UIColor(red: 0.99, green: 0.88, blue: 0.28, alpha: 1)
        sun.strokeColor = .clear
        sun.position = sunGlow.position
        sun.zPosition = -9
        addChild(sun)

        // Soft drifting clouds
        for i in 0..<3 {
            let cloud = makeCloud()
            cloud.position = CGPoint(
                x: CGFloat(i) * (size.width / 2.2) + 40,
                y: size.height * (0.72 + CGFloat(i % 2) * 0.11)
            )
            cloud.zPosition = -8
            addChild(cloud)

            let drift = SKAction.moveBy(x: -size.width - 140, y: 0, duration: TimeInterval(22 + i * 6))
            let reset = SKAction.moveTo(x: size.width + 70, duration: 0)
            cloud.run(.repeatForever(.sequence([drift, reset])))
        }

        // Distant jungle canopy
        let canopy = SKShapeNode(rectOf: CGSize(width: size.width + 40, height: 70))
        canopy.fillColor = UIColor(red: 0.06, green: 0.73, blue: 0.51, alpha: 1)
        canopy.strokeColor = .clear
        canopy.position = CGPoint(x: size.width / 2, y: groundHeight + 25)
        canopy.zPosition = -5
        addChild(canopy)
    }

    private func makeCloud() -> SKNode {
        let node = SKNode()
        let circles: [(CGPoint, CGFloat)] = [
            (CGPoint(x: -18, y: 0), 16),
            (CGPoint(x: 0, y: 6), 21),
            (CGPoint(x: 20, y: 0), 15)
        ]
        for (pt, r) in circles {
            let c = SKShapeNode(circleOfRadius: r)
            c.fillColor = UIColor.white.withAlphaComponent(0.85)
            c.strokeColor = .clear
            c.position = pt
            node.addChild(c)
        }
        return node
    }

    private func setupGround() {
        for i in 0..<2 {
            let g = SKNode()
            g.position = CGPoint(x: CGFloat(i) * size.width, y: 0)
            g.zPosition = 5

            let dirt = SKShapeNode(rect: CGRect(x: 0, y: 0, width: size.width, height: groundHeight))
            dirt.fillColor = UIColor(red: 0.47, green: 0.21, blue: 0.06, alpha: 1)
            dirt.strokeColor = .clear
            g.addChild(dirt)

            let grass = SKShapeNode(rect: CGRect(x: 0, y: groundHeight - 18, width: size.width, height: 18))
            grass.fillColor = UIColor(red: 0.13, green: 0.77, blue: 0.37, alpha: 1)
            grass.strokeColor = UIColor(red: 0.08, green: 0.33, blue: 0.18, alpha: 1)
            grass.lineWidth = 2
            g.addChild(grass)

            addChild(g)
            groundNodes.append(g)
        }

        let groundCollider = SKNode()
        groundCollider.position = CGPoint(x: size.width / 2, y: groundHeight / 2)
        groundCollider.physicsBody = SKPhysicsBody(rectangleOf: CGSize(width: size.width * 2, height: groundHeight))
        groundCollider.physicsBody?.isDynamic = false
        groundCollider.physicsBody?.categoryBitMask = Category.obstacle
        groundCollider.physicsBody?.contactTestBitMask = Category.monkey
        addChild(groundCollider)
    }

    private func setupMonkey() {
        monkeyNode.removeAllChildren()
        monkeyNode.zPosition = 10

        let furColor = UIColor(red: 0.57, green: 0.25, blue: 0.05, alpha: 1)
        let darkOutline = UIColor(red: 0.27, green: 0.10, blue: 0.01, alpha: 1)
        let tanColor = UIColor(red: 0.99, green: 0.90, blue: 0.54, alpha: 1)

        // Curly tail
        let tailPath = CGMutablePath()
        tailPath.move(to: CGPoint(x: -14, y: -4))
        tailPath.addQuadCurve(to: CGPoint(x: -28, y: 8), control: CGPoint(x: -30, y: -12))
        let tail = SKShapeNode(path: tailPath)
        tail.strokeColor = furColor
        tail.lineWidth = 4.5
        tail.lineCap = .round
        monkeyNode.addChild(tail)

        // Body
        let body = SKShapeNode(ellipseOf: CGSize(width: 30, height: 26))
        body.fillColor = furColor
        body.strokeColor = darkOutline
        body.lineWidth = 2
        body.position = CGPoint(x: -2, y: -4)
        monkeyNode.addChild(body)

        // Belly
        let belly = SKShapeNode(ellipseOf: CGSize(width: 16, height: 14))
        belly.fillColor = tanColor
        belly.strokeColor = .clear
        belly.position = CGPoint(x: 2, y: -6)
        monkeyNode.addChild(belly)

        // Ears
        for pt in [CGPoint(x: -11, y: 9), CGPoint(x: 10, y: 11)] {
            let ear = SKShapeNode(circleOfRadius: 6.5)
            ear.fillColor = furColor
            ear.strokeColor = darkOutline
            ear.lineWidth = 1.8
            ear.position = pt
            monkeyNode.addChild(ear)

            let inner = SKShapeNode(circleOfRadius: 3.4)
            inner.fillColor = tanColor
            inner.strokeColor = .clear
            inner.position = pt
            monkeyNode.addChild(inner)
        }

        // Head
        let head = SKShapeNode(circleOfRadius: 14)
        head.fillColor = furColor
        head.strokeColor = darkOutline
        head.lineWidth = 2
        head.position = CGPoint(x: 2, y: 7)
        monkeyNode.addChild(head)

        // Snout
        let snout = SKShapeNode(circleOfRadius: 7.5)
        snout.fillColor = tanColor
        snout.strokeColor = .clear
        snout.position = CGPoint(x: 9, y: 4)
        monkeyNode.addChild(snout)

        // Normal eye
        normalEyes = SKNode()
        let eyeWhite = SKShapeNode(circleOfRadius: 4.2)
        eyeWhite.fillColor = .white
        eyeWhite.strokeColor = .clear
        eyeWhite.position = CGPoint(x: 7, y: 10)
        normalEyes.addChild(eyeWhite)

        let pupil = SKShapeNode(circleOfRadius: 2.1)
        pupil.fillColor = .black
        pupil.strokeColor = .clear
        pupil.position = CGPoint(x: 8.2, y: 10)
        normalEyes.addChild(pupil)
        monkeyNode.addChild(normalEyes)

        // Dizzy X eye
        dizzyEyes = SKNode()
        let xPath = CGMutablePath()
        xPath.move(to: CGPoint(x: 4, y: 13))
        xPath.addLine(to: CGPoint(x: 10, y: 7))
        xPath.move(to: CGPoint(x: 10, y: 13))
        xPath.addLine(to: CGPoint(x: 4, y: 7))
        let xShape = SKShapeNode(path: xPath)
        xShape.strokeColor = .black
        xShape.lineWidth = 2
        dizzyEyes.addChild(xShape)
        dizzyEyes.isHidden = true
        monkeyNode.addChild(dizzyEyes)

        // Flapping arm
        frontArm = SKShapeNode(ellipseOf: CGSize(width: 18, height: 9))
        frontArm.fillColor = UIColor(red: 0.71, green: 0.33, blue: 0.04, alpha: 1)
        frontArm.strokeColor = darkOutline
        frontArm.lineWidth = 1.8
        frontArm.position = CGPoint(x: -5, y: -5)
        monkeyNode.addChild(frontArm)

        monkeyNode.physicsBody = SKPhysicsBody(circleOfRadius: 16)
        monkeyNode.physicsBody?.allowsRotation = false
        monkeyNode.physicsBody?.categoryBitMask = Category.monkey
        monkeyNode.physicsBody?.collisionBitMask = Category.obstacle
        monkeyNode.physicsBody?.contactTestBitMask = Category.obstacle | Category.score | Category.banana
        monkeyNode.physicsBody?.isDynamic = false

        addChild(monkeyNode)
    }

    func resetGame() {
        worldLayer.removeAllChildren()
        removeAction(forKey: "spawnPipes")

        isPlaying = false
        isGameOver = false
        currentLevelIndex = 0
        normalEyes.isHidden = false
        dizzyEyes.isHidden = true

        monkeyNode.position = CGPoint(x: size.width * 0.28, y: size.height * 0.54)
        monkeyNode.zRotation = 0
        monkeyNode.physicsBody?.velocity = .zero
        monkeyNode.physicsBody?.isDynamic = false

        let bobUp = SKAction.moveBy(x: 0, y: 10, duration: 0.45)
        bobUp.timingMode = .easeInEaseOut
        monkeyNode.run(.repeatForever(.sequence([bobUp, bobUp.reversed()])), withKey: "idleBob")

        DispatchQueue.main.async {
            self.gameState?.score = 0
            self.gameState?.level = 1
            self.gameState?.levelName = self.levels[0].name
            self.gameState?.phase = .start
        }
    }

    private func scheduleSpawner() {
        removeAction(forKey: "spawnPipes")
        let spawn = SKAction.run { [weak self] in self?.spawnBambooPair() }
        let wait = SKAction.wait(forDuration: currentLevel.spawnInterval)
        run(.repeatForever(.sequence([wait, spawn])), withKey: "spawnPipes")
    }

    private func updateLevel(for newScore: Int) {
        var newIndex = 0
        for (idx, lvl) in levels.enumerated() where newScore >= lvl.minScore {
            newIndex = idx
        }
        if newIndex != currentLevelIndex {
            currentLevelIndex = newIndex
            scheduleSpawner()
            if !isMuted { synth.levelUp() }
            DispatchQueue.main.async {
                self.gameState?.level = self.currentLevel.num
                self.gameState?.levelName = self.currentLevel.name
            }
        }
    }

    private func startGame() {
        isPlaying = true
        monkeyNode.removeAction(forKey: "idleBob")
        monkeyNode.physicsBody?.isDynamic = true

        DispatchQueue.main.async {
            self.gameState?.phase = .playing
        }

        scheduleSpawner()
    }

    private func flap() {
        if isGameOver { return }
        if !isPlaying { startGame() }

        monkeyNode.physicsBody?.velocity = CGVector(dx: 0, dy: 0)
        monkeyNode.physicsBody?.applyImpulse(CGVector(dx: 0, dy: 14.5))

        frontArm.removeAllActions()
        frontArm.run(.sequence([
            .rotate(toAngle: 0.9, duration: 0.08),
            .rotate(toAngle: -0.25, duration: 0.16)
        ]))

        flapHaptic.impactOccurred()
        if !isMuted { synth.flap(level: currentLevel.num) }
    }

    private func spawnBambooPair() {
        let gap = currentLevel.gap
        let minTop: CGFloat = 85
        let maxTop = size.height - groundHeight - gap - 85
        let bottomHeight = CGFloat.random(in: minTop...max(minTop + 10, maxTop))
        let topHeight = size.height - groundHeight - gap - bottomHeight

        let pair = SKNode()
        pair.position = CGPoint(x: size.width + pipeWidth, y: 0)
        pair.zPosition = 2

        let bottomBamboo = makeBamboo(height: bottomHeight, isTop: false)
        bottomBamboo.position = CGPoint(x: 0, y: groundHeight + bottomHeight / 2)
        pair.addChild(bottomBamboo)

        let topBamboo = makeBamboo(height: topHeight, isTop: true)
        topBamboo.position = CGPoint(x: 0, y: size.height - topHeight / 2)
        pair.addChild(topBamboo)

        // Score gate
        let gate = SKNode()
        gate.position = CGPoint(x: pipeWidth / 2, y: groundHeight + bottomHeight + gap / 2)
        gate.physicsBody = SKPhysicsBody(rectangleOf: CGSize(width: 4, height: gap))
        gate.physicsBody?.isDynamic = false
        gate.physicsBody?.categoryBitMask = Category.score
        gate.physicsBody?.contactTestBitMask = Category.monkey
        pair.addChild(gate)

        // 55% chance of golden banana
        if Double.random(in: 0...1) < 0.55 {
            let banana = SKLabelNode(text: "🍌")
            banana.fontSize = 28
            banana.verticalAlignmentMode = .center
            banana.position = CGPoint(x: 0, y: groundHeight + bottomHeight + gap / 2 + CGFloat.random(in: -22...22))
            banana.physicsBody = SKPhysicsBody(circleOfRadius: 15)
            banana.physicsBody?.isDynamic = false
            banana.physicsBody?.categoryBitMask = Category.banana
            banana.physicsBody?.contactTestBitMask = Category.monkey
            pair.addChild(banana)
        }

        if currentLevel.moveAmp > 0 {
            let up = SKAction.moveBy(x: 0, y: currentLevel.moveAmp, duration: 1.1)
            up.timingMode = .easeInEaseOut
            pair.run(.repeatForever(.sequence([up, up.reversed()])))
        }

        worldLayer.addChild(pair)

        let distance = size.width + pipeWidth * 2 + 40
        let duration = TimeInterval(distance / currentLevel.speed)
        pair.run(.sequence([.moveBy(x: -distance, y: 0, duration: duration), .removeFromParent()]))
    }

    private func makeBamboo(height: CGFloat, isTop: Bool) -> SKNode {
        let node = SKShapeNode(rectOf: CGSize(width: pipeWidth, height: height), cornerRadius: 4)
        node.fillColor = UIColor(red: 0.13, green: 0.77, blue: 0.37, alpha: 1)
        node.strokeColor = UIColor(red: 0.08, green: 0.33, blue: 0.18, alpha: 1)
        node.lineWidth = 2.5

        let cap = SKShapeNode(rectOf: CGSize(width: pipeWidth + 10, height: 22), cornerRadius: 6)
        cap.fillColor = UIColor(red: 0.29, green: 0.87, blue: 0.50, alpha: 1)
        cap.strokeColor = UIColor(red: 0.08, green: 0.33, blue: 0.18, alpha: 1)
        cap.lineWidth = 2.5
        cap.position = CGPoint(x: 0, y: isTop ? -height / 2 + 11 : height / 2 - 11)
        node.addChild(cap)

        node.physicsBody = SKPhysicsBody(rectangleOf: CGSize(width: pipeWidth, height: height))
        node.physicsBody?.isDynamic = false
        node.physicsBody?.categoryBitMask = Category.obstacle
        node.physicsBody?.contactTestBitMask = Category.monkey
        return node
    }

    private func triggerGameOver() {
        guard !isGameOver else { return }
        isGameOver = true
        isPlaying = false
        removeAction(forKey: "spawnPipes")
        worldLayer.children.forEach { $0.removeAllActions() }

        normalEyes.isHidden = true
        dizzyEyes.isHidden = false

        hitHaptic.notificationOccurred(.error)
        if !isMuted { synth.hit() }

        DispatchQueue.main.async {
            self.gameState?.updateBestIfNeeded()
            self.gameState?.phase = .gameOver
        }
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        flap()
    }

    override func update(_ currentTime: TimeInterval) {
        let dt = lastUpdateTime == 0 ? 0 : min(0.05, currentTime - lastUpdateTime)
        lastUpdateTime = currentTime

        if !isGameOver {
            let speed = isPlaying ? currentLevel.speed : levels[0].speed * 0.5
            for g in groundNodes {
                g.position.x -= speed * CGFloat(dt)
                if g.position.x <= -size.width {
                    g.position.x += size.width * 2
                }
            }
        }

        if isPlaying, let vy = monkeyNode.physicsBody?.velocity.dy {
            let clamped = max(-550, min(420, vy))
            monkeyNode.zRotation = clamped * 0.0014

            if monkeyNode.position.y > size.height - 20 {
                monkeyNode.position.y = size.height - 20
                monkeyNode.physicsBody?.velocity.dy = 0
            }
        }
    }

    func didBegin(_ contact: SKPhysicsContact) {
        let mask = contact.bodyA.categoryBitMask | contact.bodyB.categoryBitMask

        if mask == (Category.monkey | Category.obstacle) {
            triggerGameOver()
        } else if mask == (Category.monkey | Category.score) {
            let gate = contact.bodyA.categoryBitMask == Category.score ? contact.bodyA.node : contact.bodyB.node
            gate?.removeFromParent()
            if !isMuted { synth.score(level: currentLevel.num) }
            DispatchQueue.main.async {
                guard let gs = self.gameState else { return }
                gs.score += 1
                self.updateLevel(for: gs.score)
            }
        } else if mask == (Category.monkey | Category.banana) {
            let banana = contact.bodyA.categoryBitMask == Category.banana ? contact.bodyA.node : contact.bodyB.node
            banana?.removeFromParent()
            bananaHaptic.impactOccurred()
            if !isMuted { synth.banana() }
            DispatchQueue.main.async {
                guard let gs = self.gameState else { return }
                gs.score += 2
                self.updateLevel(for: gs.score)
            }
        }
    }
}
