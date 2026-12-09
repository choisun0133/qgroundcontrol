# AeroResearch GCS 인수인계 (2026-12-10 기준, 최신 1.6.40)

새 세션의 Claude에게: **이 파일을 먼저 끝까지 읽고 이어서 작업하세요.** `AGENTS.md`(QGC 규칙 + AeroResearch 코드 리뷰 규칙)도 함께 따릅니다.

## 1. 프로젝트 개요

- QGroundControl 5.1 포크 → **AeroResearch GCS** (주식회사 에어로리서치, 대표 최순영). 고객사 판: **대영M&S GCS** (`QGC_AERO_BRAND=daeyoung`)
- 디자인: 검정/주황 테마, **한국어 UI**. 운용 기체는 **PX4** 멀티콥터(배터리 파라미터 `BAT1_*`), ArduPilot 기체도 일부 있음
- 저장소 `choisun0133/qgroundcontrol` (**공개**) — 비밀번호·키·RTSP 계정·토큰을 커밋/문서에 쓰지 말 것
  - `aero-gcs` : 기본 작업 브랜치. 기능은 작업 브랜치 → `aero-gcs` PR로 머지
  - `publish-aero` : 릴리즈 워크플로(`.github/workflows/aero-release.yml`)와 `RELEASE_NOTES.md`만 있는 브랜치
  - `uipreview` : 화면 검토용 리눅스 AppImage 빌드(`aero-ui-preview.yml`, push 시 실행). 임시 — 필요 없으면 삭제 가능. `aero-ui-preview`도 임시 브랜치
  - `aero-final` / `aero-mac` : 안드로이드·맥 빌드 트리거용(최종버전 때만)

## 2. 사용자 작업 규칙 (꼭 지킬 것)

- **항상 한국어로 답변**, "릴리스"가 아니라 **"릴리즈"**. 시간은 KST(UTC+9)로.
- **진행 상황 보고**: 빌드 등 오래 걸리는 작업 중 사용자가 말을 걸면, "실행 중"만 보이게 두지 말고 **현재 단계와 남은 시간을 바로** 알려줄 것. 도구 호출은 10분 안쪽으로 끊어서 기다릴 것.
- **빌드 승인**: 수정 내용을 설명하고 "빌드할까요?"로 승인받은 뒤 빌드(사용자가 "빌드해", "알아서 수정하고 빌드해"라고 하면 그대로 진행).
- **개발자용만 빌드 (2026-12-07~)**: push 빌드는 개발자용만. 사용자용은 사용자가 요청할 때만(아래 3장).
- **에어로리서치판 윈도우만** 기본. 대영판은 커밋 메시지에 `[daeyoung]`, 안드로이드·맥은 "최종버전"이라고 할 때만.
- **빌드가 끝나면 다운로드 링크와 릴리즈 문구를 바로** 줄 것. 회사별로 한 블록씩(코드 블록, 링크 포함) 주던 형식을 선호.
- **Codex 검수**: 작업 브랜치 → `aero-gcs` PR, 본문에 `@codex review`. 지적이 나오면 고치고 다시 `@codex review` → "Didn't find any major issues"가 나오면 squash merge.
- 사용자 성향: 무조건 동의하지 말 것, 전제에 허점이 있으면 먼저 지적, 칭찬 빼고 사실 위주.
- 커밋은 Conventional Commits, 트레일러는 세션에서 안내되는 형식 사용.

## 3. 빌드·릴리즈 절차

1. **버전**: 루트 `AERO_VERSION`(앱 표시·자동 업데이트 비교용)을 올리는 커밋을 `aero-gcs`에 push → **Windows** 워크플로 자동 실행(개발자용 1개, 약 40~50분).
   - 매트릭스 edition은 입력값으로 결정: push = `["dev"]`. 사용자용이 필요하면 `gh api -X POST repos/choisun0133/qgroundcontrol/actions/workflows/windows.yml/dispatches -f ref=aero-gcs -f 'inputs[editions]=dev+user'`(또는 `user`).
   - **주의**: 릴리즈 워크플로는 "aero-gcs의 가장 최근 성공한 **push** 빌드"만 가져감. 수동 실행(dispatch)으로 만든 사용자용을 릴리즈하려면 aero-release.yml의 run 선택(`event=push`)을 고쳐야 함.
   - `aero-*` 브랜치 push는 Windows 외에 Android·MacOS·Linux·Custom Build·Docker도 돌려 러너를 막음(1.6.39 때 Windows가 20분 대기). 작업 브랜치 push 직후 Windows 말고는 취소: `gh api -X POST repos/.../actions/runs/<id>/cancel`. PR 이벤트로 도는 Windows 중복 실행도 취소.
   - 같은 브랜치에 새 push가 오면 이전 Windows 빌드는 자동 취소됨.
   - 빌드가 실패하면 로그: `gh api repos/choisun0133/qgroundcontrol/actions/jobs/<job_id>/logs | grep "error C"` (blob 도메인 허용됨, 2026-12-06~).
