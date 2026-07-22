# ============================================================
#  braco_robotico.spec — Configuração do PyInstaller
#  
#  Como usar (no Windows, com Python instalado):
#    pip install pyinstaller
#    pyinstaller braco_robotico.spec
#
#  Resultado: pasta  dist\BracoRobotico\
#             arquivo BracoRobotico.exe  dentro dela
# ============================================================

import sys
from PyInstaller.utils.hooks import collect_all, collect_data_files

# ── Coleta TODOS os arquivos do MediaPipe (modelos .tflite, etc.) ──
mediapipe_datas, mediapipe_binaries, mediapipe_hiddenimports = collect_all('mediapipe')

# ── Coleta dados do OpenCV ──
cv2_datas = collect_data_files('cv2')

a = Analysis(
    # Script principal
    scripts=['main_frontal.py'],

    pathex=[],

    # DLLs e binários extras (mediapipe já inclui os seus)
    binaries=mediapipe_binaries,

    # Arquivos de dados necessários (modelos de IA, etc.)
    datas=[
        *mediapipe_datas,
        *cv2_datas,
        # Inclui o .env.example como referência para o usuário
        ('.env.example', '.'),
    ],

    # Módulos que o PyInstaller não detecta automaticamente
    hiddenimports=[
        *mediapipe_hiddenimports,
        # Serial / USB
        'serial',
        'serial.tools',
        'serial.tools.list_ports',
        'serial.tools.list_ports_common',
        'serial.tools.list_ports_windows',
        # Rede
        'socket',
        # Dotenv
        'dotenv',
        'python_dotenv',
        # OpenCV backends
        'cv2',
        # Mediapipe internals (garantia extra)
        'mediapipe.python.solutions.pose',
        'mediapipe.python.solutions.hands',
        'mediapipe.python.solutions.drawing_utils',
    ],

    hookspath=[],
    hooksconfig={},
    runtime_hooks=[],

    # Sem exclusoes — mediapipe usa matplotlib/pyparsing/unittest internamente
    # Excluir qualquer modulo causa crashes em cascata
    excludes=[],

    noarchive=False,
    optimize=0,
)

pyz = PYZ(a.pure)

exe = EXE(
    pyz,
    a.scripts,
    [],
    exclude_binaries=True,    # Usa modo "pasta" (mais confiável que --onefile com mediapipe)
    name='BracoRobotico',
    debug=False,
    bootloader_ignore_signals=False,
    strip=False,
    upx=True,                 # Comprime o executável (requer UPX instalado, opcional)
    console=True,             # Mantém o console aberto para ver logs de debug
    disable_windowed_traceback=False,
    argv_emulation=False,
    target_arch=None,
    codesign_identity=None,
    entitlements_file=None,
    # icon='icon.ico',        # Descomente e adicione um ícone .ico se quiser
    icon='installer/icon.ico',  # Ícone do executável (gerado por installer/converter_icone.py)
)

coll = COLLECT(
    exe,
    a.binaries,
    a.datas,
    strip=False,
    upx=True,
    upx_exclude=[],
    name='BracoRobotico',     # Nome da pasta em dist/
)
