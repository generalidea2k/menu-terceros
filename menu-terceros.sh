#!/bin/sh
#===============================================================================
# menu-terceros.sh — Menú de gestión de herramientas de terceros (router GL.iNet)
#
# Proyecto : menu-terceros
# Fecha    : 25-dic-2026
# Versión  : 1.3.0 (25-dic-2026) — soporte para luci-theme-bootstrap y FYGC Helper
# Repo     : PÚBLICO. Descarga directa sin token:
#            wget -qO /tmp/menu-terceros.sh https://raw.githubusercontent.com/generalidea2k/menu-terceros/main/menu-terceros.sh
#
# Uso      : Ejecutar en el propio router como root por SSH:
#              ssh root@<ROUTER_LAN_IP>
#              sh /tmp/menu-terceros.sh
#
#            O instalarlo en el router:
#              scp menu-terceros.sh root@<ROUTER_LAN_IP>:/usr/sbin/
#              ssh root@<ROUTER_LAN_IP> "chmod +x /usr/sbin/menu-terceros.sh"
#
# Requisitos: root, conexión a internet en el router, apk (OpenWrt 25+) u
#             opkg (24.10-). El script autodetecta root y el gestor de paquetes.
#
# SEGURIDAD (post-incidente GoodCloud CSA-2026-01):
#   - Solo se descarga de dominios oficiales verificados (ver ALLOWED_DOMAINS).
#   - No exponer el router a internet (GoodCloud OFF, sin puertos WAN abiertos).
#   - Verificar siempre la URL antes de ejecutar (el incidente usó dominios
#     imitadores).
#===============================================================================

VERSION="1.3.0"
FECHA="25-dic-2026"

# Dominios permitidos para descargas (lista blanca post-CSA-2026-01).
ALLOWED_DOMAINS="app.gl-i.net raw.githubusercontent.com github.com"

# URLs oficiales de las herramientas
URL_ADGUARD_UPDATER="https://app.gl-i.net/adguard"
URL_CSA_TRIAGE="https://app.gl-i.net/csa-2026-01-fix"
URL_TOPOLOGIFI_GET="https://raw.githubusercontent.com/d1-m4ss/topologifi/main/get.sh"
URL_GLINET_UTILS="https://raw.githubusercontent.com/GLiNet-Community-Scripts/GL-iNet_utils/main/glinet_utils.sh"
URL_MENU_TERCEROS="https://raw.githubusercontent.com/generalidea2k/menu-terceros/main/menu-terceros.sh"
RUTA_MENU_TERCEROS="/usr/sbin/menu-terceros.sh"
URL_FYGC_INSTALLER="https://github.com/RemoteToHome-io/gl-fygc-helper/releases/download/v1.0.4/install-gl-fygc-helper.sh"
FYGC_INSTALLER_VERSION="1.0.4"
FYGC_INSTALLER_SHA256="96bdae3bf0331efa340444b58f2eee7b1401468f4f87cbd9d7364d0d43119b75"
FYGC_HELPER="/usr/bin/gl-fygc-helper"

#===============================================================================
# Utilidades
#===============================================================================

log()  { printf '[%s] %s\n' "$(date '+%H:%M:%S')" "$*"; }
info() { log "INFO  $*"; }
ok()   { log "OK    $*"; }
warn() { log "AVISO $*"; }
err()  { log "ERROR $*"; }

pausa() {
    printf '\nPulsa ENTER para continuar...'
    read -r _
}

# Verifica que una URL pertenece a un dominio de la lista blanca.
check_url() {
    url="$1"
    host=$(printf '%s' "$url" | sed -e 's#^[a-zA-Z]*://##' -e 's#/.*##' -e 's#^www\.##')
    for d in $ALLOWED_DOMAINS; do
        if [ "$host" = "$d" ]; then
            return 0
        fi
    done
    return 1
}

descargar() {
    # descarga url destino — valida dominio antes de descargar
    url="$1"; dest="$2"
    if ! check_url "$url"; then
        err "URL rechazada (dominio no permitido): $url"
        return 1
    fi
    info "Descargando $url ..."
    if command -v curl >/dev/null 2>&1; then
        curl -fsSL "$url" -o "$dest"
    elif command -v wget >/dev/null 2>&1; then
        wget -q "$url" -O "$dest"
    else
        err "Ni curl ni wget disponibles en el sistema."
        return 1
    fi
}

