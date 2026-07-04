import CoreHaptics
import UIKit

/// CoreHaptics 기반 햅틱 연출.
/// - Scene 2 소파: 그날 밤의 잔진동 (subtleRumble)
/// - Scene 5: 심장박동 루프 — 판결 직전까지 점증, 확정 순간 완전 정지
@MainActor
final class HapticsManager {
    private var engine: CHHapticEngine?
    private var heartbeatPlayer: CHHapticAdvancedPatternPlayer?
    private let supportsHaptics = CHHapticEngine.capabilitiesForHardware().supportsHaptics

    /// 설정의 진동 토글과 연동 (꺼지면 모든 재생 무시·정지)
    var isEnabled = true {
        didSet { if !isEnabled { stopAll() } }
    }

    init() {
        prepareEngine()
    }

    private func prepareEngine() {
        guard supportsHaptics else { return }
        do {
            let engine = try CHHapticEngine()
            engine.playsHapticsOnly = true
            engine.resetHandler = { [weak self] in
                Task { @MainActor [weak self] in
                    self?.heartbeatPlayer = nil
                    try? self?.engine?.start()
                }
            }
            try engine.start()
            self.engine = engine
        } catch {
            engine = nil
        }
    }

    func play(_ pattern: HapticPattern) {
        guard isEnabled, supportsHaptics, let engine else { return }
        switch pattern {
        case .subtleRumble:
            playOneShot(events: Self.subtleRumbleEvents, on: engine)
        case .lowPulse:
            playOneShot(events: Self.lowPulseEvents, on: engine)
        case .heartbeatSlow:
            startHeartbeat(on: engine)
        case .stop:
            stopAll()
        }
    }

    /// 저울에 증거가 올라갈수록 심장박동을 키운다 (0...1)
    func setHeartbeatIntensity(_ value: Double) {
        guard isEnabled, let heartbeatPlayer else { return }
        let param = CHHapticDynamicParameter(
            parameterID: .hapticIntensityControl,
            value: Float(0.35 + value * 0.65),
            relativeTime: 0
        )
        try? heartbeatPlayer.sendParameters([param], atTime: CHHapticTimeImmediate)
    }

    func stopAll() {
        try? heartbeatPlayer?.stop(atTime: CHHapticTimeImmediate)
        heartbeatPlayer = nil
    }

    // MARK: - 패턴 정의

    private func playOneShot(events: [CHHapticEvent], on engine: CHHapticEngine) {
        guard let pattern = try? CHHapticPattern(events: events, parameters: []),
              let player = try? engine.makePlayer(with: pattern) else { return }
        try? engine.start()
        try? player.start(atTime: CHHapticTimeImmediate)
    }

    private func startHeartbeat(on engine: CHHapticEngine) {
        guard heartbeatPlayer == nil,
              let pattern = try? CHHapticPattern(events: Self.heartbeatEvents, parameters: []),
              let player = try? engine.makeAdvancedPlayer(with: pattern) else { return }
        player.loopEnabled = true
        try? engine.start()
        try? player.start(atTime: CHHapticTimeImmediate)
        heartbeatPlayer = player
    }

    /// 소파의 미세한 떨림 — 길고 약한 연속 진동
    private static var subtleRumbleEvents: [CHHapticEvent] {
        [
            CHHapticEvent(
                eventType: .hapticContinuous,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.28),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.12)
                ],
                relativeTime: 0,
                duration: 1.6
            )
        ]
    }

    private static var lowPulseEvents: [CHHapticEvent] {
        [
            CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.6),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.2)
                ],
                relativeTime: 0
            )
        ]
    }

    /// 심장박동 — '쿵-쿵' 두 번의 트랜지언트가 1.15초 주기로 반복
    private static var heartbeatEvents: [CHHapticEvent] {
        [
            CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.55),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.15)
                ],
                relativeTime: 0
            ),
            CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.38),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.1)
                ],
                relativeTime: 0.20
            ),
            // 주기를 1.15초로 맞추기 위한 무음 이벤트
            CHHapticEvent(
                eventType: .hapticContinuous,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.001),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0)
                ],
                relativeTime: 1.13,
                duration: 0.02
            )
        ]
    }
}
