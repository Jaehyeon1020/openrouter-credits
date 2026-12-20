# OpenRouter Credits (macOS + iOS + Widget)

OpenRouter API 키를 넣으면 **잔여 크레딧**을 보여주는 SwiftUI 멀티플랫폼 앱과 WidgetKit 위젯.
하나의 Xcode 멀티플랫폼 타깃으로 Mac과 iPhone/iPad를 모두 지원합니다.

## 가능한가요? → 네

- SwiftUI 멀티플랫폼 앱 타깃 하나로 macOS 14+ / iOS 17+ 동시 지원
- WidgetKit 익스텐션으로 홈 화면(iOS)·데스크톱/알림 센터(macOS) 위젯 제공
- 앱과 위젯은 **App Group**(UserDefaults)으로 마지막 스냅샷을 공유하고,
  **공유 키체인 접근 그룹**으로 API 키를 공유
- 위젯은 타임라인을 만들 때 직접 OpenRouter API를 호출해 최신 잔액을 가져오고,
  앱에서 새로고침하면 `WidgetCenter`로 위젯 타임라인을 즉시 갱신

## 현재 상태

| 항목 | 상태 |
| --- | --- |
| 프로젝트 구조 / Swift 소스 | 작성 완료 |
| `xcodegen generate` 로 Xcode 프로젝트 생성 | 완료 (`OpenRouterCredits.xcodeproj`) |
| macOS SDK 대상 `swiftc -typecheck` (Shared / App / Widget) | 통과 |
| Xcode에서 실제 빌드·실행·서명 | **미검증** — 이 Mac에 Xcode 앱이 설치되어 있지 않음 (Command Line Tools만 있음) |
| 앱 아이콘 / 테스트 | 아직 없음 |

> 이 환경에는 Xcode가 없어 `xcodebuild` 빌드와 시뮬레이터 실행은 못 했습니다.
> Xcode 설치 후 아래 "실행 방법"대로 열어서 팀 선택만 하면 됩니다.

## 구조

```
openrouter-credits/
├── project.yml                     # XcodeGen 스펙 (타깃·Info.plist·entitlements 정의)
├── OpenRouterCredits.xcodeproj/    # project.yml로 생성된 프로젝트
├── App/
│   ├── OpenRouterCreditsApp.swift  # @main 앱 진입점
│   ├── ContentView.swift           # 잔액 카드 + API 키 입력 UI
│   └── CreditsViewModel.swift      # 키 저장/조회/새로고침/위젯 리로드
├── Shared/                         # 앱·위젯 양쪽 타깃에 포함되는 공용 코드
│   ├── AppConfig.swift             # App Group ID, 키체인 서비스/그룹, 위젯 kind
│   ├── OpenRouterClient.swift      # /credits → 403이면 /key 폴백
│   ├── CreditSnapshot.swift        # 스냅샷 모델 + 금액 포맷
│   ├── KeychainStore.swift         # API 키 저장 (공유 그룹 실패 시 로컬 폴백)
│   └── SharedStore.swift           # App Group UserDefaults에 스냅샷 저장
└── Widget/
    ├── OpenRouterCreditsWidgetBundle.swift
    └── CreditsWidget.swift         # small/medium 위젯, 5분 주기 타임라인
```

## 동작 방식

1. 앱에서 API 키를 입력하면 키체인에 저장합니다.
2. `GET https://openrouter.ai/api/v1/credits` 로 계정 전체 `total_credits`, `total_usage`를 조회해
   잔여 크레딧을 `total_credits - total_usage` 로 계산합니다.
3. 이 엔드포인트는 **Management API key**(또는 조직 관리자/소유자가 만든 개인 키)가 필요해서
   일반 키는 403이 돌아옵니다. 이 경우 자동으로 `GET /api/v1/key` 로 폴백해서
   해당 키의 `limit_remaining`(또는 `effective_budget.remaining_usd`)과 사용량을 보여줍니다.
   (일반 키로는 계정 전체 잔액 자체를 API로 가져올 수 없습니다.)
4. 스냅샷을 App Group UserDefaults에 저장하고 위젯 타임라인을 리로드합니다.
5. 위젯은 타임라인 생성 시 키체인의 키로 직접 API를 호출하고, 실패하면 마지막 스냅샷을 보여줍니다.
   새로고침 간격은 5분을 요청하지만 실제 실행 시점은 시스템이 결정합니다.

## 실행 방법

### 1. Xcode 설치
App Store에서 Xcode(15 이상, iOS 17 / macOS 14 SDK 포함)를 설치하고 한 번 실행해 줍니다.

### 2. 프로젝트 열기
```bash
open ~/repo/openrouter-credits/OpenRouterCredits.xcodeproj
```
`project.yml`을 수정한 뒤에는 `xcodegen generate` 로 프로젝트를 다시 만듭니다 (XcodeGen은 이미 설치됨).

