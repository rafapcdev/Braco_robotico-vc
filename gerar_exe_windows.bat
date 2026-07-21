@echo off
chcp 65001 >nul
title Braço Robótico — Gerando .EXE

echo.
echo  ╔══════════════════════════════════════════════════╗
echo  ║   BRAÇO ROBÓTICO — Gerar Executável (.exe)       ║
echo  ║   Este processo demora entre 3 e 10 minutos.     ║
echo  ╚══════════════════════════════════════════════════╝
echo.

REM ── Verifica Python ────────────────────────────────────────
python --version >nul 2>&1
if %errorlevel% neq 0 (
    echo [ERRO] Python nao encontrado!
    echo Instale o Python 3.10 ou 3.11 em: https://www.python.org/downloads/
    echo IMPORTANTE: marque "Add Python to PATH" na instalacao!
    pause
    start https://www.python.org/downloads/
    exit /b 1
)
echo [OK] Python encontrado:
python --version
echo.

REM ── Verifica versão (mediapipe não suporta 3.12+) ──────────
for /f "tokens=2 delims= " %%v in ('python --version 2^>^&1') do set PYVER=%%v
for /f "tokens=1,2 delims=." %%a in ("%PYVER%") do (
    set PYMAJOR=%%a
    set PYMINOR=%%b
)
if %PYMINOR% GEQ 12 (
    echo [AVISO] Voce esta usando Python 3.%PYMINOR%.
    echo         MediaPipe exige Python 3.10 ou 3.11.
    echo         Por favor instale a versao correta e tente novamente.
    pause
    exit /b 1
)

REM ── Instala dependências + PyInstaller ─────────────────────
echo [1/3] Instalando dependencias Python...
pip install -r requirements.txt --quiet
if %errorlevel% neq 0 (
    echo [ERRO] Falha ao instalar dependencias!
    pause
    exit /b 1
)

echo [OK] Dependencias instaladas.
echo.
echo [2/3] Instalando PyInstaller...
pip install pyinstaller --quiet
if %errorlevel% neq 0 (
    echo [ERRO] Falha ao instalar PyInstaller!
    pause
    exit /b 1
)
echo [OK] PyInstaller pronto.
echo.

REM ── Gera o .exe ────────────────────────────────────────────
echo [3/3] Gerando o executavel...
echo       (Isso pode demorar alguns minutos, aguarde...)
echo.
pyinstaller braco_robotico.spec --noconfirm
if %errorlevel% neq 0 (
    echo.
    echo [ERRO] Falha ao gerar o executavel!
    echo Veja o log acima para identificar o problema.
    pause
    exit /b 1
)

REM ── Copia o .env para dentro da pasta do .exe ───────────────
echo.
echo [INFO] Copiando arquivo de configuracao .env...
if exist ".env" (
    copy ".env" "dist\BracoRobotico\.env" >nul
    echo [OK] .env copiado.
) else (
    copy ".env.example" "dist\BracoRobotico\.env" >nul
    echo [AVISO] Arquivo .env nao encontrado. Copiando .env.example...
    echo         Edite o arquivo dist\BracoRobotico\.env com o IP do seu ESP8266!
)

echo.
echo  ╔══════════════════════════════════════════════════╗
echo  ║              EXECUTÁVEL GERADO!                  ║
echo  ╠══════════════════════════════════════════════════╣
echo  ║                                                  ║
echo  ║  Pasta gerada:  dist\BracoRobotico\              ║
echo  ║  Executavel:    dist\BracoRobotico\              ║
echo  ║                 BracoRobotico.exe                ║
echo  ║                                                  ║
echo  ║  IMPORTANTE: Edite o .env dentro da pasta        ║
echo  ║  dist\BracoRobotico\ com o IP do ESP8266!        ║
echo  ║                                                  ║
echo  ║  Para distribuir: copie a pasta inteira          ║
echo  ║  dist\BracoRobotico\ para outros PCs.            ║
echo  ║                                                  ║
echo  ╚══════════════════════════════════════════════════╝
echo.
pause

REM ── Pergunta se quer abrir a pasta ─────────────────────────
set /p ABRIR="Deseja abrir a pasta do executavel agora? (s/n): "
if /i "%ABRIR%"=="s" explorer dist\BracoRobotico
