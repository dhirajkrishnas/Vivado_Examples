@echo off
rem Windows entry point. Finds Vivado, then hands over to run.tcl.
setlocal
rem Some tools set this variable, and it stops Vivado from starting its helpers.
set "NoDefaultCurrentDirectoryInExePath="
for %%I in ("%~dp0..") do set "ROOT=%%~fI\"

if defined VIVADO_DIR goto found
for %%I in (vivado.bat) do if not "%%~$PATH:I"=="" (
  for %%J in ("%%~dp$PATH:I..") do set "VIVADO_DIR=%%~fJ"
  goto found
)
rem The version of this course first, then the newest of the others.
for %%R in (C:\AMDDesignTools D:\AMDDesignTools C:\Xilinx D:\Xilinx) do (
  for %%P in (%%R\2025.2\Vivado %%R\2025.2.1\Vivado %%R\Vivado\2025.2) do (
    if exist "%%P\bin\vivado.bat" (set "VIVADO_DIR=%%P" & goto found)
  )
)
for %%R in (C:\AMDDesignTools D:\AMDDesignTools C:\Xilinx D:\Xilinx) do (
  for /f "delims=" %%V in ('dir /b /ad /o-n "%%R\20*" 2^>nul') do (
    if exist "%%R\%%V\Vivado\bin\vivado.bat" (set "VIVADO_DIR=%%R\%%V\Vivado" & goto found)
  )
  for /f "delims=" %%V in ('dir /b /ad /o-n "%%R\Vivado\20*" 2^>nul') do (
    if exist "%%R\Vivado\%%V\bin\vivado.bat" (set "VIVADO_DIR=%%R\Vivado\%%V" & goto found)
  )
)
echo Could not find Vivado. Install it (docs\setup.md), or tell me where it is:
echo     set VIVADO_DIR=C:\path\to\2025.2\Vivado
exit /b 1

:found
if not exist "%VIVADO_DIR%\bin\xtclsh.bat" (
  echo VIVADO_DIR is "%VIVADO_DIR%", but there is no bin\xtclsh.bat in it.
  exit /b 1
)
if "%VIVADO_DIR:2025.2=%"=="%VIVADO_DIR%" echo Note: using "%VIVADO_DIR%". This course is tested with Vivado 2025.2.
if not exist "%ROOT%build" mkdir "%ROOT%build"
rem xtclsh.bat always returns 0, so run.tcl leaves its exit code in a file.
set "RUN_STATUS_FILE=%ROOT%build\status-%RANDOM%%RANDOM%.txt"
call "%VIVADO_DIR%\bin\xtclsh.bat" "%ROOT%scripts\run.tcl" %*
set "RC=1"
if exist "%RUN_STATUS_FILE%" (
  set /p RC=<"%RUN_STATUS_FILE%"
  del "%RUN_STATUS_FILE%"
)
exit /b %RC%