menu_terceros_actualizar() {
    info "Comprobando la versión disponible de menu-terceros.sh..."
    tmp=$(mktemp "${RUTA_MENU_TERCEROS}.new.XXXXXX") || {
        err "No se pudo crear un archivo temporal en $(dirname "$RUTA_MENU_TERCEROS")."
        return 1
    }
    if ! descargar "$URL_MENU_TERCEROS" "$tmp"; then
        rm -f "$tmp"
        return 1
    fi
    if [ ! -s "$tmp" ] || ! sh -n "$tmp"; then
        err "La descarga está vacía o no tiene sintaxis shell válida; no se ha modificado nada."
        rm -f "$tmp"
        return 1
    fi
    nueva_version=$(sed -n 's/^VERSION="\([^"]*\)"$/\1/p' "$tmp" | head -n 1)
    if [ -z "$nueva_version" ]; then
        err "La descarga no contiene una VERSION válida; no se ha modificado nada."
        rm -f "$tmp"
        return 1
    fi
    version_instalada=""
    if [ -f "$RUTA_MENU_TERCEROS" ]; then
        version_instalada=$(sed -n 's/^VERSION="\([^"]*\)"$/\1/p' "$RUTA_MENU_TERCEROS" | head -n 1)
    fi
    if [ "$nueva_version" = "$version_instalada" ]; then
        ok "La versión $nueva_version ya está instalada en $RUTA_MENU_TERCEROS."
        rm -f "$tmp"
        return 0
    fi
    info "Instalando menu-terceros.sh v$nueva_version en $RUTA_MENU_TERCEROS..."
    if ! chmod 755 "$tmp" || ! mv -f "$tmp" "$RUTA_MENU_TERCEROS"; then
        err "No se pudo instalar la nueva versión; se conserva la anterior."
        rm -f "$tmp"
        return 1
    fi
    ok "Actualización a v$nueva_version completada. Reiniciando el menú..."
    exec sh "$RUTA_MENU_TERCEROS"
}

#===============================================================================
# Autodetección de entorno
#===============================================================================

check_root() {
    if [ "$(id -u)" != "0" ]; then
        err "Este script debe ejecutarse como root en el router (por SSH)."
        exit 1
    fi
}

detect_pkg_manager() {
    if command -v apk >/dev/null 2>&1; then
        PKG=apk
    elif command -v opkg >/dev/null 2>&1; then
        PKG=opkg
    else
        PKG=""
        warn "No se detectó ni apk ni opkg. Algunas funciones no estarán disponibles."
    fi
}

estado_paquete() {
    # estado_paquete nombre-paquete -> imprime instalado/no instalado
    pkg="$1"
    if [ -z "$PKG" ]; then
        echo "desconocido (sin gestor de paquetes)"
    elif [ "$PKG" = "apk" ]; then
        if apk info -e "$pkg" >/dev/null 2>&1; then echo "instalado"; else echo "no instalado"; fi
    else
        if opkg status "$pkg" 2>/dev/null | grep -q 'Status: install ok installed'; then
            echo "instalado"
        else
            echo "no instalado"
        fi
    fi
}

#===============================================================================
# 1. AdGuard Home (updater manual, no el paquete de fábrica)
#===============================================================================

adguard_estado() {
    if [ -x /usr/bin/AdGuardHome ] || [ -x /opt/AdGuardHome/AdGuardHome ]; then
        echo "AdGuard Home: instalado"
    else
        echo "AdGuard Home: no se detecta binario"
    fi
}

adguard_instalar() {
    info "AdGuard Home — instalación/actualización vía updater oficial (Admon)..."
    descargar "$URL_ADGUARD_UPDATER" /tmp/update-adguardhome.sh || return 1
    sh /tmp/update-adguardhome.sh
    rm -f /tmp/update-adguardhome.sh
}

adguard_actualizar() {
    info "AdGuard Home — actualización (updater oficial)..."
    descargar "$URL_ADGUARD_UPDATER" /tmp/update-adguardhome.sh || return 1
    sh /tmp/update-adguardhome.sh
    rm -f /tmp/update-adguardhome.sh
}

