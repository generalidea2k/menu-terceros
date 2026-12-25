# Herramientas de terceros instaladas — detalle y comandos

Fecha: 09-dic-2026 · Router principal (OpenWrt 25.12, **apk**, ARM64), LAN estándar

> Nota: los nodos secundarios con base 23.05 (opkg) **NO son compatibles con Topologifi**.

## 1. AdGuard Home (updater manual)

- **Origen:** `app.gl-i.net/adguard` (Admon) — repo upstream: `admonstrator/glinet-adguard-updater`
- **Instalado a mano vía updater**, no el paquete de fábrica.
- **Comandos clave (desde el menú):**
  ```sh
  wget -q https://app.gl-i.net/adguard -O update-adguardhome.sh && sh update-adguardhome.sh
  ```
- **Estado:** `/etc/init.d/AdGuardHome status`
- Pendiente de seguridad (fuera del script): anti-rebind (`rebind_protection: true` en `AdGuardHome.yaml` + lista rebind.txt de HaGeZi).

## 2. Topologifi (mapa de red LuCI)

- **Origen:** `d1-m4ss/topologifi` v1.1.2
- **Instalar:** `get.sh` → `https://raw.githubusercontent.com/d1-m4ss/topologifi/main/get.sh`
- **Actualizar:**
  ```sh
  apk update && apk upgrade luci-app-topologifi
  ```
- **Desinstalar:**
  ```sh
  apk del luci-app-topologifi
  ```

## 3. Triaje incidente CSA-2026-01 (GoodCloud, nov-2026)

- **Origen:** `admonstrator/glinet-csa-2026-01` — helper oficial: `app.gl-i.net/csa-2026-01-fix`
- **Obligatorio diario.** Comandos:
  ```sh
  curl -fsSL https://app.gl-i.net/csa-2026-01-fix -o gl-helper-triage.sh && sh gl-helper-triage.sh
  # actualizar el helper:
  sh gl-helper-triage.sh --update
  ```
- Routers ya limpiados y actualizados tras el incidente.

## 4. GL-iNet_utils (toolkit comunitario)

- **Origen:** `GLiNet-Community-Scripts/GL-iNet_utils`
- **Instalar/actualizar:**
  ```sh
  wget -O /usr/sbin/glinet_utils https://raw.githubusercontent.com/GLiNet-Community-Scripts/GL-iNet_utils/main/glinet_utils.sh && chmod +x /usr/sbin/glinet_utils
  ```
- **Ejecutar:** `glinet_utils`
- **Precaución:** el terminal web (ttyd) solo activarlo cuando se necesite.

## 5. Checklist post-flash de firmware

Ejecutado por el menú (opción 5), en secuencia 1→4, más verificación manual:

- [ ] AdGuard Home responde en su puerto web
- [ ] LuCI muestra luci-app-topologifi
- [ ] Triaje CSA-2026-01 sin hallazgos críticos
- [ ] glinet_utils ejecuta sin errores
- [ ] GoodCloud OFF, sin puertos abiertos WAN

## 8. LuCI Theme Bootstrap

- **Paquete:** `luci-theme-bootstrap`.
- **Estado:** sección 8 del menú; muestra `instalado` o `no instalado` mediante `apk` u `opkg`.
- **Instalar:** `apk update && apk add luci-theme-bootstrap` o `opkg update && opkg install luci-theme-bootstrap`.
- **Actualizar:** `apk update && apk upgrade luci-theme-bootstrap` o `opkg update && opkg upgrade luci-theme-bootstrap`.
- **Desinstalar:** `apk del luci-theme-bootstrap` o `opkg remove luci-theme-bootstrap`.
- Estas operaciones gestionan el paquete, pero no cambian el tema activo configurado en LuCI.

## Seguridad transversal (post-CSA-2026-01)

- Dominios de descarga permitidos (lista blanca del script): `app.gl-i.net`, `raw.githubusercontent.com`, `github.com`.
- Regla firewall pendiente: puerto 853 saliente (DoT bypass).
- Lista HaGeZi completa bypass ya activa.
