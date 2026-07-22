@echo off
chcp 65001 >nul
title Braço Robótico — Configurar ESP8266
color 0B

REM ── Navega para a pasta do próprio script ────────────────────────
REM    Garante que lemos/escrevemos o .env correto mesmo que o atalho
REM    aponte para outro diretório de trabalho.
cd /d "%~dp0"

echo.
echo  ╔══════════════════════════════════════════════╗
echo  ║     BRAÇO ROBÓTICO — Configurar ESP8266      ║
echo  ╚══════════════════════════════════════════════╝
echo.

REM ── Lê configuração atual do .env ────────────────────────────────
set CURRENT_IP=nao definido
set CURRENT_PORT=nao definido

if exist ".env" (
    for /f "usebackq tokens=1,2 delims==" %%a in (".env") do (
        if /i "%%a"=="ESP_IP"   set CURRENT_IP=%%b
        if /i "%%a"=="ESP_PORT" set CURRENT_PORT=%%b
    )
) else (
    echo [AVISO] Arquivo .env nao encontrado. Sera criado novo.
    echo.
)

echo  Configuração ATUAL:
echo  ┌─────────────────────────────────────┐
echo  │  IP do ESP8266 : %CURRENT_IP%
echo  │  Porta UDP     : %CURRENT_PORT%
echo  └─────────────────────────────────────┘
echo.
echo  Pressione Enter para manter o valor atual.
echo.

REM ── Pede novo IP ─────────────────────────────────────────────────
set /p NOVO_IP="  Novo IP do ESP8266 [%CURRENT_IP%]: "
if "%NOVO_IP%"=="" set NOVO_IP=%CURRENT_IP%

REM ── Pede nova porta ──────────────────────────────────────────────
set /p NOVA_PORTA="  Nova Porta UDP     [%CURRENT_PORT%]: "
if "%NOVA_PORTA%"=="" set NOVA_PORTA=%CURRENT_PORT%

echo.

REM ── Validação básica do IP ───────────────────────────────────────
if "%NOVO_IP%"=="nao definido" (
    echo [ERRO] IP invalido. Configure um IP valido (ex: 192.168.1.100)
    pause
    exit /b 1
)

REM ── Escreve o novo .env ──────────────────────────────────────────
(
    echo ESP_IP=%NOVO_IP%
    echo ESP_PORT=%NOVA_PORTA%
) > .env

if %errorlevel% neq 0 (
    echo [ERRO] Nao foi possivel salvar o arquivo .env!
    echo  Tente executar como Administrador.
    pause
    exit /b 1
)

echo  ╔══════════════════════════════════════════════╗
echo  ║          CONFIGURAÇÃO SALVA!                  ║
echo  ╠══════════════════════════════════════════════╣
echo  ║                                              ║
echo  ║  IP do ESP8266 : %NOVO_IP%
echo  ║  Porta UDP     : %NOVA_PORTA%
echo  ║                                              ║
echo  ║  As mudancas terao efeito na proxima vez      ║
echo  ║  que voce abrir o programa.                  ║
echo  ║                                              ║
echo  ╚══════════════════════════════════════════════╝
echo.
pause
