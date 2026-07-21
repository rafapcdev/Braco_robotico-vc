# ============================================================
#  Dockerfile — Braço Robótico 4DOF
#  Visão Computacional com OpenCV + MediaPipe
# ============================================================
#
#  CONSTRUIR:  docker compose up --build
#  RODAR:      docker compose up
#  PARAR:      docker compose down
#

# Usa Python 3.10 slim (menor tamanho, compatível com mediapipe)
FROM python:3.10-slim

# ── Evita prompts interativos durante apt-get ──
ENV DEBIAN_FRONTEND=noninteractive

# ── Dependências do sistema necessárias para OpenCV e acesso à câmera ──
RUN apt-get update && apt-get install -y --no-install-recommends \
    # Bibliotecas gráficas (OpenCV imshow / cv2.VideoCapture)
    libgl1 \
    libglib2.0-0 \
    libsm6 \
    libxext6 \
    libxrender1 \
    libx11-6 \
    libgtk-3-0 \
    # GStreamer (backend de câmera do OpenCV)
    libgstreamer1.0-0 \
    libgstreamer-plugins-base1.0-0 \
    # libusb (acesso à porta serial USB)
    libusb-1.0-0 \
    # Ferramentas básicas
    v4l-utils \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

# ── Define variável para o Qt funcionar sem display físico (usa X11 do host) ──
ENV DISPLAY=${DISPLAY}
ENV QT_X11_NO_MITSHM=1

# ── Cria e usa o diretório da aplicação ──
WORKDIR /app

# ── Copia requirements primeiro (cache do Docker) ──
COPY requirements.txt .

# ── Instala as dependências Python ──
RUN pip install --no-cache-dir -r requirements.txt

# ── Copia o restante da aplicação ──
COPY . .

# ── Comando padrão ao iniciar o container ──
CMD ["python", "main_frontal.py"]