2. **릴리즈 준비**(`publish-aero` 브랜치): aero-release.yml 안의 버전 문자열을 sed로 바꾸고, `RELEASE_NOTES.md` 맨 위에 `## <버전> 변경 내용` 추가 → `[skip ci]` 커밋 push.
3. **릴리즈 실행**: `gh api -X POST repos/choisun0133/qgroundcontrol/actions/workflows/aero-release.yml/dispatches -f ref=publish-aero -f 'inputs[variant]=normal'`
   - `aerogcs-<버전>` 태그로 릴리즈(같은 태그면 지우고 다시 만듦). 파일: `AeroResearchGCS-<ver>-Windows-x64-Developer-Setup.exe`(항상 Developer 이름), 사용자용이 있으면 `...-User-Setup.exe`, 대영판 `DaeyoungMS-GCS-...`
   - 자동 업데이트 정보 `update-<brand>-<dev|user>.json`(version, url, sha256, size, notes)도 같이 올라감. 앱은 `releases/latest/download/`에서 확인.
   - publish-aero에 push하면 릴리즈 워크플로가 push로도 한 번 돌아 dispatch와 겹칠 수 있음(1.6.40 때 하나는 404로 실패, 다른 하나 성공). 결과 릴리즈의 자산(설치 파일 + update json)이 다 올라갔는지 `gh api .../releases/tags/aerogcs-<ver>`로 확인.
4. 링크 형식: `https://github.com/choisun0133/qgroundcontrol/releases/download/aerogcs-<ver>/AeroResearchGCS-<ver>-Windows-x64-Developer-Setup.exe`
- 환경 메모(이 세션 기준): Actions 로그·아티팩트 다운로드 가능. 저장소 Secrets·Actions 권한 설정 API는 막혀 있음(사용자가 웹에서 직접). 쓰기 권한 워크플로를 새로 만드는 작업은 자동 승인에서 거부됨. Actions가 꺼진 적이 두 번 있음 → push해도 run이 안 생기면 사용자에게 Settings → Actions → "Allow all actions" 요청.

## 4. 버전 이력

