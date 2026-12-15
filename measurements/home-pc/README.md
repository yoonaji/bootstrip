# 집 PC 실측 기록 (2026-11-02~03)

집 데스크톱(Windows 11)에서 부트다이어트로 금융·인증 모듈을 정리하기 전과 뒤를 잰 기록입니다. 정리 전·후 스캔 원본은 `samples/home-before.json`, `samples/home-after.json`에 있습니다.

| 파일 | 내용 |
|---|---|
| `home-report.md` | `bootdiet report`로 만든 정리 전·후 비교표 (11/2 23:21 → 23:59) |
| `measure-game.ps1` | 게임 중 자원 측정 스크립트. 읽기 전용이고 설정을 바꾸지 않습니다 |
| `game-off.csv` | 금융 모듈을 끈 상태에서 게임 10분 측정 (5초 간격, 120줄) |
| `game-on.csv`, `game-on2.csv` | 금융 모듈을 켠 상태에서 같은 측정 2회 |
| `evidence/` | 시험 증거 화면: AhnLab 제거 과정, 로그온 점검 알림(T2), 국민·신한은행 보안 프로그램 안내 페이지 |

## 요약

- 정리 뒤 실행 중인 모듈 6개 → 2개, 메모리 509MB → 96MB, 열린 포트 10개 → 3개. 남은 2개(AhnLab Safe Transaction, nProtect)는 관리자 권한으로도 끌 수 없어서 제거 기능이 필요하다는 근거가 됐습니다.
- 부팅 시간은 43.0초 → 42.9초로, 평소 범위(40.4~52.6초) 안이라 달라졌다고 보기 어렵습니다.
- 게임 중 금융 모듈 메모리는 중앙값 60MB(끔) / 140MB(켬)였습니다. 성능 차이는 작아서, 이 프로젝트의 핵심 효과는 성능이 아니라 보안과 통제로 봅니다.

## 측정 방법

```powershell
# 관리자 PowerShell, 게임을 먼저 켠 뒤
powershell -ExecutionPolicy Bypass -File .\measure-game.ps1 -Label off -Game "ZenlessZoneZero*"
```

CSV 열: 시각, 전체 CPU %, 남은 메모리 MB, 디스크 사용률 %, 게임 CPU %·메모리 MB, 금융 모듈 CPU %·메모리 MB·프로세스 수.
