@echo off
setlocal

set "LANG=%~1"
set "PRUNE="

if "%LANG%"=="" goto :prompt
shift

:parse
if "%~1"=="" goto :run
if /I "%~1"=="--prune" set "PRUNE=-Prune"
shift
goto :parse

:prompt
echo Select template (en or ptpt):
set /p LANG=
if /I not "%LANG%"=="en" if /I not "%LANG%"=="ptpt" goto :invalid

echo This will delete the other template and update CI/release/pre-commit.
set /p CONFIRM=Continue? [y/N]:
if /I not "%CONFIRM%"=="y" goto :cancel
set "PRUNE=-Prune"
goto :run

:invalid
echo Invalid option: %LANG%
echo Valid options: en, ptpt
pause
exit /b 1

:cancel
echo Canceled.
pause
exit /b 0

:run
powershell -ExecutionPolicy Bypass -File "%~dp0select-template.ps1" -Lang %LANG% %PRUNE%
set "EXITCODE=%ERRORLEVEL%"
if "%~1"=="" pause
exit /b %EXITCODE%
