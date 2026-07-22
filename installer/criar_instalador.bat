@echo off
title Gerar Instalador - Braco Robotico

echo.
echo  Gerando BracoRobotico_Setup.exe...
echo.
pause

REM --- Converte o icone PNG para ICO ------------------------------
echo [1/2] Convertendo icone...
python converter_icone.py
if %errorlevel% neq 0 (
    echo.
    echo [ERRO] Falha ao converter o icone!
    echo  Verifique se o Python esta instalado.
    pause
    exit /b 1
)
echo [OK] icon.ico gerado.
echo.

REM --- Localiza o NSIS -------------------------------------------
set MAKENSIS=
if exist "C:\Program Files (x86)\NSIS\makensis.exe" set MAKENSIS=C:\Program Files (x86)\NSIS\makensis.exe
if exist "C:\Program Files\NSIS\makensis.exe"       set MAKENSIS=C:\Program Files\NSIS\makensis.exe

if not defined MAKENSIS (
    echo [ERRO] NSIS nao encontrado!
    echo  Instale em: https://nsis.sourceforge.io/Download
    pause
    exit /b 1
)
echo [INFO] NSIS: %MAKENSIS%
echo.

REM --- Gera o instalador -----------------------------------------
echo [2/2] Compilando instalador...
"%MAKENSIS%" braco_robotico.nsi
if %errorlevel% neq 0 (
    echo.
    echo [ERRO] Falha ao gerar o instalador!
    pause
    exit /b 1
)

echo.
echo ==============================================================
echo   PRONTO! BracoRobotico_Setup.exe gerado nesta pasta.
echo ==============================================================
echo.
pause

set /p ABRIR=Abrir a pasta? (s/n): 
if /i "%ABRIR%"=="s" explorer .