### 3. 서명 설정 (무료 Apple ID로 충분)
유료 Apple Developer Program은 필요 없습니다. 개인 용도라면 **Xcode에 무료 Apple ID를 로그인해
Personal Team을 선택**하면 됩니다. (App Store/TestFlight 배포나 Developer ID 배포가 필요할 때만 유료)

- Xcode → Settings → Accounts에서 Apple ID 추가(무료)
- `OpenRouterCredits` 타깃 → Signing & Capabilities → Team에서 Personal Team 선택
- `OpenRouterCreditsWidget` 타깃도 동일하게 선택
- App Groups / Keychain Sharing / App Sandbox(+네트워크 클라이언트)는 entitlements 파일에 이미 정의되어 있음
- 무료 Personal Team으로는 **Mac 로컬 실행은 제한 없이** 가능하고, iPhone은 본인 기기에 설치할 수 있지만
  프로비저닝 프로파일이 **7일마다 만료**되어 재빌드·재설치가 필요합니다 (기기 3대, 앱 3개, App ID 10개/7일 제한).
- 번들 ID/App Group을 바꾸고 싶다면 `project.yml`에서 아래 값을 **같은 값으로** 바꾼 뒤 `xcodegen generate`:
  - `PRODUCT_BUNDLE_IDENTIFIER` (앱 / 위젯)
  - `APP_GROUP_ID` 두 줄 — iOS는 `group.<id>`, macOS는 `$(TeamIdentifierPrefix)group.<id>`
  - `KeychainAccessGroup` (Info.plist / entitlements)
  - `Shared/AppConfig.swift`의 `baseAppGroupID`, `keychainService`

### 4. 실행
- **Mac**: 실행 스킴 `OpenRouterCredits` → My Mac → Run.
  위젯은 데스크톱 우클릭 → "위젯 편집" 또는 알림 센터에서 "OpenRouter 잔여 크레딧"을 추가합니다.
- **iPhone**: 실행 대상으로 연결된 iPhone(또는 시뮬레이터) 선택 → Run.
  홈 화면 길게 누르기 → + → "OpenRouter 크레딧" 위젯 추가(small/medium 지원).

### 5. API 키
- 계정 전체 잔액을 보려면 https://openrouter.ai/settings/keys 에서 Management API key를 발급해 입력합니다.
- 일반 키만 있다면 키에 설정된 한도/사용량만 표시됩니다.

## 주의사항 / 트레이드오프

- **Apple Developer 계정(무료 Personal Team)**: Apple의 Supported capabilities 표 기준으로
  App Groups / Keychain Sharing / App Sandbox 는 무료 Apple Developer 계정에서도 사용 가능합니다.
  다만 위젯은 ad-hoc 서명으로는 macOS `chronod`가 로드를 거부하므로 **Apple Development 인증서(무료 팀 서명)** 가 필요합니다.
  - macOS: App Group ID가 팀 ID 접두사 형식(`<TEAMID>.group.<id>`)이어야 해서 `project.yml`의 `APP_GROUP_ID[sdk=macosx*]`와
    `Shared/AppConfig.swift`(서명에서 Team ID를 읽어 구성)에서 처리합니다.
  - 키체인 공유가 실패하면 앱 내부 키체인으로 폴백하고, 위젯이 키를 직접 못 읽으면 마지막 스냅샷만 표시됩니다.
  - iOS에서 App Group 등록이 막히는 경우(팀/식별자 충돌 등)에도 앱 자체는 동작하며, 앱이 저장한 스냅샷/키 공유만 제한됩니다.
- **Info.plist의 `$(APP_GROUP_ID)` / `$(AppIdentifierPrefix)`**: Xcode 빌드 시 팀 ID로 펼쳐집니다.
  펼쳐지지 않으면 `AppConfig`가 macOS에서는 서명의 Team ID로 App Group ID를 직접 만들고,
  키체인 접근 그룹은 `nil`로 처리해 앱 단독 저장으로 폴백합니다.
- **macOS App Sandbox**: `project.yml` entitlements에 `app-sandbox` 와 `network.client` 가 켜져 있습니다.
  macOS App Group 컨테이너를 쓰려면 샌드박스가 필요합니다.
- **API 키 종류**: `/credits` 는 Management key가 없으면 403이므로, 일반 키 사용자는 위젯에
  "키 한도 기준"으로 표시됩니다.
- **위젯 갱신**: 5분 간격은 요청값이며, iOS/macOS 시스템이 전력 상황과 위젯 갱신 예산에 따라 지연하거나 생략할 수 있습니다. (시스템이 허용하는 실제 최소 주기는 보통 15분 내외로 더 길어질 수 있음)

## 다음 단계 아이디어

- [ ] 앱 아이콘 / 위젯 배경 디자인 다듬기
- [ ] Medium 위젯 레이아웃 개선 (차트, 일별 사용량)
- [ ] 키체인 공유 실패 시 위젯이 보여줄 안내 상태 추가
- [ ] 위젯에서 탭하면 앱 새로고침을 트리거하는 딥링크(`widgetURL`)
- [ ] 단위 테스트 (OpenRouterClient JSON 디코딩, 403 폴백)