| 버전 | 내용 |
|---|---|
| 1.6.4 | 진동·EKF 창, 배터리 모양 칩, OS 배율에 맞춘 UI 크기 / FFmpeg 시험판 |
| 1.6.5 | 윈도우 GStreamer 플러그인 **전부 포함**(`QGC_GST_BUNDLE_ALL_PLUGINS`), 영상 안 나올 때 화면에 원인 표시 |
| 1.6.6 | **개발자용/사용자용 분리**, GPS 위성 수, 웨이포인트 마우스오버 위경도·고도, 기체 아래 실시간 위경도(클릭 복사), Ctrl+F 빠른 도구(FC 재부팅, 근접 센서 창, 진동·EKF 창) |
| 1.6.7 | rtsp:// UDP→TCP 폴백, 설치 시 윈도우 방화벽 허용 규칙, 영상 진단 로그 버튼 |
| 1.6.8 | 진단 로그 중 앱 멈춤 수정, Ctrl+F에 진단 로그, 오류 상세 2번째 줄 표시 |
| 1.6.9~1.6.13 | RTSP 영상 문제 해결(6장), 설치 시 바탕화면 바로가기 |
| 1.6.14 | 최소화한 카메라/메시지 창 드래그 이동, 배터리 %·V 동시 표시와 최대/최소 전압 입력, 계기판 모서리 드래그 크기 조절·최소화, 임무 계획 첫 포인트에서 이륙 추가 여부 팝업(비행 중이면 이륙 없음), RC 미연결 표시, 시작 화면 저장된 연결 설정 불일치 버그 수정 |
| 1.6.15 | 키보드 수동 조종(모드2: W/S 상승·하강, A/D 회전, 방향키 이동, Shift ×2, Space 정지, Esc 해제) — 일시 정지 중 도구 막대 "수동 조종" 버튼·상단 버튼·Ctrl+F로 시작, GUIDED 속도 명령 10Hz, 반투명 키 표시(투명도 조절). 영상 진단 버튼은 Ctrl+F에만 |
| 1.6.16 | 일시 정지는 확인/취소 버튼(누르고 있기 없음, 현재 고도 유지), 고도 변경은 팝업에 목표 고도 입력 후 확인/Enter (`GuidedActionConfirm.qml`) |
| 1.6.17 | USB로 연결된 텔레메트리 모뎀(USB 직결로 잡힘)도 RADIO_STATUS가 오면 텔레메트리 칩에 신호 표시 (`AeroLinkStatus.qml`) |
| 1.6.18 | 대영M&S GCS 고객사 판: CMake `QGC_AERO_BRAND=daeyoung` (이름·로고·아이콘·강조색), Windows CI가 aero/daeyoung × dev/user 4개 빌드, 릴리즈 파일 `DaeyoungMS-GCS-…` |
| 1.6.19 | 안드로이드 화면 크기 자동 맞춤 (`ScreenTools.qml`, 약 40×72 글자 크기 기준) + 안드로이드 APK 릴리즈 |
| 1.6.20 | 대영M&S 안드로이드 (패키지 kr.co.aeroresearch.daeyoung, 아이콘 `resources/brand/daeyoung/android/res`) |
| 1.6.21 | 하방 라이다(계기판 지면 거리·음성), 한국어 음성 안내(`src/Utilities/Audio/AeroKoreanSpeech.*`), 목소리 선택·녹음 음성 팩(`AudioOutput`), Ctrl+F 음성 설정. 대영판 윈도우 빌드는 커밋 메시지에 `[daeyoung]`이 있을 때만 |
| 1.6.22 | 대영판 로고 정리(안드로이드 아이콘 복사 수정, 설치 헤더, 설정 메뉴 로고 `QGCLogoWhite`), 안드로이드 기본 어두운 테마(연결 화면 글자 안 보이던 문제) |
| 1.6.23 | 대영판 게시자 이름 `QGC_ORG_DISPLAY_NAME`(exe 회사명·설치 게시자 "Daeyoung M&S", 설정 폴더는 그대로 AeroResearch), 음성 팩 폴더 `문서\\DaeyoungMS GCS\\voice`, 충돌 기록 제목. 릴리즈는 안드로이드 실행이 mac 취소로 실패 표시여도 같은 커밋 APK를 가져가도록 수정 |
| 1.6.24 | LTE 서버 UDP 접속(미션플래너 UDPCl 방식): 로컬 포트를 OS가 고르게 해 기본 14550 수신과 충돌하지 않게 (`AeroStartScreen.qml`). 에어로리서치판 윈도우만 (Actions 다시 켬 11-08) |
| 1.6.25 | 배터리 전압 범위: 입력 즉시 적용, 상태 줄에 "전압 = %" 표시(`AeroStatusGroup.qml`), 전압을 보내는 배터리를 골라 계산(`AeroLinkStatus.qml`). 에어로리서치판 윈도우만 |
| 1.6.26 | GPT 연동: Ctrl+F → AI 비서 창(질문·비행 요약·설정, `src/FlyView/AeroAIPanel.qml`), 공용 클라이언트 `src/Toolbar/AeroAI.qml`(MainWindow `aeroAI`, OpenAI Responses API, 설정 `AeroAI` 그룹), 메시지 창 경고·오류 줄 "AI" 해설 버튼, 시동 끄면 비행 요약 자동 작성, 오류 자동 해설(기본 꺼짐), 임무 계획 도구 "AI 임무"(`src/PlanView/AeroAIMissionDialog.qml`, 미리보기 후 추가, 150m 초과 확인) |
| 1.6.27 | AI 비서 제공사 선택: OpenAI / Claude / Gemini(무료) / 직접 입력(Ollama·NAS). Claude=Messages API, Gemini·직접 입력=Chat Completions, 프롬프트 방식 JSON은 스키마 검증(`AeroAI.qml`, `AeroAIPanel.qml`). Codex 리뷰 PR #2. 에어로리서치판 윈도우만 |
| 1.6.28 | AI 비서 "에어로리서치 공용 AI"(aero 브랜드만): aero-ai-relay(사무실 서버) 기본 주소 http://ai.aeroresearch.co.kr:8090/v1/chat/completions, 비밀번호는 저장 안 함(실행마다 입력, 401이면 다시 물음). PR #3·#4 Codex 리뷰. 서버 패키지 aero-ai-relay.zip(비밀번호 직접 지정, 대입 차단). 에어로리서치판 윈도우만 |
| 1.6.29 | 영상 주소의 줄바꿈·탭·앞뒤 공백 제거(`VideoManager::_updateVideoUri`) — 붙여넣은 RTSP 주소 끝 %0A 때문에 DeviceKey가 틀려 빈 SDP를 받던 문제. PR #5 Codex 리뷰. 에어로리서치판 윈도우만 |
| 1.6.30 | 영상 주소 목록(`AeroVideoSources.qml` = MainWindow `aeroVideo`, `QmlControls/AeroVideoSourcePicker.qml`): 기본 주소(…?DeviceKey=)+디바이스 키 또는 rtsp:// 전체 주소, 저장된 연결과 묶으면 primaryLinkName으로 자동 전환, 표시는 실제 영상 설정에서 역산(activeName), 기체가 영상 주소를 보내면(autoStreamConfigured) 선택 막음. "영상 신호 없음" 패널·Ctrl+F. PR #6 Codex 리뷰 4회. 에어로리서치판 윈도우만 |
| 1.6.31 | 떠 있는 창(AeroFloatingPanel: AI 비서·상태·메시지·카메라·근접·영상) 배경과 접힌 알약이 휠·클릭을 받아 지도로 새지 않게. PR #7 Codex 리뷰. 에어로리서치판 윈도우만 |
| 1.6.32 | 화물 버튼(`FlyView/AeroPayloadBar.qml`, 창 아님, 손잡이 이동·가로/세로·위치 저장): Ctrl+F에서 끄기/후크+윈치/그리퍼. 후크·윈치 = DO_SET_SERVO(서보 번호·PWM은 globals.aeroPayload*), 그리퍼 = FC 그리퍼(DO_GRIPPER) 또는 서보 직접. 서보 명령은 한 번에 하나, 대기 요청은 채널별 보관(줄 멈춤 유실 방지), 중복 거절은 우리 전송 중일 때만 처리, 확인창은 연 시점 기체로만 전송. 그리퍼 상태: 연결 시 투하, ACK로 갱신, 외부 명령·무응답은 확인 필요. 아이콘 `resources/aero/payload/`. PR #8·#9 Codex 리뷰. 에어로리서치판 윈도우만 |
| 1.6.33 | 화물 버튼 크기 60~200%(손잡이 −/+, Ctrl+F; globals.aeroPayloadScale), 화면에 다 들어가도록 자동 축소(_fitScale). PR #10 Codex 리뷰. 에어로리서치판 윈도우만 |
| 1.6.34 | 앱 내 자동 업데이트(`Utilities/AeroUpdater`, `Toolbar/AeroUpdateNotice.qml`): 시작 시 releases/latest/download/update-<brand>-<user|dev>.json 확인 → 배너 → 다운로드·SHA-256 확인·설치 실행(기체 연결 중 차단). 새 버전 첫 실행 시 릴리즈 노트 팝업. 앱 버전은 루트 `AERO_VERSION`(빌드 전 릴리즈 버전과 맞춰 올릴 것). 릴리즈 워크플로가 update-*.json 생성(VERSION env). PR #11 Codex 리뷰. 에어로리서치판 윈도우만 |
| 1.6.35 | 자동 업데이트 시험용: 기능 변경 없이 `AERO_VERSION`만 올림. 에어로리서치판 윈도우만 |
| 1.6.36 | 시작(연결) 화면 다시 열기: 로고 메뉴 → "연결 화면"(globals.aeroStartScreenOpen), 연결 중이면 현재 기체·"연결 끊기"(시동 중 불가, disconnectLinkConfiguration으로 재연결 억제)·닫기. "다음 실행 때 자동 연결" 기본 끔, 저장된 연결마다 "자동 연결" 스위치(UDP는 포트·호스트 보존). PR #12 |
| 1.6.37 | 계기판 모양 선택(⚙ → 계기판 모양, 폴더 탭): 기존 전체 + 간단형(숫자 카드/둥근 계기/한 줄 띠/착륙 집중)·세련형(HUD 수평선/글래스 캡슐/드론 앱/미니멀)·실사형(반원 아크/세로 바/아날로그/3D 자세구/글래스 콕핏). `FlyView/AeroCompactHud.qml`, 수평 그리기 `FlyView/AeroHorizon.qml`(Canvas). PR #13 |
| 1.6.38 | VWorld 지도: 회사 지도 중계(aero-cloud `http://116.124.172.134:8070/vworld/{레이어}/{z}/{y}/{x}.{ext}?t=<타일키>`)로 받음, 원래 QGC VWorld 버그(레이어 자리에 표시 이름) 수정, 회색·야간 레이어 추가(목록 끝에 추가해 기존 Qt map id 유지). 지도 선택 버튼 `QmlControls/AeroMapTypePicker.qml`(비행·임무 계획 지도 왼쪽 위). 타일 키는 CI 시크릿 `AERO_VWORLD_TILE_KEY` → CMake `QGC_AERO_VWORLD_TILE_KEY`(저장소에 커밋 금지), 설정 → 지도에서 중계 주소·키 덮어쓰기. PR #14 |
| 1.6.39 | 비행 시간 칩(`FlyView/AeroArmTimer.qml`, 시동~시동 끔, vehicle flightTime 팩트). 새 임무 이륙 버튼 바로 사용(홈 없으면 기체 위치/지도 중앙에 홈 설정 후 이륙, `PlanView.qml` `_ensureHomeForTakeoff`). 대시보드 검토 반영: UDP·SiK 자동 연결 기본 끔(`AutoConnect.SettingsGroup.json`, USB Pixhawk는 유지), 좁은 창 툴바 축약·시동 빨간 알약, 시작 화면 짧은 창 대응, 카메라 창 기본 접힘·작은 창에선 메시지 창도, 어두운 입력칸(`QGCPalette` textField), 드롭다운 불투명, Ctrl+F 스크롤, AI 기본값 공용 AI(기존 OpenAI 키 PC·대영판은 OpenAI), 계기판 13항목(자세 없음 표시, 공통 지면 경고 띠, 단위·한글, 창 절반 이상 안 가림, ⚙ 메뉴 미리보기). PR #15·#16·#17 |
| 1.6.40 | 화면의 QGroundControl·QGC 표기 제거: `Utilities/AeroBranding.*`(`AeroBrandTranslator`를 마지막에 설치해 번역/원문 모두 제품 이름으로 치환, JSON은 `JsonParsing::setTranslateFilter`), applicationName() 쓰던 안내 문구 → applicationDisplayName(), 데이터 폴더 `문서\QGroundControl Daily` → `문서\<제품 이름>`(기본 폴더일 때만 1회 이름 변경, 둘 다 있으면 기존 유지, `AppSettings.cc`), exe FileDescription/ProductName. **개발자용만 빌드·배포 시작.** PR #18·#19·#20 |