adguard_ejecutar() {
    info "AdGuard Home — comprobando estado del servicio..."
    if command -v /etc/init.d/AdGuardHome >/dev/null 2>&1; then
        /etc/init.d/AdGuardHome status || /etc/init.d/AdGuardHome restart
    else
        warn "No se encuentra /etc/init.d/AdGuardHome."
    fi
}

adguard_desinstalar() {
    warn "La desinstalación manual de AdGuard Home depende de la ruta de instalación."
    warn "Revisa /opt/AdGuardHome o el directorio que indicara el updater y elimínalo manualmente."
}

menu_adguard() {
    while true; do
        clear 2>/dev/null || true
        echo "==============================================="
        echo " 1) AdGuard Home (updater) — $(adguard_estado)"
        echo "==============================================="
        echo "  1) Instalar / reinstalar"
        echo "  2) Actualizar"
        echo "  3) Ejecutar / comprobar estado"
        echo "  4) Desinstalar (aviso)"
        echo "  0) Volver al menú principal"
        echo "==============================================="
        printf 'Opción: '
        read -r op
        case "$op" in
            1) adguard_instalar; pausa ;;
            2) adguard_actualizar; pausa ;;
            3) adguard_ejecutar; pausa ;;
            4) adguard_desinstalar; pausa ;;
            0) return ;;
            *) warn "Opción no válida."; pausa ;;
        esac
    done
}

#===============================================================================
# 2. Topologifi (mapa de red LuCI) — solo routers con apk (OpenWrt 25+).
#===============================================================================

topologifi_estado() {
    echo "luci-app-topologifi: $(estado_paquete luci-app-topologifi)"
}

topologifi_instalar() {
    if [ "$PKG" != "apk" ]; then
        err "Topologifi requiere apk (OpenWrt 25+). Este router usa '$PKG' — no compatible."
        return 1
    fi
    info "Topologifi — descarga de get.sh oficial (d1-m4ss/topologifi v1.1.2)..."
    descargar "$URL_TOPOLOGIFI_GET" /tmp/topologifi-get.sh || return 1
    sh /tmp/topologifi-get.sh
    rm -f /tmp/topologifi-get.sh
}

topologifi_actualizar() {
    if [ -z "$PKG" ]; then err "Sin gestor de paquetes."; return 1; fi
    info "Topologifi — apk update && upgrade luci-app-topologifi..."
    if [ "$PKG" = "apk" ]; then
        apk update && apk upgrade luci-app-topologifi
    else
        opkg update && opkg upgrade luci-app-topologifi
    fi
}

topologifi_desinstalar() {
    if [ -z "$PKG" ]; then err "Sin gestor de paquetes."; return 1; fi
    info "Topologifi — desinstalación de luci-app-topologifi..."
    if [ "$PKG" = "apk" ]; then
        apk del luci-app-topologifi
    else
        opkg remove luci-app-topologifi
    fi
}

menu_topologifi() {
    while true; do
        clear 2>/dev/null || true
        echo "==============================================="
        echo " 2) Topologifi — $(topologifi_estado)"
        echo "==============================================="
        echo "  1) Instalar (get.sh)"
        echo "  2) Actualizar (upgrade)"
        echo "  3) Desinstalar"
        echo "  0) Volver al menú principal"
        echo "==============================================="
        printf 'Opción: '
        read -r op
        case "$op" in
            1) topologifi_instalar; pausa ;;
            2) topologifi_actualizar; pausa ;;
            3) topologifi_desinstalar; pausa ;;
            0) return ;;
            *) warn "Opción no válida."; pausa ;;
        esac
    done
}

#===============================================================================
# 3. Triaje incidente CSA-2026-01 (GoodCloud) — obligatorio diario
#===============================================================================

csa_estado() {
    if [ -f /tmp/gl-helper-triage.sh ]; then
        echo "helper de triaje presente en /tmp"
    else
        echo "helper de triaje no descargado aún"
    fi
}

csa_ejecutar() {
    info "CSA-2026-01 — descarga del helper oficial de triaje..."
    descargar "$URL_CSA_TRIAGE" /tmp/gl-helper-triage.sh || return 1
    info "Ejecutando triaje diario obligatorio..."
    sh /tmp/gl-helper-triage.sh
}

csa_actualizar() {
    info "CSA-2026-01 — descarga y ejecución con --update..."
    descargar "$URL_CSA_TRIAGE" /tmp/gl-helper-triage.sh || return 1
    sh /tmp/gl-helper-triage.sh --update
}

