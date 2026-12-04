# Vexaronet - instalator pro Windows (bez administratorskych prav, instaluje se jen pro vas).
$ErrorActionPreference = 'Stop'
$verze = '__VERZE__'
$zdroj = @('..\Vexaronet', '..\Vexaronet-lokalni', '..\lokalni-aplikace') | ForEach-Object { Join-Path $PSScriptRoot $_ } | Where-Object { Test-Path (Join-Path $_ 'Vexaronet.html') } | Select-Object -First 1
if (-not $zdroj) {
  Write-Host 'Nenasel jsem slozku "Vexaronet" s aplikaci. Rozbalte cely ZIP (ne jen jeden soubor) a spustte Instalovat.bat znovu. Pri instalaci ze zdrojoveho kodu nejdriv spustte SPUSTIT.bat.' -ForegroundColor Red
  exit 1
}
$cil = Join-Path $env:LOCALAPPDATA 'Programs\Vexaronet'
$app = Join-Path $cil 'aplikace'
$profil = Join-Path $env:LOCALAPPDATA 'Vexaronet\data'
$html = Join-Path $app 'Vexaronet.html'
$ico = Join-Path $cil 'vexaronet.ico'

Write-Host "Instaluji Vexaronet $verze do $cil ..."
New-Item -ItemType Directory -Force -Path $cil | Out-Null
if (Test-Path $app) { Remove-Item -Recurse -Force $app }
Copy-Item -Recurse -Force $zdroj $app
Copy-Item -Force (Join-Path $PSScriptRoot 'vexaronet.ico') $ico
Copy-Item -Force (Join-Path $PSScriptRoot 'odinstalovat.ps1') (Join-Path $cil 'odinstalovat.ps1')
New-Item -ItemType Directory -Force -Path $profil | Out-Null

$kandidati = @(
  "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe",
  "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe",
  "$env:ProgramFiles\Google\Chrome\Application\chrome.exe",
  "${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe",
  "$env:LOCALAPPDATA\Google\Chrome\Application\chrome.exe"
)
$prohlizec = $kandidati | Where-Object { $_ -and (Test-Path $_) } | Select-Object -First 1
$url = ([System.Uri]$html).AbsoluteUri

function Nova-Zkratka($cesta) {
  $ws = New-Object -ComObject WScript.Shell
  $s = $ws.CreateShortcut($cesta)
  if ($prohlizec) {
    $s.TargetPath = $prohlizec
    $s.Arguments = "--app=`"$url`" --user-data-dir=`"$profil`" --no-first-run --no-default-browser-check"
  } else {
    $s.TargetPath = $html
  }
  $s.IconLocation = $ico
  $s.WorkingDirectory = $cil
  $s.Description = 'Vexaronet'
  $s.Save()
}
$menu = Join-Path ([Environment]::GetFolderPath('Programs')) 'Vexaronet.lnk'
$plocha = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Vexaronet.lnk'
Nova-Zkratka $menu
Nova-Zkratka $plocha

# Zaznam v "Aplikace a funkce" (odinstalovani)
$klic = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\Vexaronet'
New-Item -Path $klic -Force | Out-Null
$odinst = "powershell.exe -NoProfile -ExecutionPolicy Bypass -File `"$cil\odinstalovat.ps1`""
Set-ItemProperty -Path $klic -Name DisplayName -Value 'Vexaronet'
Set-ItemProperty -Path $klic -Name DisplayVersion -Value $verze
Set-ItemProperty -Path $klic -Name Publisher -Value 'Vexaronet'
Set-ItemProperty -Path $klic -Name DisplayIcon -Value $ico
Set-ItemProperty -Path $klic -Name InstallLocation -Value $cil
Set-ItemProperty -Path $klic -Name UninstallString -Value $odinst
Set-ItemProperty -Path $klic -Name NoModify -Value 1 -Type DWord
Set-ItemProperty -Path $klic -Name NoRepair -Value 1 -Type DWord

Write-Host ''
Write-Host 'Hotovo. Vexaronet najdete v nabidce Start a na plose.' -ForegroundColor Green
if (-not $prohlizec) { Write-Host 'Nenasel jsem Edge ani Chrome, aplikace se otevre ve vychozim prohlizeci.' -ForegroundColor Yellow }
Write-Host 'Data se ukladaji v tomto pocitaci. Pravidelne klikejte v aplikaci na "Stahnout zalohu".'
Start-Process -FilePath $plocha
