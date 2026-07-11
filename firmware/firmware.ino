/*
 * ================================================================
 *  FIRMWARE — Braço Robótico 4DOF | NodeMCU Lolin (ESP8266)
 * ================================================================
 *
 * FLUXO DE DADOS:
 *   [Wi-Fi DHCP] ──► [UDP Listener :4210]
 *               ──► [Parse CSV: strtok / String.toInt()]
 *               ──► [constrain() — segurança mecânica]
 *               ──► [Servo.write() × 4]
 *
 * PAYLOAD ESPERADO (ASCII, terminado em '\n'):
 *   "base,ombro,cotovelo,garra\n"
 *   Exemplo: "90,45,120,60\n"
 *
 * PINAGEM — NodeMCU Lolin:
 *   ┌─────────────┬────────────┬───────┐
 *   │  Servo      │  Pino MCU  │  GPIO │
 *   ├─────────────┼────────────┼───────┤
 *   │  Base       │  D1        │  5    │
 *   │  Ombro      │  D2        │  4    │
 *   │  Cotovelo   │  D3        │  0    │
 *   │  Garra      │  D4        │  2    │
 *   └─────────────┴────────────┴───────┘
 *
 * IMPORTANTE: Alimente os servos com fonte externa 5V/2A.
 *             Nunca use o pino 3.3V do NodeMCU para os servos.
 *
 * BIBLIOTECAS (inclusas no core ESP8266 para Arduino IDE):
 *   ESP8266WiFi, WiFiUdp, Servo
 * ================================================================
 */

#include "secrets.h" // Credenciais Wi-Fi — edite firmware/secrets.h
#include <ESP8266WiFi.h>
#include <Servo.h>
#include <WiFiUdp.h>

// ─────────────────────────────────────────────────────────────
//  CONFIGURAÇÃO UDP
// ─────────────────────────────────────────────────────────────
const uint16_t PORTA_UDP = 4210;

// ─────────────────────────────────────────────────────────────
//  SEGURANÇA MECÂNICA
//  Estes limites são aplicados via constrain() antes de qualquer
//  Servo.write() para evitar que valores fora do intervalo
//  físico travem ou quebrem as engrenagens de acrílico.
// ─────────────────────────────────────────────────────────────
const int SERVO_MIN = 0;
const int SERVO_MAX = 180;

// ─────────────────────────────────────────────────────────────
//  PINAGEM DOS SERVOS — Mapeamento físico do braço
//
//  Pino MCU | GPIO | Servo         | Função
//  ─────────┼──────┼───────────────┼──────────────────────────
//  D1       |  5   | Base          | Rotação do eixo (yaw)
//  D2       |  4   | Lado Direito  | Ombro
//  D5       | 14   | Lado Esquerdo | Cotovelo
//  D6       | 12   | Garra         | Abre / Fecha
// ─────────────────────────────────────────────────────────────
const int PINO_BASE     = 5;    // D1 — Base (rotação do eixo)
const int PINO_OMBRO    = 4;    // D2 — Lado direito (ombro)
const int PINO_COTOVELO = 14;   // D5 — Lado esquerdo (cotovelo)
const int PINO_GARRA    = 12;   // D6 — Garra (abre/fecha)


// ─────────────────────────────────────────────────────────────
//  OBJETOS GLOBAIS
// ─────────────────────────────────────────────────────────────
WiFiUDP udp;

Servo servoBase;
Servo servoOmbro;
Servo servoCotovelo;
Servo servoGarra;

// Buffer para o conteúdo do pacote UDP recebido
// Tamanho: "180,180,180,180\n" = 16 chars → 64 bytes com folga
char bufferPacote[64];

// ════════════════════════════════════════════════════════════
//  FUNÇÃO: conectarWiFi()
//  Inicializa a conexão STA (Station) e bloqueia até obter IP.
//  Pisca LED_BUILTIN durante a tentativa para feedback visual.
// ════════════════════════════════════════════════════════════
void conectarWiFi() {
  WiFi.mode(WIFI_STA);
  WiFi.begin(SSID, PASSWORD);

  Serial.print("[WiFi] Conectando a '");
  Serial.print(SSID);
  Serial.print("'");

  while (WiFi.status() != WL_CONNECTED) {
    delay(350);
    Serial.print(".");
    // Inverte o estado do LED para indicar tentativa
    digitalWrite(LED_BUILTIN, !digitalRead(LED_BUILTIN));
  }

  // LED apagado = conectado com sucesso (lógica invertida no NodeMCU)
  digitalWrite(LED_BUILTIN, HIGH);

  Serial.println("\n[WiFi] Conectado!");
  Serial.print("[WiFi] IP do ESP8266: ");
  Serial.println(WiFi.localIP());
  Serial.println("[WiFi] Use esse IP no main.py (ESP8266_IP).");
}

