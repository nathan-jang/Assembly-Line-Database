@echo off
REM Compiles and runs the app on Windows.  Usage:  run.bat
cd /d "%~dp0"
if not exist out mkdir out
dir /s /b src\*.java > sources.txt
javac -d out -cp "lib/*" @sources.txt || exit /b 1
del sources.txt
java -cp "out;lib/*" assemblyline.Main
