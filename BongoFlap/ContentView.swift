import SwiftUI
import SpriteKit

final class GameState: ObservableObject {
    enum Phase {
        case start
        case playing
        case gameOver
    }

    @Published var phase: Phase = .start
    @Published var score: Int = 0
    @Published var level: Int = 1
    @Published var levelName: String = "SUNNY CANOPY"
    @Published var bestScore: Int = UserDefaults.standard.integer(forKey: "bongo_flap_best_v1")
    @Published var isMuted: Bool = false

    func updateBestIfNeeded() {
        if score > bestScore {
            bestScore = score
            UserDefaults.standard.set(bestScore, forKey: "bongo_flap_best_v1")
        }
    }

    var medal: (icon: String, label: String) {
        switch score {
        case 50...: return ("👑", "Jungle King")
        case 30..<50: return ("🥇", "Gold Chimp")
        case 15..<30: return ("🥈", "Silver")
        case 5..<15: return ("🥉", "Bronze")
        default: return ("🍌", "Rookie")
        }
    }
}

struct ContentView: View {
    @StateObject private var gameState = GameState()
    @State private var scene: GameScene?

    var body: some View {
        GeometryReader { geo in
            ZStack {
                if let scene = scene {
                    SpriteView(scene: scene, options: [.ignoresSiblingOrder])
                        .ignoresSafeArea()
                } else {
                    Color(red: 0.22, green: 0.74, blue: 0.97)
                        .ignoresSafeArea()
                }

                // Top HUD
                VStack {
                    HStack {
                        HStack(spacing: 8) {
                            HStack(spacing: 6) {
                                Text("BEST")
                                    .font(.caption2.weight(.heavy))
                                    .tracking(1)
                                Text("\(gameState.bestScore)")
                                    .font(.caption.monospacedDigit().weight(.black))
                                    .foregroundColor(.yellow)
                            }
                            .foregroundColor(.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(.black.opacity(0.32), in: Capsule())

                            if gameState.phase == .playing {
                                Text("LVL \(gameState.level)")
                                    .font(.caption2.monospacedDigit().weight(.black))
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(Color.green.opacity(0.85), in: Capsule())
                            }
                        }

                        Spacer()

                        Button {
                            gameState.isMuted.toggle()
                            scene?.isMuted = gameState.isMuted
                        } label: {
                            Image(systemName: gameState.isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundColor(.white)
                                .frame(width: 38, height: 38)
                                .background(.black.opacity(0.32), in: Circle())
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 12)

                    if gameState.phase == .playing {
                        Text("\(gameState.score)")
                            .font(.system(size: 56, weight: .black, design: .rounded))
                            .foregroundColor(.white)
                            .shadow(color: .black.opacity(0.45), radius: 0, x: 0, y: 3)
                            .padding(.top, 8)
                    }

                    Spacer()
                }

                // Start Overlay
                if gameState.phase == .start {
                    VStack {
                        VStack(spacing: 6) {
                            Text("JUNGLE ARCADE")
                                .font(.caption2.weight(.black))
                                .tracking(1.6)
                                .foregroundColor(Color(red: 0.27, green: 0.14, blue: 0.04))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 4)
                                .background(Color.yellow.opacity(0.95), in: Capsule())

                            Text("BONGO FLAP")
                                .font(.system(size: 46, weight: .black, design: .rounded))
                                .foregroundColor(.white)
                                .shadow(color: Color(red: 0.36, green: 0.20, blue: 0.09), radius: 0, x: 0, y: 4)

                            Text("Dodge bamboo & grab golden bananas!")
                                .font(.subheadline.weight(.semibold))
                                .foregroundColor(.white.opacity(0.95))
                                .shadow(color: .black.opacity(0.35), radius: 3, x: 0, y: 1)
                        }
                        .padding(.top, 78)

                        Spacer()

                        VStack(spacing: 8) {
                            Text("👆 Tap Anywhere to Flap")
                                .font(.subheadline.weight(.heavy))
                                .foregroundColor(Color(red: 0.02, green: 0.25, blue: 0.16))
                                .padding(.horizontal, 20)
                                .padding(.vertical, 11)
                                .background(.white.opacity(0.95), in: Capsule())
                                .shadow(color: .black.opacity(0.22), radius: 8, x: 0, y: 4)

                            Text("+1 per bamboo · +2 per golden banana")
                                .font(.caption.weight(.medium))
                                .foregroundColor(.white.opacity(0.9))
                                .shadow(color: .black.opacity(0.4), radius: 2, x: 0, y: 1)

                            Text("Created by Osama Alkam")
                                .font(.caption.weight(.semibold))
                                .foregroundColor(.white.opacity(0.85))
                                .shadow(color: .black.opacity(0.45), radius: 2, x: 0, y: 1)
                                .padding(.top, 2)
                        }
                        .padding(.bottom, 56)
                    }
                    .allowsHitTesting(false)
                }

                // Game Over Overlay
                if gameState.phase == .gameOver {
                    Color.black.opacity(0.45)
                        .ignoresSafeArea()

                    VStack(spacing: 16) {
                        VStack(spacing: 2) {
                            Text("BONK!")
                                .font(.caption.weight(.black))
                                .tracking(1.5)
                                .foregroundColor(.orange)
                            Text("Game Over")
                                .font(.system(size: 32, weight: .black, design: .rounded))
                                .foregroundColor(Color(red: 0.12, green: 0.11, blue: 0.10))
                        }

                        HStack(spacing: 20) {
                            VStack(spacing: 4) {
                                Text("MEDAL")
                                    .font(.caption2.weight(.bold))
                                    .foregroundColor(.brown)
                                Text(gameState.medal.icon)
                                    .font(.system(size: 38))
                                Text(gameState.medal.label)
                                    .font(.caption2.weight(.bold))
                                    .foregroundColor(.secondary)
                            }
                            .frame(maxWidth: .infinity)

                            Divider().frame(height: 54)

                            VStack(alignment: .trailing, spacing: 8) {
                                VStack(alignment: .trailing, spacing: 0) {
                                    Text("SCORE")
                                        .font(.caption2.weight(.bold))
                                        .foregroundColor(.brown)
                                    Text("\(gameState.score)")
                                        .font(.title2.monospacedDigit().weight(.black))
                                        .foregroundColor(.primary)
                                }
                                VStack(alignment: .trailing, spacing: 0) {
                                    Text("BEST")
                                        .font(.caption2.weight(.bold))
                                        .foregroundColor(.brown)
                                    Text("\(gameState.bestScore)")
                                        .font(.headline.monospacedDigit().weight(.heavy))
                                        .foregroundColor(.green)
                                }
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .padding(16)
                        .background(Color.orange.opacity(0.14), in: RoundedRectangle(cornerRadius: 18))

                        Button {
                            scene?.resetGame()
                        } label: {
                            Text("Play Again")
                                .font(.headline.weight(.black))
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(Color.green, in: RoundedRectangle(cornerRadius: 16))
                                .shadow(color: .green.opacity(0.35), radius: 8, x: 0, y: 4)
                        }

                        Text("Created by Osama Alkam")
                            .font(.caption.weight(.semibold))
                            .foregroundColor(.secondary)
                    }
                    .padding(24)
                    .frame(maxWidth: 300)
                    .background(Color(red: 1.0, green: 0.98, blue: 0.92), in: RoundedRectangle(cornerRadius: 28))
                    .overlay(
                        RoundedRectangle(cornerRadius: 28)
                            .stroke(Color.brown.opacity(0.7), lineWidth: 4)
                    )
                    .shadow(color: .black.opacity(0.35), radius: 20, x: 0, y: 10)
                    .transition(.scale.combined(with: .opacity))
                }
            }
            .onAppear {
                if scene == nil {
                    let newScene = GameScene(size: geo.size)
                    newScene.scaleMode = .resizeFill
                    newScene.gameState = gameState
                    scene = newScene
                }
            }
        }
    }
}
