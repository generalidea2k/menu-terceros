#!/bin/sh
#===============================================================================
# publish-gist.sh — Publica/actualiza menu-terceros.sh en un GIST SECRETO de GitHub
#
# Ejecutar en el PC (NO en el router) con GitHub CLI autenticado:
#   gh auth login
#
# Uso:
#   sh publish-gist.sh            # crea el gist secreto la primera vez y
#                                 # guarda el GIST_ID en .gist_id (local, no subir)
#   GIST_ID=xxxx sh publish-gist.sh   # fuerza un gist concreto
#
# Tras cada commit en el repo privado, ejecuta este script y luego en el
# router:  wget -qO /tmp/menu-terceros.sh <GIST_RAW_URL> && sh /tmp/menu-terceros.sh
#
# NOTA: .gist_id contiene el ID del gist secreto. No lo subas al repo público
#       ni lo compartas; el acceso depende de que la URL sea privada.
#===============================================================================

set -e
cd "$(dirname "$0")"

if ! command -v gh >/dev/null 2>&1; then
    echo "ERROR: instala GitHub CLI (gh) y ejecuta 'gh auth login' primero." >&2
    exit 1
fi

if [ -n "$GIST_ID" ]; then
    ID="$GIST_ID"
elif [ -f .gist_id ]; then
    ID=$(cat .gist_id)
else
    echo "Creando gist secreto por primera vez..."
    ID=$(gh gist create menu-terceros.sh --secret --desc "menu-terceros.sh v$(sed -n 's/^VERSION=\"\(.*\)\"/\1/p' menu-terceros.sh)" | sed 's#.*/##')
    echo "$ID" > .gist_id
    chmod 600 .gist_id
    echo "GIST_ID guardado en .gist_id: $ID"
fi

echo "Actualizando gist secreto $ID con menu-terceros.sh actual..."
gh gist edit "$ID" --remove menu-terceros.sh 2>/dev/null || true
gh gist edit "$ID" --add menu-terceros.sh

USER_GH=$(gh api user --jq .login)
echo
echo "=================================================="
echo " Gist actualizado. URL raw para el router:"
echo " https://gist.githubusercontent.com/$USER_GH/$ID/raw/menu-terceros.sh"
echo "=================================================="
echo "En el router (root):"
echo "  wget -qO /tmp/menu-terceros.sh https://gist.githubusercontent.com/$USER_GH/$ID/raw/menu-terceros.sh && sh /tmp/menu-terceros.sh"