## 5. 기능별 주요 파일

- 개발자/사용자용: CMake `QGC_AERO_USER_EDITION` → QML `QGroundControl.aeroUserEdition`. 사용자용에서 숨기는 것: 기체 설정, 파라미터 편집, MAVLink 콘솔 (새 코드가 다시 노출하면 안 됨)
- 브랜드: `cmake/CustomOptions.cmake`(`QGC_AERO_BRAND`, `QGC_APP_DISPLAY_NAME`, `QGC_AERO_VWORLD_TILE_KEY`), 로고 `resources/brand/<brand>.qrc`, 강조색 `QGCPalette.cc`의 `AERO_ACCENT`. 한 브랜드에만 하드코딩 금지
- 제품 이름 치환: `src/Utilities/AeroBranding.*`(번역기), `JsonParsing::setTranslateFilter`(JSON), `QGCApplication::setLanguage`에서 설치. 내부 applicationName은 "QGroundControl Daily" 그대로(설정 키) — 화면용은 `applicationDisplayName()`
- 시작(연결) 화면: `src/FlyView/AeroStartScreen.qml`(RF/LTE/USB 자동, 저장된 연결, 자동 연결 스위치, 짧은 창 대응), 다시 열기 `globals.aeroStartScreenOpen`(MainWindow)
- 툴바: `src/Toolbar/FlyViewToolBar.qml`(좁은 창 워드마크 숨김), `FlyViewToolBarIndicators.qml`(시동 알약), 상태 칩 `AeroStatusGroup.qml`(`compact`), `AeroLinkStatus.qml`, `AeroStatusAlert.qml`
- 로고 메뉴: `src/Toolbar/SelectViewDropdown.qml`(연결 화면·기체 설정·분석·앱 설정·연결 관리·빠른 도구)
- Ctrl+F 빠른 도구: `src/Toolbar/AeroQuickTools.qml`(스크롤) + `MainWindow.qml`의 `Shortcut`
- 떠 있는 창: `src/FlyView/AeroFloatingPanel.qml`(위치 저장, `defaultCollapsed`), 배치 `FlyViewCustomLayer.qml`(`_smallWindow`)
- 계기판: `src/FlyView/AeroInstrumentPanel.qml`(전체 PFD, 모양 선택, `_fitScale`, 지면 경고 띠), `AeroCompactHud.qml`(13종), `AeroHorizon.qml`(Canvas 수평, `valid`)
- 비행 시간: `src/FlyView/AeroArmTimer.qml` / 지도 선택: `src/QmlControls/AeroMapTypePicker.qml` / VWorld: `src/QtLocationPlugin/Providers/GenericMapProvider.*`, 설정 `vworldRelayUrl`·`vworldTileKey`(`App.SettingsGroup.json`, `Maps.SettingsUI.json`)
- 임무 계획: `src/PlanView/PlanView.qml`(이륙 버튼·`_ensureHomeForTakeoff`·AI 임무), `AeroAIMissionDialog.qml`
- AI 비서: `src/Toolbar/AeroAI.qml`(MainWindow `aeroAI`, 제공사 openai/claude/gemini/custom/aero), `src/FlyView/AeroAIPanel.qml`. API 키는 로그·평문 표시·커밋 금지, 요청은 시간 제한 + 한국어 오류
- 화물 버튼: `src/FlyView/AeroPayloadBar.qml`, 설정 `globals.aeroPayload*`(MainWindow), 아이콘 `resources/aero/payload/`
- 영상: `src/VideoManager/*`, 영상 주소 목록 `src/Toolbar/AeroVideoSources.qml`(MainWindow `aeroVideo`), `QmlControls/AeroVideoSourcePicker.qml`
- 자동 업데이트: `src/Utilities/AeroUpdater.*`, `src/Toolbar/AeroUpdateNotice.qml`
- 한국어 음성: `src/Utilities/Audio/AeroKoreanSpeech.*` / 번역: `translations/qgc_source_ko_KR.ts`, `qgc_json_ko_KR.ts`
- 자동 연결 기본값: `src/Settings/AutoConnect.SettingsGroup.json`(UDP·SiK false)
- 키보드 수동 조종: `src/FlyView/AeroKeyboardControl.qml`, `AeroManualControlAction.qml`
- 설정 파일(윈도우): `%APPDATA%\AeroResearch\QGroundControl Daily.ini`, 데이터 폴더(1.6.40~): `문서\AeroResearch GCS`

