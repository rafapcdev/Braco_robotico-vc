"""
============================================================
  BRAÇO ROBÓTICO 4DOF — Controle por Visão Computacional
  >> VERSÃO FRONTAL (De Frente para a Câmera) <<
============================================================

O que este script faz, passo a passo:
  1. Abre a webcam
  2. Detecta o esqueleto 3D (Z-Depth) para permitir que
     você fique de frente para a câmera e levante o braço 
     em direção a ela.
  3. Suaviza os ângulos com Filtro EMA
  4. Envia para o ESP8266 via UDP

Como rodar:
  python main_frontal.py

Pressione 'q' para encerrar.
"""

import cv2
import mediapipe as mp
import math
import socket
import collections
import os
from dotenv import load_dotenv

# Carrega as variáveis do arquivo .env
load_dotenv()

# ============================================================
#  CONFIGURAÇÕES — edite aqui antes de rodar
# ============================================================

# IP do NodeMCU (configure no arquivo .env)
ESP_IP   = os.getenv("ESP_IP",   "192.168.1.100")
ESP_PORT = int(os.getenv("ESP_PORT", "4210"))

# Quantos frames usar na média para suavizar (mais = mais suave, mais lento)
SUAVIZACAO = 5

# Calibração da garra: distância em pixels entre polegar e indicador
# Abra a mão ao máximo e feche em pinça para descobrir os valores
GARRA_ABERTA_PX  = 120
GARRA_FECHADA_PX = 20


# ============================================================
#  SUAVIZAÇÃO INTELIGENTE (Aceleração e Freio Dinâmico)
# ============================================================
# Em vez de um filtro fixo, criamos um filtro que se adapta à sua velocidade:
# - Se você se mover RÁPIDO -> O filtro "acelera" para não ter atraso (lag).
# - Se você PARAR -> O filtro "freia" forte para remover qualquer tremido.

ema_valores = {
    'base': None,
    'ombro': None,
    'cotovelo': None,
    'garra': None
}

def suavizar(chave, novo_valor):
    """
    Aplica o filtro dinâmico de aceleração e freio.
    """
    if ema_valores[chave] is None:
        ema_valores[chave] = float(novo_valor)
        return int(novo_valor)
    
    valor_anterior = ema_valores[chave]
    
    # 1. Calcula a "velocidade" (quantos graus mudou desde o último frame)
    distancia = abs(novo_valor - valor_anterior)
    
    # 2. Decide a força do filtro (alfa) baseado na velocidade
    if distancia < 2.0:
        # FREIO: Movimento minúsculo = ruído da câmera. Trava o servo (alfa quase zero).
        alfa = 0.02
    elif distancia > 15.0:
        # ACELERADOR: Movimento brusco = intenção real. Segue rápido (alfa alto).
        alfa = 0.8
    else:
        # TRANSIÇÃO: Acelera gradualmente conforme a velocidade aumenta.
        # Mapeia a distância de 2.0 -> 15.0 para um alfa de 0.02 -> 0.8
        proporcao = (distancia - 2.0) / 13.0
        alfa = 0.02 + (proporcao * 0.78)
        
    # 3. Aplica a matemática do EMA dinâmico
    ema_valores[chave] = (alfa * novo_valor) + ((1.0 - alfa) * valor_anterior)
    
    return int(ema_valores[chave])


# ============================================================
#  FUNÇÕES DE CÁLCULO DE ÂNGULO
# ============================================================

def angulos_marionete(ombro, pulso, quadril):
    """
    Controla o Ombro e Cotovelo do robô de forma super intuitiva (estilo Marionete).
    - Altura da mão (Y) controla o OMBRO (levanta/abaixa o braço inteiro).
    - Distância da mão para o ombro controla o COTOVELO (dobra/estica o braço).
    """
    # Régua do corpo (tamanho do tronco para referência visual)
    tronco_y = abs(quadril.y - ombro.y)
    if tronco_y < 0.01: tronco_y = 0.5
    
    # ==========================================
    # OMBRO: Altura da Mão
    # ==========================================
    dy_pulso = pulso.y - ombro.y
    proporcao_y = dy_pulso / tronco_y
    
    # Ampliamos o multiplicador de 50 para 90. Assim, você não precisa
    # abaixar ou levantar tanto a mão para o robô fazer o movimento completo.
    # proporcao ~ 0.8 (mão solta) -> 90 + 72 = 162 graus (bem para baixo)
    # proporcao ~ 0.0 (mão pra frente) -> 90 graus
    # proporcao ~ -0.8 (mão pra cima) -> 90 - 72 = 18 graus (bem para cima)
    angulo_ombro = 90 + (proporcao_y * 90)
    
    # ==========================================
    # COTOVELO: Distância da Mão
    # ==========================================
    distancia_2d = math.sqrt((pulso.x - ombro.x)**2 + (pulso.y - ombro.y)**2)
    ratio_dist = distancia_2d / tronco_y
    
    # Na câmera, a distância da mão pro ombro engana muito.
    # Vamos considerar:
    # 0.2x do tronco = Totalmente dobrado
    # 0.55x do tronco = Totalmente esticado (facilita muito chegar no máximo!)
    proporcao_dist = (ratio_dist - 0.2) / 0.35
    
    # Garante que a proporção não passe de 0.0 a 1.0
    proporcao_dist = max(0.0, min(1.0, proporcao_dist))
    
    # Mapeamento do cotovelo:
    # 1.0 (braço esticado) -> cotovelo reto (90 graus)
    # 0.0 (braço encolhido no peito) -> cotovelo dobrado (20 graus)
    angulo_cotovelo = 20 + (proporcao_dist * 70)
    
    return limitar(angulo_ombro), limitar(angulo_cotovelo)


