# 부트다이어트 게임 중 자원 측정 (읽기 전용: 아무 설정도 바꾸지 않음)
# 사용: 관리자 PowerShell에서
#   powershell -ExecutionPolicy Bypass -File .\measure-game.ps1 -Label off -Game "ZenlessZoneZero*"
param(
    [Parameter(Mandatory = $true)][string]$Label,   # off(모듈 꺼짐) / on(모듈 켜짐)
    [Parameter(Mandatory = $true)][string]$Game,    # 게임 프로세스 이름(와일드카드 가능)
    [int]$Minutes = 10,
    [int]$Interval = 5
)

$fin = @('CrossEXService','ObCrossEXService','I3GMainSvc','I3GProc','SmartCert','VPWalletDaemon',
         'VPWalletService','StSess','StSess32','ASDSvc','nossvc','nosstarter.npe')
$cores = [Environment]::ProcessorCount
$out = Join-Path (Get-Location) ("game-{0}-{1}.csv" -f $Label, (Get-Date -Format 'yyyyMMdd-HHmmss'))

function Snap {
    $t = @{}
    foreach ($p in Get-Process) {
        $cpu = $null
        try { $cpu = $p.TotalProcessorTime.TotalSeconds } catch {}
        $t[$p.Id] = [pscustomobject]@{ Name = $p.Name; Cpu = $cpu; Mem = $p.WorkingSet64 }
    }
    return $t
}

function CpuPct($prev, $cur, $ids, $secs) {
    $sum = 0.0
    foreach ($id in $ids) {
        if ($prev.ContainsKey($id) -and $null -ne $prev[$id].Cpu -and $null -ne $cur[$id].Cpu) {
            $sum += [math]::Max(0, $cur[$id].Cpu - $prev[$id].Cpu)
        }
    }
    return [math]::Round(100.0 * $sum / $secs / $cores, 2)
}

if (-not (Get-Process -Name $Game -ErrorAction SilentlyContinue)) {
    Write-Host "게임 프로세스 '$Game' 를 찾지 못했습니다. 게임을 먼저 켜 주세요." -ForegroundColor Red
    Write-Host "지금 메모리를 많이 쓰는 프로세스:"
    Get-Process | Sort-Object WorkingSet64 -Descending | Select-Object -First 8 Name, @{n='MB';e={[int]($_.WorkingSet64/1MB)}} | Format-Table -AutoSize
    exit 1
}

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) { Write-Host "관리자 PowerShell이 아니라서 서비스 프로세스의 CPU는 0으로 나올 수 있습니다." -ForegroundColor Yellow }

"time,cpuTotalPct,freeMemMB,diskBusyPct,gameCpuPct,gameMemMB,finCpuPct,finMemMB,finProcs" | Out-File $out -Encoding utf8
$n = [int]($Minutes * 60 / $Interval)
$prev = Snap; $prevTime = Get-Date
Write-Host "기록 시작: $Minutes 분 동안 $Interval 초마다 → $out  (게임을 평소처럼 하세요. Ctrl+C로 중단)"
$rows = @()
for ($i = 1; $i -le $n; $i++) {
    Start-Sleep -Seconds $Interval
    $cur = Snap; $now = Get-Date
    $secs = ($now - $prevTime).TotalSeconds

    $cpuTotal = (Get-CimInstance Win32_PerfFormattedData_PerfOS_Processor -Filter "Name='_Total'").PercentProcessorTime
    $freeMB = [int]((Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory / 1024)
    $disk = (Get-CimInstance Win32_PerfFormattedData_PerfDisk_PhysicalDisk -Filter "Name='_Total'").PercentDiskTime

    $gameIds = @($cur.Keys | Where-Object { $cur[$_].Name -like $Game })
    $finIds  = @($cur.Keys | Where-Object { $fin -contains $cur[$_].Name })
    $gameMem = [int](($gameIds | ForEach-Object { $cur[$_].Mem } | Measure-Object -Sum).Sum / 1MB)
    $finMem  = [int](($finIds  | ForEach-Object { $cur[$_].Mem } | Measure-Object -Sum).Sum / 1MB)
    $row = [pscustomobject]@{
        time = $now.ToString('HH:mm:ss'); cpuTotalPct = $cpuTotal; freeMemMB = $freeMB; diskBusyPct = [math]::Min(100, $disk)
        gameCpuPct = (CpuPct $prev $cur $gameIds $secs); gameMemMB = $gameMem
        finCpuPct = (CpuPct $prev $cur $finIds $secs); finMemMB = $finMem; finProcs = $finIds.Count
    }
    $rows += $row
    "{0},{1},{2},{3},{4},{5},{6},{7},{8}" -f $row.time, $row.cpuTotalPct, $row.freeMemMB, $row.diskBusyPct, $row.gameCpuPct, $row.gameMemMB, $row.finCpuPct, $row.finMemMB, $row.finProcs | Out-File $out -Append -Encoding utf8
    Write-Progress -Activity "측정 중 ($Label)" -Status ("{0}/{1}  CPU {2}%  남은 메모리 {3}MB  금융 모듈 {4}개" -f $i, $n, $cpuTotal, $freeMB, $finIds.Count) -PercentComplete (100 * $i / $n)
    $prev = $cur; $prevTime = $now
}
Write-Progress -Activity "측정" -Completed

function Avg($p) { [math]::Round(($rows | Measure-Object -Property $p -Average).Average, 1) }
Write-Host ""
Write-Host "== 요약 ($Label) =="
Write-Host ("전체 CPU 평균 {0}% · 남은 메모리 평균 {1}MB · 디스크 바쁨 평균 {2}%" -f (Avg 'cpuTotalPct'), (Avg 'freeMemMB'), (Avg 'diskBusyPct'))
Write-Host ("게임 CPU 평균 {0}% · 게임 메모리 평균 {1}MB" -f (Avg 'gameCpuPct'), (Avg 'gameMemMB'))
Write-Host ("금융 모듈 프로세스 {0}개 · CPU 평균 {1}% · 메모리 평균 {2}MB" -f (Avg 'finProcs'), (Avg 'finCpuPct'), (Avg 'finMemMB'))
Write-Host "파일: $out"
