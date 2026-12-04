# Vexaronet - odinstalovani
$cil = Join-Path $env:LOCALAPPDATA 'Programs\Vexaronet'
$profil = Join-Path $env:LOCALAPPDATA 'Vexaronet\data'
Write-Host 'Odinstaluji Vexaronet (program a zkratky).'
Write-Host "Vase data (zakaznici, faktury...) jsou ve slozce: $profil"
$o = Read-Host 'Smazat i data? Napiste ANO pro smazani, jinak stisknete Enter (data zustanou pro pripadnou dalsi instalaci)'
Remove-Item -Force -ErrorAction SilentlyContinue (Join-Path ([Environment]::GetFolderPath('Programs')) 'Vexaronet.lnk')
Remove-Item -Force -ErrorAction SilentlyContinue (Join-Path ([Environment]::GetFolderPath('Desktop')) 'Vexaronet.lnk')
Remove-Item -Recurse -Force -ErrorAction SilentlyContinue 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\Vexaronet'
if ($o -eq 'ANO') {
  Remove-Item -Recurse -Force -ErrorAction SilentlyContinue (Join-Path $env:LOCALAPPDATA 'Vexaronet')
  Write-Host 'Data smazana.'
}
# slozku programu smaze az po skonceni tohoto skriptu
Start-Process -WindowStyle Hidden -FilePath cmd.exe -ArgumentList "/c timeout /t 2 /nobreak >nul & rmdir /s /q `"$cil`""
Write-Host 'Hotovo.' -ForegroundColor Green
