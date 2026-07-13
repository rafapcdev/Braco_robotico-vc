# 🤖 Teleoperação por Visão Computacional — O "Modo Sombra" (Shadow Mode)
### *Arquitetura Técnica, Cinemática e Engenharia de Controle do Braço Robótico 4DOF*

---

## 🎬 1. O Conceito: A "Função Sombra" de *Gigantes de Aço* (*Real Steel*)

No filme **Gigantes de Aço** (*Real Steel*, 2011), o robô lutador **Atom** possui uma funcionalidade singular chamada **Função Sombra (*Shadow Function*)**. Diferente dos outros robôs controlados por joysticks ou comandos digitais complexos, Atom possui sensores ópticos que rastreiam os movimentos corporais de **Max Kenton** fora do ringue e os replicam em tempo real com precisão cinemática.

Nosso projeto implementa exatamente esse paradigma de **Teleoperação por Rastreamento Esquelético em Tempo Real (Modo Sombra)** aplicado a um manipulador robótico de **4 Graus de Liberdade (4-DOF)**:

```
  [ OPERADOR HUMANO ]                      [ VISÃO COMPUTACIONAL - PYTHON ]
  Movimenta braço/mão   ─── Webcam ───►  MediaPipe Pose & Hands (Rastreamento 3D)
  de frente à câmera                     Cálculo Cinemático + Filtro EMA Adaptativo
                                                         │
                                    Pacote CSV ASCII     │  Serial USB (115200 baud)
                                 "base,ombro,cotovelo,garra\n"  ou UDP Socket (Wi-Fi)
                                                         ▼
  [ ATUAÇÃO MECÂNICA ]                     [ EMBARCADO - ESP8266 NodeMCU ]
  Servos SG90/MG90      ◄── PWM 50Hz ──  Dual-Listener (USB/UDP) + Parser CSV
  (0° a 180°)           (500µs-2500µs)   Trava de Segurança Mecânica (constrain)
```

O sistema é dividido em duas camadas de engenharia:
1. **Camada de Percepção e Controle (`main_frontal.py`)**: Processamento de imagem, extração de landmarks biométricos, normalização espacial invariante à profundidade (Z-Depth) e filtragem adaptativa de sinais.
2. **Camada de Acionamento Embarcado (`firmware.ino`)**: Recepção de pacotes de controle em tempo real (USB/UDP), decodificação de telemetria e geração de sinais PWM calibrados.

---

## 🐍 2. Análise Técnica do Pipeline em Python (`main_frontal.py`)

O script `main_frontal.py` atua como o controlador central de teleoperação. Abaixo estão detalhados os subsistemas que compõem o pipeline processado a cada frame:

### 2.1. Aquisição de Vídeo e Inversão Espacial (Espelhamento)
```python
ok, frame = webcam.read()
frame = cv2.flip(frame, 1)
```
* **Inversão de Eixo (`cv2.flip`)**: Ao processar a câmera frontal, a imagem é espelhada horizontalmente. Isso é fundamental para a **ergonomia cognitiva** do operador: mover o braço direito físico faz com que o avatar do esqueleto na tela se mova no mesmo lado visual, eliminando a dissonância sensório-motora durante o controle teleoperado.

---

### 2.2. Invariância à Profundidade (Z-Depth Normalization) via Biometria
Um dos maiores desafios em visão computacional monocromática (webcam 2D comum) é que o tamanho aparente dos membros varia conforme a pessoa se aproxima ou se afasta da câmera.

Para resolver isso sem sensores de profundidade infravermelhos, o código utiliza a **Largura Biacromial** (distância entre os ombros esquerdo e direito detectados pelo `MediaPipe Pose`) como **Fator de Escala Espacial (`regua_ombros`)**:
```python
largura_ombros = abs(lms[PL.LEFT_SHOULDER].x - lms[PL.RIGHT_SHOULDER].x)
```
Qualquer distância linear medida entre articulações é dividida por `largura_ombros`. Dessa forma, se o operador der dois passos para trás, a projeção em pixels diminui proporcionalmente, mas a **razão geométrica normalizada permanece constante**.

---

### 2.3. Modelagem Cinemática dos 4 Graus de Liberdade (4-DOF)

#### A. Articulação do Ombro (`angulo_ombro`)
* **Métrica**: Proporção vertical relativa entre a coordenada Y do pulso direito e do ombro direito:
  $$\text{ratio\_y} = \frac{Y_{\text{pulso}} - Y_{\text{ombro}}}{\text{regua\_ombros}}$$
* **Mapeamento**:
  * $\text{ratio\_y} = -1.0$ (mão elevada acima da cabeça) $\rightarrow \mathbf{0^\circ}$
  * $\text{ratio\_y} = 0.0$ (mão na horizontal) $\rightarrow \mathbf{90^\circ}$
  * $\text{ratio\_y} = +1.0$ (mão abaixada junto ao tronco) $\rightarrow \mathbf{180^\circ}$

