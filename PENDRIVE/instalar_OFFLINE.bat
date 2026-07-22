@echo off
title Braco Robotico - Instalacao OFFLINE

echo.
echo ===================================================
echo   BRACO ROBOTICO - Instalacao OFFLINE
echo   Usando pacotes do pendrive (sem internet)
echo ===================================================
echo.

REM ── Verifica Python ─────────────────────────────────
python --version
if %errorlevel% neq 0 (
    echo.
    echo [ERRO] Python nao encontrado!
    echo Instale o Python 3.11 em: https://www.python.org/downloads/
    echo Marque "Add Python to PATH" durante a instalacao!
    pause
    exit /b 1
)
echo.

REM ── Instala pacotes locais (sem internet) ───────────
echo [1/3] Instalando pacotes Python offline...
echo       (sem precisar de internet ou antivirus)
echo.
pip install --no-index --find-links=pacotes_python opencv-python mediapipe numpy python-dotenv pyserial
if %errorlevel% neq 0 (
    echo.
    echo [ERRO] Falha ao instalar pacotes offline!
    echo Verifique se a pasta "pacotes_python" esta no mesmo local que este arquivo.
    pause
    exit /b 1
)
echo.
echo [OK] Pacotes instalados com sucesso!
echo.

REM ── Instala PyInstaller offline ─────────────────────
echo [2/3] Instalando PyInstaller...
pip install pyinstaller
if %errorlevel% neq 0 (
    echo.
    echo [AVISO] PyInstaller falhou com antivirus.
    echo Tente desabilitar o antivirus temporariamente so para esta etapa.
    pause
    exit /b 1
)
echo [OK] PyInstaller instalado.
echo.

REM ── Gera o .exe ─────────────────────────────────────
echo [3/3] Gerando o executavel...
echo       (pode demorar varios minutos, aguarde...)
echo.
pyinstaller braco_robotico.spec --noconfirm
if %errorlevel% neq 0 (
    echo.
    echo [ERRO] Falha ao gerar o executavel!
    pause
    exit /b 1
)

REM ── Copia .env ──────────────────────────────────────
echo.
if exist ".env" (
    copy ".env" "dist\BracoRobotico\.env" >nul
    echo [OK] .env copiado.
) else (
    copy ".env.example" "dist\BracoRobotico\.env" >nul
    echo [AVISO] Edite dist\BracoRobotico\.env com o IP do ESP8266!
)

echo.
echo ===================================================
echo   EXECUTAVEL GERADO COM SUCESSO!
echo   Arquivo: dist\BracoRobotico\BracoRobotico.exe
echo ===================================================
echo.
pause

set /p ABRIR=Deseja abrir a pasta agora? (s/n): 
if /i "%ABRIR%"=="s" explorer dist\BracoRobotico
