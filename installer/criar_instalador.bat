@echo off
title Gerar Instalador - Braco Robotico

echo.
echo  Gerando BracoRobotico_Setup.exe...
echo.
pause

REM --- Pasta onde este .bat esta localizado -----------------------
set "INSTALLER_DIR=%~dp0"
if "%INSTALLER_DIR:~-1%"=="\" set "INSTALLER_DIR=%INSTALLER_DIR:~0,-1%"

REM --- Procura o dist\BracoRobotico em possiveis locais -----------
REM    Tenta: ao lado de installer\, dentro de dist\, um nivel acima
set "DIST_DIR="

REM Opcao 1: installer\ esta ao lado de dist\  (estrutura correta)
if exist "%INSTALLER_DIR%\..\dist\BracoRobotico\BracoRobotico.exe" (
    set "DIST_DIR=%INSTALLER_DIR%\..\dist\BracoRobotico"
    echo [OK] Pasta dist encontrada ao lado de installer\
    goto dist_found
)

REM Opcao 2: installer\ esta DENTRO de dist\  (estrutura alternativa)
if exist "%INSTALLER_DIR%\BracoRobotico\BracoRobotico.exe" (
    set "DIST_DIR=%INSTALLER_DIR%\BracoRobotico"
    echo [OK] Pasta dist encontrada: installer\ esta dentro de dist\
    goto dist_found
)

REM Opcao 3: dois niveis acima
if exist "%INSTALLER_DIR%\..\..\dist\BracoRobotico\BracoRobotico.exe" (
    set "DIST_DIR=%INSTALLER_DIR%\..\..\dist\BracoRobotico"
    echo [OK] Pasta dist encontrada dois niveis acima.
    goto dist_found
)

echo.
echo [ERRO] Pasta dist\BracoRobotico nao encontrada!
echo.
echo  O script procurou em:
echo    %INSTALLER_DIR%\..\dist\BracoRobotico\
echo    %INSTALLER_DIR%\BracoRobotico\
echo    %INSTALLER_DIR%\..\..\dist\BracoRobotico\
echo.
echo  Estrutura esperada:
echo    Qualquer pasta\
echo      dist\
echo        BracoRobotico\      <- pasta gerada pelo PyInstaller
echo          BracoRobotico.exe
echo      installer\            <- esta pasta
echo        criar_instalador.bat
echo.
pause
exit /b 1

:dist_found
echo [INFO] DIST_DIR: %DIST_DIR%
echo.

REM --- Converte o icone -------------------------------------------
echo [1/2] Convertendo icone...
python "%INSTALLER_DIR%\converter_icone.py"
if %errorlevel% neq 0 (
    echo.
    echo [ERRO] Falha ao converter o icone!
    pause
    exit /b 1
)
echo [OK] icon.ico gerado.
echo.

REM --- Localiza o NSIS --------------------------------------------
set "MAKENSIS="
if exist "C:\Program Files (x86)\NSIS\makensis.exe" (
    set "MAKENSIS=C:\Program Files (x86)\NSIS\makensis.exe"
)
if exist "C:\Program Files\NSIS\makensis.exe" (
    set "MAKENSIS=C:\Program Files\NSIS\makensis.exe"
)

if not defined MAKENSIS (
    echo [ERRO] NSIS nao encontrado!
    echo  Instale em: https://nsis.sourceforge.io/Download
    pause
    exit /b 1
)
echo [INFO] NSIS: %MAKENSIS%
echo.

REM --- Gera o instalador passando o caminho absoluto --------------
echo [2/2] Compilando instalador...
cd /d "%INSTALLER_DIR%"
"%MAKENSIS%" /DDIST_DIR="%DIST_DIR%" braco_robotico.nsi

if %errorlevel% neq 0 (
    echo.
    echo [ERRO] Falha ao gerar o instalador!
    pause
    exit /b 1
)

echo.
echo ==============================================================
echo   PRONTO! BracoRobotico_Setup.exe gerado em:
echo   %INSTALLER_DIR%\BracoRobotico_Setup.exe
echo ==============================================================
echo.
pause

set /p "ABRIR=Abrir a pasta? (s/n): "
if /i "%ABRIR%"=="s" explorer "%INSTALLER_DIR%"
