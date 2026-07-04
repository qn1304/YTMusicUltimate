# Pretendard 폰트 설치 안내

이 디렉터리에 아래 4개 파일을 복사한 뒤 빌드하세요.

```
Pretendard-Regular.otf
Pretendard-Medium.otf
Pretendard-SemiBold.otf
Pretendard-Bold.otf
```

## 다운로드

1. https://github.com/orioncactus/pretendard/releases 에서 최신 `Pretendard-x.x.x.zip` 다운로드
2. 압축 해제 후 `public/static/` 폴더에서 위 4개 파일을 이 디렉터리로 복사
3. `xcodegen generate` 재실행 (이미 생성했다면 Xcode가 자동으로 리소스에 포함)

## 라이선스

Pretendard는 **SIL Open Font License 1.1**로 배포되며 상업적 사용·앱 임베딩이 허용됩니다.
- 저작권: Copyright (c) 2021 Kil Hyung-jin (https://github.com/orioncactus/pretendard)
- 전문: https://openfontlicense.org
- 앱 크레딧 화면에 고지 포함 (OFL 요구사항)

## 폰트가 없을 때

폰트 파일이 없어도 빌드와 실행은 가능합니다. `Theme.swift`의 폰트 로더가 Pretendard 부재를
감지하면 시스템 한국어 폰트(Apple SD 산돌고딕 Neo)로 자동 폴백합니다.
단, **App Store 상용 배포 빌드에는 반드시 Pretendard를 포함**해야 기획서의 타이포그래피 요구사항을 충족합니다.