#### B. Articulação do Cotovelo (`angulo_cotovelo`)
* **Métrica**: Distância Euclidiana 2D entre o ombro e o pulso, corrigida pelo *Aspect Ratio* da tela (para compensar distorções em monitores 16:9):
  $$\text{dist}_{2D} = \frac{\sqrt{(\Delta X \cdot \text{aspect\_ratio})^2 + \Delta Y^2}}{\text{regua\_ombros}}$$
* **Mapeamento**:
  * Braço totalmente retraído/flexionado ($\text{proporção} \approx 0.0$) $\rightarrow \mathbf{40^\circ}$
  * Braço totalmente estendido ($\text{proporção} \approx 1.0$) $\rightarrow \mathbf{180^\circ}$

#### C. Intertravamento Cinemático de Segurança (Anti-Colisão)
```python
if angulo_ombro <= 60:
    angulo_cotovelo = min(angulo_cotovelo, 120)
```

* **Proteção Mecânica**: Em estruturas físicas de acrílico ou impressão 3D, ângulos simultâneos de ombro baixo ($\le 60^\circ$) e cotovelo hiperestendido ($> 120^\circ$) causam colisão estrutural contra a base ou chassi do robô. O intertravamento limita dinamicamente o cotovelo para evitar travamento mecânico e sobrecarga de corrente elétrica nos motores.

#### D. Rotação da Base (`angulo_base`)
* **Métrica**: Posição horizontal ($X$) da mão na tela com aplicação de **Zona Morta / Conforto (`Deadzone` de 0.2 a 0.8)**:
  ```python
  x_ajustado = (pulso_x - 0.2) / (0.8 - 0.2)
  ```
* **Benefício**: Evita hipersensibilidade de guinada (*yaw*). O operador pode fazer pequenos ajustes na postura central sem acionar rotações indesejadas no eixo da base.

#### E. Atuação da Garra (`angulo_garra`)
* **Métrica**: Proporção anatômica intrínseca da mão (`MediaPipe Hands`). A distância entre o **Polegar (Landmark 4)** e o **Indicador (Landmark 8)** é normalizada pelo comprimento da palma da mão (distância do pulso à base do dedo médio):
  $$\text{razão} = \frac{\text{dist}(\text{Polegar}, \text{Indicador})}{\text{dist}(\text{Pulso}, \text{BaseDedoMédio})}$$
* **Mapeamento**: Pinça fechada ($\rightarrow 120^\circ$), mão aberta ($\rightarrow 0^\circ$).

---

### 2.4. Engenharia de Controle: Filtro EMA Adaptativo (Aceleração vs. Freio)
Em sistemas de teleoperação visual, ruídos de quantização de pixels e microtremores da mão humana causam vibração (*jitter*) nos servomotores. Um filtro de média simples introduziria latência (*lag*) inaceitável.

O arquivo implementa um **Filtro de Média Móvel Exponencial (EMA - *Exponential Moving Average*) Adaptativo**:
$$y_t = \alpha \cdot x_t + (1 - \alpha) \cdot y_{t-1}$$

O coeficiente de suavização $\alpha$ varia dinamicamente conforme a velocidade angular instantânea ($\Delta = |x_t - y_{t-1}|$):

| Regime de Operação | Variação Angular ($\Delta$) | Coeficiente ($\alpha$) | Comportamento Físico no Robô |
| :--- | :--- | :--- | :--- |
| **Freio de Precisão** | $\Delta < 5^\circ$ | `0.02` (Agressivo) | Esmaga ruídos visuais. O robô permanece imóvel e estável em repouso. |
| **Transição Suave** | $5^\circ \le \Delta \le 25^\circ$ | `0.02` a `0.15` | Suavização proporcional ao movimento. |
| **Aceleração Rápida** | $\Delta > 25^\circ$ | `0.15` (Ágil) | Acompanha golpes rápidos do operador instantaneamente sem latência perceptível. |

---

### 2.5. Transporte de Telemetria Híbrido (USB Serial + Fallback UDP)
* O protocolo de comando utiliza pacotes ASCII terminados em quebra de linha (`\n`):
  ```
  "90,45,120,60\n"
  ```
* **Autodetecção**: O script varre as portas seriais do host Linux/Windows (`serial.tools.list_ports`). Se um dispositivo USB/ACM (o NodeMCU) estiver conectado, a comunicação ocorre via **Serial UART a 115200 baud** (latência sub-milissegundo).
* **Failover UDP**: Caso o cabo não esteja conectado, o sistema automaticamente encapsula a string em datagramas **UDP Wi-Fi** para o IP configurado (`192.168.1.100:4210`).

---

## ⚡ 3. Análise Técnica do Firmware Embarcado (`firmware.ino`)

