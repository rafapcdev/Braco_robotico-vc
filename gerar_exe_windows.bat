@echo off
title Braco Robotico - Gerando EXE

REM === Garante que a janela nao fecha sozinha em nenhum erro ===
REM === Qualquer problema vai mostrar a mensagem e aguardar ===

echo.
echo ===================================================
echo   BRACO ROBOTICO - Gerar Executavel (.exe)
echo   Este processo demora entre 3 e 10 minutos.
echo ===================================================
echo.

REM ── Verifica Python ────────────────────────────────
python --version
if %errorlevel% neq 0 (
    echo.
    echo [ERRO] Python nao encontrado no PATH!
    echo.
    echo O que fazer:
    echo  1. Acesse: https://www.python.org/downloads/
    echo  2. Baixe o Python 3.11
    echo  3. Durante a instalacao, marque:
    echo     [x] Add Python to PATH
    echo  4. Reinicie o computador
    echo  5. Tente rodar este arquivo novamente
    echo.
    pause
    exit /b 1
)
echo.

REM ── Verifica versão do Python ───────────────────────
echo Verificando versao do Python...
python -c "import sys; v=sys.version_info; exit(0 if v.major==3 and v.minor in [10,11] else 1)"
if %errorlevel% neq 0 (
    echo.
    echo [AVISO] Versao do Python incompativel!
    echo.
    python --version
    echo.
    echo MediaPipe exige Python 3.10 ou 3.11.
    echo Sua versao pode nao funcionar.
    echo.
    echo Deseja continuar mesmo assim? (pode dar erro)
    pause
)
echo [OK] Versao do Python compativel.
echo.

REM ── Instala dependências ────────────────────────────
echo [1/3] Instalando dependencias (opencv, mediapipe, etc.)...
echo       Aguarde, pode demorar alguns minutos...
echo.
pip install -r requirements.txt
if %errorlevel% neq 0 (
    echo.
    echo [ERRO] Falha ao instalar dependencias!
    echo.
    echo Possiveis causas:
    echo  - Sem conexao com a internet
    echo  - Versao do Python incompativel (use 3.10 ou 3.11)
    echo  - Antivirus bloqueando o pip
    echo.
    pause
    exit /b 1
)
echo.
echo [OK] Dependencias instaladas com sucesso!
echo.

REM ── Instala PyInstaller ─────────────────────────────
echo [2/3] Instalando PyInstaller...
pip install pyinstaller
if %errorlevel% neq 0 (
    echo.
    echo [ERRO] Falha ao instalar o PyInstaller!
    pause
    exit /b 1
)
echo [OK] PyInstaller pronto.
echo.

REM ── Gera o .exe ────────────────────────────────────
echo [3/3] Gerando o executavel...
echo       (Esta etapa demora mais, aguarde a mensagem de conclusao)
echo.
pyinstaller braco_robotico.spec --noconfirm
if %errorlevel% neq 0 (
    echo.
    echo [ERRO] Falha ao gerar o executavel!
    echo.
    echo Veja as mensagens acima para identificar o problema.
    echo.
    pause
    exit /b 1
)

REM ── Copia o .env ────────────────────────────────────
echo.
echo Copiando configuracao .env...
if exist ".env" (
    copy ".env" "dist\BracoRobotico\.env" >nul
    echo [OK] .env copiado para dentro do executavel.
) else (
    copy ".env.example" "dist\BracoRobotico\.env" >nul
    echo [AVISO] .env nao encontrado. Usando .env.example como base.
    echo         EDITE o arquivo dist\BracoRobotico\.env com o IP do ESP8266!
)

echo.
echo ===================================================
echo   EXECUTAVEL GERADO COM SUCESSO!
echo ===================================================
echo.
echo   Pasta:      dist\BracoRobotico\
echo   Executavel: dist\BracoRobotico\BracoRobotico.exe
echo.
echo   LEMBRE-SE: Edite o .env dentro dessa pasta
echo   com o IP do seu ESP8266 antes de rodar!
echo.
echo   Para distribuir: copie a pasta inteira
echo   dist\BracoRobotico\ para o pendrive.
echo.
echo ===================================================
echo.
pause

set /p ABRIR=Deseja abrir a pasta agora? (s/n): 
if /i "%ABRIR%"=="s" explorer dist\BracoRobotico
