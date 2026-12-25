# Changelog — menu-terceros.sh

## 1.3.0 — 25-dic-2026

- **Nueva opción 9 — FYGC Helper v1.0.4**: instalación mediante el instalador oficial con SHA-256 verificado, estado, `verify`, `check-update` y vistas previas `dry-run` de GoodCloud.
- **Seguimiento FYGC**: modos `manual`, `notify` y `automatic`; el modo automático solicita confirmación por instalar actualizaciones diarias como root sin rollback.
- Las acciones reales de eliminación/restauración de GoodCloud y la desinstalación de FYGC se dejan exclusivamente en el panel oficial.
- README y documentación actualizados con requisitos, seguridad y procedimiento de mantenimiento del instalador fijado.

## 1.2.0 — 20-dic-2026

- **Nueva sección 8 — LuCI Theme Bootstrap**: comprueba si `luci-theme-bootstrap` está instalado y permite instalarlo, actualizarlo y desinstalarlo.
- Compatible con `apk` (`add`, `upgrade`, `del`) y `opkg` (`install`, `upgrade`, `remove`).
- El resumen de arranque incluye el estado del paquete; las operaciones no cambian el tema activo de LuCI.

## 1.1.0 — 20-dic-2026

- **Nueva opción 7 del menú principal**: instala o actualiza `/usr/sbin/menu-terceros.sh` desde el repo oficial y reinicia el menú con la nueva versión.
- La descarga se realiza en un archivo temporal del mismo directorio; se comprueba que no esté vacía, que tenga sintaxis shell válida y que declare una `VERSION` antes de sustituir la copia instalada.
- Si la versión descargada ya está instalada, no se modifica el archivo.

## 1.0.0 — 09-dic-2026

- Versión inicial del proyecto.
- Menú interactivo único con 5 secciones:
  1. AdGuard Home (updater oficial `app.gl-i.net/adguard`)
  2. Topologifi v1.1.2 (install vía `get.sh`, upgrade vía apk, desinstalación)
  3. Triaje incidente CSA-2026-01 (helper oficial, ejecución diaria + `--update`)
  4. GL-iNet_utils (instala/actualiza en `/usr/sbin/glinet_utils`)
  5. Checklist post-flash (secuencia 1→4 + verificación manual)
- Autodetección de root y de gestor de paquetes (`apk` / `opkg`).
- Lista blanca de dominios de descarga (post-CSA-2026-01): `app.gl-i.net`, `raw.githubusercontent.com`, `github.com`; toda URL se valida antes de descargar.
- Sin credenciales ni datos sensibles en el repo.

## Decisiones — 09-dic-2026

- **Repo público + URL raw directa**: el repo `generalidea2k/menu-terceros` es público; el router descarga con `wget` desde `raw.githubusercontent.com` sin token ni credenciales. Nada sensible en el repo (sin credenciales ni IPs privadas). El gist privado queda archivado como alternativa (`publish-gist.sh`) por si el repo vuelve a privado.

## 1.0.8 — 09-dic-2026

- **Fix**: `apply_rebind` ahora inserta `rebind_protection: true` automáticamente bajo la sección `dns:` del YAML (p. ej. `/etc/AdGuardHome/config.yaml` en GL.iNet) cuando la clave no existe; antes solo la modificaba si ya estaba.

## 1.0.7 — 09-dic-2026

- **Fix**: `adguard_yaml()` ahora localiza `AdGuardHome.yaml` leyendo el argumento `-c` del proceso AdGuardHome (`/proc/<pid>/cmdline`), luego su directorio de trabajo, rutas típicas y `find`. Override manual: `ADGUARD_YAML=/ruta/AdGuardHome.yaml`.

## 1.0.6 — 09-dic-2026

- **Checklist post-flash (opción 5) ampliado a 1→5**: el paso 5 aplica automáticamente la regla firewall puerto 853 (`apply_853`) y el anti-rebind en AdGuard (`apply_rebind`), y la verificación manual muestra el estado real de rebind / 853 / GoodCloud.

## 1.0.5 — 09-dic-2026

- **Nueva sección 6 del menú — Verificaciones de seguridad (post-CSA-2026-01)**:
  - Ver estado: anti-rebind en `AdGuardHome.yaml`, regla firewall puerto 853 y GoodCloud en ejecución.
  - Activar `rebind_protection: true` en AdGuard Home (con reinicio del servicio).
  - Crear regla firewall lan→wan puerto 853 TCP/UDP vía `uci` (DoT saliente).

## 1.0.4 — 09-dic-2026

- **Fix**: el resumen de estado al arranque ya no lo borra el `clear` del menú (solo se limpia desde la segunda pasada).
- **Fix**: pulsar ENTER sin opción ya no muestra "Opción no válida"; simplemente redibuja el menú.

## 1.0.3 — 09-dic-2026

- **Anonimización de la versión pública**: eliminadas todas las referencias identificables (nombre del propietario, modelo de router, IP LAN, ubicaciones). Los comandos SSH usan el marcador `<ROUTER_LAN_IP>`.

## 1.0.2 — 09-dic-2026

- **Nuevo**: al arrancar, el script muestra un resumen del estado de las 4 herramientas gestionadas (AdGuard Home, Topologifi, triaje CSA-2026-01, GL-iNet_utils) antes del menú principal.

## 1.0.1 — 09-dic-2026

- **FIX crítico**: eliminados los finales de línea CRLF (Windows) de todos los archivos; en OpenWrt/ash producían `not found` en las funciones y `syntax error` al ejecutar. Verificación: `grep -rl $'\r' .` debe devolver vacío antes de cada push.
- README actualizado al flujo de repo público (URL raw directa, sin gist).
