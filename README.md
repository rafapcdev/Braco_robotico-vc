# 🦾 Braço Robótico 4DOF — Controle por Visão Computacional

> Projeto educacional para incubadora de robótica.
> Controle em tempo real de um braço de acrílico com 4 graus de liberdade usando **MediaPipe + UDP + ESP8266**.
> Possui dois modos de controle: **Visão Lateral** (`main.py`) e **Visão Frontal - Modo Marionete** (`main_frontal.py`), com filtros inteligentes otimizados para precisão extrema (ideal para manipular objetos).

---

## 🚀 Passo a Passo — Do Zero ao Funcionando

### PARTE 1 — Firmware no ESP8266

#### Passo 1 — Instalar o Arduino IDE e o core ESP8266

1. Baixe e instale o [Arduino IDE](https://www.arduino.cc/en/software)
2. Abra o Arduino IDE → `Arquivo → Preferências`
3. No campo **"URLs adicionais para Gerenciador de Placas"**, cole:
   ```
   http://arduino.esp8266.com/stable/package_esp8266com_index.json
   ```
4. Vá em `Ferramentas → Placa → Gerenciador de Placas`
5. Pesquise **"esp8266"** e instale o pacote **"ESP8266 by ESP8266 Community"**

#### Passo 2 — Configurar as credenciais Wi-Fi

Edite o arquivo `firmware/secrets.h`:
```cpp
const char* SSID     = "nome_da_sua_rede";
const char* PASSWORD = "senha_da_rede";
```

#### Passo 3 — Gravar o firmware

1. Conecte o NodeMCU Lolin ao computador via cabo USB
2. No Arduino IDE, selecione:
   - **Placa:** `NodeMCU 1.0 (ESP-12E Module)`
   - **Porta:** a porta COM/USB do NodeMCU (ex: `/dev/ttyUSB0` no Linux)
3. Abra `firmware/firmware.ino`
4. Clique em **Carregar** (→)
5. Aguarde a mensagem `Done uploading`

#### Passo 4 — Descobrir o IP do NodeMCU

1. No Arduino IDE, abra `Ferramentas → Monitor Serial`
2. Configure a velocidade para **115200 baud**
3. Pressione o botão **RESET** do NodeMCU
4. Aguarde a mensagem e **anote o IP** exibido:
   ```
   [WiFi] IP do ESP8266: 192.168.1.XXX
   ```

---

### PARTE 2 — Host de Visão (Python)

#### Passo 5 — Criar o ambiente virtual (venv)

> ⚠️ No Ubuntu/Debian, o pip direto retorna erro de "externally managed environment".
> A solução correta é usar um **ambiente virtual**.

Abra o terminal na pasta do projeto:
```bash
# Criar o ambiente virtual
python3 -m venv .venv

# Ativar o ambiente virtual
source .venv/bin/activate   # Linux / macOS
# .venv\Scripts\activate    # Windows

# O terminal agora mostra (.venv) no início da linha
```

#### Passo 6 — Instalar as dependências

Com o venv ativado:
```bash
pip install -r requirements.txt
```

Aguarde o download. Ao final, você verá `Successfully installed`.

#### Passo 7 — Configurar o IP do ESP8266

Edite o arquivo `.env` com o IP anotado no Passo 4:
```ini
ESP_IP=192.168.1.XXX
ESP_PORT=4210
```

#### Passo 8 — Testar sem o ESP8266 (apenas câmera)

Antes de ligar o braço, valide se o MediaPipe está funcionando:
```bash
python main.py
```

✅ **O que deve acontecer:**
- Uma janela abre com a imagem da webcam
- Ao colocar o braço na câmera, um esqueleto verde aparece sobre ele
- Os 4 valores de ângulo aparecem no canto superior esquerdo da tela
- Nenhum erro no terminal (avisos do MediaPipe são normais)

❌ **Se a webcam não abrir:** verifique o índice em `main.py`:
```python
webcam = cv2.VideoCapture(0)  # tente 1 ou 2 se não abrir
```

#### Passo 9 — Testar o envio UDP

Com o NodeMCU ligado e conectado à mesma rede Wi-Fi, abra o **Monitor Serial** do Arduino IDE e execute o Python novamente:
```bash
python main.py
```

✅ **O que deve aparecer no Monitor Serial do ESP8266:**
```
[OK] Base= 90 | Ombro= 45 | Cotovelo=120 | Garra= 60
[OK] Base= 91 | Ombro= 46 | Cotovelo=119 | Garra= 62
...
```

Se os valores apareceram: **comunicação UDP funcionando!** ✅

#### Passo 10 — Testar os servos

Conecte os 4 servos nos pinos corretos (veja tabela de pinagem abaixo) e alimente com **fonte externa 5V/2A**.

Mova o braço na frente da câmera devagar:
- **Elevar o braço** → servo do Ombro se move
- **Dobrar o cotovelo** → servo do Cotovelo se move
- **Girar o pulso** → servo da Base gira
- **Abrir/fechar a mão** → servo da Garra abre/fecha

---

### Resumo dos Comandos

```bash
# 1. Ativar venv (sempre que for usar)
source .venv/bin/activate

# 2. Rodar o sistema
python main.py

# 3. Encerrar: pressione 'q' na janela do vídeo

# 4. Sair do venv ao terminar
deactivate
```

---


## 📁 Estrutura do Projeto

```
braco-robotico/
├── main.py            # Script Python — tudo em um único arquivo
├── requirements.txt   # Dependências Python
├── .env               # IP do ESP8266 (não sobe para o git)
├── .env.example       # Modelo do .env
├── .gitignore
└── firmware/
    ├── firmware.ino   # Código do ESP8266 (Arduino IDE)
    └── secrets.h      # Credenciais Wi-Fi (não sobe para o git)
```

---

## ⚙️ Como Configurar

### 1 — Credenciais Wi-Fi (Firmware)

Edite `firmware/secrets.h`:
```cpp
const char* SSID     = "nome_da_sua_rede";
const char* PASSWORD = "senha_da_rede";
```

### 2 — IP do ESP8266 (Python)

Após gravar o firmware, abra o **Serial Monitor** (115200 baud) e anote o IP exibido.
Edite o arquivo `.env`:
```ini
ESP_IP=192.168.1.100   # <- coloque o IP do seu NodeMCU aqui
ESP_PORT=4210
```

### 3 — Instalar dependências Python

```bash
pip install -r requirements.txt
```

### 4 — Rodar

```bash
python main.py
```

> Pressione **`q`** na janela do vídeo para encerrar.

---

## 🏗️ Arquitetura do Sistema

```
┌──────────────────────────────────────┐            ┌─────────────────────────────┐
│         NOTEBOOK (Python)            │  UDP Wi-Fi │       ESP8266 NodeMCU       │
│                                      │ ─────────► │                             │
│  Webcam → MediaPipe → Ângulos        │  porta 4210│  Parse CSV → Servo.write()  │
│          → Filtro → UDP send         │            │  × 4 servos                 │
└──────────────────────────────────────┘            └─────────────────────────────┘
```

**Por que UDP?**
Protocolo sem confirmação de entrega (*fire-and-forget*). Muito mais rápido que TCP para envios contínuos — um pacote perdido não trava o sistema, pois o próximo frame chega em milissegundos.

---

## 🔄 Fluxograma — Script Python (`main.py`)

```mermaid
flowchart TD
    A([▶ Início]) --> B[Carrega .env\nESP_IP e ESP_PORT]
    B --> C[Inicializa MediaPipe\nPose + Hands]
    C --> D[Abre Webcam]
    D --> E{Frame\ncapturado?}
    E -- Não --> Z([❌ Encerra])
    E -- Sim --> F["cv2.flip — efeito espelho"]
    F --> G[BGR → RGB]
    G --> H[MediaPipe processa\nPose + Hands]

    H --> I{Corpo\ndetectado?}
    I -- Sim --> J[angulo_elevacao\nombro → cotovelo]
    J --> K[angulo_elevacao\ncotovelo → pulso]
    K --> L[suavizar\nmedia movel x2]
    I -- Não --> L2[ombro = cotovelo = 90°]

    H --> M{Mão\ndetectada?}
    M -- Sim --> N[angulo_base\nL5 e L17 - torção do pulso]
    N --> O[angulo_garra\nL4 e L8 - distância euclidiana]
    O --> P[suavizar\nmedia movel x2]
    M -- Não --> P2[base = garra = 90°]

    L --> Q
    L2 --> Q
    P --> Q
    P2 --> Q

    Q[Monta payload CSV\nbase,ombro,cotovelo,garra] --> R[udp.sendto\nESP_IP:ESP_PORT]
    R --> S[Desenha esqueleto\ne HUD no frame]
    S --> T[cv2.imshow]
    T --> U{Tecla q?}
    U -- Não --> E
    U -- Sim --> V[Libera recursos\nwebcam · udp · mediapipe]
    V --> W([⏹ Fim])
```

---

## 🔄 Fluxograma — Firmware ESP8266 (`firmware.ino`)

```mermaid
flowchart TD
    A([⚡ Liga]) --> B[setup\nSerial 115200]
    B --> C[conectarWiFi\nSSID e PASSWORD de secrets.h]
    C --> D{Conectado?}
    D -- Aguardando --> D
    D -- Sim --> E[Exibe IP no Serial Monitor]
    E --> F[udp.begin porta 4210]
    F --> G[Servos → posição 90°]
    G --> H([🔁 loop])

    H --> I[udp.parsePacket]
    I --> J{Pacote\ndisponível?}
    J -- Não --> H
    J -- Sim --> K[udp.read → buffer]
    K --> L[parsearPayload\nString.indexOf + toInt]
    L --> M{Parse\nok?}
    M -- Não --> N[Serial WARN] --> H
    M -- Sim --> O[constrain × 4\n0 a 180 - segurança mecânica]
    O --> P[servo.write × 4\nBase Ombro Cotovelo Garra]
    P --> Q[Serial log] --> H
```

---

## 🧮 Matemática dos Ângulos (Visão Frontal)

O arquivo `main_frontal.py` utiliza a lógica **Estilo Marionete** para contornar as limitações e ruídos da profundidade 3D em webcams comuns, garantindo estabilidade máxima.

### Ombro e Cotovelo — `angulos_marionete(ombro, pulso, regua_ombros)`

Ignoramos a profundidade (Z) e o cotovelo humano, mapeando apenas a **posição 2D da MÃO (Pulso)** em relação ao ombro:

1. **Escala Segura:** Usamos a **distância entre os ombros** (largura) do usuário como régua geométrica, pois o quadril e as pernas geralmente ficam escondidos sob a mesa.
2. **Ombro do Robô (Altura da Mão):** A diferença Y entre o pulso e o ombro controla o braço inteiro.
   - Mão para cima = Robô levanta o braço.
   - Mão para baixo = Robô abaixa o braço.
3. **Cotovelo do Robô (Distância da Mão):** A distância em pixels (Pitágoras) entre o pulso e o ombro controla a dobra.
   - Mão longe do ombro (esticada) = Cotovelo reto.
   - Mão perto do ombro/peito (encolhida) = Cotovelo dobrado.

---

### Base (rotação horizontal) — Eixo X da Mão

Em vez de torcer o pulso (o que era instável), a base do robô acompanha a posição lateral da sua mão na tela:
- Mão na esquerda da tela = Base gira para a esquerda.
- Mão na direita da tela = Base gira para a direita.

---

### Garra — Distância Euclidiana dos Dedos

Mapeia a distância entre **polegar (L4)** e **indicador (L8)** ao ângulo de abertura.
Calibre `GARRA_ABERTA_PX` e `GARRA_FECHADA_PX` diretamente no código medindo a distância em pixels na sua câmera.

---

### Suavização Inteligente — Filtro EMA Dinâmico

Substituímos a Média Móvel Simples por um **Filtro Exponencial (EMA) com Acelerador e Freio**.
Ele calcula em tempo real a velocidade do movimento da sua mão:
- **Ruídos e Tremores (< 5 graus):** O filtro aciona um **Freio Forte** (Alfa minúsculo), esmagando o ruído. O robô fica petrificado no ar, perfeito para alinhar a garra e pegar objetos na mesa.
- **Movimento Intencional (> 25 graus):** O filtro aciona o **Acelerador**, soltando o braço para acompanhar a sua mão instantaneamente, sem o clássico "lag" da média móvel.

---

## 🔌 Pinagem dos Servos — NodeMCU Lolin

| Pino MCU | GPIO | Servo | Função |
|:---:|:---:|---|---|
| D1 | 5 | Base | Rotação do eixo (faz a garra girar) |
| D2 | 4 | Lado Direito | Ombro |
| D5 | 14 | Lado Esquerdo | Cotovelo |
| D6 | 12 | Garra | Abre e fecha |

> ⚠️ **Alimente os servos com fonte externa 5V / 2A.**
> Nunca use o pino 3.3V do NodeMCU para os servos — risco de queimar o chip.


---

## 📡 Protocolo UDP

| Campo | Valor |
|---|---|
| Porta | `4210` |
| Formato | String ASCII `"base,ombro,cotovelo,garra\n"` |
| Exemplo | `"90,45,135,60\n"` |
| Frequência | ~30 pacotes/s (limitado pelo FPS da webcam) |

---

## 🔒 Segurança das Credenciais

| Arquivo | O que guarda | No git? |
|---|---|---|
| `.env` | IP e porta do ESP8266 | ❌ Não (gitignore) |
| `firmware/secrets.h` | SSID e senha do Wi-Fi | ❌ Não (gitignore) |
| `.env.example` | Modelo vazio do `.env` | ✅ Sim |

---

## 🛠️ Firmware — Arduino IDE

1. Adicione o core ESP8266:
   `Arquivo → Preferências → URLs adicionais:`
   ```
   http://arduino.esp8266.com/stable/package_esp8266com_index.json
   ```
2. Selecione a placa: **NodeMCU 1.0 (ESP-12E Module)**
3. Edite `firmware/secrets.h` com SSID e senha
4. Grave o firmware
5. Abra o **Serial Monitor (115200 baud)** → anote o IP → cole no `.env`