## 6. 서버·비밀값 (값은 여기 적지 않음)

- AI 공용 중계: `http://ai.aeroresearch.co.kr:8090/v1/chat/completions`(aero-ai-relay, 비밀번호는 앱에 저장 안 함)
- aero-cloud(116.124.172.134:8070): VWorld 타일 중계 `/vworld/...?t=<타일키>`(서버가 VWorld 키 보관, `gray`→VWorld `white`로 변환, 캐시 30일·5GB, 대한민국 범위·z5~19 밖 404, IP당 50장/초, 하루 VWorld 5만 호출). 타일키는 서버에서 `sudo aero-cloud-url`의 "GCS 지도" 줄
- GitHub 시크릿 `AERO_VWORLD_TILE_KEY`(사용자가 등록함). Windows 빌드 로그 "Check VWorld tile key secret" 단계에서 경고가 없으면 정상
- RTSP 중계 계정·DeviceKey, 인터넷 ADS-B 중계, LTE 중계 서버 정보는 사용자에게 받을 것(저장소·문서 기록 금지)

## 7. 검증 방법 (빌드 전·후)

- **QML 문법**: `pyside6-qmllint <file>`(syntax/error만 확인).
- **계기판만 렌더링**: PySide6 offscreen + 스텁 모듈(QGroundControl 싱글턴, ScreenTools, QGCLabel, QGCButton)로 `AeroInstrumentPanel.qml`을 띄워 정상/저고도/미연결 상황 캡처(1.6.37~1.6.39에서 사용). 스텁은 매번 다시 만들면 됨(가짜 vehicle의 Fact는 `rawValue/valueString`만 있으면 됨).
- **실제 앱 화면**: `uipreview` 브랜치에 push → 리눅스 AppImage 아티팩트 → `--appimage-extract`, Xvfb(`:99`, 1440x900 등) + 일반 사용자 계정으로 실행(root면 안 뜸), `xdotool`로 창 크기·클릭, `import -window root`로 캡처. 기체는 아래 부록의 가짜 PX4(pymavlink)로 연결: 시작 화면 → LTE 서버 → UDP, 127.0.0.1:14600 (가짜는 `udpin:0.0.0.0:14600`). 1.6.39부터 UDP 자동 연결이 꺼져서 14550으로 쏘면 붙지 않는 게 정상. 지도 타일·영상은 이 환경에서 안 나옴.

