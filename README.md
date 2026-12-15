# 부트다이어트(가칭)

Windows 시작 앱과 국내 금융 보안 모듈을 자동으로 찾아 **제품 단위로** 묶고 **유지 / 사용 안 함 / 뱅킹 모드 / 제거 / 확인 필요**로 판정하는 프로그램입니다.
지금은 구현 계획의 0~2단계(읽기 전용 수집 7종 + 규칙 판정 + 제품 묶기)와 3단계 측정 일부(실행 중 프로세스·메모리, 열린 포트, 부팅 기록), 4~5단계 끄기·되돌리기(plan / apply / restore), 7단계 뱅킹 모드와 자동 재정리(bank / check / agent)까지 들어 있습니다. scan과 plan은 PC를 바꾸지 않습니다.

요구사항과 설계의 기준은 [프로젝트 문서](https://claude.ai/artifact/YZaEuk5QrcCcvVSu5JVpon)의 "요구사항 명세"·"설계" 탭입니다.

## 용어

- **구성 요소(Component)**: 자동 실행 단위 하나. 시작 앱(Run 키·시작 폴더), 서비스, 예약 작업, 드라이버, 루트 인증서, 방화벽 규칙, 스토어 앱 시작 작업.
- **제품(Product)**: 같은 프로그램에 속한 구성 요소 묶음. 화면에 보여 주고 처리하는 단위.

## 구조

| 폴더 | 내용 | 테스트 위치 |
|---|---|---|
| `src/BootDiet.Core` | 데이터 모델(Component, Product, Verdict), 명령줄 해석, 규칙 DB, 판정·제품 묶기 | 어디서나 |
| `src/BootDiet.Windows` | Run 키·시작 폴더·StartupApproved, 서비스·드라이버(레지스트리), 예약 작업(작업 스케줄러 COM) 수집, 파일 버전·서명 읽기 | Windows |
| `src/BootDiet.Cli` | 명령줄 프로그램 `bootdiet` | 둘 다 |
| `tests/BootDiet.Tests` | xUnit 테스트 | 어디서나 |
| `rules/rules.json` | 판정 규칙 DB (위에 있는 규칙이 우선) | |
| `samples/` | 테스트용 구성 요소 목록 (스크린샷, 데스크톱·노트북 실측). 실측 파일은 개인·기관 식별 정보를 가렸습니다 | |
| `measurements/home-pc/` | 집 PC 정리 전·후 비교표, 게임 중 자원 측정(스크립트·CSV), 시험 증거 화면 | |

### 실측 샘플을 올릴 때

실제 PC에서 뜬 scan 결과를 `samples/`에 넣기 전에 다음 값을 가립니다. 판정과 테스트는 그대로 돌아갑니다.

- 사용자 폴더 이름: `C:\Users\<이름>` → `C:\Users\USER`
- 기관·회사를 알 수 있는 인증서 이름과 지문: `*.example.kr`, 지문은 0으로
- Windows 계정 SID, 사내 IP 주소

금융·보안 프로그램 이름처럼 공개된 제품 이름은 규칙 판정에 쓰이므로 그대로 둡니다.

## 맥에서 개발하기

```bash
brew install --cask dotnet-sdk        # .NET 10 SDK
dotnet test                           # 테스트 실행
dotnet run --project src/BootDiet.Cli -- scan --input samples/screenshot-items.json
```

## Windows에서 실행하기

맥에서 Windows용 실행 파일을 만들 수 있습니다.

```bash
dotnet publish src/BootDiet.Cli -c Release -r win-x64 --self-contained -p:PublishSingleFile=true -o publish/win-x64
```

`publish/win-x64` 폴더를 통째로 Windows로 옮긴 뒤 터미널에서 실행합니다.

```powershell
.\bootdiet.exe scan                         # 이 PC를 스캔해 제품별로 판정 (scan은 생략 가능)
.\bootdiet.exe scan --save my-pc.json       # 수집한 구성 요소 저장 (다른 PC에서 --input 으로 테스트)
.\bootdiet.exe scan --json result.json      # 판정 결과(제품 목록) 저장
.\bootdiet.exe scan --no-runtime            # 실행 중 프로세스·포트·부팅 기록 측정 생략
.\bootdiet.exe scan --all                   # '유지' 제품도 한 줄 요약 대신 전부 표시
.\bootdiet.exe help                         # 사용법
```

### 끄기와 되돌리기 (4단계)

```powershell
.\bootdiet.exe plan                         # 추천대로 끌 때 무엇이 바뀌는지 미리보기 (PC를 바꾸지 않음)
.\bootdiet.exe plan --only KakaoTalk,IPinside --save plan.json   # 직접 골라 계획 저장
.\bootdiet.exe apply --plan plan.json       # 실행: 바꾸기 전 값을 먼저 백업 → 바꾸기 → 다시 읽어 확인
.\bootdiet.exe restore                      # 가장 최근 백업으로 되돌리기 (--product 이름 으로 제품만)
.\bootdiet.exe test-item add                # 시험용 시작 항목(BootDietTest)으로 먼저 연습, 끝나면 test-item remove
```

- 시작 앱·시작 폴더는 작업 관리자와 같은 방식(StartupApproved 첫 바이트 03), 스토어 앱은 State 1, 서비스는 시작 유형 자동 → 수동으로 끕니다. 실행 중인 프로세스를 강제로 끝내지는 않으므로 효과는 다음 로그온·부팅부터입니다.
- 한 제품에서 하나라도 실패하면 그 제품만 원래대로 되돌리고 다음 제품을 계속합니다.
- 예약 작업은 작업 스케줄러에서 '사용 안 함'으로 바꿉니다.
- HKLM 항목(서비스, PC 전체 시작 앱)이 있으면 apply가 UAC로 관리자 창을 띄워 진행합니다(--no-elevate면 사용자 항목만). 드라이버·인증서·방화벽은 끄지 않습니다.
- 바꾼 뒤 8초 기다렸다 다시 읽어서, 스스로 원래대로 돌아간 항목은 '끄기 불가, 제거만 가능'으로 알려 주고 그 제품은 원래대로 둡니다(--no-wait로 생략).
- 백업 위치: `%ProgramData%\BootDiet\snapshots\` (쓸 수 없으면 `%LOCALAPPDATA%\BootDiet\snapshots\`)
- 회사 PC에서는 scan과 plan만 쓰세요.

### 뱅킹 모드와 자동 재정리 (7단계)

```powershell
.\bootdiet.exe bank on                     # 꺼 둔 금융 보안 프로그램을 잠시 켜기(기본 30분, --minutes 60)
.\bootdiet.exe bank off                    # 일찍 끝내기: 다시 끄고 서비스 멈춤, 떠 있는 프로세스 종료
.\bootdiet.exe bank status                 # 뱅킹 모드 상태와 꺼 둔 제품 목록
.\bootdiet.exe check                       # 꺼 둔 것이 다시 켜졌으면 다시 끄기 + 새로 깔린 금융 모듈 알려 주기
.\bootdiet.exe agent install               # 로그온할 때마다 check를 자동 실행(예약 작업 \BootDiet\Check)
```

- apply가 실제로 끈 항목은 `%ProgramData%\BootDiet\policy.json`(사용자 정책)에 남습니다. 금융 보안 제품은 "뱅킹 모드", 나머지는 "늘 꺼 둠"으로 기록됩니다. restore로 되돌린 항목은 정책에서 빠져서 check가 다시 끄지 않습니다.
- bank on은 관리자 창에서 서비스를 켜고, 끝나는 시각에 bank off가 돌도록 예약 작업(\BootDiet\BankOff)을 걸어 둡니다. 시작 앱은 원래 창(일반 권한)에서 띄웁니다.
- 뱅킹 모드 중에 PC를 껐다 켜면, 다음 로그온의 check가 뱅킹 모드를 끝냅니다.
- 상주 프로그램은 없습니다. check와 bank off는 할 일을 하고 바로 끝납니다. 기록은 `%ProgramData%\BootDiet\check.log`.

서명하지 않은 실행 파일이라 처음 실행할 때 SmartScreen 경고가 뜰 수 있습니다. "추가 정보 > 실행"을 누르면 됩니다.

## 규칙 추가하기

`rules/rules.json`에 항목을 추가합니다. `match` 안의 조건은 하나라도 맞으면 적용되고, 파일에서 위에 있는 규칙이 먼저 적용됩니다.
같은 규칙에 걸린 구성 요소는 한 제품으로 묶입니다. "메신저"처럼 여러 제품에 걸친 분류용 규칙에는 `"perApp": true`를 넣어 앱마다 따로 묶이게 합니다.
서비스·드라이버·인증서용 조건은 `serviceNames`, `driverNames`, `certNames`입니다.

```jsonc
{ "id": "kr-example", "product": "예시 보안 모듈", "vendor": "예시사",
  "category": "FinancialSecurity", "action": "Remove", "reason": "사용자에게 보여 줄 이유",
  "match": { "fileNames": ["example*.exe"], "pathContains": ["\\Example\\"], "companyContains": ["Example Co"] } }
```

경로 비교 전에 사용자 폴더(`C:\Users\<이름>\`)는 `%USERPROFILE%\`로 바뀌므로, 사용자 이름이 `ASUS`여도 `\ASUS\` 조건에 걸리지 않습니다.

## 8단계: 정리 전·후 비교 (report)

- `apply`가 바꾸기 직전 상태(구성 요소 + 측정값)를 `%ProgramData%\BootDiet\scans\before-<시각>.json`에 자동으로 저장합니다.
- `bootdiet report`는 그 기록과 지금 상태를 비교합니다. 금융·인증 모듈의 자동 시작·실행 중·프로세스·메모리·포트(외부 접속 가능)·루트 인증서·방화벽 규칙, 부팅 시간 중앙값을 보여 주고, 제품별로 멈춤·아직 실행 중·사라짐·새로 생김을 적습니다.
- 부팅 시간은 정리 뒤 중앙값이 정리 전 평소 범위(한 번 크게 튄 부팅은 뺌) 안이면 "달라졌다고 보기 어렵다"고 씁니다. 숫자를 부풀리지 않기 위해서입니다.
- `--before`/`--after`로 `scan --save` 파일끼리 비교할 수 있어 Windows가 아니어도 됩니다. `--md`로 제안서용 표를 저장합니다.

## 10단계: 제거 (remove)

- `bootdiet remove <제품 이름> --dry-run`: 제품과 이어지는 Windows '설치된 앱' 항목과, 실행할 제조사 제거 명령을 보여 줍니다(PC를 바꾸지 않음).
- 잇는 기준은 설치 폴더가 제품 실행 파일 폴더와 겹치는지가 먼저이고, 그런 항목이 없을 때만 이름으로 잇습니다. Windows 폴더처럼 여러 제품이 함께 쓰는 폴더는 근거로 쓰지 않습니다.
- MSI 설치는 `msiexec /x {제품 코드}`로 지웁니다(UninstallString의 `/I`는 변경 창이라서). `--silent`면 조용한 제거 명령을 씁니다.
- 회사 보안 프로그램과 Windows 구성 요소는 지우지 않습니다. 찾은 항목이 여럿이면 번호로 고르게 합니다.
- 제거 프로그램이 끝나면('설치된 앱'에서 항목이 사라지면) 다시 스캔해서 남은 구성 요소(서비스·드라이버·인증서 등)를 보여 줍니다.
- 제거 시험용: `bootdiet test-item add-installed`는 사용자 전용 시험 항목과 '설치된 앱' 항목을 만들고, 그 제거 명령은 이 두 항목만 지웁니다.

## 사용 전 고지와 AI 전송

- 이 프로그램은 이 PC의 시작 프로그램과 보안 모듈을 끄거나 지울 수 있습니다. 바꾸기 전에 미리보기에서 확인하고, 모든 변경은 기록되며 `restore`로 되돌립니다. 제거는 되돌리기 어려울 수 있습니다.
- 은행·공공 사이트를 쓸 때는 뱅킹 모드를 켭니다. 보안 제품의 자기 보호는 우회하지 않습니다. 막히면 멈추고 Windows 설정으로 안내합니다.
- GUI는 처음 열 때 위 고지를 띄우고, 확인해야 스캔합니다(`%ProgramData%\BootDiet\notice.txt`).
- AI 기능은 처음 한 번 전송 동의를 받습니다. 동의 전에는 외부로 아무것도 보내지 않고 규칙 판정과 저장된 답만 씁니다. GUI는 첫 화면과 왼쪽 아래 "AI 사용" 버튼에서, CLI는 처음 물어보거나 `--agree`로 동의합니다. 기록은 `%ProgramData%\BootDiet\ai-consent.txt`이고, 지우면 다시 묻습니다.
- 보내는 정보: 제품 이름·제조사·서명·버전, 실행 경로(사용자 이름은 `USER`로 가림), 루트 인증서 이름, 실행 중 프로세스·메모리·열린 포트. 보내지 않는 정보: PC 이름, 계정, 파일 내용, 인증서 지문. 받는 곳은 OpenAI(미국), Anthropic 키면 Anthropic(미국)입니다. 회사가 계약한 AI를 쓰려면 `OPENAI_BASE_URL`을 바꿉니다.

## 라이선스

[MIT](LICENSE). 있는 그대로 제공되며, 사용 결과에 대한 책임은 사용자에게 있습니다. 글꼴 Pretendard는 SIL Open Font License를 따릅니다(`src/BootDiet.App/Assets/Fonts/OFL.txt`).

## 보안

부트다이어트는 관리자 권한으로 동작하므로 이 프로그램 자체의 보안을 따로 관리합니다.
취약점은 공개 이슈 말고 **Security → Report a vulnerability**로 제보해 주세요. 범위와 처리 절차는 [SECURITY.md](SECURITY.md)에 있습니다.
모든 PR에서 빌드·테스트, CodeQL, 의존성 취약점 검사, 비밀 정보 검사가 자동으로 돕니다.

## 다음 단계

- 2단계 남은 것: 서명 유효성 검증(WinVerifyTrust). 수집기 7종(시작 앱·서비스·드라이버·예약 작업·루트 인증서·방화벽·스토어 앱)은 완료
- 4·5단계: 집 PC에서 확인 완료(2026-11-02). AhnLab Safe Transaction·nProtect는 관리자 권한으로도 끌 수 없음(자가 보호) → 제거 대상
- 7단계: 집 PC에서 bank on/off, 끝 시각 자동 bank off, 만료 정리 확인(2026-11-03). 예약 작업은 창 없이(S4U) 돕니다. 남은 것: 실제 은행 사이트 이용 확인, 알림 창(트레이)은 화면(GUI) 쪽에서
- 3단계 남은 것: 앱별 부팅 시 CPU·디스크(WDI StartupInfo XML), 끄기 전후 비교. 실행 중 프로세스·메모리, 열린 포트(외부 접속 가능 여부), 부팅 이벤트 100/101은 완료(부팅 기록은 관리자 권한이 필요할 수 있음)
