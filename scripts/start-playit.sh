#!/bin/bash
# Instala (se preciso), configura e liga o Playit num Codespace (sem systemd).
# Uso: ./start-playit.sh

CONF_DIR="$HOME/.config/playit_gg"
SOCK="$CONF_DIR/playitd.sock"
SECRET="$CONF_DIR/playit.toml"
LOG="$CONF_DIR/playitd.log"

mkdir -p "$CONF_DIR"

# Restaura a autenticacao salva no workspace
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
BACKUP="$SCRIPT_DIR/../.secrets/playit/playit.toml"

if [ ! -s "$SECRET" ] && [ -s "$BACKUP" ]; then
    cp "$BACKUP" "$SECRET"
    chmod 600 "$SECRET"
    echo ">> Configuracao do Playit restaurada."
fi


# 1. Instala o Playit se ainda não estiver instalado
if ! command -v playitd >/dev/null 2>&1; then
  echo ">> Instalando o Playit..."
  curl -SsL https://playit-cloud.github.io/ppa/key.gpg | gpg --dearmor | sudo tee /etc/apt/trusted.gpg.d/playit.gpg >/dev/null
  echo "deb [signed-by=/etc/apt/trusted.gpg.d/playit.gpg] https://playit-cloud.github.io/ppa/data ./" | sudo tee /etc/apt/sources.list.d/playit-cloud.list >/dev/null
  sudo apt update && sudo apt install -y playit
fi

# 2. Liga o daemon (se ainda não estiver rodando)
if pgrep -x playitd >/dev/null; then
  echo ">> playitd já está rodando."
else
  echo ">> Iniciando o playitd..."
  nohup playitd --socket-path "$SOCK" --secret-path "$SECRET" > "$LOG" 2>&1 &
  # espera o socket aparecer (até 10s)
  for i in $(seq 1 10); do
    [ -S "$SOCK" ] && break
    sleep 1
  done
fi

if [ ! -S "$SOCK" ]; then
  echo "!! O socket não foi criado. Veja o log: $LOG"
  exit 1
fi

# 3. Primeira vez: vincula o agente à sua conta
if [ ! -s "$SECRET" ]; then
  echo ">> Agente ainda não vinculado. Abra o link de claim abaixo e aprove:"
  playit --socket-path "$SOCK" setup
else
  echo ">> Agente já vinculado (playit.toml existe)."
fi

# 4. Mostra os endereços dos túneis (melhor esforço: usa a API do Playit)
mostrar_tunneis() {
  local KEY
  KEY=$(grep -oP 'secret_key\s*=\s*"\K[^"]+' "$SECRET" 2>/dev/null)
  [ -z "$KEY" ] && return 1

  local RESP
  RESP=$(curl -s --max-time 15 -X POST "https://api.playit.gg/agents/rundata" \
    -H "Authorization: Agent-Key $KEY" \
    -H "Content-Type: application/json" -d '{}') || return 1
  [ -z "$RESP" ] && return 1

  echo "$RESP" | python3 -c '
import sys, json
try:
    d = json.load(sys.stdin)
except Exception:
    sys.exit(1)
data = d.get("data", d)
tunnels = data.get("tunnels") or []
if not tunnels:
    print("   (nenhum túnel encontrado para este agente)")
    sys.exit(0)
for t in tunnels:
    nome = t.get("name") or t.get("display_name") or "sem nome"
    tipo = t.get("tunnel_type") or t.get("port_type") or "?"
    dom = t.get("assigned_domain") or t.get("custom_domain") or ""
    porta = t.get("port_start") or t.get("port") or ""
    alvo = t.get("local_port") or t.get("local_ip") or ""
    print("   - %s (%s): %s%s" % (nome, tipo, dom, (":" + str(porta)) if porta else ""))
    if alvo:
        print("       destino local: %s" % alvo)
'
}

echo ""
echo ">> Túneis desta conta/agente:"
if ! mostrar_tunneis; then
  echo "   Não consegui listar os túneis por aqui."
  echo "   Veja o endereço em https://playit.gg > Tunnels."
fi

echo ""
echo ">> Pronto. Confira se o agente aparece online no painel do Playit."


# Dê permissão para ele:
#chmod +x start-playit.sh

#Rode ele:
#./start-playit.sh
