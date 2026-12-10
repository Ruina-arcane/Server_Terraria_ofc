#!/bin/bash

# ==========================================
# MASTER - SERVIDOR TERRARIA
# ==========================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

PLAYIT="$SCRIPT_DIR/start-playit.sh"
TERRARIA="$SCRIPT_DIR/iniciar.sh"

# Verificar arquivos necessários
if [ ! -f "$PLAYIT" ]; then
    echo "[ERRO] start-playit.sh não encontrado!"
    exit 1
fi

if [ ! -f "$TERRARIA" ]; then
    echo "[ERRO] iniciar.sh não encontrado!"
    exit 1
fi

echo "======================================"
echo " INICIANDO SERVIDOR TERRARIA"
echo "======================================"

# Iniciar túnel Playit
echo "[1/2] Iniciando Playit..."
bash "$PLAYIT" &
PLAYIT_PID=$!

# Encerrar Playit quando o servidor terminar
encerrar() {
    echo ""
    echo "[INFO] Encerrando Playit..."
    kill "$PLAYIT_PID" 2>/dev/null
    wait "$PLAYIT_PID" 2>/dev/null
    echo "[OK] Finalizado."
}

trap encerrar EXIT INT TERM

sleep 2

# Iniciar Terraria no terminal principal
echo "[2/2] Iniciando Terraria..."
bash "$TERRARIA"
