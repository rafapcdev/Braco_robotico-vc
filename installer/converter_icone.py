"""
converter_icone.py — Converte icon.png para icon.ico (formato Windows)

Uso:
    python converter_icone.py

Gera o arquivo icon.ico na mesma pasta com os tamanhos padrão do Windows:
  16x16, 24x24, 32x32, 48x48, 64x64, 128x128, 256x256

Requer Pillow:
    pip install pillow
"""

import sys
import os
from pathlib import Path

def converter():
    pasta = Path(__file__).parent

    # Procura pelo arquivo PNG de origem
    candidatos = ["icon.png", "icon.jpg", "icon.jpeg"]
    arquivo_origem = None
    for nome in candidatos:
        caminho = pasta / nome
        if caminho.exists():
            arquivo_origem = caminho
            break

    if arquivo_origem is None:
        print("[ERRO] Nenhum arquivo de imagem encontrado!")
        print(f"  Coloque o arquivo icon.png na pasta: {pasta}")
        sys.exit(1)

    print(f"[OK] Imagem de origem: {arquivo_origem.name}")

    try:
        from PIL import Image
    except ImportError:
        print("[ERRO] Pillow nao esta instalado!")
        print("  Execute: pip install pillow")
        sys.exit(1)

    # Tamanhos padrão que o Windows usa para ícones
    tamanhos = [(16, 16), (24, 24), (32, 32), (48, 48),
                (64, 64), (128, 128), (256, 256)]

    img = Image.open(arquivo_origem).convert("RGBA")

    caminho_saida = pasta / "icon.ico"
    img.save(
        caminho_saida,
        format="ICO",
        sizes=tamanhos
    )

    print(f"[OK] Icone gerado: {caminho_saida}")
    print(f"     Tamanhos incluídos: {[f'{w}x{h}' for w, h in tamanhos]}")
    print()
    print("Pronto! Agora execute criar_instalador.bat")


if __name__ == "__main__":
    converter()
