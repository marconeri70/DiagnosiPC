@echo off
setlocal
set "DIAGNOSI_USB_DIR=%~dp0"
echo DIAGNOSI PC USB
echo Premi Invio per analizzare questo PC.
pause >nul
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoLogo -NoProfile -Command "try { $source = [IO.File]::ReadAllText([IO.Path]::Combine($env:DIAGNOSI_USB_DIR,'diagnosi.ps1')); $report = [string]::Join([Environment]::NewLine, @(& ([scriptblock]::Create($source)))); Write-Host $report; if ((Read-Host 'Salvare il rapporto nella cartella del programma? [s/N]') -eq 's') { $name = 'DiagnosiPC-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '-' + [guid]::NewGuid().ToString('N').Substring(0,8) + '.txt'; $path = [IO.Path]::Combine($env:DIAGNOSI_USB_DIR,$name); [IO.File]::WriteAllText($path,$report); Write-Host ('Salvato in ' + $path) } } catch { Write-Warning $_.Exception.Message; exit 1 }"
if errorlevel 1 echo Diagnosi o salvataggio interrotti.
echo Premi un tasto per chiudere.
pause >nul
