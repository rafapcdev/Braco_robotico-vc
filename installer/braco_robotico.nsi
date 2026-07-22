; ============================================================
;  BracoRobotico.nsi — Instalador Windows (NSIS 3.x)
;
;  PRE-REQUISITO: Gere o .exe antes de rodar este script.
;    1. Execute gerar_exe_windows.bat  (cria dist\BracoRobotico\)
;    2. Execute criar_instalador.bat   (gera BracoRobotico_Setup.exe)
;
;  Download NSIS: https://nsis.sourceforge.io/Download
; ============================================================

Unicode True

; ── Definições do Aplicativo ──────────────────────────────────
!define APP_NAME      "Braco Robotico"
!define APP_VERSION   "1.0"
!define APP_PUBLISHER "rafapcdev"
!define APP_WEBSITE   "https://github.com/rafapcdev/Braco_robotico-vc"
!define APP_EXE       "BracoRobotico.exe"
!define APP_ICON      "icon.ico"

!define UNINSTALL_KEY \
  "Software\Microsoft\Windows\CurrentVersion\Uninstall\BracoRobotico"

; ── Configurações do Pacote ───────────────────────────────────
Name          "${APP_NAME} ${APP_VERSION}"
OutFile       "BracoRobotico_Setup.exe"
InstallDir    "$PROGRAMFILES\BracoRobotico"
InstallDirRegKey HKLM "Software\BracoRobotico" "InstallDir"
RequestExecutionLevel admin
SetCompressor /SOLID lzma
BrandingText  "${APP_NAME} ${APP_VERSION} — rafapcdev"

; ── Modern UI ────────────────────────────────────────────────
!include "MUI2.nsh"
!include "nsDialogs.nsh"
!include "LogicLib.nsh"

!define MUI_ABORTWARNING
!define MUI_ICON                        "${APP_ICON}"
!define MUI_UNICON                      "${APP_ICON}"

!define MUI_WELCOMEPAGE_TITLE           "Bem-vindo ao Braço Robótico"
!define MUI_WELCOMEPAGE_TEXT \
  "Este assistente instalará o Braço Robótico ${APP_VERSION}.$\r$\n$\r$\n\
O programa usa sua webcam e inteligência artificial (MediaPipe) para \
controlar um braço robótico 4DOF via Wi-Fi ou cabo USB.$\r$\n$\r$\n\
Clique em Avançar para continuar."

!define MUI_FINISHPAGE_RUN              "$INSTDIR\${APP_EXE}"
!define MUI_FINISHPAGE_RUN_TEXT         "Iniciar o Braço Robótico agora"
!define MUI_FINISHPAGE_LINK             "Abrir pasta de instalação"
!define MUI_FINISHPAGE_LINK_LOCATION    "$INSTDIR"

; ── Ordem das Páginas ─────────────────────────────────────────
!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_DIRECTORY
Page custom PageESPConfig PageESPConfigLeave  ; Página customizada: configurar ESP
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH

!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES

!insertmacro MUI_LANGUAGE "PortugueseBR"

; ── Variáveis da Página ESP ───────────────────────────────────
Var Dialog
Var FieldIP
Var FieldPorta
Var ESP_IP
Var ESP_PORTA

; ─────────────────────────────────────────────────────────────
;  PÁGINA CUSTOMIZADA: Configuração do ESP8266
; ─────────────────────────────────────────────────────────────
Function PageESPConfig
    !insertmacro MUI_HEADER_TEXT \
        "Configuração do ESP8266 / NodeMCU" \
        "Informe o endereço de rede do seu robô."

    nsDialogs::Create 1018
    Pop $Dialog
    ${If} $Dialog == error
        Abort
    ${EndIf}

    ; Descrição
    ${NSD_CreateLabel} 0 0 100% 36u \
        "O programa envia os ângulos dos servos para o ESP8266 via UDP (Wi-Fi) \
ou diretamente via cabo USB.$\r$\n$\r$\n\
Informe o IP e a porta configurados no firmware do ESP8266:"
    Pop $0

    ; IP
    ${NSD_CreateLabel} 0 46u 75u 13u "IP do ESP8266 / NodeMCU:"
    Pop $0
    ${NSD_CreateText} 78u 44u 110u 14u "192.168.1.100"
    Pop $FieldIP

    ; Porta
    ${NSD_CreateLabel} 0 68u 75u 13u "Porta UDP:"
    Pop $0
    ${NSD_CreateText} 78u 66u 55u 14u "4210"
    Pop $FieldPorta

    ; Dica
    ${NSD_CreateLabel} 0 92u 100% 28u \
        "💡  Você pode alterar essas configurações depois:$\r$\n\
Menu Iniciar  ▶  Braço Robótico  ▶  Configurar ESP"
    Pop $0

    nsDialogs::Show
FunctionEnd

Function PageESPConfigLeave
    ${NSD_GetText} $FieldIP    $ESP_IP
    ${NSD_GetText} $FieldPorta $ESP_PORTA

    ${If} $ESP_IP == ""
        MessageBox MB_OK|MB_ICONEXCLAMATION \
            "Por favor, informe o IP do ESP8266 antes de continuar."
        Abort
    ${EndIf}
    ${If} $ESP_PORTA == ""
        StrCpy $ESP_PORTA "4210"
    ${EndIf}
FunctionEnd