menu_csa() {
    while true; do
        clear 2>/dev/null || true
        echo "==============================================="
        echo " 3) Triaje CSA-2026-01 — $(csa_estado)"
        echo "==============================================="
        echo "  1) Ejecutar triaje diario"
        echo "  2) Actualizar helper (--update)"
        echo "  0) Volver al menú principal"
        echo "==============================================="
        printf 'Opción: '
        read -r op
        case "$op" in
            1) csa_ejecutar; pausa ;;
            2) csa_actualizar; pausa ;;
            0) return ;;
            *) warn "Opción no válida."; pausa ;;
        esac
    done
}

#===============================================================================
# 4. GL-iNet_utils (toolkit comunitario)
#===============================================================================

glinet_utils_estado() {
    if [ -x /usr/sbin/glinet_utils ]; then
        echo "glinet_utils: instalado en /usr/sbin/glinet_utils"
    else
        echo "glinet_utils: no instalado"
    fi
}

glinet_utils_instalar() {
    info "GL-iNet_utils — descarga a /usr/sbin/glinet_utils..."
    descargar "$URL_GLINET_UTILS" /usr/sbin/glinet_utils || return 1
    chmod +x /usr/sbin/glinet_utils
    ok "Instalado. Ejecuta 'glinet_utils' para ver el menú del toolkit."
}

glinet_utils_actualizar() {
    glinet_utils_instalar
}

glinet_utils_ejecutar() {
    if [ -x /usr/sbin/glinet_utils ]; then
        /usr/sbin/glinet_utils
    else
        err "glinet_utils no está instalado. Instálalo primero (opción 1)."
    fi
}

glinet_utils_desinstalar() {
    if [ -f /usr/sbin/glinet_utils ]; then
        rm -f /usr/sbin/glinet_utils
        ok "glinet_utils eliminado de /usr/sbin."
    else
        warn "No existe /usr/sbin/glinet_utils."
    fi
}

menu_glinet_utils() {
    while true; do
        clear 2>/dev/null || true
        echo "==============================================="
        echo " 4) GL-iNet_utils — $(glinet_utils_estado)"
        echo "==============================================="
        echo "  1) Instalar"
        echo "  2) Actualizar"
        echo "  3) Ejecutar toolkit"
        echo "  4) Desinstalar"
        echo "  0) Volver al menú principal"
        echo "==============================================="
        printf 'Opción: '
        read -r op
        case "$op" in
            1) glinet_utils_instalar; pausa ;;
            2) glinet_utils_actualizar; pausa ;;
            3) glinet_utils_ejecutar ;;
            4) glinet_utils_desinstalar; pausa ;;
            0) return ;;
            *) warn "Opción no válida."; pausa ;;
        esac
    done
}

luci_theme_bootstrap_estado() {
    echo "luci-theme-bootstrap: $(estado_paquete luci-theme-bootstrap)"
}

luci_theme_bootstrap_instalar() {
    if [ -z "$PKG" ]; then err "Sin gestor de paquetes."; return 1; fi
    info "LuCI Theme Bootstrap — instalación con $PKG..."
    if [ "$PKG" = "apk" ]; then
        apk update && apk add luci-theme-bootstrap
    else
        opkg update && opkg install luci-theme-bootstrap
    fi
}

luci_theme_bootstrap_actualizar() {
    if [ -z "$PKG" ]; then err "Sin gestor de paquetes."; return 1; fi
    info "LuCI Theme Bootstrap — actualización con $PKG..."
    if [ "$PKG" = "apk" ]; then
        apk update && apk upgrade luci-theme-bootstrap
    else
        opkg update && opkg upgrade luci-theme-bootstrap
    fi
}

luci_theme_bootstrap_desinstalar() {
    if [ -z "$PKG" ]; then err "Sin gestor de paquetes."; return 1; fi
    info "LuCI Theme Bootstrap — desinstalación con $PKG..."
    if [ "$PKG" = "apk" ]; then
        apk del luci-theme-bootstrap
    else
        opkg remove luci-theme-bootstrap
    fi
}

