# Monetae
Gestor personal de ingresos y gastos basado en Cashew (GPL-3.0). Préstamos como libro mayor y suscripciones archivables

> **Proyecto en pausa desde el 2026-11-20** (presupuesto): el VPS se canceló. Todo el trabajo está en la rama
> **`master-dev`** de GitHub; `main` va unos commits por detrás (lo publicado en alfa). El estado completo, las
> decisiones y lo pendiente están en [`docs/STATUS.md`](docs/STATUS.md): **léelo primero al retomar**.
>
> Repositorio público: aquí solo hay marcadores (`<DOMINIO_ALFA>`, `<RUTA_PRODUCCION>`, `<USUARIO_ADMIN>`,
> `<USUARIO_DEV>`, `<IP_VPS>`…), nunca valores reales ni secretos.

## Qué hay en el repositorio

| Carpeta | Contenido |
|---|---|
| `services/api` | Backend FastAPI + SQLAlchemy + Alembic (PostgreSQL 16), con su [README](services/api/README.md) |
| `apps/web` | UI Flutter Web fiel a Cashew, con su [README](apps/web/README.md) |
| `infra/` | Docker Compose (`db`, `api`, `web` con nginx), override de desarrollo y respaldos (`infra/backup/`) |
| `docs/` | `STATUS.md`, `SPEC.md`, `ARCHITECTURE.md`, ADR en `decisions/`, tareas en `tasks/`, contrato `api/openapi.json` |
| `AGENTS.md`, `CLAUDE.md` | Contrato de los agentes y rol del coordinador (protocolo de sesión en `CLAUDE.md` §10) |

## Antes de cancelar el VPS (lo hace `<USUARIO_ADMIN>`)

Lo que no está en git **se pierde con el VPS**. Guardar en la laptop, en una carpeta privada y **nunca en el repositorio**:

1. **Un respaldo de la BD de alfa** (tus datos). Sacarlo y verificarlo según [`docs/backup-alfa.md`](docs/backup-alfa.md)
   («Antes de actualizar»). Si los respaldos no se llegaron a instalar, uno manual:
   ```bash
   cd <RUTA_PRODUCCION>
   sudo docker compose --env-file <RUTA_PRODUCCION>/.env -f infra/docker-compose.yml exec -T db \
     sh -eu -c 'pg_dump -U "$POSTGRES_USER" -Fc "$POSTGRES_DB"' > ~/monetae-final.dump
   sudo git -C <RUTA_PRODUCCION> log -1 --format=%H   # anotar el commit: el dump es compatible con esas migraciones
   ```
   Descargarlo con `scp <USUARIO_ADMIN>@<IP_VPS>:monetae-final.dump .` y borrarlo del servidor.
2. **Configuración no versionada:** el `.env` de producción (secretos; también se pueden generar nuevos al volver),
   el `/etc/caddy/Caddyfile` y `/etc/monetae/backup.conf` si existe.
3. En **Cloudflare**, quitar o pausar el registro DNS de `<DOMINIO_ALFA>` para que no apunte a una IP que se reasigne.

## Desarrollo local (laptop, sin VPS)