; ─────────────────────────────────────────────────────────────
;  SEÇÃO: Instalação Principal
; ─────────────────────────────────────────────────────────────
Section "Braco Robotico (obrigatorio)" SecMain
    SectionIn RO

    SetOutPath "$INSTDIR"

    ; ── Copia todos os arquivos do programa ──────────────────
    ; DIST_DIR e passado pelo criar_instalador.bat via /DDIST_DIR=
    !ifndef DIST_DIR
        !define DIST_DIR "..\dist\BracoRobotico"
    !endif
    File /r "${DIST_DIR}\*.*"

    ; ── Copia o ícone e o script de reconfiguração ───────────
    File "${APP_ICON}"
    File "configurar_esp.bat"

    ; ── Cria o .env com o IP informado pelo usuário ──────────
    FileOpen $0 "$INSTDIR\.env" w
    FileWrite $0 "ESP_IP=$ESP_IP$\r$\n"
    FileWrite $0 "ESP_PORT=$ESP_PORTA$\r$\n"
    FileClose $0

    ; ── Cria README de configuração rápida ───────────────────
    FileOpen $1 "$INSTDIR\CONFIGURACAO.txt" w
    FileWrite $1 "BRAÇO ROBÓTICO — Configurações$\r$\n"
    FileWrite $1 "================================$\r$\n$\r$\n"
    FileWrite $1 "Para alterar o IP do ESP8266 após a instalação:$\r$\n"
    FileWrite $1 "  > Menu Iniciar > Braço Robótico > Configurar ESP$\r$\n$\r$\n"
    FileWrite $1 "Ou edite diretamente o arquivo:$\r$\n"
    FileWrite $1 "  $INSTDIR\.env$\r$\n$\r$\n"
    FileWrite $1 "Conexão automática:$\r$\n"
    FileWrite $1 "  - Cabo USB (NodeMCU) tem prioridade sobre Wi-Fi.$\r$\n"
    FileWrite $1 "  - Se o USB não for detectado, usa UDP/Wi-Fi.$\r$\n$\r$\n"
    FileWrite $1 "Pressione Q na janela da câmera para encerrar.$\r$\n"
    FileClose $1

    ; ── Atalho na Área de Trabalho ────────────────────────────
    CreateShortcut \
        "$DESKTOP\Braco Robotico.lnk" \
        "$INSTDIR\${APP_EXE}" \
        "" \
        "$INSTDIR\${APP_ICON}"

    ; ── Menu Iniciar ─────────────────────────────────────────
    CreateDirectory "$SMPROGRAMS\Braco Robotico"

    CreateShortcut \
        "$SMPROGRAMS\Braco Robotico\Braco Robotico.lnk" \
        "$INSTDIR\${APP_EXE}" \
        "" \
        "$INSTDIR\${APP_ICON}"

    CreateShortcut \
        "$SMPROGRAMS\Braco Robotico\Configurar ESP.lnk" \
        "$INSTDIR\configurar_esp.bat" \
        "" \
        "$SYSDIR\cmd.exe" \
        0 SW_SHOWNORMAL

    CreateShortcut \
        "$SMPROGRAMS\Braco Robotico\Desinstalar.lnk" \
        "$INSTDIR\uninstall.exe" \
        "" \
        "$INSTDIR\uninstall.exe"

    ; ── Registro do Windows (Painel de Controle) ─────────────
    WriteRegStr   HKLM "${UNINSTALL_KEY}" "DisplayName"     "${APP_NAME}"
    WriteRegStr   HKLM "${UNINSTALL_KEY}" "DisplayVersion"  "${APP_VERSION}"
    WriteRegStr   HKLM "${UNINSTALL_KEY}" "Publisher"       "${APP_PUBLISHER}"
    WriteRegStr   HKLM "${UNINSTALL_KEY}" "URLInfoAbout"    "${APP_WEBSITE}"
    WriteRegStr   HKLM "${UNINSTALL_KEY}" "InstallLocation" "$INSTDIR"
    WriteRegStr   HKLM "${UNINSTALL_KEY}" "UninstallString" \
        '"$INSTDIR\uninstall.exe"'
    WriteRegDWORD HKLM "${UNINSTALL_KEY}" "NoModify"        1
    WriteRegDWORD HKLM "${UNINSTALL_KEY}" "NoRepair"        1
    WriteRegStr   HKLM "Software\BracoRobotico" "InstallDir" "$INSTDIR"

    ; ── Gera o desinstalador ─────────────────────────────────
    WriteUninstaller "$INSTDIR\uninstall.exe"
SectionEnd

; ─────────────────────────────────────────────────────────────
;  SEÇÃO: Desinstalação
; ─────────────────────────────────────────────────────────────
Section "Uninstall"
    ; Remove atalhos
    Delete "$DESKTOP\Braco Robotico.lnk"
    RMDir /r "$SMPROGRAMS\Braco Robotico"

    ; Pergunta se quer apagar as configurações de rede (.env)
    MessageBox MB_YESNO|MB_ICONQUESTION \
        "Deseja remover também as configurações de rede (IP do ESP8266)?$\r$\n$\r$\nSe clicar em Não, o arquivo .env será preservado." \
        IDNO manter_env
        Delete "$INSTDIR\.env"
    manter_env:

    ; Remove os arquivos e a pasta de instalação
    RMDir /r "$INSTDIR"

    ; Limpa o Registro
    DeleteRegKey HKLM "${UNINSTALL_KEY}"
    DeleteRegKey HKLM "Software\BracoRobotico"
SectionEnd
