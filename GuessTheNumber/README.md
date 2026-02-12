# 숫자 맞추기 게임 - Xcode 프로젝트 설정 가이드

## 📱 프로젝트 개요

이 가이드는 Xcode에서 **숫자 맞추기** iOS 앱 프로젝트를 설정하는 방법을 설명합니다.

## 🚀 빠른 시작

### 1단계: Xcode에서 새 프로젝트 생성

1. **Xcode**를 실행합니다
2. **File > New > Project** 선택 (또는 ⇧⌘N)
3. **iOS** 탭에서 **App** 선택 후 **Next**
4. 프로젝트 설정:
   - **Product Name**: `GuessTheNumber`
   - **Team**: 본인의 Apple Developer 계정 선택 (없으면 Personal Team 선택)
   - **Organization Identifier**: `com.yourname` (본인의 고유 식별자로 변경)
   - **Bundle Identifier**: 자동 생성됨 (예: `com.yourname.GuessTheNumber`)
   - **Interface**: **SwiftUI** 선택 ✅
   - **Language**: **Swift** 선택 ✅
   - **Storage**: Core Data 체크 해제 ❌
   - **Include Tests**: 원하는 대로 선택
5. **Next** 클릭
6. 저장 위치로 `/Users/najongseong/git_repository/app_test/GuessTheNumber` 선택
7. **Create** 클릭

### 2단계: 기존 파일 교체

프로젝트가 생성되면 이미 준비된 소스 파일로 교체합니다:

1. Xcode의 프로젝트 네비게이터에서 기존 파일들을 찾습니다
2. 다음 파일들을 **삭제**합니다 (휴지통으로 이동):
   - `ContentView.swift`
   - `GuessTheNumberApp.swift`

3. 준비된 파일들을 **드래그 앤 드롭**으로 추가합니다:
   - `GuessTheNumber/GuessTheNumber/GuessTheNumberApp.swift`
   - `GuessTheNumber/GuessTheNumber/GameViewModel.swift`
   - `GuessTheNumber/GuessTheNumber/ContentView.swift`
   
   > 파일 추가 시 **"Copy items if needed"** 체크 해제 (이미 올바른 위치에 있음)

### 3단계: 앱 아이콘 설정

1. 프로젝트 네비게이터에서 **Assets.xcassets** 폴더를 찾습니다
2. **AppIcon**을 선택합니다
3. 준비된 아이콘 이미지를 드래그 앤 드롭합니다:
   - `GuessTheNumber/GuessTheNumber/Assets.xcassets/AppIcon.appiconset/AppIcon.png`

### 4단계: 빌드 및 실행

1. Xcode 상단의 시뮬레이터 선택 메뉴에서 **iPhone 15** (또는 원하는 기기) 선택
2. **Product > Run** 클릭 (또는 ⌘R)
3. 앱이 시뮬레이터에서 실행됩니다! 🎉

## 📋 프로젝트 구조

```
GuessTheNumber/
├── GuessTheNumber/
│   ├── GuessTheNumberApp.swift      # 앱 진입점
│   ├── GameViewModel.swift          # 게임 로직 및 상태 관리
│   ├── ContentView.swift            # 메인 UI
│   └── Assets.xcassets/
│       ├── AppIcon.appiconset/      # 앱 아이콘
│       └── AccentColor.colorset/    # 액센트 컬러
└── README.md                         # 이 파일
```

## 🎮 게임 기능

- **랜덤 숫자 생성**: 1-100 사이의 숫자를 맞춰야 합니다
- **실시간 힌트**: "더 높은 숫자입니다" 또는 "더 낮은 숫자입니다"
- **시도 횟수 추적**: 몇 번 만에 맞췄는지 표시
- **최고 기록**: 가장 적은 시도 횟수 저장 (UserDefaults 사용)
- **모던한 UI**: 그라데이션, 애니메이션, SF Symbols
- **다크모드 지원**: 자동으로 지원됩니다

## 🎨 UI 특징

- **그라데이션 배경**: 파란색 계열의 아름다운 그라데이션
- **애니메이션**: 버튼 스케일 효과, 축하 애니메이션
- **SF Symbols**: 시스템 아이콘 사용으로 일관된 디자인
- **반응형 디자인**: 다양한 아이폰 화면 크기 지원

## 🔧 코드 설명

### GameViewModel.swift
게임의 핵심 로직을 담당하는 클래스입니다:
- `@Published` 프로퍼티로 UI 자동 업데이트
- `checkGuess()`: 사용자의 추측을 검증
- `startNewGame()`: 새 게임 시작
- `UserDefaults`로 최고 기록 저장

### ContentView.swift
SwiftUI로 구현된 메인 화면입니다:
- `ZStack`으로 배경과 콘텐츠 레이어링
- `@StateObject`로 ViewModel 관리
- `@FocusState`로 키보드 입력 제어
- 조건부 렌더링으로 게임 상태에 따라 UI 변경

## 📱 앱 스토어 제출 준비

### 필수 요소 체크리스트

- [x] 앱 아이콘 (1024x1024) 준비됨
- [x] Bundle Identifier 설정
- [x] Deployment Target (iOS 15.0+) 설정
- [ ] 개발자 계정 등록 (앱 스토어 제출 시 필요)
- [ ] 스크린샷 준비 (다양한 아이폰 크기)
- [ ] 앱 설명 작성
- [ ] 개인정보 처리방침 (필요 시)

### 추가 개선 사항 (선택)

- [ ] 사운드 효과 추가
- [ ] 난이도 선택 (1-50, 1-100, 1-1000)
- [ ] 게임 기록 보기
- [ ] 다국어 지원
- [ ] 애플 로그인 통합

## 🐛 문제 해결

### 빌드 오류 발생 시

1. **Clean Build Folder**: Product > Clean Build Folder (⇧⌘K)
2. **Derived Data 삭제**: Xcode > Preferences > Locations > Derived Data 폴더 삭제
3. **Xcode 재시작**

### 시뮬레이터가 느릴 때

1. 더 작은 기기 선택 (예: iPhone SE)
2. Hardware > Erase All Content and Settings
3. Mac 재시작

## 📝 라이선스

이 프로젝트는 학습 및 개인 용도로 자유롭게 사용할 수 있습니다.

## 🎉 다음 단계

1. 앱을 실행하고 게임을 플레이해보세요!
2. 코드를 수정하며 SwiftUI를 배워보세요
3. 본인만의 기능을 추가해보세요
4. 완성되면 앱 스토어에 제출해보세요!

---

**즐거운 코딩 되세요! 🚀**