// ════════════════════════════════════════════════════════════
//  FUNÇÃO: parsearPayload()
//  Interpreta a string CSV recebida via UDP e extrai os 4
//  ângulos para as variáveis de saída (passadas por referência).
//
//  PARSE PASSO A PASSO (usando classe String do Arduino):
//    Payload de entrada: "90,45,120,60\n"
//
//    1. Encontra a posição da primeira vírgula com indexOf(',')
//    2. Extrai a substring antes dela com substring(0, pos)
//    3. Converte para inteiro com .toInt()
//    4. Trunca a string original para avançar ao próximo token
//    5. Repete para os demais valores
//
//  POR QUE String e não strtok?
//    A classe String é mais legível para fins didáticos.
//    strtok() seria igualmente válido (modifica o buffer original
//    com '\0' como separador, iterando com ponteiro nulo).
//
//  SEGURANÇA:
//    constrain(valor, SERVO_MIN, SERVO_MAX) garante que
//    mesmo um payload corrompido não envie valores perigosos.
//
//  Retorno: true se os 4 tokens foram extraídos, false caso contrário.
// ════════════════════════════════════════════════════════════
bool parsearPayload(const char *rawBuffer, int &base, int &ombro, int &cotovelo,
                    int &garra) {

  String payload = String(rawBuffer);
  payload.trim(); // remove '\n', '\r', espaços extras

  // Extrai e valida cada token separado por vírgula
  int pos;

  // ── Token 1: Base ───────────────────────────────────────
  pos = payload.indexOf(',');
  if (pos == -1)
    return false;
  base = constrain(payload.substring(0, pos).toInt(), SERVO_MIN, SERVO_MAX);
  payload = payload.substring(pos + 1);

  // ── Token 2: Ombro ──────────────────────────────────────
  pos = payload.indexOf(',');
  if (pos == -1)
    return false;
  ombro = constrain(payload.substring(0, pos).toInt(), SERVO_MIN, SERVO_MAX);
  payload = payload.substring(pos + 1);

  // ── Token 3: Cotovelo ───────────────────────────────────
  pos = payload.indexOf(',');
  if (pos == -1)
    return false;
  cotovelo = constrain(payload.substring(0, pos).toInt(), SERVO_MIN, SERVO_MAX);
  payload = payload.substring(pos + 1);

  // ── Token 4: Garra (último token, sem vírgula) ──────────
  if (payload.length() == 0)
    return false;
  garra = constrain(payload.toInt(), SERVO_MIN, SERVO_MAX);

  return true;
}

// ════════════════════════════════════════════════════════════
//  SETUP — Executado uma única vez ao ligar o ESP8266
// ════════════════════════════════════════════════════════════
void setup() {
  Serial.begin(115200);
  Serial.println("\n[BOOT] Braco Robotico 4DOF — ESP8266 NodeMCU Lolin");

  pinMode(LED_BUILTIN, OUTPUT);
  digitalWrite(LED_BUILTIN, LOW); // LED aceso durante boot

  // 1. Conecta ao Wi-Fi
  conectarWiFi();

  // 2. Inicia servidor UDP na porta definida
  udp.begin(PORTA_UDP);
  Serial.print("[UDP] Listener ativo na porta ");
  Serial.println(PORTA_UDP);

  // 3. Inicializa e centraliza todos os servos (posição neutra 90°)
  servoBase.attach(PINO_BASE);
  servoOmbro.attach(PINO_OMBRO);
  servoCotovelo.attach(PINO_COTOVELO);
  servoGarra.attach(PINO_GARRA);

  servoBase.write(90);
  servoOmbro.write(90);
  servoCotovelo.write(90);
  servoGarra.write(90);

  Serial.println("[INIT] Servos centralizados em 90 graus.");
  Serial.println("[INIT] Sistema pronto para receber pacotes UDP.\n");
}

// ════════════════════════════════════════════════════════════
//  LOOP PRINCIPAL — Executado continuamente
//
//  DESIGN NÃO-BLOQUEANTE:
//    udp.parsePacket() retorna o tamanho do próximo pacote
//    disponível no buffer, ou 0 se não houver nenhum.
//    Isso permite que o loop continue sem travar o MCU,
//    preservando a capacidade de resposta do sistema.
// ════════════════════════════════════════════════════════════
void loop() {
  // Verifica se há pacote UDP disponível no buffer de recepção
  int tamanhoPacote = udp.parsePacket();

  if (tamanhoPacote > 0) {
    // Lê o conteúdo do pacote para o buffer local
    int bytesLidos = udp.read(bufferPacote, sizeof(bufferPacote) - 1);
    bufferPacote[bytesLidos] = '\0'; // garante terminação da string C

    int angBase, angOmbro, angCotovelo, angGarra;

    // Tenta fazer o parse do payload CSV
    if (parsearPayload(bufferPacote, angBase, angOmbro, angCotovelo,
                       angGarra)) {

      // Aciona os servos com os ângulos validados e limitados
      servoBase.write(angBase);
      servoOmbro.write(angOmbro);
      servoCotovelo.write(angCotovelo);
      servoGarra.write(angGarra);

      // Log no Serial Monitor (comente em produção para reduzir overhead)
      Serial.printf("[OK] Base=%3d | Ombro=%3d | Cotovelo=%3d | Garra=%3d\n",
                    angBase, angOmbro, angCotovelo, angGarra);

    } else {
      Serial.print("[WARN] Payload invalido: ");
      Serial.println(bufferPacote);
    }
  }

  // ── Espaço para lógica assíncrona adicional ──────────────
  // Ex: piscar LED de heartbeat, leitura de sensores locais,
  // watchdog timer, etc. — sem bloquear a recepção UDP.
}