menu_luci_theme_bootstrap() {
    while true; do
        clear 2>/dev/null || true
        echo "==============================================="
        echo " 8) LuCI Theme Bootstrap — $(luci_theme_bootstrap_estado)"
        echo "==============================================="
        echo "  1) Instalar"
        echo "  2) Actualizar"
        echo "  3) Desinstalar"
        echo "  0) Volver al menú principal"
        echo "==============================================="
        printf 'Opción: '
        read -r op
        case "$op" in
            1) luci_theme_bootstrap_instalar; pausa ;;
            2) luci_theme_bootstrap_actualizar; pausa ;;
            3) luci_theme_bootstrap_desinstalar; pausa ;;
            0) return ;;
            *) warn "Opción no válida."; pausa ;;
        esac
    done
}

fygc_version() {
    sed -n 's/^VERSION="\([^"]*\)"$/\1/p' "$FYGC_HELPER" 2>/dev/null | head -n 1
}

fygc_estado() {
    if [ ! -x "$FYGC_HELPER" ]; then
        echo "FYGC Helper: no instalado"
        return 0
    fi
    fygc_installed_version=$(fygc_version)
    if [ -n "$fygc_installed_version" ]; then
        echo "FYGC Helper: instalado (v$fygc_installed_version)"
    else
        echo "FYGC Helper: instalado (versión desconocida)"
    fi
}

fygc_compatible() {
    [ -s /etc/glversion ] && [ -s /www/gl_home.html ] && [ -s /usr/share/gl-ngx/oui-access.lua ] &&
        { [ -d /lib/apk/packages ] || [ -d /usr/lib/opkg/info ]; }
}

fygc_require() {
    if [ ! -x "$FYGC_HELPER" ]; then
        err "FYGC Helper no está instalado."
        return 1
    fi
    return 0
}

fygc_instalar() {
    if [ -x "$FYGC_HELPER" ]; then
        warn "FYGC Helper ya está instalado; usa el panel oficial para actualizarlo."
        return 1
    fi
    if ! fygc_compatible; then
        err "FYGC requiere un router GL.iNet con panel oficial y apk u opkg."
        return 1
    fi
    if ! command -v sha256sum >/dev/null 2>&1; then
        err "Falta sha256sum; no se puede verificar el instalador."
        return 1
    fi
    tmp=$(mktemp /tmp/fygc-installer.XXXXXX) || {
        err "No se pudo crear el archivo temporal del instalador."
        return 1
    }
    if ! descargar "$URL_FYGC_INSTALLER" "$tmp"; then
        rm -f "$tmp"
        return 1
    fi
    if ! printf '%s  %s\n' "$FYGC_INSTALLER_SHA256" "$tmp" | sha256sum -c -; then
        err "El SHA-256 no coincide; instalación cancelada."
        rm -f "$tmp"
        return 1
    fi
    info "Ejecutando el instalador oficial FYGC v$FYGC_INSTALLER_VERSION; GoodCloud permanece instalado."
    if sh "$tmp"; then
        rm -f "$tmp"
        ok "FYGC Helper instalado. Comprueba el estado antes de usar el panel oficial."
        return 0
    else
        rc=$?
        rm -f "$tmp"
        err "El instalador FYGC ha fallado (código $rc)."
        return "$rc"
    fi
}

fygc_status() {
    fygc_require || return 1
    "$FYGC_HELPER" status
}

fygc_verify() {
    fygc_require || return 1
    "$FYGC_HELPER" verify
}

fygc_check_update() {
    fygc_require || return 1
    "$FYGC_HELPER" check-update
}

fygc_preview_remove() {
    fygc_require || return 1
    "$FYGC_HELPER" remove --yes --dry-run
}

fygc_preview_restore() {
    fygc_require || return 1
    "$FYGC_HELPER" restore --dry-run
}

fygc_preferences() {
    fygc_mode=$1
    fygc_require || return 1
    case "$fygc_mode" in
        manual|notify|automatic) ;;
        *) err "Modo de seguimiento no válido: $fygc_mode"; return 1 ;;
    esac
    if [ "$fygc_mode" = automatic ]; then
        warn "La instalación automática diaria ejecuta código como root y no tiene rollback."
        printf '¿Activar la comprobación e instalación automática diaria? (s/N): '
        read -r fygc_resp
        case "$fygc_resp" in
            s|S|si|SI|sí|Sí|y|Y) ;;
            *) info "Cambio de seguimiento cancelado."; return 0 ;;
        esac
    fi
    if "$FYGC_HELPER" preferences "$fygc_mode"; then
        ok "Seguimiento FYGC configurado en modo '$fygc_mode'."
        return 0
    else
        rc=$?
        err "No se pudo cambiar el seguimiento FYGC (código $rc)."
        return "$rc"
    fi
}

