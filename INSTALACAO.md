# Instalacao — Braco Robotico 4DOF (Windows)

Este guia documenta o caminho que funcionou para gerar o executavel (.exe)
em PCs com Windows, incluindo computadores de escola/empresa com restricoes.

---

## Pre-requisitos

- Python **3.11** instalado
  - Download: https://www.python.org/downloads/release/python-3119/
  - Durante a instalacao marcar: **Add Python to PATH**

---

## Passo a Passo (Testado e Funcionando)

### 1. Copiar os arquivos do pendrive para o HD local

Abrir o **Prompt de Comando** (Win + R → `cmd` → Enter) e rodar:

```cmd
mkdir C:\BracoRobotico
xcopy E:\* C:\BracoRobotico\ /E /H /Y
```

> Trocar `E:` pela letra do pendrive (verificar no Explorador de Arquivos).

> **IMPORTANTE:** Nao rodar os arquivos direto do pendrive.
> O Windows de escola bloqueia execucao de scripts (.bat) em drives removiveis.

---

### 2. Entrar na pasta pelo CMD

```cmd
cd C:\BracoRobotico
```

---

### 3. Instalar as dependencias (offline, sem internet)

```cmd
pip install --no-index --find-links=pacotes_python opencv-python mediapipe numpy python-dotenv pyserial
```

> Usa os pacotes da pasta `pacotes_python/` que ja estao no pendrive.
> Nao precisa de internet nem passa pelo antivirus.

---

### 4. Instalar o PyInstaller

```cmd
pip install pyinstaller
```

---

### 5. Gerar o executavel

```cmd
pyinstaller braco_robotico.spec --noconfirm
```

> Este processo demora entre 3 e 10 minutos. Aguardar a mensagem de conclusao.

---

### 6. Configurar o IP do ESP8266

Editar o arquivo `.env` dentro da pasta gerada:

```
C:\BracoRobotico\dist\BracoRobotico\.env
```

Conteudo do arquivo:
```
ESP_IP=192.168.1.100
ESP_PORT=4210
```

> Substituir pelo IP real do seu NodeMCU (verificar no Serial Monitor do Arduino IDE).

---

### 7. Rodar o programa

Clicar duas vezes em:

```
C:\BracoRobotico\dist\BracoRobotico\BracoRobotico.exe
```

---

## Problemas Conhecidos

| Problema | Causa | Solucao |
|---|---|---|
| "Este aplicativo nao pode ser executado" | AppLocker bloqueando o pendrive | Copiar para `C:\BracoRobotico\` e rodar de la |
| .bat fecha instantaneamente | Encoding ou PATH errado | Rodar os comandos manualmente pelo CMD |
| `pip` bloqueado pelo antivirus | Antivirus corporativo | Usar `--no-index --find-links=pacotes_python` |
| NodeMCU nao conecta | Driver CH340 ausente | Instalar: https://www.wch-ic.com/downloads/CH341SER_EXE.html |
| Python nao reconhecido | PATH nao configurado | Reinstalar Python marcando "Add to PATH" |

---

## Conteudo do Pendrive

```
PENDRIVE/
├── instalar_OFFLINE.bat      (alternativa grafica, pode ser bloqueado)
├── gerar_exe_windows.bat     (alternativa com internet)
├── main_frontal.py           (programa principal)
├── braco_robotico.spec       (configuracao do PyInstaller)
├── requirements.txt          (lista de dependencias)
├── .env                      (configuracao do IP do ESP8266)
├── .env.example              (modelo do .env)
└── pacotes_python/           (28 pacotes .whl para instalacao offline)
```

---

## Observacoes

- O `.exe` gerado fica em `dist\BracoRobotico\` junto com suas dependencias.
- Para levar para outro PC, copiar a **pasta inteira** `dist\BracoRobotico\`.
- O `.env` com o IP do ESP8266 deve sempre estar na mesma pasta do `.exe`.
- Testado em: Windows 11, Python 3.11.9, PC de laboratorio escolar.
