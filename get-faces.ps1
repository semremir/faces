<# get-faces.ps1  — сохраняет лица в D:\faces #>

param(
  [int]$Count = 0,               # 0 = бесконечно, >0 = столько картинок
  [int]$IntervalSeconds = 5,     # пауза между загрузками
  [switch]$DailyFolders          # подпапки по дням (yyyy-MM-dd)
)

$OutDir = "D:\faces"             # твоя папка

$ErrorActionPreference = 'Stop'
$headers = @{
  'User-Agent'    = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64)'
  'Accept'        = 'image/*'
  'Cache-Control' = 'no-cache'
  'Pragma'        = 'no-cache'
}

function Get-TargetDir([string]$root,[bool]$daily){
  $p = if ($daily) { Join-Path $root (Get-Date -Format 'yyyy-MM-dd') } else { $root }
  New-Item -ItemType Directory -Path $p -Force | Out-Null
  return $p
}

$target = Get-TargetDir -root $OutDir -daily:$DailyFolders

function Download-One {
  $ts   = Get-Date -Format "yyyyMMdd_HHmmss_fff"
  $url  = "https://thispersondoesnotexist.com/?v=$([DateTime]::UtcNow.Ticks)" # обход кэша
  $file = Join-Path $target "$ts.jpg"
  try {
    $resp = Invoke-WebRequest -Uri $url -Headers $headers `
            -OutFile $file -PassThru -TimeoutSec 30 -UseBasicParsing
    if ($resp.StatusCode -ne 200 -or ($resp.Headers.'Content-Type' -notlike 'image*')){
      Remove-Item $file -ErrorAction SilentlyContinue
      Write-Host "Пропуск: $($resp.StatusCode) $($resp.Headers.'Content-Type')"
    } else {
      $size = (Get-Item $file).Length
      Write-Host "Сохранено: $file ($size байт)"
    }
  } catch {
    Remove-Item $file -ErrorAction SilentlyContinue
    Write-Warning $_
  }
}

if ($Count -gt 0) {
  1..$Count | ForEach-Object { $target = Get-TargetDir -root $OutDir -daily:$DailyFolders; Download-One; Start-Sleep -Seconds $IntervalSeconds }
} else {
  while ($true) { $target = Get-TargetDir -root $OutDir -daily:$DailyFolders; Download-One; Start-Sleep -Seconds $IntervalSeconds } # остановка: Ctrl+C
}
