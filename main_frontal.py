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

import sys
import cv2
import mediapipe as mp
import socket
import math
import collections
import os
import time
from dotenv import load_dotenv

# Importações para Serial (USB)
import serial
import serial.tools.list_ports

# ── Detecta se está rodando como .exe (PyInstaller) ou como script ──
# Quando empacotado como .exe, sys.frozen é True e o .env fica na
# mesma pasta do executável (sys.executable), não no diretório de trabalho.
if getattr(sys, 'frozen', False):
    BASE_DIR = os.path.dirname(sys.executable)
else:
    BASE_DIR = os.path.dirname(os.path.abspath(__file__))

# Carrega as variáveis do arquivo .env
load_dotenv(os.path.join(BASE_DIR, '.env'))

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
    'base': 90.0,
    'ombro': 90.0,
    'cotovelo': 90.0,
    'garra': 90.0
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
    
    # 2. Filtro agressivo para evitar qualquer tremedeira (focado em precisão)
    if distancia < 5.0:
        # FREIO FORTE: Ruídos menores que 5 graus são esmagados.
        alfa = 0.02
    elif distancia > 25.0:
        # ACELERADOR SUAVE: Em vez de chicotear, o robô vai "deslizar" até a posição
        alfa = 0.15
    else:
        proporcao = (distancia - 5.0) / 20.0
        alfa = 0.02 + (proporcao * 0.13)
        
    # 3. Aplica a matemática do EMA dinâmico
    ema_valores[chave] = (alfa * novo_valor) + ((1.0 - alfa) * valor_anterior)
    
    return int(ema_valores[chave])


# ============================================================
#  FUNÇÕES DE CÁLCULO DE ÂNGULO
# ============================================================

def angulos_marionete(ombro, pulso, regua_ombros, aspect_ratio=1.0):
    """
    Controla o Ombro e Cotovelo do robô.
    - Altura da mão controla o OMBRO.
    - Distância da mão controla o COTOVELO.
    """
    if regua_ombros < 0.01: regua_ombros = 0.5
    
    # ==========================================
    # OMBRO: Altura da Mão
    # ==========================================
    dy_pulso = pulso.y - ombro.y
    ratio_y = dy_pulso / regua_ombros
    
    # Limita entre -1.0 (mão acima do ombro) e 1.0 (mão na barriga)
    ratio_y = max(-1.0, min(1.0, ratio_y))
    
    # -1.0 (pra cima) -> 0 graus
    # 0.0 (pra frente) -> 90 graus
    # 1.0 (pra baixo) -> 180 graus
    angulo_ombro = 90 + (ratio_y * 90)
    
    # ==========================================
    # COTOVELO: Distância da Mão
    # ==========================================
    # O Aspect Ratio corrige a distorção da tela 16:9 no cálculo trigonométrico
    dist_x = (pulso.x - ombro.x) * aspect_ratio
    dist_y = pulso.y - ombro.y
    distancia_2d = math.sqrt(dist_x**2 + dist_y**2)
    ratio_dist = distancia_2d / regua_ombros
    
    # LOG DO USER: Dobrado = ~0.15 | Esticado = ~2.70
    # Vamos criar uma escala suave de 0.2 até 2.2
    proporcao_dist = (ratio_dist - 0.2) / 2.0
    proporcao_dist = max(0.0, min(1.0, proporcao_dist))
    
    # 1.0 (esticado) -> 180 graus (Força máxima do motor para esticar)
    # 0.0 (encolhido) -> 40 graus
    angulo_cotovelo = 40 + (proporcao_dist * 140)
    
    # LIMITADOR DINÂMICO DE COLISÃO (Hardware do Usuário)
    # Se o ombro descer para 60 graus ou menos, a estrutura física do acrílico
    # trava o cotovelo em 120 graus. Isso impede que o motor zumba tentando forçar passagem.
    if angulo_ombro <= 60:
        angulo_cotovelo = min(angulo_cotovelo, 120)
    
    return limitar(angulo_ombro), limitar(angulo_cotovelo), ratio_y, ratio_dist


def angulo_base(pulso_x):
    """
    Controla a BASE (rotação horizontal) usando a posição X da mão na tela.
    Inclui uma Deadzone central para maior conforto ergonômico.
    """
    # Define a área útil no centro da tela
    # Aumentamos um pouco a área (de 0.3-0.7 para 0.2-0.8) para reduzir a sensibilidade
    # Assim ele não vira tão rápido com qualquer movimento.
    LIMITE_ESQ = 0.2
    LIMITE_DIR = 0.8
    
    x_ajustado = (pulso_x - LIMITE_ESQ) / (LIMITE_DIR - LIMITE_ESQ)
    x_ajustado = max(0.0, min(1.0, x_ajustado))
    
    # Mapeia diretamente para 0° a 180° (invertido para casar com a tela)
    angulo = 180 - (x_ajustado * 180)
    
    return limitar(angulo)