def angulo_base(pulso_x):
    """
    Controla a BASE (rotação horizontal) usando a posição X da mão na tela.

    ESTRATÉGIA:
      Em vez de usar a torção do pulso (que falhava muito devido ao 3D),
      agora usamos a posição da sua mão na tela (Esquerda ↔ Direita).
      pulso_x vai de 0.0 (esquerda) a 1.0 (direita).
    """
    # Mapeia diretamente para 0° a 180° (invertido para casar com a tela)
    angulo = 180 - (pulso_x * 180)
    
    return limitar(angulo)


def angulo_garra(lm4, lm8, largura, altura):
    """
    Calcula a abertura da garra pela distância entre polegar e indicador.

    ESTRATÉGIA:
      Quanto mais aberta a mão → maior distância → garra aberta (180°)
      Quanto mais fechada     → menor distância → garra fechada (0°)

    MATEMÁTICA:
      Distância Euclidiana (Teorema de Pitágoras):
        d = √[(x8−x4)² + (y8−y4)²]

      Mapeamento linear de distância para ângulo:
        proporção = (d − FECHADA_PX) / (ABERTA_PX − FECHADA_PX)
        ângulo    = proporção × 180°

    Parâmetros:
      lm4, lm8: landmarks do MediaPipe (polegar e indicador)
      largura, altura: tamanho do frame em pixels (para desnormalizar)
    """
    # Converte coordenadas normalizadas [0,1] para pixels reais
    x4 = lm4.x * largura
    y4 = lm4.y * altura
    x8 = lm8.x * largura
    y8 = lm8.y * altura

    distancia = math.sqrt((x8 - x4) ** 2 + (y8 - y4) ** 2)

    proporcao = (distancia - GARRA_FECHADA_PX) / (GARRA_ABERTA_PX - GARRA_FECHADA_PX)
    
    # O usuário relatou que a garra estava fechando ao abrir a mão.
    # Invertemos a lógica: 180 graus quando aberta (0) ou fechada (180).
    angulo = 180 - (proporcao * 180)

    return limitar(angulo)


def limitar(angulo):
    """
    Garante que o ângulo fique entre 0° e 180°.
    Evita enviar valores impossíveis para o servo.
    """
    return int(max(0, min(180, angulo)))


# ============================================================
#  PREPARAÇÃO DO MEDIAPIPE
# ============================================================

mp_pose    = mp.solutions.pose
mp_hands   = mp.solutions.hands
mp_drawing = mp.solutions.drawing_utils

pose  = mp_pose.Pose(min_detection_confidence=0.6, min_tracking_confidence=0.6)
hands = mp_hands.Hands(max_num_hands=1, min_detection_confidence=0.6, min_tracking_confidence=0.6)

PL = mp_pose.PoseLandmark   # atalho para os índices dos landmarks


# ============================================================
#  PREPARAÇÃO DA REDE UDP
# ============================================================
# UDP = protocolo de rede sem confirmação de entrega.
# Escolhemos UDP porque é muito mais rápido que TCP para
# envios contínuos — pacotes perdidos não travam o sistema.

udp = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)


# ============================================================
#  LOOP PRINCIPAL
# ============================================================

# Tenta abrir a webcam nos índices 0, 1, 2 automaticamente
webcam = None
for indice in range(3):
    cam = cv2.VideoCapture(indice)
    if cam.isOpened():
        webcam = cam
        print(f"Webcam encontrada no índice {indice} (/dev/video{indice})")
        break
    cam.release()

if webcam is None:
    print("\n[ERRO] Nenhuma webcam encontrada!")
    print("Verifique se a câmera está conectada e tente:")
    print("  ls /dev/video*")
    exit(1)

print(f"Sistema iniciado! Enviando para {ESP_IP}:{ESP_PORT}")
print("Pressione 'q' para sair.")

