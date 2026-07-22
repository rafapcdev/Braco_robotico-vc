@echo off
setlocal enabledelayedexpansion
title Braco Robotico - Configurar ESP8266

REM --- Navega para a pasta do proprio script ----------------------
cd /d "%~dp0"

echo.
echo ==============================================================
echo   BRACO ROBOTICO - Configurar ESP8266 / NodeMCU
echo ==============================================================
echo.

REM --- Le configuracao atual do .env ------------------------------
set "CURRENT_IP=nao definido"
set "CURRENT_PORT=nao definido"

if exist ".env" (
    for /f "usebackq tokens=1,2 delims==" %%a in (".env") do (
        if /i "%%a"=="ESP_IP"   set "CURRENT_IP=%%b"
        if /i "%%a"=="ESP_PORT" set "CURRENT_PORT=%%b"
    )
) else (
    echo [AVISO] Arquivo .env nao encontrado. Sera criado agora.
    echo.
)

echo   Configuracao ATUAL:
echo   ----------------------------------
echo   IP do ESP8266 : %CURRENT_IP%
echo   Porta UDP     : %CURRENT_PORT%
echo   ----------------------------------
echo.
echo   Pressione Enter para manter o valor atual.
echo.

REM --- Pede novo IP -----------------------------------------------
set /p "NOVO_IP=  Novo IP do ESP8266 [atual: %CURRENT_IP%]: "
if "%NOVO_IP%"=="" set "NOVO_IP=%CURRENT_IP%"

REM --- Pede nova porta --------------------------------------------
set /p "NOVA_PORTA=  Nova Porta UDP     [atual: %CURRENT_PORT%]: "
if "%NOVA_PORTA%"=="" set "NOVA_PORTA=%CURRENT_PORT%"

echo.

REM --- Validacao basica -------------------------------------------
if "%NOVO_IP%"=="nao definido" (
    echo [ERRO] IP invalido. Configure um IP valido (ex: 192.168.1.100)
    pause
    exit /b 1
)

REM --- Escreve o novo .env ----------------------------------------
(
    echo ESP_IP=%NOVO_IP%
    echo ESP_PORT=%NOVA_PORTA%
) > .env

if %errorlevel% neq 0 (
    echo [ERRO] Nao foi possivel salvar o arquivo .env!
    echo        Tente executar como Administrador.
    pause
    exit /b 1
)

echo ==============================================================
echo   CONFIGURACAO SALVA COM SUCESSO!
echo   IP do ESP8266 : %NOVO_IP%
echo   Porta UDP     : %NOVA_PORTA%
echo.
echo   As mudancas terao efeito na proxima vez
echo   que voce abrir o programa.
echo ==============================================================
echo.
pause
endlocal