## 8. 남은 일 / 확인 필요

- 1.6.39 마지막 툴바 기준값(`FlyViewToolBar.qml` 70u, `FlyViewToolBarIndicators.qml` 80u) 조정 후 1366×768·1440×900·1920×1080 실제 화면 재확인 못 함
- 1.6.40: 업데이트 후 데이터 폴더 이동, 화면에 QGroundControl이 남은 곳 — 사용자 확인 대기
- VWorld 타일이 현장 PC에서 실제로 뜨는지 사용자 확인 대기(이 환경은 회사 서버 접속 불가). 하이브리드(위성+글자)는 두 겹이 필요해 미구현
- 사용자용 1.6.40 없음(요청 시 빌드, 3장 주의 참고)
- AI 비서 시스템 안내문이 기체를 "주로 ArduPilot"으로 소개 — PX4로 바꿀지 사용자에게 확인
- 리눅스판 전용 경고("%1을(를)" 번역 깨짐), 문서 폴더 외 내부 이름(exe 파일명 QGroundControl.exe, 설정 키)은 그대로 둠
- 대시보드 검토의 남은 작은 항목: 로고 메뉴 폭, 3D 자세구 방위 글자 크기 추가 조정 여부

## 9. 기타 자료

- 디자인 캔버스(Claude 아티팩트): `https://claude.ai/artifact/6hoGwpy7NBonmMkuiKRjJ4` — 원래 계정에서 공유받아야 열림
- 설명서·녹음 대본(Claude Docs): 원래 계정에서 공유받을 것
- NAS 자동 업로드 스크립트 `aerogcs_nas_sync.sh`(시놀로지)는 사용자에게 전달됨(저장소에는 없음)
- RTSP 영상 문제 원인과 해결(1.6.12): SETUP URL에 쿼리 보존(`GstSourceFactory.cc` `rtspBeforeSend`), 쿼리 있는 rtsp://는 TCP 기본, 윈도우 `GIO_USE_PROXY_RESOLVER=dummy`. 1.6.29에서 붙여넣은 주소의 줄바꿈 제거