Requisitos: Docker con Compose, [uv](https://docs.astral.sh/uv/) (Python ≥ 3.12) y Flutter **3.47.x** (Dart ≥ 3.13.5).

```bash
git clone --branch master-dev https://github.com/Adrian-asandym/Monetae.git && cd Monetae
(cd apps/web && flutter pub get && flutter build web --release)
cp .env.example .env
sed -i 's/^MONETAE_COOKIE_SECURE=true$/MONETAE_COOKIE_SECURE=false/' .env   # solo para HTTP local
docker compose -f infra/docker-compose.yml up -d --build db api web
# Usuario de la app (la contraseña se pide por la terminal):
docker compose -f infra/docker-compose.yml exec api python -m monetae.cli create-user --email <CORREO>
```

Abrir `http://localhost:8090`. La API aplica las migraciones al arrancar. Para probar el backend y la UI, ver los
comandos de verificación de [`docs/STATUS.md`](docs/STATUS.md) §9 (ruff, mypy, pytest con BD propia, `dart analyze`,
`flutter test`). Si los archivos quedan con permisos restrictivos (umask 077): `chmod -R a+rX apps/web/build infra/web`.

## Volver a levantar la app en un VPS nuevo

Mismo esquema que alfa (ADR-009): navegador → Cloudflare → Caddy en el host → `127.0.0.1:8090` → Docker (`web`, `api`, `db`).

### 1. Preparar el VPS (AlmaLinux 10)

Como root o `<USUARIO_ADMIN>` (con sudo):
- Docker CE del repositorio oficial (`docker-ce.repo` de RHEL) con `docker-ce-rootless-extras fuse-overlayfs shadow-utils iptables`,
  y `systemctl enable --now docker` (= Docker de **producción**). Además: `git xz zip which file jq tmux nodejs npm gh`.
- Caddy con `dnf` desde el COPR oficial (`@caddy/caddy`). firewalld y SELinux se quedan activos.
- Usuario **`<USUARIO_DEV>`** para desarrollo y agentes: **sin sudo y fuera del grupo `docker`** (ese grupo equivale a root),
  con entradas en `/etc/subuid` y `/etc/subgid`, y `loginctl enable-linger <USUARIO_DEV>`.

Como `<USUARIO_DEV>` (entrando por SSH, no con `su`), solo si se va a desarrollar o compilar la web en el VPS:
- Docker rootless: `dockerd-rootless-setuptool.sh install`, `DOCKER_HOST=unix:///run/user/$(id -u)/docker.sock`,
  `systemctl --user enable --now docker`.
- uv, Flutter 3.47.x en `~/flutter`, y los agentes (Codex CLI con prefijo npm `~/.local`, Claude Code, `gh`, Orca).
- Comprobar la separación: `<USUARIO_DEV>` debe recibir «permission denied» en `/var/run/docker.sock`.

### 2. Desplegar

Seguir el runbook [`docs/deploy-alfa.md`](docs/deploy-alfa.md), pasos 1–10: clon de `main` en `<RUTA_PRODUCCION>`,
`.env` desde `.env.alfa.example` (secretos nuevos con `token_urlsafe`), web compilada como `<USUARIO_DEV>`, `docker compose up`,
verificación en `127.0.0.1:8090`, usuario de la app por CLI, firewall (solo http/https), DNS en Cloudflare,
Caddyfile **con la corrección de IP real del paso 9** (`client_ip_headers CF-Connecting-IP`) y prueba final con
SSL/TLS de Cloudflare en **Full (strict)**.

> Para desplegar lo más reciente, antes hay que pasar `master-dev` a `main` (gate **G10** de `docs/STATUS.md`).

### 3. Recuperar los datos

Con el dump guardado antes de cancelar: copiarlo al VPS nuevo (carpeta `700`, archivo `600`) y seguir
«Restauración completa de alfa» en [`docs/backup-alfa.md`](docs/backup-alfa.md). Usar un código con migraciones
**iguales o posteriores** al commit anotado: la API aplica las que falten al arrancar.

### 4. Respaldos

Instalar el servicio y el timer de `infra/backup/` según [`docs/backup-alfa.md`](docs/backup-alfa.md) (pg_dump diario
03:30 Lima, 7 diarios + 4 semanales) **antes** de cargar datos reales o importar desde Cashew.

### 5. Retomar el trabajo con los agentes

Abrir Claude Code en el repositorio (rama `master-dev`) y decir «Continuemos con el trabajo» (`CLAUDE.md` §10, Comando 2).
El coordinador contrasta `docs/STATUS.md` con el estado real y propone el plan. Los Runs y gates de Orca del VPS anterior
no existen en un entorno nuevo: se crea un Run nuevo.

## Licencia

GPL-3.0 (ver [`LICENSE`](LICENSE)); deriva de Cashew.
