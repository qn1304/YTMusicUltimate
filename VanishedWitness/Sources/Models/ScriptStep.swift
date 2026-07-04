import Foundation

/// 이벤트 스크립트의 단일 스텝.
/// 씬 진입·핫스팟 조사·퍼즐 해결 등 모든 연출은 이 스텝의 배열로 기술된다.
/// 기획서의 "반드시 일어나야 하는 연출"(음악 급정지, 정적, 소원의 음성 등)을
/// 코드 수정 없이 JSON 데이터만으로 표현하기 위한 구조.
enum ScriptStep: Sendable, Equatable {
    /// 하은의 독백 (하단 자막)
    case monologue(text: String)
    /// 컷씬용 전면 캡션 (프롤로그/에필로그)
    case caption(text: String)
    /// 스피커를 통해 들리는 음성 자막 (소원)
    case voice(speaker: String, text: String)
    /// 조명 프리셋 크로스페이드
    case lighting(preset: LightingPreset)
    /// 사운드 이벤트 트리거
    case sound(event: SoundEvent)
    /// 햅틱 패턴 재생
    case haptic(pattern: HapticPattern)
    /// 정적 대기 (연출용 침묵 구간)
    case wait(seconds: Double)
    /// 배경음악·앰비언트 급정지 — Scene 1 이름 발견 연출
    case silence
    /// 진행 플래그 설정
    case setFlag(flag: String)
    /// 증거 아이템 획득
    case item(give: String)
    /// 업적 해금
    case achievement(id: String)
    /// 다음 공간으로 전환
    case transition(to: String, style: TransitionStyle?)
    /// 판결에 따라 분기되는 엔딩 카드 표시 (Scene 6)
    case endingCard
    /// 에필로그·크레딧으로 진행 (게임 종료)
    case ending
}

extension ScriptStep: Decodable {
    private enum CodingKeys: String, CodingKey {
        case type, text, speaker, preset, event, pattern, seconds, flag, give, id, to, style
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let type = try container.decode(String.self, forKey: .type)
        switch type {
        case "monologue":
            self = .monologue(text: try container.decode(String.self, forKey: .text))
        case "caption":
            self = .caption(text: try container.decode(String.self, forKey: .text))
        case "voice":
            self = .voice(
                speaker: try container.decode(String.self, forKey: .speaker),
                text: try container.decode(String.self, forKey: .text)
            )
        case "lighting":
            self = .lighting(preset: try container.decode(LightingPreset.self, forKey: .preset))
        case "sound":
            self = .sound(event: try container.decode(SoundEvent.self, forKey: .event))
        case "haptic":
            self = .haptic(pattern: try container.decode(HapticPattern.self, forKey: .pattern))
        case "wait":
            self = .wait(seconds: try container.decode(Double.self, forKey: .seconds))
        case "silence":
            self = .silence
        case "setFlag":
            self = .setFlag(flag: try container.decode(String.self, forKey: .flag))
        case "item":
            self = .item(give: try container.decode(String.self, forKey: .give))
        case "achievement":
            self = .achievement(id: try container.decode(String.self, forKey: .id))
        case "transition":
            self = .transition(
                to: try container.decode(String.self, forKey: .to),
                style: try container.decodeIfPresent(TransitionStyle.self, forKey: .style)
            )
        case "endingCard":
            self = .endingCard
        case "ending":
            self = .ending
        default:
            throw DecodingError.dataCorruptedError(
                forKey: .type, in: container,
                debugDescription: "알 수 없는 스크립트 스텝 타입: \(type)"
            )
        }
    }
}

/// 씬별 조명 프리셋 — 기획서 9장 '연출 요소'의 조명 흐름을 그대로 대응
enum LightingPreset: String, Decodable, Sendable {
    case memorialWarm      // Scene 1: 따뜻한 조문 조명
    case memorialDim       // Scene 1: 이름 발견 후 암전 연출
    case sunsetNostalgia   // Scene 2: 노을빛, 향수 색감
    case coldFluorescent   // Scene 3: 차가운 형광등, 깜빡임
    case warmLamp          // Scene 4: 따뜻하지만 좁은 스탠드 조명
    case redSpotlight      // Scene 5: 붉은 계열 저채도, 단일 스포트라이트
    case shadowlessWhite   // Scene 6: 순백색, 그림자 없는 균일한 조명
    case blackout          // 컷씬용 암전
}

enum SoundEvent: String, Decodable, Sendable {
    case ambienceStart     // 씬 앰비언트 시작
    case ambienceShift     // 씬 전환에 따른 앰비언트 변조
    case panelSlide        // 벽면 패널 슬라이드
    case fluorescentHum    // 형광등 험
    case crtNoise          // CRT 노이즈
    case closetLight       // 옷장 조명 점등
    case heartbeatStart    // 심장박동 저음 시작 (Scene 5)
    case allStop           // 모든 사운드 정지 (판결 확정·마지막 방)
}

enum HapticPattern: String, Decodable, Sendable {
    case subtleRumble      // Scene 2 소파 — 그날 밤의 잔진동
    case lowPulse          // 낮은 단발 펄스
    case heartbeatSlow     // Scene 5 심장박동 (점증은 엔진이 제어)
    case stop              // 모든 햅틱 정지
}

enum TransitionStyle: String, Decodable, Sendable {
    case fog        // Scene 1→2: 옅은 안개 효과
    case door       // 일반 통로 전환
    case darkness   // Scene 4→5: 어둠으로 잠김
    case whiteout   // Scene 5→6: 순백으로 전환
    case fade       // 단순 페이드
}