O firmware rodando no microcontrolador **ESP8266 (NodeMCU Lolin)** é o executor de tempo real responsável por traduzir pacotes de rede/serial em sinais elétricos PWM para os atuadores.

### 3.1. Arquitetura de Hardware e Mapeamento de GPIOs
A pinagem foi otimizada para evitar conflitos de boot do ESP8266 (evitando pinos de *strapping* críticos):

| Atuador | Pino NodeMCU | GPIO ESP8266 | Faixa de Operação |
| :--- | :--- | :--- | :--- |
| **Servo Base** | `D1` | GPIO 5 | $0^\circ$ a $180^\circ$ |
| **Servo Ombro** | `D2` | GPIO 4 | $0^\circ$ a $180^\circ$ (Protegido $\ge 60^\circ$) |
| **Servo Cotovelo** | `D5` | GPIO 14 | $0^\circ$ a $180^\circ$ |
| **Servo Garra** | `D6` | GPIO 12 | $0^\circ$ a $120^\circ$ |

> [!IMPORTANT]
> **Isolamento de Alimentação**: Motores servo em movimento geram picos transientes de corrente (>1.5A) e ruído indutivo (*back-EMF*). Os servos devem ser alimentados por uma fonte externa **5V / 2A independente**, interligando apenas os pinos de **Sinal PWM** e o **GND comum** ao NodeMCU.

---

### 3.2. Calibração e Expansão de Largura de Pulso PWM
Por padrão, a biblioteca `Servo.h` do Arduino emite pulsos de largura entre **544µs e 2400µs**. Em muitos servomotores comerciais (como TowerPro SG90 ou MG90S), essa faixa padrão não atinge a excursão mecânica completa de $180^\circ$.

No `setup()`, o firmware força a expansão dos limites de temporização de pulso:
```cpp
servoBase.attach(PINO_BASE, 500, 2500);
servoOmbro.attach(PINO_OMBRO, 500, 2500);
servoCotovelo.attach(PINO_COTOVELO, 500, 2500);
servoGarra.attach(PINO_GARRA, 500, 2500);
```
* **Pulso de 500µs**: Corresponde exatamente ao ângulo mecânico de $0^\circ$.
* **Pulso de 1500µs**: Posição neutra central ($90^\circ$).
* **Pulso de 2500µs**: Corresponde ao ângulo mecânico máximo de $180^\circ$.

---

### 3.3. Dual-Listener Assíncrono (Redundância USB/Wi-Fi)
A rotina principal `loop()` executa uma estratégia de **escuta redundante sem bloqueio**:
1. **Prioridade Serial (`Serial.available() > 0`)**: Verifica o buffer de recepção da UART física. Se houver dados via cabo USB, lê até o delimitador `\n`.
2. **Fallback Wi-Fi (`udp.parsePacket()`)**: Se nenhum comando serial foi processado no ciclo atual, interroga o *stack* de rede do ESP8266 por datagramas UDP na porta `4210`.

---

### 3.4. Decodificação de Telemetria e Trava de Segurança (`constrain`)
A função `parsearPayload()` realiza a tokenização da string CSV e impõe uma **camada de segurança de atuação** antes da escrita nos registradores PWM:

```cpp
bool parsearPayload(const char *rawBuffer, int &base, int &ombro, int &cotovelo, int &garra) {
  // ... extração via .indexOf(',') e .substring() ...
  base     = constrain(valBase,     SERVO_MIN, SERVO_MAX);
  ombro    = constrain(valOmbro,    SERVO_MIN, SERVO_MAX);
  cotovelo = constrain(valCotovelo, SERVO_MIN, SERVO_MAX);
  garra    = constrain(valGarra,    SERVO_MIN, SERVO_MAX);
}
```

* **Função `constrain(x, a, b)`**: Garante matematicamente que $a \le x \le b$. Mesmo que um pacote UDP chegue corrompido ou com valores fora de faixa devido a ruído de rede, os servomotores recebem estritamente ângulos seguros entre **0 e 180**, impedindo o travamento mecânico das engrenagens.

---

## 🚀 4. Resumo do Fluxo de Execução

1. O operador realiza um movimento em frente à câmera.
2. O **MediaPipe** extrai as coordenadas tridimensionais (X, Y, Z) dos landmarks corporais em menos de 15 milissegundos.
3. O script calcula a **cinemática normalizada pela largura dos ombros** e passa os ângulos brutos pelo **Filtro EMA Adaptativo**.
4. O pacote formatado `"base,ombro,cotovelo,garra\n"` é transmitido em tempo real.
5. O microcontrolador **ESP8266** decodifica o payload, aplica a verificação de segurança mecânica e atualiza os temporizadores de hardware PWM em **50 Hz**, acionando os 4 eixos simultaneamente em perfeita sincronia com o operador — exatamente como o **Modo Sombra de Atom** no ringue!
