@echo off
setlocal EnableExtensions
cd /d "%~dp0"

echo Compiling resources...
if exist gui.res del /q gui.res
rc.exe /nologo gui.rc
if errorlevel 1 exit /b 1

echo Assembling...
if exist clicker.obj del /q clicker.obj
ml.exe /nologo /c /coff clicker.asm
if errorlevel 1 exit /b 1

echo Linking with size optimizations...
if exist clicker.exe del /q clicker.exe
link.exe /NOLOGO /SUBSYSTEM:WINDOWS /ENTRY:start ^
     /STUB:dos_stub.bin ^
     /ALIGN:16 /FILEALIGN:16 ^
     /MERGE:.rdata=.text /MERGE:.data=.text /MERGE:.idata=.text /MERGE:.rsrc=.text ^
     /SECTION:.text,EWR ^
     /NODEFAULTLIB /FIXED /MANIFEST:NO /INCREMENTAL:NO ^
     /OPT:REF /OPT:ICF ^
     /IGNORE:4108 ^
     clicker.obj gui.res user32.lib kernel32.lib
if errorlevel 1 exit /b 1

if not exist clicker.exe exit /b 1
echo Build Successful!
exit /b 0
