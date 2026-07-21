@echo off
chcp 65001 >nul
title Braço Robótico — Instalação

echo.
echo  ╔══════════════════════════════════════════════╗
echo  ║     BRAÇO ROBÓTICO 4DOF — Instalação         ║
echo  ║     Visão Computacional (OpenCV + MediaPipe)  ║
echo  ╚══════════════════════════════════════════════╝
echo.

REM ── Verifica se Python está instalado ──────────────────────
python --version >nul 2>&1
if %errorlevel% neq 0 (
    echo [ERRO] Python nao encontrado!
    echo.
    echo  Por favor, instale o Python 3.10 ou superior:
    echo  https://www.python.org/downloads/
    echo.
    echo  IMPORTANTE: Marque a opcao "Add Python to PATH" durante a instalacao!
    echo.
    pause
    start https://www.python.org/downloads/
    exit /b 1
)

echo [OK] Python encontrado:
python --version
echo.

REM ── Cria o arquivo .env se não existir ──────────────────────
if not exist ".env" (
    echo [INFO] Criando arquivo .env a partir do .env.example...
    copy ".env.example" ".env" >nul
    echo.
    echo  ┌─────────────────────────────────────────────────┐
    echo  │  ATENÇÃO: Configure o arquivo .env              │
    echo  │                                                 │
    echo  │  Abra o arquivo .env e coloque o IP do          │
    echo  │  seu NodeMCU/ESP8266.                           │
    echo  │                                                 │
    echo  │  Exemplo:  ESP_IP=192.168.1.100                 │
    echo  └─────────────────────────────────────────────────┘
    echo.
    pause
    notepad .env
)

REM ── Cria ambiente virtual ───────────────────────────────────
echo [1/3] Criando ambiente virtual Python...
if exist ".venv" (
    echo [INFO] Ambiente virtual ja existe, pulando criacao.
) else (
    python -m venv .venv
    if %errorlevel% neq 0 (
        echo [ERRO] Falha ao criar ambiente virtual!
        pause
        exit /b 1
    )
    echo [OK] Ambiente virtual criado.
)
echo.

REM ── Ativa o venv e instala dependências ─────────────────────
echo [2/3] Instalando dependencias (pode demorar alguns minutos)...
echo       opencv-python, mediapipe, numpy, pyserial, python-dotenv
echo.
call .venv\Scripts\activate.bat
pip install --upgrade pip --quiet
pip install -r requirements.txt
if %errorlevel% neq 0 (
    echo.
    echo [ERRO] Falha ao instalar dependencias!
    echo Verifique sua conexao com a internet e tente novamente.
    pause
    exit /b 1
)
echo.
echo [OK] Dependencias instaladas com sucesso!
echo.

REM ── Cria o atalho para rodar ─────────────────────────────────
echo [3/3] Criando atalho de execucao (rodar.bat)...
(
echo @echo off
echo chcp 65001 ^>nul
echo title Braco Robotico — Rodando
echo call .venv\Scripts\activate.bat
echo echo.
echo echo  Iniciando Braco Robotico...
echo echo  Pressione Q na janela da camera para sair.
echo echo.
echo python main_frontal.py
echo pause
) > rodar.bat
echo [OK] Atalho criado: rodar.bat
echo.

echo  ╔══════════════════════════════════════════════╗
echo  ║              INSTALAÇÃO CONCLUÍDA!            ║
echo  ╠══════════════════════════════════════════════╣
echo  ║                                              ║
echo  ║  Para rodar o programa, clique duas vezes    ║
echo  ║  no arquivo:   rodar.bat                     ║
echo  ║                                              ║
echo  ╚══════════════════════════════════════════════╝
echo.
pause