def angulo_garra(lms_mao):
    """
    Calcula a abertura da garra com proporção anatômica imune à distância (z-depth).
    """
    pulso = lms_mao[0]
    base_dedo_medio = lms_mao[9]
    polegar = lms_mao[4]
    indicador = lms_mao[8]
    
    # Tamanho da palma da mão (nossa "régua")
    tamanho_palma = math.sqrt((base_dedo_medio.x - pulso.x)**2 + (base_dedo_medio.y - pulso.y)**2)
    if tamanho_palma < 0.001: tamanho_palma = 0.1
    
    # Distância entre os dedos
    abertura_dedos = math.sqrt((indicador.x - polegar.x)**2 + (indicador.y - polegar.y)**2)
    
    # Razão geométrica
    razao = abertura_dedos / tamanho_palma
    
    # LOG DO USER: Fechada = ~0.05 | Aberta = ~2.34
    # Vamos criar uma escala de 0.2 a 1.5
    proporcao = (razao - 0.2) / 1.3
    proporcao = max(0.0, min(1.0, proporcao))
    
    # CALIBRAÇÃO MANUAL DO USER (Após destravar o PWM no Firmware):
    # 0.0 (fechada) -> 120 graus
    # 1.0 (aberta)  -> 0 graus
    angulo = 120 - (proporcao * 120)
    
    return limitar(angulo), razao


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
#  PREPARAÇÃO DA COMUNICAÇÃO (HÍBRIDA: USB -> UDP)
# ============================================================

usando_usb = False
porta_serial = None
udp = None

print("[SISTEMA] Procurando NodeMCU conectado via cabo USB...")

# Pega todas as portas seriais disponíveis no PC
portas_disponiveis = [p.device for p in serial.tools.list_ports.comports()]
portas_disponiveis = list(serial.tools.list_ports.comports())

for porta in portas_disponiveis:
    # Tenta conectar apenas em portas que parecem ser o NodeMCU
    if "USB" in porta.device or "ACM" in porta.device or "COM" in porta.device:
        try:
            # timeout=1 garante que o código não trave se a porta estiver ocupada
            # IMPORTANTE: dsrdtr=False e rtscts=False evitam que o Python
            # envie um sinal DTR/RTS que faz o NodeMCU reiniciar ao conectar!
            porta_serial = serial.Serial(
                porta.device,
                baudrate=115200,
                timeout=1,
                dsrdtr=False,   # <-- CRÍTICO: evita reset pelo sinal DTR
                rtscts=False    # <-- CRÍTICO: evita reset pelo sinal RTS
            )
            # Garante que DTR e RTS estão desligados manualmente
            porta_serial.dtr = False
            porta_serial.rts = False
            
            print(f"[REDE] Sucesso! Usando cabo USB na porta: {porta.device}")
            print("[REDE] Aguardando 2s para o NodeMCU estabilizar...")
            time.sleep(2)  # Dá tempo para o ESP8266 terminar o boot sem resetar
            porta_serial.reset_input_buffer()  # Limpa lixo do buffer de boot
            usando_usb = True
            break
        except Exception as e:
            print(f"[AVISO] Porta {porta.device} encontrada, mas esta bloqueada: {e}")

