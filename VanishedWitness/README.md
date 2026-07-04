# 사라진 증인 (The Vanished Witness)

> **당신은, 그날 밤을 다시 살아야 한다**

심리 스릴러 방탈출 / 인터랙티브 드라마 — iOS 18+ · Swift 6 · SwiftUI + SpriteKit

8년 전 화재의 진짜 원인을 아무도 모른다 — 당신만 빼고.
이 게임의 탈출 조건은 문을 찾는 것이 아니라, **당신 자신을 판결하는 것**입니다.

## 게임 개요

| 항목 | 내용 |
|---|---|
| 제목 | 사라진 증인 |
| 장르 | 심리 스릴러 방탈출 / 인터랙티브 드라마 |
| 플랫폼 | iOS 18.0 이상 (iPhone / iPad) |
| 플레이 시간 | 75~90분 |
| 엔딩 | 판결에 따라 2갈래 (판결 A / 판결 B) |
| 언어 | 한국어 |

플레이어는 정하은이 되어, 한소원이 8년에 걸쳐 재구성한 그날의 현장 — 여섯 개의 공간을 통과합니다. 자신의 옛 기록, 타인의 증언, 지금 이 순간의 직관. 이 셋은 계속해서 어긋나고, 마지막 방에서 하은은 결국 하나의 판결을 내려야 합니다.

## 빌드 방법

이 프로젝트는 [XcodeGen](https://github.com/yonaskolb/XcodeGen)으로 Xcode 프로젝트를 생성합니다.

```bash
brew install xcodegen
cd VanishedWitness
xcodegen generate
open VanishedWitness.xcodeproj
```

### Pretendard 폰트 설치 (필수)

게임 타이포그래피는 [Pretendard](https://github.com/orioncactus/pretendard) (SIL Open Font License 1.1)를 사용합니다.
저장소 용량 관리를 위해 폰트 바이너리는 포함하지 않으므로, 빌드 전 아래 4개 파일을 `Resources/Fonts/`에 복사하세요.

- `Pretendard-Regular.otf`
- `Pretendard-Medium.otf`
- `Pretendard-SemiBold.otf`
- `Pretendard-Bold.otf`

다운로드: https://github.com/orioncactus/pretendard/releases (`Pretendard-1.3.9.zip` → `public/static/`)

폰트가 없어도 빌드·실행은 가능하며, 이 경우 시스템 폰트(SF Pro / Apple SD 산돌고딕 Neo)로 자동 폴백됩니다. 상용 배포 시에는 반드시 Pretendard를 포함하세요. 자세한 내용은 `Resources/Fonts/README.md` 참고.

## 아키텍처

MVVM + 단방향 상태 흐름. 자세한 설계는 [`Docs/ARCHITECTURE.md`](Docs/ARCHITECTURE.md) 참고.

```
Sources/
├── App/            앱 진입점, 루트 화면 전환
├── Models/         Codable 데이터 모델 (씬·퍼즐·대사·세이브)
├── Managers/       게임 엔진, 세이브, 오디오, 햅틱, 업적, 힌트
├── Puzzle/         데이터 주도 퍼즐 프레임워크 (엔진 + 뷰)
├── Scenes/         6개 공간 렌더링, 절차적 배경 아트, SpriteKit 효과
├── UI/             메뉴·HUD·설정·크레딧·업적, 테마/타이포그래피
├── ViewModels/     화면 상태 관리
├── Utilities/      공용 유틸리티
└── Extensions/     표준 타입 확장
Resources/
├── GameData/       모든 게임 콘텐츠 JSON (스토리·퍼즐·힌트·업적·엔딩)
├── Fonts/          Pretendard 설치 위치 (OFL 1.1)
└── Localization/   한국어 문자열
```

### 설계 원칙

- **기획서가 유일한 진실의 원천** — 스토리·감정선·연출 지시를 그대로 구현
- **데이터 주도 퍼즐** — 퍼즐 정의는 전부 JSON, 검증 엔진은 재사용 가능한 6종
- **모든 시각 자산은 절차적 렌더링** — Canvas/SpriteKit로 코드에서 생성 (라이선스 청결)
- **모든 오디오는 런타임 합성** — AVAudioEngine 기반 앰비언트/심장박동 (원본 저작)
- **접근성** — VoiceOver, 자막 크기, 모션 감소, 진동 토글, 색상 대비

## 라이선스

- 코드·게임 데이터·절차적 자산: 이 저장소의 라이선스를 따름 (원본 저작)
- 서드파티 자산 기록: [`Docs/ASSET_LICENSES.md`](Docs/ASSET_LICENSES.md)
