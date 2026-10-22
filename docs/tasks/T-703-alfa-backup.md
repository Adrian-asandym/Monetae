# T-703 · Respaldos de la BD de alfa (ALFA-BACKUP = A)

> Lee primero `docs/STATUS.md`, `AGENTS.md`, `docs/deploy-alfa.md` y `docs/decisions/009-*.md` (punto g).

- **Agente:** Codex `gpt-6.1-sol`, esfuerzo medium.
- **Rama:** `codex/T-703-alfa-backup`, sale de `master-dev`.
- **Decisión:** Adrian, 2026-10-21 (ALFA-BACKUP = A): `pg_dump` **diario**, en una carpeta local del VPS **fuera del repo y de Docker**, permisos `600` (carpeta `700`), se guardan **7 diarios + 4 semanales**. La copia fuera del VPS queda para más adelante (déjalo documentado como paso futuro, sin implementarlo).
- **Repositorio público:** solo marcadores (`<RUTA_PRODUCCION>`, `<USUARIO_ADMIN>`, `<USUARIO_DEV>`…). Nada de dominios, IPs, usuarios ni secretos reales.

## Contexto
- Alfa corre en `<RUTA_PRODUCCION>` con el **Docker del sistema** (`sudo docker compose --env-file <RUTA_PRODUCCION>/.env -f infra/docker-compose.yml …`), servicio `db` = `postgres:16` sin puertos publicados. Los agentes **no** tienen acceso a producción: entregas scripts, unidades y guía; Adrian los instala como `<USUARIO_ADMIN>`.
- En desarrollo (`<USUARIO_DEV>`) hay Docker **rootless** (`docker compose`, sin sudo). El script debe funcionar en ambos: el comando de Docker es configurable.
- `docs/deploy-alfa.md` dice «la política de respaldos está pendiente (ADR-009 g)». RF-42 de `docs/SPEC.md`.

## Qué hacer
1. `infra/backup/monetae-backup.sh` (bash, `set -euo pipefail`, `umask 077`):
   - Opciones (con valores por defecto documentados): `--project-dir` (raíz del clon), `--env-file`, `--backup-dir` (por defecto `/var/backups/monetae`), `--keep-daily 7`, `--keep-weekly 4`, `--weekly-day 7` (domingo, `date +%u`), `--docker "<cmd>"` (por defecto `docker`; en producción `sudo` no hace falta porque el servicio corre como root). Variable `MONETAE_BACKUP_NOW` (solo para pruebas) para fijar la fecha y probar la rotación.
   - `pg_dump -Fc` **dentro** del contenedor `db` (`compose exec -T db sh -c 'pg_dump -U "$POSTGRES_USER" -d "$POSTGRES_DB" -Fc'`), así no se leen secretos en el host. Escribe a un temporal y lo renombra al final (`daily/monetae-YYYYmmddTHHMMSS.dump`); nunca deja un archivo a medias con nombre final.
   - Valida el respaldo con `pg_restore --list` (dentro del contenedor, por stdin) y falla si está vacío o corrupto.
   - El día semanal, además lo copia (o enlace duro) a `weekly/`.
   - Rotación: deja solo los N más recientes de cada carpeta; nunca borra fuera de `daily/` y `weekly/`; nunca borra si el respaldo de hoy falló.
   - Salida en una línea por paso (va a journald) y código ≠ 0 ante cualquier fallo.
2. `infra/backup/monetae-backup-verify.sh <dump>`: restaura el respaldo en una **BD temporal** del mismo servidor (`monetae_restore_check_<pid>`), cuenta filas de tablas clave (usuarios, cuentas, transacciones, presupuestos, metas), imprime el resumen y **borra la BD temporal** siempre (trap). No toca la BD real.
3. Unidades systemd de sistema en `infra/backup/`: `monetae-backup.service` (oneshot, `Nice`/`IOSchedulingClass=idle`, rutas con marcadores o `EnvironmentFile`) y `monetae-backup.timer` (diario 03:30 hora de Lima, `Persistent=true`, `RandomizedDelaySec` pequeño).
4. `docs/backup-alfa.md` (español, solo marcadores): instalación paso a paso como `<USUARIO_ADMIN>` (crear carpeta 700, copiar unidades, `systemctl enable --now`), cómo ver el último resultado (`systemctl list-timers`, `journalctl -u`), **cómo restaurar** (a una BD temporal para comprobar, y el procedimiento completo de restauración de alfa con la app parada), respaldo manual antes de actualizar, y «copia externa: pendiente». Enlázalo desde `docs/deploy-alfa.md` (sustituye las dos menciones de «pendiente») y anota la decisión en el punto g de ADR-009.

## Archivos permitidos
`infra/backup/**` (nuevos), `docs/backup-alfa.md` (nuevo), `docs/deploy-alfa.md`, `docs/decisions/009-*.md`. **No** toques el compose, el backend ni la UI. Otro archivo: pregunta (`ask`).

## Criterios de aceptación
1. Probado contra una pila de desarrollo **propia** (`COMPOSE_PROJECT_NAME=monetae-t703`, `MONETAE_DB_PORT=5446`; nunca `monetae-review` ni el 8090/8091) con datos creados por ti (p. ej. las migraciones + un usuario de prueba): respaldo creado con permisos 600, `pg_restore --list` válido, `monetae-backup-verify.sh` restaura y cuenta filas, y la BD temporal ya no existe al terminar.
2. Rotación probada con `MONETAE_BACKUP_NOW` simulando ≥ 10 días: quedan exactamente 7 diarios y los semanales correctos; un fallo simulado (p. ej. contenedor parado) devuelve ≠ 0 y no borra nada.
3. `bash -n` en los scripts; `shellcheck` sin avisos si está disponible (p. ej. `uvx --from shellcheck-py shellcheck`); `systemd-analyze verify` de las unidades si está disponible (si no, dilo).
4. Al terminar, baja tu pila con `down -v` y borra tus respaldos de prueba.
5. Un commit `feat(infra): daily pg_dump backups with rotation (T-703)`, sin push, sin merge ni rebase sobre `master-dev`. `worker_done` con archivos tocados y la salida de las pruebas.

## Entorno
`export PATH="$HOME/.local/bin:$PATH"`. Copia `.env.example` a `.env` para tu pila y bórralo al terminar (nunca lo subas).
