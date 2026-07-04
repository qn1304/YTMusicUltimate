import SwiftUI

/// 자막 크기 3단계
enum SubtitleScale: String, CaseIterable, Identifiable {
    case standard, large, extraLarge

    var id: String { rawValue }

    var label: String {
        switch self {
        case .standard: return "기본"
        case .large: return "크게"
        case .extraLarge: return "아주 크게"
        }
    }

    var factor: CGFloat {
        switch self {
        case .standard: return 1.0
        case .large: return 1.18
        case .extraLarge: return 1.38
        }
    }
}

/// 사용자 설정 — UserDefaults에 즉시 반영되는 관찰 가능 저장소.
/// 접근성 요구사항(자막 크기·진동 토글·모션 감소·음량 개별 조절)을 담당한다.
@MainActor
@Observable
final class SettingsStore {
    private static let defaults = UserDefaults.standard

    var ambienceVolume: Double {
        didSet { Self.defaults.set(ambienceVolume, forKey: "settings.ambienceVolume") }
    }
    var effectsVolume: Double {
        didSet { Self.defaults.set(effectsVolume, forKey: "settings.effectsVolume") }
    }
    var hapticsEnabled: Bool {
        didSet { Self.defaults.set(hapticsEnabled, forKey: "settings.hapticsEnabled") }
    }
    var reduceMotion: Bool {
        didSet { Self.defaults.set(reduceMotion, forKey: "settings.reduceMotion") }
    }
    var subtitleScale: SubtitleScale {
        didSet { Self.defaults.set(subtitleScale.rawValue, forKey: "settings.subtitleScale") }
    }
    /// 대사 타자기 효과 (끄면 즉시 전체 표시 — 접근성)
    var typewriterEnabled: Bool {
        didSet { Self.defaults.set(typewriterEnabled, forKey: "settings.typewriterEnabled") }
    }

    init() {
        let d = Self.defaults
        ambienceVolume = d.object(forKey: "settings.ambienceVolume") as? Double ?? 0.8
        effectsVolume = d.object(forKey: "settings.effectsVolume") as? Double ?? 0.9
        hapticsEnabled = d.object(forKey: "settings.hapticsEnabled") as? Bool ?? true
        reduceMotion = d.object(forKey: "settings.reduceMotion") as? Bool ?? false
        subtitleScale = SubtitleScale(rawValue: d.string(forKey: "settings.subtitleScale") ?? "") ?? .standard
        typewriterEnabled = d.object(forKey: "settings.typewriterEnabled") as? Bool ?? true
    }

    /// 시스템 모션 감소와 인게임 설정 중 하나라도 켜져 있으면 모션을 줄인다
    var effectiveReduceMotion: Bool {
        reduceMotion || UIAccessibility.isReduceMotionEnabled
    }
}
