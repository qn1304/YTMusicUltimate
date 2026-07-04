# 자산 라이선스 기록 — 사라진 증인

상용 배포를 위한 전체 자산 라이선스 대장. 모든 자산은 상업적 사용이 명시적으로 허용된 것만 포함한다.

## 1. 코드

| 자산 | 제작자 | 출처 | 라이선스 | 수정 여부 | 상업적 사용 |
|---|---|---|---|---|---|
| 게임 전체 소스 코드 | 본 프로젝트 | 이 저장소 | 원본 저작 | — | 허용 |

외부 코드 의존성 없음 (Apple 시스템 프레임워크 SwiftUI / SpriteKit / AVFoundation / CoreHaptics만 사용).

## 2. 시각 자산

| 자산 | 제작자 | 출처 | 라이선스 | 수정 여부 | 상업적 사용 |
|---|---|---|---|---|---|
| 씬 배경 6종 (절차적 렌더링) | 본 프로젝트 | `Sources/Scenes/SceneArt.swift` | 원본 저작 | — | 허용 |
| 파티클·안개·CRT 효과 | 본 프로젝트 | `Sources/Scenes/Effects/` | 원본 저작 | — | 허용 |
| UI 아이콘 | Apple SF Symbols | 시스템 제공 | Xcode/iOS SDK 라이선스 (앱 내 사용 허용) | 없음 | 허용 |

외부 이미지 파일 없음. 모든 장면 아트는 코드(Core Graphics/Canvas/SpriteKit)로 생성된 원본 저작물이다.

## 3. 오디오

| 자산 | 제작자 | 출처 | 라이선스 | 수정 여부 | 상업적 사용 |
|---|---|---|---|---|---|
| 앰비언트 드론·심장박동·정적·효과음 전체 | 본 프로젝트 | `Sources/Managers/AudioDirector.swift` (런타임 합성) | 원본 저작 | — | 허용 |

외부 오디오 파일 없음. 모든 사운드는 AVAudioEngine으로 런타임에 합성된다.

## 4. 폰트

| 자산 | 제작자 | 출처 | 라이선스 | 수정 여부 | 상업적 사용 |
|---|---|---|---|---|---|
| Pretendard (Regular/Medium/SemiBold/Bold) | 길형진 (orioncactus) | https://github.com/orioncactus/pretendard | SIL Open Font License 1.1 | 없음 | 허용 (임베딩 포함) |

- OFL 1.1 전문: https://openfontlicense.org
- 폰트 바이너리는 저장소에 포함하지 않으며 빌드 시 `Resources/Fonts/`에 복사한다 (`Resources/Fonts/README.md`).
- OFL 요구사항에 따라 앱 크레딧 화면에 폰트 저작권 고지를 포함했다 (`CreditsView`).

## 5. 게임 텍스트·시나리오

| 자산 | 제작자 | 출처 | 라이선스 | 수정 여부 | 상업적 사용 |
|---|---|---|---|---|---|
| 시나리오·대사·퍼즐 텍스트 전체 | 본 프로젝트 (원 기획서 기반) | `Resources/GameData/*.json` | 원본 저작 | — | 허용 |