if not usando_usb:
    print("[REDE] Nenhum cabo USB detectado. Ligando fallback para UDP (Wi-Fi)...")
    udp = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    print(f"[REDE] Enviando para {ESP_IP}:{ESP_PORT}")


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

    # Inicializa variáveis caso a detecção falhe no primeiro frame
    if 'base' not in locals():
        base = ombro = cotovelo = garra = 90

    # ==========================================================
    # LÓGICA DO DEBUG (Variáveis visíveis em todo o loop)
    # ==========================================================
    debug_ratio_y = 0.0
    debug_ratio_dist = 0.0
    debug_razao_garra = 0.0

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
            
            # LARGURA DOS OMBROS como régua 
            # (Muito mais estável que o quadril quando você está sentado/na mesa)
            largura_ombros = abs(lms[PL.LEFT_SHOULDER].x - lms[PL.RIGHT_SHOULDER].x)
            aspect_ratio = largura / altura
            
            # Calcula os ângulos brutos usando a matemática de Marionete + DEBUG
            ang_ombro_bruto, ang_cotovelo_bruto, debug_ratio_y, debug_ratio_dist = angulos_marionete(pt_ombro, pt_pulso, largura_ombros, aspect_ratio)

            # Suaviza para remover tremidos (usando filtro EMA)
            ombro    = int(suavizar('ombro',    ang_ombro_bruto))
            cotovelo = int(suavizar('cotovelo', ang_cotovelo_bruto))

            # Desenha o esqueleto no frame
            mp_drawing.draw_landmarks(frame, resultado_pose.pose_landmarks, mp_pose.POSE_CONNECTIONS)

    # --- Calcula Base e Garra (usando landmarks da mão) ---
    if resultado_hands.multi_hand_landmarks:
        lms_mao = resultado_hands.multi_hand_landmarks[0].landmark

        # FILTRO DE PRIMEIRO PLANO DA MÃO: calcula o tamanho aparente da mão
        # Removido o filtro de tamanho da mão para evitar que a garra congele 
        # quando você fecha os dedos e a mão parece menor na câmera.
        if True:
            # BASE: mapeada para a posição X da mão (esquerda/direita na tela)
            ang_base_bruto = angulo_base(lms_mao[0].x)
            base = int(suavizar('base', ang_base_bruto))

            # GARRA: Proporção geométrica usando a mão como régua + DEBUG
            ang_garra_bruto, debug_razao_garra = angulo_garra(lms_mao)
            garra = int(suavizar('garra', ang_garra_bruto))

            # Desenha a mão no frame
            mp_drawing.draw_landmarks(frame, resultado_hands.multi_hand_landmarks[0], mp_hands.HAND_CONNECTIONS)

    # --- Envia os ângulos (Prioridade USB, Fallback UDP) ---
    # Formato: "base,ombro,cotovelo,garra\n"
    mensagem = f"{base},{ombro},{cotovelo},{garra}\n"
    
    if usando_usb:
        try:
            porta_serial.write(mensagem.encode('utf-8'))
        except Exception as e:
            print(f"[ERRO] Falha ao enviar via USB: {e}")
    else:
        udp.sendto(mensagem.encode('utf-8'), (ESP_IP, ESP_PORT))

    # --- Print no Terminal para DEBUG ---
    print(f"DEBUG -> Y: {debug_ratio_y:.2f} | Dist: {debug_ratio_dist:.2f} | Garra: {debug_razao_garra:.2f} || ENVIADO: Cot={cotovelo} Gar={garra}")

    # --- Exibe os valores na tela (HUD de depuração) ---
    # Adicionamos um indicador na tela para saber qual rede está ativa
    modo_conexao = "USB (Cabo)" if usando_usb else "UDP (Wi-Fi)"
    cv2.putText(frame, f"Link: {modo_conexao}", (10, 150), cv2.FONT_HERSHEY_SIMPLEX, 0.6, (0, 165, 255), 2)
    cv2.putText(frame, f"Base     : {base:>3} graus", (10, 30),  cv2.FONT_HERSHEY_SIMPLEX, 0.7, (50, 220, 130), 2)
    cv2.putText(frame, f"Ombro    : {ombro:>3} graus", (10, 60),  cv2.FONT_HERSHEY_SIMPLEX, 0.7, (50, 220, 130), 2)
    cv2.putText(frame, f"Cotovelo : {cotovelo:>3} graus", (10, 90),  cv2.FONT_HERSHEY_SIMPLEX, 0.7, (50, 220, 130), 2)
    cv2.putText(frame, f"Garra    : {garra:>3} graus", (10, 120), cv2.FONT_HERSHEY_SIMPLEX, 0.7, (50, 220, 130), 2)
    
    # DEBUG ADICIONAL (Métricas cruas na tela)
    cv2.putText(frame, f"Ratio Y    : {debug_ratio_y:.2f}", (10, 190), cv2.FONT_HERSHEY_SIMPLEX, 0.5, (255, 255, 255), 1)
    cv2.putText(frame, f"Ratio Dist : {debug_ratio_dist:.2f}", (10, 210), cv2.FONT_HERSHEY_SIMPLEX, 0.5, (255, 255, 255), 1)
    cv2.putText(frame, f"Razao Garra: {debug_razao_garra:.2f}", (10, 230), cv2.FONT_HERSHEY_SIMPLEX, 0.5, (255, 255, 255), 1)

    cv2.imshow("Braco Robotico", frame)

    if cv2.waitKey(1) & 0xFF == ord('q'):
        break

# --- Encerra tudo de forma organizada ---
print("[SISTEMA] Retornando robo para a posicao inicial (90 graus)...")
mensagem_final = "90,90,90,90\n"
if usando_usb:
    try: porta_serial.write(mensagem_final.encode('utf-8'))
    except: pass
else:
    try: udp.sendto(mensagem_final.encode('utf-8'), (ESP_IP, ESP_PORT))
    except: pass

webcam.release()
if not usando_usb and udp: udp.close()
pose.close()
hands.close()
cv2.destroyAllWindows()
print("Sistema encerrado.")
