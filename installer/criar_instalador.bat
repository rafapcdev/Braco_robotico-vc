@echo off
setlocal
title Braco Robotico - Criar Instalador

echo.
echo ==============================================================
echo   BRACO ROBOTICO - Criar Instalador
echo   Gera o arquivo BracoRobotico_Setup.exe via NSIS
echo ==============================================================
echo.

REM --- Verifica se o .exe do programa existe ----------------------
if not exist "..\dist\BracoRobotico\BracoRobotico.exe" (
    echo [ERRO] Executavel do programa nao encontrado!
    echo.
    echo   Voce precisa gerar o .exe primeiro.
    echo   Execute: gerar_exe_windows.bat
    echo.
    pause
    exit /b 1
)
echo [OK] Executavel encontrado em dist\BracoRobotico\
echo.

REM --- Verifica se o icone existe ---------------------------------
if not exist "icon.ico" (
    echo [AVISO] icon.ico nao encontrado. Convertendo icon.png...
    python converter_icone.py
    if %errorlevel% neq 0 (
        echo [ERRO] Falha ao converter icone!
        echo        Execute: python converter_icone.py
        pause
        exit /b 1
    )
)
echo [OK] Icone encontrado: icon.ico
echo.

REM --- Procura o NSIS nas localizacoes padrao ---------------------
set "MAKENSIS="
if exist "C:\Program Files (x86)\NSIS\makensis.exe" (
    set "MAKENSIS=C:\Program Files (x86)\NSIS\makensis.exe"
)
if exist "C:\Program Files\NSIS\makensis.exe" (
    set "MAKENSIS=C:\Program Files\NSIS\makensis.exe"
)

if not defined MAKENSIS (
    echo [ERRO] NSIS nao encontrado no sistema!
    echo.
    echo   Instale o NSIS 3.x em: https://nsis.sourceforge.io/Download
    echo.
    pause
    exit /b 1
)
echo [OK] NSIS encontrado: %MAKENSIS%
echo.

REM --- Compila o instalador ---------------------------------------
echo [COMPILANDO] Gerando BracoRobotico_Setup.exe...
echo   Isso pode levar alguns minutos...
echo.

"%MAKENSIS%" braco_robotico.nsi
if %errorlevel% neq 0 (
    echo.
    echo [ERRO] Falha ao compilar o instalador!
    echo   Verifique as mensagens acima.
    echo.
    pause
    exit /b 1
)

echo.
echo ==============================================================
echo   INSTALADOR CRIADO COM SUCESSO!
echo   Arquivo: BracoRobotico_Setup.exe (nesta pasta)
echo   Distribua apenas esse arquivo!
echo ==============================================================
echo.
pause

set /p "ABRIR=Abrir a pasta com o instalador agora? (s/n): "
if /i "%ABRIR%"=="s" explorer .
endlocal