## 부록: 화면 검증용 가짜 PX4 (pymavlink)

`pip install --break-system-packages pymavlink` 후 `python3 fakepx4.py udpin:0.0.0.0:14600` (저고도 상황은 `LOW=1`)

```python
"""Minimal fake PX4 multicopter over UDP for UI screenshots (not a simulator)."""
import math
import os
import sys
import time

os.environ["MAVLINK20"] = "1"
from pymavlink import mavutil  # noqa: E402

m = mavutil.mavlink
target = sys.argv[1] if len(sys.argv) > 1 else "udpout:127.0.0.1:14550"
low = os.environ.get("LOW") == "1"
conn = mavutil.mavlink_connection(target, source_system=1, source_component=1)

LAT, LON = 35.5384, 129.3114
t0 = time.time()
PX4_POSCTL = (3 << 16)  # main mode POSCTL in custom_mode
last_hb = 0.0


def send_params():
    conn.mav.param_value_send(b"SYS_AUTOSTART", 4001, m.MAV_PARAM_TYPE_INT32, 1, 0)


while True:
    now = time.time()
    t = now - t0
    if now - last_hb > 1:
        last_hb = now
        conn.mav.heartbeat_send(m.MAV_TYPE_QUADROTOR, m.MAV_AUTOPILOT_PX4,
                                m.MAV_MODE_FLAG_CUSTOM_MODE_ENABLED | m.MAV_MODE_FLAG_SAFETY_ARMED,
                                PX4_POSCTL, m.MAV_STATE_ACTIVE)
        conn.mav.sys_status_send(0, 0, 0, 500, 22800, 2400, 72, 0, 0, 0, 0, 0, 0)
        conn.mav.battery_status_send(0, m.MAV_BATTERY_FUNCTION_ALL, m.MAV_BATTERY_TYPE_LIPO, 2500,
                                     [3800] * 6 + [65535] * 4, 2400, -1, -1, 72)
        conn.mav.gps_raw_int_send(int(t * 1e6), 3, int(LAT * 1e7), int(LON * 1e7), 45000, 80, 120, 840, 4700, 17)
        conn.mav.extended_sys_state_send(0, m.MAV_LANDED_STATE_IN_AIR)
        conn.mav.home_position_send(int(LAT * 1e7), int(LON * 1e7), 3000, 0, 0, 0, [1, 0, 0, 0], 0, 0, 0)
    roll = math.radians(12 * math.sin(t * 0.5))
    pitch = math.radians(5 * math.sin(t * 0.3))
    yaw = math.radians(47)
    alt = 3.1 if low else 42.3
    conn.mav.attitude_send(int(t * 1000), roll, pitch, yaw, 0, 0, 0)
    conn.mav.global_position_int_send(int(t * 1000), int((LAT + 0.0008) * 1e7), int((LON + 0.0012) * 1e7),
                                      int((30 + alt) * 1000), int(alt * 1000), 590, 600, -120 if not low else 80, 4700)
    conn.mav.vfr_hud_send(8.4, 8.4, 47, 55, 30 + alt, 1.2 if not low else -0.8)
    conn.mav.distance_sensor_send(int(t * 1000), 10, 4000, int((1.6 if low else 18.0) * 100),
                                  m.MAV_DISTANCE_SENSOR_LASER, 0, m.MAV_SENSOR_ROTATION_PITCH_270, 0)
    while True:
        msg = conn.recv_match(blocking=False)
        if msg is None:
            break
        mt = msg.get_type()
        if mt == "PARAM_REQUEST_LIST":
            send_params()
        elif mt == "PARAM_REQUEST_READ":
            send_params()
        elif mt == "MISSION_REQUEST_LIST":
            conn.mav.mission_count_send(msg.get_srcSystem(), msg.get_srcComponent(), 0, msg.mission_type)
        elif mt == "COMMAND_LONG":
            if msg.command == m.MAV_CMD_REQUEST_MESSAGE and int(msg.param1) == m.MAVLINK_MSG_ID_AUTOPILOT_VERSION:
                conn.mav.autopilot_version_send(m.MAV_PROTOCOL_CAPABILITY_MAVLINK2 | m.MAV_PROTOCOL_CAPABILITY_MISSION_INT
                                                | m.MAV_PROTOCOL_CAPABILITY_PARAM_FLOAT,
                                                (1 << 24) | (15 << 16) | (0 << 8) | 255, 0, 0, 0,
                                                [0] * 8, [0] * 8, [0] * 8, 0, 0, 0, [0] * 18)
            conn.mav.command_ack_send(msg.command, m.MAV_RESULT_ACCEPTED, 0, 0, msg.get_srcSystem(), msg.get_srcComponent())
    time.sleep(0.05)
```