menu_fygc() {
    while true; do
        clear 2>/dev/null || true
        echo "==============================================="
        echo " 9) FYGC Helper — $(fygc_estado)"
        echo "==============================================="
        echo "  1) Instalar (instalador oficial verificado)"
        echo "  2) Ver estado"
        echo "  3) Verificar instalación"
        echo "  4) Comprobar actualización"
        echo "  5) Vista previa: eliminar GoodCloud (dry-run)"
        echo "  6) Vista previa: restaurar GoodCloud (dry-run)"
        echo "  7) Seguimiento: manual"
        echo "  8) Seguimiento: diario con aviso"
        echo "  9) Seguimiento: diario automático"
        echo "  0) Volver al menú principal"
        echo "==============================================="
        printf 'Opción: '
        read -r op
        case "$op" in
            1) fygc_instalar; pausa ;;
            2) fygc_status; pausa ;;
            3) fygc_verify; pausa ;;
            4) fygc_check_update; pausa ;;
            5) fygc_preview_remove; pausa ;;
            6) fygc_preview_restore; pausa ;;
            7) fygc_preferences manual; pausa ;;
            8) fygc_preferences notify; pausa ;;
            9) fygc_preferences automatic; pausa ;;
            0) return ;;
            *) warn "Opción no válida."; pausa ;;
        esac
    done
}

#===============================================================================
# 5. Checklist post-flash de firmware
#===============================================================================

checklist_postflash() {
    clear 2>/dev/null || true
    echo "==============================================="
    echo " 5) CHECKLIST POST-FLASH (ejecuta 1->5 en secuencia)"
    echo "==============================================="
    printf '¿Ejecutar la secuencia completa ahora? (s/N): '
    read -r resp
    case "$resp" in
        s|S|si|SI|sí|Sí|y|Y)
            info "Paso 1/4: AdGuard Home (updater)..."
            adguard_actualizar || warn "AdGuard falló; continúo."
            pausa
            info "Paso 2/4: Topologifi (instalar/actualizar)..."
            if [ "$(estado_paquete luci-app-topologifi)" = "instalado" ]; then
                topologifi_actualizar || warn "Topologifi upgrade falló; continúo."
            else
                topologifi_instalar || warn "Topologifi install falló; continúo."
            fi
            pausa
            info "Paso 3/4: Triaje CSA-2026-01..."
            csa_ejecutar || warn "Triaje CSA falló; continúo."
            pausa
            info "Paso 4/5: GL-iNet_utils..."
            glinet_utils_actualizar || warn "GL-iNet_utils falló; continúo."
            pausa
            info "Paso 5/5: Seguridad post-CSA-2026-01 (regla 853 + anti-rebind)..."
            apply_853 || warn "Regla 853 no aplicada; continúo."
            apply_rebind || warn "Anti-rebind no aplicado (revisar AdGuardHome.yaml); continúo."
            echo
            echo "== Verificación manual pendiente =="
            echo " [ ] AdGuard Home responde en su puerto web"
            echo " [ ] LuCI muestra luci-app-topologifi"
            echo " [ ] Triaje CSA-2026-01 sin hallazgos críticos"
            echo " [ ] glinet_utils ejecuta sin errores"
            echo " [ ] Anti-rebind activo: $(check_rebind >/dev/null 2>&1 && echo SÍ || echo NO)"
            echo " [ ] Regla firewall puerto 853: $(check_853 >/dev/null 2>&1 && echo SÍ || echo NO)"
            echo " [ ] GoodCloud OFF: $(check_goodcloud >/dev/null 2>&1 && echo SÍ || echo NO)"
            echo " [ ] Sin puertos abiertos WAN"
            ;;
        *)
            info "Checklist cancelado."
            ;;
    esac
    pausa
}

#===============================================================================
# Menú principal
#===============================================================================

