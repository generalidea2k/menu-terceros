# menu-terceros

Script único con menú interactivo (`menu-terceros.sh`) que centraliza la instalación, actualización, ejecución y desinstalación de todas las herramientas de terceros que se usan en el router principal, además del checklist post-flash de firmware.

- **Fecha:** 20-dic-2026
- **Versión:** 1.2.0

## Requisitos

- Ejecutar **en el propio router, como root**, por SSH: `ssh root@<ROUTER_LAN_IP>`
- Conexión a internet en el router
- Gestor de paquetes `apk` (OpenWrt 25+) u `opkg` (24.10-). El script autodetecta root y el gestor.

## Instalación en el router

Elige una:

**Desde PC (scp):**
```sh
scp menu-terceros.sh root@<ROUTER_LAN_IP>:/tmp/
ssh root@<ROUTER_LAN_IP>
sh /tmp/menu-terceros.sh
```

**wget directo desde el repo público (método actual — sin credenciales en el router):**

El repo es **público**, así que la URL raw no necesita login ni token:

```sh
# en el router (root):
wget -qO /tmp/menu-terceros.sh \
  https://raw.githubusercontent.com/generalidea2k/menu-terceros/main/menu-terceros.sh \
  && sh /tmp/menu-terceros.sh
```

> ⚠️ El script debe descargarse siempre con finales de línea Unix (LF). Si se edita en Windows, convertir antes de subir: `sed -i 's/\r$//' menu-terceros.sh`.

**Instalación permanente:**
```sh
scp menu-terceros.sh root@<ROUTER_LAN_IP>:/usr/sbin/
ssh root@<ROUTER_LAN_IP> "chmod +x /usr/sbin/menu-terceros.sh"
# y luego, en el router:
menu-terceros.sh
```

### Autoactualización

Ejecuta `menu-terceros.sh` y selecciona **7) Actualizar menu-terceros.sh**. La opción descarga `main` desde el repo oficial, comprueba que el archivo no esté vacío, que tenga sintaxis shell válida y que declare una `VERSION`, y lo instala en `/usr/sbin/menu-terceros.sh`. Después reinicia el menú con la nueva versión.

Si solo existe una copia temporal en `/tmp`, la opción 7 crea la copia permanente. Si la versión descargada ya está instalada o la descarga no supera las comprobaciones, no sustituye el archivo existente.

La actualización confía en el repo oficial: la comprobación de sintaxis no equivale a una firma criptográfica.

## Herramientas que gestiona

| # | Herramienta | Origen | Notas |
|---|-------------|--------|-------|
| 1 | AdGuard Home (updater) | `app.gl-i.net/adguard` (Admon) | Instalado a mano, no el paquete de fábrica |
| 2 | Topologifi (mapa red LuCI) | `d1-m4ss/topologifi` v1.1.2 | Solo routers con apk (OpenWrt 25+) |
| 3 | Triaje incidente CSA-2026-01 | `admonstrator/glinet-csa-2026-01` | Obligatorio diario post-incidente GoodCloud |
| 4 | GL-iNet_utils (toolkit) | `GLiNet-Community-Scripts/GL-iNet_utils` | Terminal web (ttyd) solo cuando haga falta |
| 5 | Checklist post-flash | propio | Ejecuta 1→4 en secuencia + verificación manual |
| 6 | Verificaciones de seguridad | propio | Anti-rebind en AdGuard, regla firewall puerto 853, check GoodCloud OFF |
| 7 | Autoactualización del menú | `generalidea2k/menu-terceros` | Instala o actualiza `/usr/sbin/menu-terceros.sh` |
| 8 | LuCI Theme Bootstrap | `luci-theme-bootstrap` | Estado, instalación, actualización y desinstalación con `apk` u `opkg` |

Detalle por herramienta y comandos en [docs/terceros-instalados.md](docs/terceros-instalados.md).

## Seguridad (post-incidente GoodCloud CSA-2026-01)

- El script **solo descarga de dominios de la lista blanca**: `app.gl-i.net`, `raw.githubusercontent.com`, `github.com`. Toda URL se valida antes de descargar (el incidente usó dominios imitadores).
- No exponer el router a internet (GoodCloud OFF, sin puertos abiertos WAN).
- No incluir credenciales ni IPs públicas sensibles en el repo. Si se comparte la URL raw, usar **gist privado**.

## Flujo de trabajo con GitHub (repo público)

1. El repo `menu-terceros` es **público** y es la fuente de verdad: `menu-terceros.sh` + `README.md` + `docs/`.
2. Tras cada commit/push, selecciona la opción 7 del menú en el router. Como alternativa manual (sin credenciales, URL raw pública):
   ```sh
   wget -qO /tmp/menu-terceros.sh \
     https://raw.githubusercontent.com/generalidea2k/menu-terceros/main/menu-terceros.sh \
     && sh /tmp/menu-terceros.sh
   ```
3. Versionar con fecha en los comentarios del script y en [docs/changelog.md](docs/changelog.md).
4. **Antes de cada push**, comprobar que no hay finales de línea CRLF (da errores en OpenWrt):
   ```sh
   grep -rl $'\r' . && echo "¡CRLF detectado!" || echo "OK"
   ```

> Alternativa archivada: `publish-gist.sh` publica el script en un gist secreto (útil si el repo vuelve a privado). Con el repo público no es necesario.

## Estructura del repo

```
menu-terceros/
├── menu-terceros.sh          # script principal (único ejecutable)
├── README.md                 # este archivo
└── docs/
    ├── terceros-instalados.md # detalle por herramienta + comandos
    └── changelog.md          # cambios del script por fecha
```
