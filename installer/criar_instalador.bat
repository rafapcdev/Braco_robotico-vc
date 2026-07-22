@echo off
chcp 65001 >nul
title Braço Robótico — Criar Instalador
color 0A

echo.
echo  ╔══════════════════════════════════════════════════════╗
echo  ║       BRAÇO ROBÓTICO — Criar Instalador (.exe)       ║
echo  ║       Usando NSIS para gerar o Setup profissional    ║
echo  ╚══════════════════════════════════════════════════════╝
echo.

REM ── Verifica se o .exe do programa existe ────────────────────────
if not exist "..\dist\BracoRobotico\BracoRobotico.exe" (
    echo [ERRO] Executavel do programa nao encontrado!
    echo.
    echo  Voce precisa gerar o .exe primeiro.
    echo  Execute: gerar_exe_windows.bat
    echo.
    pause
    exit /b 1
)
echo [OK] Executavel encontrado em dist\BracoRobotico\
echo.

REM ── Verifica se o icone existe ───────────────────────────────────
if not exist "icon.ico" (
    echo [AVISO] Arquivo icon.ico nao encontrado nesta pasta.
    echo.
    echo  Converta o arquivo icon.png para icon.ico antes de continuar.
    echo  Use o script: python converter_icone.py
    echo.
    pause
    exit /b 1
)
echo [OK] Icone encontrado: icon.ico
echo.

REM ── Procura o NSIS nas localizações padrão ──────────────────────
set MAKENSIS=
if exist "C:\Program Files (x86)\NSIS\makensis.exe" (
    set MAKENSIS="C:\Program Files (x86)\NSIS\makensis.exe"
)
if exist "C:\Program Files\NSIS\makensis.exe" (
    set MAKENSIS="C:\Program Files\NSIS\makensis.exe"
)

if "%MAKENSIS%"=="" (
    echo [ERRO] NSIS nao encontrado no sistema!
    echo.
    echo  Instale o NSIS 3.x em:
    echo  https://nsis.sourceforge.io/Download
    echo.
    pause
    exit /b 1
)
echo [OK] NSIS encontrado: %MAKENSIS%
echo.

REM ── Compila o instalador ─────────────────────────────────────────
echo [COMPILANDO] Gerando BracoRobotico_Setup.exe...
echo  Isso pode levar alguns minutos (compactando arquivos)...
echo.

%MAKENSIS% braco_robotico.nsi
if %errorlevel% neq 0 (
    echo.
    echo [ERRO] Falha ao compilar o instalador!
    echo  Verifique as mensagens acima para identificar o problema.
    echo.
    pause
    exit /b 1
)

echo.
echo  ╔══════════════════════════════════════════════════════╗
echo  ║           INSTALADOR CRIADO COM SUCESSO!              ║
echo  ╠══════════════════════════════════════════════════════╣
echo  ║                                                      ║
echo  ║  Arquivo: installer\BracoRobotico_Setup.exe          ║
echo  ║                                                      ║
echo  ║  Distribua apenas esse arquivo!                      ║
echo  ║  O usuario so precisa dar dois cliques para instalar. ║
echo  ║                                                      ║
echo  ╚══════════════════════════════════════════════════════╝
echo.
pause

set /p ABRIR=Deseja abrir a pasta com o instalador agora? (s/n): 
if /i "%ABRIR%"=="s" explorer .
