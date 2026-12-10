#!/bin/bash

BASE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

SERVER="$BASE_DIR/server/1449/Linux/TerrariaServer.bin.x86_64"
CONFIG="$BASE_DIR/config/serverconfig.txt"
BACKUP="$BASE_DIR/scripts/backup_auto.sh"

echo "======================================"
echo " TERRARIA - CHRONOSFERA"
echo " VERSAO 1.4.4.9"
echo "======================================"

# Verificar executável
if [ ! -f "$SERVER" ]; then
    echo "[ERRO] Executável do Terraria não encontrado!"
    exit 1
fi

# Verificar configuração
if [ ! -f "$CONFIG" ]; then
    echo "[ERRO] serverconfig.txt não encontrado!"
    exit 1
fi

chmod +x "$SERVER"

# Backup automático, caso exista
BACKUP_PID=""

if [ -f "$BACKUP" ]; then
    bash "$BACKUP" &
    BACKUP_PID=$!
fi

encerrar() {
    if [ -n "$BACKUP_PID" ]; then
        kill "$BACKUP_PID" 2>/dev/null
        wait "$BACKUP_PID" 2>/dev/null
    fi
}

trap encerrar EXIT

cd "$(dirname "$SERVER")" || exit 1

echo "[OK] Iniciando Terraria..."
echo "[INFO] O mundo será criado se ainda não existir."

"$SERVER" -config "$CONFIG"