while True:
    ok, frame = webcam.read()
    if not ok:
        print("[ERRO] Falha ao capturar frame. Webcam desconectada?")
        break


    # Inverte o frame horizontalmente (efeito espelho)
    # Isso torna a interação mais natural: mover o braço direito
    # move o lado direito na tela, como num espelho.
    frame = cv2.flip(frame, 1)

    altura, largura = frame.shape[:2]

    # MediaPipe precisa da imagem em RGB (OpenCV usa BGR por padrão)
    rgb = cv2.cvtColor(frame, cv2.COLOR_BGR2RGB)

    resultado_pose  = pose.process(rgb)
    resultado_hands = hands.process(rgb)

    # Valores padrão: todos os servos no centro (90°)
    base = ombro = cotovelo = garra = 90

    # --- Calcula Ombro e Cotovelo (usando landmarks do corpo) ---
    if resultado_pose.pose_landmarks:
        lms = resultado_pose.pose_landmarks.landmark

        # FILTRO DE PRIMEIRO PLANO: mede a largura dos ombros na tela.
        # Se for menor que 8% (0.08) da imagem, a pessoa está lá atrás (ignora).
        largura_ombros = abs(lms[PL.LEFT_SHOULDER].x - lms[PL.RIGHT_SHOULDER].x)
        
        if largura_ombros > 0.08:
            # Pega os pontos do braço direito
            pt_ombro    = lms[PL.RIGHT_SHOULDER]
            pt_cotovelo = lms[PL.RIGHT_ELBOW]
            pt_pulso    = lms[PL.RIGHT_WRIST]
            
            # Calcula os ângulos brutos usando a matemática de Marionete (rastreia o PULSO)
            pt_quadril = lms[PL.RIGHT_HIP]
            ang_ombro_bruto, ang_cotovelo_bruto = angulos_marionete(pt_ombro, pt_pulso, pt_quadril)

            # Suaviza para remover tremidos (usando filtro EMA)
            ombro    = int(suavizar('ombro',    ang_ombro_bruto))
            cotovelo = int(suavizar('cotovelo', ang_cotovelo_bruto))

            # Desenha o esqueleto no frame
            mp_drawing.draw_landmarks(frame, resultado_pose.pose_landmarks, mp_pose.POSE_CONNECTIONS)

    # --- Calcula Base e Garra (usando landmarks da mão) ---
    if resultado_hands.multi_hand_landmarks:
        lms_mao = resultado_hands.multi_hand_landmarks[0].landmark

        # FILTRO DE PRIMEIRO PLANO DA MÃO: calcula o tamanho aparente da mão
        # Distância entre o pulso (0) e a base do dedo médio (9)
        tamanho_mao = math.sqrt((lms_mao[0].x - lms_mao[9].x)**2 + (lms_mao[0].y - lms_mao[9].y)**2)
        
        if tamanho_mao > 0.03:  # Se a mão for grande o suficiente na tela
            # BASE: mapeada para a posição X da mão (esquerda/direita na tela)
            ang_base_bruto = angulo_base(lms_mao[0].x)
            base = int(suavizar('base', ang_base_bruto))

            # GARRA: distância polegar (L4) ↔ indicador (L8)
            ang_garra_bruto = angulo_garra(lms_mao[4], lms_mao[8], largura, altura)
            garra = int(suavizar('garra', ang_garra_bruto))

            # Desenha a mão no frame
            mp_drawing.draw_landmarks(frame, resultado_hands.multi_hand_landmarks[0], mp_hands.HAND_CONNECTIONS)

    # --- Envia os ângulos para o ESP8266 via UDP ---
    # Formato: "base,ombro,cotovelo,garra\n"
    mensagem = f"{base},{ombro},{cotovelo},{garra}\n"
    udp.sendto(mensagem.encode(), (ESP_IP, ESP_PORT))

    # --- Exibe os valores na tela (HUD de depuração) ---
    cv2.putText(frame, f"Base     : {base:>3} graus", (10, 30),  cv2.FONT_HERSHEY_SIMPLEX, 0.7, (50, 220, 130), 2)
    cv2.putText(frame, f"Ombro    : {ombro:>3} graus", (10, 60),  cv2.FONT_HERSHEY_SIMPLEX, 0.7, (50, 220, 130), 2)
    cv2.putText(frame, f"Cotovelo : {cotovelo:>3} graus", (10, 90),  cv2.FONT_HERSHEY_SIMPLEX, 0.7, (50, 220, 130), 2)
    cv2.putText(frame, f"Garra    : {garra:>3} graus", (10, 120), cv2.FONT_HERSHEY_SIMPLEX, 0.7, (50, 220, 130), 2)

    cv2.imshow("Braco Robotico", frame)

    if cv2.waitKey(1) & 0xFF == ord('q'):
        break

# --- Encerra tudo de forma organizada ---
webcam.release()
udp.close()
pose.close()
hands.close()
cv2.destroyAllWindows()
print("Sistema encerrado.")
