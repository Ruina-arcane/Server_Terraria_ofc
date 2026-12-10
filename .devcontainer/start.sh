#!/bin/bash

BASE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
MASTER="$BASE_DIR/scripts/master.sh"
LOG="$BASE_DIR/logs/devcontainer-start.log"
PID_FILE="$BASE_DIR/logs/master.pid"

mkdir -p "$BASE_DIR/logs"

echo "==============================" >> "$LOG"
echo "INICIALIZACAO: $(date)" >> "$LOG"

# Verificar se master.sh existe
if [ ! -f "$MASTER" ]; then
    echo "[ERRO] master.sh não encontrado: $MASTER" >> "$LOG"
    exit 1
fi

# Verificar se o Master já está rodando
if [ -f "$PID_FILE" ]; then
    PID=$(cat "$PID_FILE")

    if kill -0 "$PID" 2>/dev/null &&
       ps -p "$PID" -o args= | grep -Fq "$MASTER"; then
        echo "[INFO] Master já está em execução." >> "$LOG"
        exit 0
    fi
fi

cd "$BASE_DIR" || exit 1

nohup bash "$MASTER" >> "$LOG" 2>&1 < /dev/null &

echo $! > "$PID_FILE"

echo "[OK] Master iniciado. PID: $(cat "$PID_FILE")" >> "$LOG"
