# 아키텍처 문서 — 사라진 증인

## 전체 구조

MVVM + 단방향 데이터 흐름. Swift 6 완전 동시성 검사(`SWIFT_STRICT_CONCURRENCY: complete`) 하에서
UI 상태를 다루는 모든 매니저는 `@MainActor` + `@Observable`로 격리하고,
오디오 합성처럼 실시간성이 필요한 작업만 백그라운드로 분리한다.

```
┌─────────────────────────────────────────────────────┐
│  SwiftUI Views (UI/, Scenes/, Puzzle/Views/)         │
│    · 상태를 구독하고 인텐트만 전달                       │
└──────────────▲───────────────────┬──────────────────┘
               │ observe           │ intent
┌──────────────┴───────────────────▼──────────────────┐
│  ViewModels (GameViewModel, MenuViewModel)           │
└──────────────▲───────────────────┬──────────────────┘
               │                   │
┌──────────────┴───────────────────▼──────────────────┐
│  Managers                                            │
│    GameEngine      — 진행 상태 머신, 플래그, 인벤토리     │
│    ScriptRunner    — JSON 이벤트 스크립트 실행(연출 큐)   │
│    SaveManager     — JSON 세이브/오토세이브/이어하기      │
│    AudioDirector   — AVAudioEngine 절차적 사운드스케이프  │
│    HapticsManager  — CoreHaptics (심장박동·진동 연출)    │
│    HintManager     — 3단계 힌트                        │
│    AchievementManager — 업적                          │
│    GameDataStore   — 번들 JSON 로딩·검증               │
└──────────────────────────────────────────────────────┘
```

## 게임 콘텐츠 파이프라인

모든 스토리·퍼즐·연출은 `Resources/GameData/*.json`에 정의된다. 코드는 콘텐츠를 모른다.

| 파일 | 내용 |
|---|---|
| `scenes.json` | 6개 공간 — 분위기 팔레트, 핫스팟, 진입/퇴장 연출 스크립트 |
| `puzzles.json` | 퍼즐 정의 — 종류(engine), 정답, 실패 반응, 보상 플래그 |
| `dialogue.json` | 대사·독백·소원의 음성(자막) 노드 |
| `hints.json` | 퍼즐별 3단계 힌트 |
| `achievements.json` | 업적 정의 |
| `endings.json` | 판결 A/B 엔딩 카드, 공통 마지막 문장 |

### 이벤트 스크립팅

씬 진입, 퍼즐 해결, 핫스팟 조사 시 `ScriptRunner`가 스텝 배열을 순차 실행한다.
스텝 종류: `dialogue`(대사), `monologue`(독백), `voice`(소원 음성 자막), `lighting`(조명 전환),
`sound`(사운드 이벤트), `haptic`(햅틱 패턴), `wait`(정적), `setFlag`(플래그), `unlockHotspot`,
`transition`(공간 전환), `achievement`, `silence`(음악 급정지 — Scene 1 연출).

이 구조 덕분에 기획서의 "반드시 일어나야 하는 연출"(음악 뚝 끊김 → 정적 → 소원의 목소리 등)이
코드 수정 없이 JSON 시퀀스로 기술된다.

## 퍼즐 프레임워크

`PuzzleEngine` 프로토콜을 구현한 6개의 재사용 가능한 검증 엔진. 퍼즐 인스턴스는 JSON으로만 정의.

| engine | 검증 방식 | 기획서 대응 |
|---|---|---|
| `search` | 목록에서 특정 항목 발견 | Scene 1 방명록 — 자기 이름 발견 |
| `codeLock` | 숫자 코드 일치 | Scene 2 일기장 날짜 캐비닛 |
| `matching` | 항목 쌍 대응(모순 대조) | Scene 3 진술서 대조 |
| `keypad` | 단서 조합 암호 | Scene 3 서류 캐비닛 뒷면 |
| `dial` | 링별 단어 조합으로 문장 완성 | Scene 4 편지 문장 다이얼 자물쇠 |
| `verdict` | 정답 없음 — 저울 기울기 판정 | Scene 5 심판의 방 (유일한 정답 없는 퍼즐) |

`verdict`는 실패가 존재하지 않는다. 어느 쪽으로 기울어도 문은 열리고, 기운 방향이
`SaveState.verdict`에 기록되어 Scene 6 엔딩 카드를 분기시킨다.

## 연출(시네마틱) 시스템

- **조명**: 씬별 팔레트(`LightingState`)를 크로스페이드. 기획서의 조명 흐름(조문 조명 → 노을빛 →
  형광등 깜빡임 → 스탠드 → 저채도 적색 스포트라이트 → 순백)을 그대로 구현.
- **파티클**: SpriteKit 오버레이 — 먼지, 안개(Scene 1→2 전환), 잔불 입자, CRT 노이즈.
- **카메라**: 시차(Parallax) 기울기 효과 + 연출 시 미세 줌/셰이크. 모션 감소 설정 시 전부 비활성.
- **정적의 연출**: Scene 5 판결 확정 순간 모든 오디오·햅틱 정지, Scene 6은 연출 부재 자체가 연출.

## 오디오

바이너리 오디오 자산 없이 `AVAudioEngine` + 소스 노드로 런타임 합성한다.
- 앰비언트 드론(씬별 음색·밀도 파라미터), 저음 심장박동(Scene 5, 판결 직전까지 점증),
  형광등 험(Scene 3), 백색 정적.
- 장점: 완전한 원본 저작(라이선스 청결), 용량 0, 씬 파라미터에 따른 연속 변조.

## 세이브 시스템

`SaveManager`가 `Documents/save_v1.json`에 직렬화. 씬 전환·퍼즐 해결·판결 시 오토세이브.
메인 메뉴 "이어하기"는 세이브 존재 시에만 노출. 세이브 포맷은 버전 필드로 마이그레이션 대비.

## 성능

- 절차적 배경은 씬 진입 시 1회 래스터라이즈 후 캐시 (drawingGroup)
- SpriteKit 파티클은 씬당 1개 SKScene, 미사용 시 일시정지
- 120Hz ProMotion: CADisableMinimumFrameDurationOnPhone + 저비용 레이어
- 오디오 그래프는 앱 수명 동안 1회 구성, 파라미터만 변조

## 접근성

- 모든 핫스팟·퍼즐 요소에 VoiceOver 레이블/힌트
- 자막 크기 3단계(설정), Dynamic Type 존중
- 모션 감소(시스템 설정 + 인게임 토글 병행), 진동 토글, 음량 개별 조절
- 색상만으로 정보를 전달하지 않음(저울 기울기는 텍스트·형태 병행)