menu_principal() {
    primera=1
    while true; do
        # No limpiar en la primera pasada: conserva visible el resumen de estado
        if [ "$primera" -eq 0 ]; then
            clear 2>/dev/null || true
        fi
        primera=0
        echo "==============================================="
        echo "  menu-terceros.sh v$VERSION ($FECHA)"
        echo "  Router: principal (OpenWrt, LAN estándar)"
        echo "  Gestor de paquetes: ${PKG:-no detectado}"
        echo "==============================================="
        echo "  1) AdGuard Home (updater)"
        echo "  2) Topologifi (mapa red LuCI)"
        echo "  3) Triaje incidente CSA-2026-01"
        echo "  4) GL-iNet_utils (toolkit)"
        echo "  5) Checklist post-flash (1->4 + verificación)"
        echo "  6) Verificaciones de seguridad (post-CSA-2026-01)"
        echo "  7) Actualizar menu-terceros.sh (instala en /usr/sbin)"
        echo "  8) LuCI Theme Bootstrap"
        echo "  9) FYGC Helper (GoodCloud)"
        echo "  0) Salir"
        echo "==============================================="
        printf 'Opción: '
        read -r op
        case "$op" in
            "") ;;  # ENTER vacío: redibuja el menú sin aviso
            1) menu_adguard ;;
            2) menu_topologifi ;;
            3) menu_csa ;;
            4) menu_glinet_utils ;;
            5) checklist_postflash ;;
            6) menu_seguridad ;;
            7) menu_terceros_actualizar; pausa ;;
            8) menu_luci_theme_bootstrap ;;
            9) menu_fygc ;;
            0) info "Saliendo."; exit 0 ;;
            *) warn "Opción no válida."; pausa ;;
        esac
    done
}

#===============================================================================
# 6. Verificaciones de seguridad post-CSA-2026-01
#===============================================================================

adguard_yaml() {
    # localiza el AdGuardHome.yaml de la instalación manual
    # 0) override manual
    if [ -n "$ADGUARD_YAML" ] && [ -f "$ADGUARD_YAML" ]; then echo "$ADGUARD_YAML"; return 0; fi
    # 1) argumento -c del proceso AdGuardHome en ejecución
    pid=$(pgrep -f AdGuardHome | head -n 1)
    if [ -n "$pid" ]; then
        cmd=$(tr '\0' ' ' < "/proc/$pid/cmdline" 2>/dev/null)
        c=$(printf '%s' "$cmd" | sed -n 's/.*-c[[:space:]]\+\([^[:space:]]*\).*/\1/p')
        if [ -n "$c" ] && [ -f "$c" ]; then echo "$c"; return 0; fi
        # 2) directorio de trabajo del proceso
        wd=$(readlink "/proc/$pid/cwd" 2>/dev/null)
        if [ -n "$wd" ] && [ -f "$wd/AdGuardHome.yaml" ]; then echo "$wd/AdGuardHome.yaml"; return 0; fi
    fi
    # 3) rutas típicas
    for p in /etc/AdGuardHome.yaml /etc/AdGuardHome/AdGuardHome.yaml /opt/AdGuardHome/AdGuardHome.yaml /usr/bin/AdGuardHome/AdGuardHome.yaml /usr/AdGuardHome/AdGuardHome.yaml /root/AdGuardHome.yaml; do
        if [ -f "$p" ]; then echo "$p"; return 0; fi
    done
    # 4) búsqueda global (último recurso)
    find / -name 'AdGuardHome.yaml' 2>/dev/null | head -n 1
}

check_rebind() {
    y=$(adguard_yaml)
    if [ -z "$y" ]; then
        warn "No se localiza AdGuardHome.yaml."
        warn "Prueba en el router: pgrep -af AdGuardHome   (mira el argumento -c)"
        warn "o define ADGUARD_YAML=/ruta/AdGuardHome.yaml antes de ejecutar el menú."
        return 1
    fi
    if grep -Eq 'rebind_protection:[[:space:]]*true' "$y"; then
        ok "Anti-rebind ACTIVO en $y"
    else
        warn "Anti-rebind NO activo en $y"
        return 1
    fi
}

check_853() {
    if command -v uci >/dev/null 2>&1 && uci show firewall 2>/dev/null | grep -q '853'; then
        ok "Regla firewall puerto 853 presente"
    else
        warn "Sin regla firewall para el puerto 853 saliente"
        return 1
    fi
}

