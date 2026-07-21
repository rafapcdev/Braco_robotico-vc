# 💻 Como Rodar em Outro PC

---

## 🪟 Windows (Recomendado: Script Automático)

> O Docker **não funciona bem** no Windows para aplicações com câmera USB, porta serial e janela gráfica.
> O jeito mais simples e confiável é usar o script de instalação automática abaixo.

### Passo 1 — Instalar o Python

Baixe e instale o Python 3.10 ou superior:
👉 **https://www.python.org/downloads/**

> ⚠️ **IMPORTANTE:** Durante a instalação, marque a opção **"Add Python to PATH"**!

### Passo 2 — Baixar o projeto

Copie a pasta do projeto para o PC Windows (pendrive, Google Drive, GitHub, etc.)

### Passo 3 — Configurar o IP do ESP8266

Abra o arquivo `.env` e coloque o IP do seu NodeMCU:
```
ESP_IP=192.168.1.100    ← coloque o IP do seu ESP8266
ESP_PORT=4210
```
> Se não tiver o arquivo `.env`, copie o `.env.example` e renomeie.

### Passo 4 — Rodar o instalador

Clique duas vezes no arquivo:

```
📄 instalar_windows.bat
```

Ele vai:
- ✅ Criar o ambiente virtual Python
- ✅ Instalar OpenCV, MediaPipe, PySerial automaticamente
- ✅ Criar o atalho `rodar.bat`

### Passo 5 — Rodar o programa

Clique duas vezes em:
```
📄 rodar.bat
```

---

## 🐧 Linux (Docker)

No Linux, o Docker funciona perfeitamente. Veja o guia completo: [DOCKER_LINUX.md](DOCKER_LINUX.md)

---

## ❓ Problemas no Windows

### ❌ Webcam não abre
- Verifique se outra aplicação não está usando a câmera (Zoom, Teams, etc.)
- Tente trocar o índice da câmera no código (de `0` para `1` ou `2`)

### ❌ NodeMCU não conecta via USB
- Instale o driver **CH340**: https://www.wch-ic.com/downloads/CH341SER_EXE.html
- Verifique a porta COM no **Gerenciador de Dispositivos** do Windows

### ❌ Erro "python não é reconhecido"
- Reinstale o Python marcando **"Add Python to PATH"**
- Ou rode no PowerShell: `python --version` para verificar

### ❌ MediaPipe não instala
- Certifique-se de usar **Python 3.10 ou 3.11** (mediapipe não suporta 3.12+)

---

## 📁 Arquivos do projeto

| Arquivo | Função |
|---|---|
| `instalar_windows.bat` | Instalação automática no Windows |
| `rodar.bat` | Criado pelo instalador para rodar o programa |
| `requirements.txt` | Lista de dependências Python |
| `.env.example` | Modelo para criar o `.env` com o IP do ESP |
| `Dockerfile` + `docker-compose.yml` | Para rodar no Linux via Docker |