check_goodcloud() {
    if pgrep -f goodcloud >/dev/null 2>&1; then
        warn "GoodCloud sigue en ejecución — debe estar OFF"
        return 1
    else
        ok "GoodCloud no está en ejecución"
    fi
}

apply_rebind() {
    y=$(adguard_yaml)
    if [ -z "$y" ]; then err "No se localiza AdGuardHome.yaml"; return 1; fi
    if grep -Eq 'rebind_protection:[[:space:]]*true' "$y"; then
        ok "Anti-rebind ya estaba activo en $y"
        return 0
    fi
    if grep -Eq 'rebind_protection:' "$y"; then
        sed -i 's/rebind_protection:[[:space:]]*.*/rebind_protection: true/' "$y"
        ok "rebind_protection: true aplicado en $y"
    elif grep -Eq '^dns:' "$y"; then
        # inserta la clave dentro de la sección dns: (primer nivel bajo 'dns:')
        awk '{ print } /^dns:/ && !i { print "  rebind_protection: true"; i=1 }' "$y" > "$y.tmp" \
            && mv "$y.tmp" "$y" \
            && ok "rebind_protection: true insertado bajo 'dns:' en $y" \
            || { err "No se pudo modificar $y"; return 1; }
    else
        warn "No existe la clave rebind_protection ni la sección 'dns:' en $y."
        warn "Añádela a mano: dentro de 'dns:' ->  rebind_protection: true"
        return 1
    fi
    if command -v /etc/init.d/AdGuardHome >/dev/null 2>&1; then
        /etc/init.d/AdGuardHome restart && ok "AdGuard Home reiniciado."
    fi
}

apply_853() {
    if ! command -v uci >/dev/null 2>&1; then err "uci no disponible."; return 1; fi
    if uci show firewall 2>/dev/null | grep -q '853'; then
        ok "La regla del puerto 853 ya existe."
        return 0
    fi
    uci add firewall rule
    uci set firewall.@rule[-1].name='Allow-DoT-853'
    uci set firewall.@rule[-1].src='lan'
    uci set firewall.@rule[-1].dest='wan'
    uci set firewall.@rule[-1].dest_port='853'
    uci set firewall.@rule[-1].proto='tcp udp'
    uci set firewall.@rule[-1].target='ACCEPT'
    uci commit firewall
    /etc/init.d/firewall reload 2>/dev/null || fw3 reload 2>/dev/null
    ok "Regla firewall puerto 853 (TCP/UDP, lan->wan) creada y aplicada."
}

menu_seguridad() {
    while true; do
        clear 2>/dev/null || true
        echo "==============================================="
        echo " 6) Verificaciones de seguridad (post-CSA-2026-01)"
        echo "==============================================="
        echo "  1) Ver estado (anti-rebind / puerto 853 / GoodCloud)"
        echo "  2) Activar anti-rebind en AdGuard Home"
        echo "  3) Crear regla firewall puerto 853 saliente (DoT)"
        echo "  0) Volver al menú principal"
        echo "==============================================="
        printf 'Opción: '
        read -r op
        case "$op" in
            "") ;;
            1) check_rebind; check_853; check_goodcloud; pausa ;;
            2) apply_rebind; pausa ;;
            3) apply_853; pausa ;;
            0) return ;;
            *) warn "Opción no válida."; pausa ;;
        esac
    done
}

#===============================================================================
# Resumen de estado al arranque
#===============================================================================

resumen_estado() {
    echo
    echo "== Estado de las herramientas gestionadas =="
    echo "  1) AdGuard Home      : $(adguard_estado)"
    echo "  2) Topologifi        : $(topologifi_estado)"
    echo "  3) Triaje CSA-2026-01 : $(csa_estado)"
    echo "  4) GL-iNet_utils     : $(glinet_utils_estado)"
    echo "  8) LuCI Theme Bootstrap: $(luci_theme_bootstrap_estado)"
    echo "  9) FYGC Helper       : $(fygc_estado)"
    echo "============================================"
    echo
}

#===============================================================================
# Main
#===============================================================================

main() {
    check_root
    detect_pkg_manager
    info "menu-terceros.sh v$VERSION ($FECHA) — gestor de paquetes: ${PKG:-ninguno}"
    resumen_estado
    menu_principal
}

main "$@"
