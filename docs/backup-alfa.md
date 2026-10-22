# Respaldos y restauración de alfa

Decisión **ALFA-BACKUP = A**, Adrian, 2026-10-21 (ADR-009 g; RF-42): `pg_dump -Fc` diario, **7 diarios + 4 semanales**, los domingos. Los dumps quedan en el host, fuera del repositorio y del almacenamiento de Docker: `/var/backups/monetae/{daily,weekly}`. Directorios `700`, archivos `600`, propietario root en producción. No contienen solo movimientos: incluyen toda la BD, usuarios, sesiones y migraciones; tratarlos como datos privados.

Los agentes entregan estos archivos y prueban con datos sintéticos. **La instalación y la comprobación en producción las realiza `<USUARIO_ADMIN>`** con Docker del sistema. No se ha instalado nada en alfa como parte de T-703.

## Instalación como `<USUARIO_ADMIN>`

1. Actualizar el clon de producción a la versión que incluya `infra/backup/`. Verificar que ese clon y sus scripts solo sean modificables por administradores de producción: el servicio ejecutará código de allí como root. Se requieren Bash, Docker Compose, `flock` (util-linux), GNU coreutils y findutils; PostgreSQL y sus herramientas se usan desde `postgres:16`.
2. Preparar directorios y configuración (no contiene contraseñas). Sustituir `<RUTA_PRODUCCION>` por la ruta absoluta, conservando las comillas:

```bash
sudo install -d -m 700 /var/backups/monetae /var/backups/monetae/daily /var/backups/monetae/weekly
sudo install -d -m 700 /etc/monetae
sudo install -m 600 /dev/null /etc/monetae/backup.conf
sudoedit /etc/monetae/backup.conf
```

Contenido de `/etc/monetae/backup.conf`:

```ini
MONETAE_PROJECT_DIR="<RUTA_PRODUCCION>"
MONETAE_ENV_FILE="<RUTA_PRODUCCION>/.env"
MONETAE_BACKUP_DIR="/var/backups/monetae"
MONETAE_DOCKER="/usr/bin/docker"
```

El proyecto Compose debe ser **el mismo que se usó al desplegar alfa**. Por defecto el compose declara `name: monetae`. Si alfa se desplegó con otro `COMPOSE_PROJECT_NAME`, añadirlo al archivo anterior; no elegir uno nuevo. No configurar `MONETAE_BACKUP_NOW` en producción.

3. Instalar las unidades de sistema y hacer el primer respaldo:

```bash
sudo install -m 644 <RUTA_PRODUCCION>/infra/backup/monetae-backup.service /etc/systemd/system/
sudo install -m 644 <RUTA_PRODUCCION>/infra/backup/monetae-backup.timer /etc/systemd/system/
sudo systemd-analyze verify /etc/systemd/system/monetae-backup.service /etc/systemd/system/monetae-backup.timer
sudo systemctl daemon-reload
sudo systemctl start monetae-backup.service
sudo systemctl enable --now monetae-backup.timer
```

El servicio es `oneshot`, corre como root, con `Nice=19`, E/S idle y límite de una hora. No necesita `sudo` dentro del comando Docker. El timer corre a las **03:30 de America/Lima**, con retraso aleatorio de hasta cinco minutos; `Persistent=true` recupera una ejecución pendiente tras apagar el VPS. No depende de la zona horaria configurada en el host.

4. Consultar el resultado y comprobar una restauración temporal:

```bash
sudo systemctl list-timers --all monetae-backup.timer
sudo systemctl status monetae-backup.service
sudo systemctl show monetae-backup.service -p Result -p ExecMainStatus
sudo journalctl -u monetae-backup.service -n 50 --no-pager
sudo bash <RUTA_PRODUCCION>/infra/backup/monetae-backup-verify.sh \
  /var/backups/monetae/daily/<ARCHIVO_DUMP> --project-dir <RUTA_PRODUCCION>
```

Un oneshot correcto queda `inactive (dead)` después de terminar: comprobar `Result=success` y `ExecMainStatus=0`. La comprobación crea `monetae_restore_check_<pid>` desde `template0`, restaura con `--exit-on-error`, cuenta `users`, `accounts`, `transactions`, `budgets` y `goals` (incluye borrado lógico), y elimina la BD temporal mediante `trap`, también ante error o señales INT/TERM. No imprime filas ni importes. Si el servidor deja de responder o el proceso recibe SIGKILL, el trap no puede garantizar la limpieza: el log identifica el nombre para borrarlo manualmente con `dropdb`, verificando el prefijo. La comprobación falla si falta una tabla clave.

`pg_restore --list` valida el índice del archivo durante cada respaldo; la restauración temporal comprueba además los datos y restricciones. Ejecutarla tras la instalación y periódicamente, especialmente antes de una actualización o una importación real. Revisar journald para detectar fallos; no se añade un canal automático de alertas.

## Opciones y uso manual

| Opción | Valor por defecto |
|---|---|
| `--project-dir` | Raíz del clon que contiene el script |
| `--env-file` | `<project-dir>/.env` |
| `--backup-dir` | `/var/backups/monetae` |
| `--keep-daily` | `7` (entero positivo) |
| `--keep-weekly` | `4` (entero positivo) |
| `--weekly-day` | `7` (domingo; lunes = 1) |
| `--docker` | `docker` |

`--docker "sudo docker"` es válido para una ejecución manual administrativa; el servicio usa `/usr/bin/docker`. Se divide el comando por espacios, sin evaluar sintaxis shell: para rutas con espacios o configuraciones complejas usar un ejecutable wrapper. El verificador admite `--project-dir`, `--env-file` y `--docker`, con los mismos valores por defecto. El `.env` se pasa a Compose, nunca se ejecuta con `source`: `POSTGRES_USER` y `POSTGRES_DB` se leen **dentro del contenedor**. El `env_file` del contenedor sigue siendo el `.env` raíz definido en Compose; `--env-file` controla su interpolación.

Antes de actualizar, ejecutar y verificar el respaldo **antes de `git pull` y de las migraciones**:

```bash
sudo systemctl start monetae-backup.service
sudo systemctl show monetae-backup.service -p Result -p ExecMainStatus
# Elegir el archivo recién creado, con fecha/hora Lima en el nombre:
sudo ls -lt /var/backups/monetae/daily
sudo bash <RUTA_PRODUCCION>/infra/backup/monetae-backup-verify.sh \
  /var/backups/monetae/daily/<ARCHIVO_DUMP> --project-dir <RUTA_PRODUCCION>
```

Continuar solo si ambos comandos terminan correctamente. Para conservar ese punto de recuperación aunque pasen más de siete ejecuciones, copiarlo a otra carpeta privada del host (`700`, archivo `600`) fuera de `daily/weekly`, con una política manual de eliminación.

Para desarrollo como `<USUARIO_DEV>` se utiliza Docker rootless, sin sudo, y una carpeta privada fuera del clon:

```bash
COMPOSE_PROJECT_NAME=monetae-t703 bash infra/backup/monetae-backup.sh \
  --backup-dir <RUTA_RESPALDOS_PRUEBA> --docker docker
COMPOSE_PROJECT_NAME=monetae-t703 bash infra/backup/monetae-backup-verify.sh \
  <RUTA_RESPALDOS_PRUEBA>/daily/<ARCHIVO_DUMP> --docker docker
```

`MONETAE_BACKUP_NOW='2026-10-25 03:30:00'` fija fecha/hora **solo para probar** la rotación (Lima). La rotación ordena por el timestamp del nombre, conserva las N últimas ejecuciones correctas de cada clase y solo elimina archivos regulares con el patrón `monetae-YYYYmmddTHHMMSS.dump` dentro de `daily/` y `weekly/`, sin recursión. Un respaldo manual cuenta como otra ejecución diaria; dos ejecuciones en el mismo segundo se rechazan sin sobrescribir. La copia semanal se crea en cada ejecución dominical y también rota por ejecución. `flock` impide ejecuciones simultáneas en la misma carpeta. Un fallo del dump o de su validación elimina el temporal y no inicia la rotación. El nombre final aparece solo tras validar y renombrar; un SIGKILL puede dejar un `.pending.*` privado, que se puede quitar después de comprobar que no hay un respaldo en curso.

## Restauración completa de alfa

Es una operación de mantenimiento que **reemplaza todos los datos actuales** por los del dump. Ejecutarla como `<USUARIO_ADMIN>`; el verificador anterior sirve para practicar sin afectar alfa. Usar un dump confiable de esta instancia y la versión del código compatible con sus migraciones. Los roles y el `.env` no forman parte del dump: conservar por separado la configuración y los secretos actuales.

1. Copiar el dump elegido a una carpeta privada (`700`, archivo `600`) fuera de `daily/weekly`, y usar esa copia como `<RUTA_DUMP>`: así una ejecución adicional no puede rotarla. Verificar esa copia en la BD temporal con el comando anterior. Conservar una copia del estado actual siguiendo «Antes de actualizar».
2. Detener el timer y esperar cualquier respaldo activo, después parar la app (mantener `db` encendida):

```bash
sudo systemctl stop monetae-backup.timer
# Saca un respaldo más del estado actual (o espera al que ya esté en curso):
sudo systemctl start monetae-backup.service
cd <RUTA_PRODUCCION>
sudo docker compose --env-file <RUTA_PRODUCCION>/.env -f infra/docker-compose.yml stop web api
```

3. Elegir `<RUTA_DUMP>` (ruta absoluta del respaldo verificado). Recrear **solo la BD configurada**, nunca borrar el volumen. El siguiente comando termina conexiones residuales y pierde los datos actuales; ejecutarlo únicamente después de los pasos 1–2:

```bash
sudo docker compose --env-file <RUTA_PRODUCCION>/.env -f infra/docker-compose.yml exec -T db \
  sh -eu -c 'dropdb -U "$POSTGRES_USER" --maintenance-db=template1 --force "$POSTGRES_DB"; createdb -U "$POSTGRES_USER" --maintenance-db=template1 --template=template0 "$POSTGRES_DB"'
sudo bash <<'RESTORE'
set -euo pipefail
docker compose --env-file '<RUTA_PRODUCCION>/.env' -f '<RUTA_PRODUCCION>/infra/docker-compose.yml' exec -T db \
  sh -eu -c 'pg_restore -U "$POSTGRES_USER" -d "$POSTGRES_DB" --exit-on-error --no-owner --no-privileges' < '<RUTA_DUMP>'
RESTORE
```

Si se configuró un nombre de proyecto Compose diferente, pasar el mismo `--project-name <PROYECTO_ALFA>` en **todos** los comandos de restauración. No cambiar credenciales ni apuntar al Docker rootless.

4. Si la restauración falla, dejar la app parada, revisar el error y recrear de nuevo la BD antes de reintentar desde el dump verificado. No arrancar con una restauración parcial. Si tiene éxito, arrancar la versión compatible; su API aplica las migraciones pendientes:

```bash
sudo docker compose --env-file <RUTA_PRODUCCION>/.env -f infra/docker-compose.yml up -d api web
sudo docker compose --env-file <RUTA_PRODUCCION>/.env -f infra/docker-compose.yml ps
sudo systemctl enable --now monetae-backup.timer
```

5. Comprobar salud de los tres servicios, login en `https://<DOMINIO_ALFA>` y conteos esperados. Las sesiones vuelven al estado del dump. No usar `down -v` en producción.

## Copia externa: pendiente

Esta política protege de errores lógicos y facilita restaurar, pero todas las copias siguen en el mismo VPS. **La copia fuera del VPS queda para una decisión e implementación posteriores**; no hay envío a Drive ni otro servidor. El snapshot de Contabo citado por RF-42 es complementario y no se configura mediante estos scripts. Antes de cargar datos reales, `<USUARIO_ADMIN>` debe instalar el timer y completar una restauración de prueba.

## Repetir las pruebas aisladas

Desde un worktree de desarrollo, con Docker rootless y `uv` disponible y sin una pila `monetae-t703` existente:

```bash
export PATH="$HOME/.local/bin:$PATH"
# Solo si no existe .env; no sobrescribir configuración propia:
cp .env.example .env
bash infra/backup/test-backup.sh
# Tras terminar, borrar el .env sintético creado para esta prueba.
```

El test requiere el `.env.example` sin cambios, usa exclusivamente `COMPOSE_PROJECT_NAME=monetae-t703` y el puerto `5446`, aplica migraciones e inserta una fila sintética en cada tabla clave. Simula 35 días, comprueba fechas y permisos, restaura, simula contenedor parado/dumps inválidos y comprueba limpieza tras una verificación fallida. Su trap ejecuta `down -v` y elimina su carpeta temporal de respaldos. No levanta API ni web. Los resultados de T-703 se registran en [el informe de pruebas](../infra/backup/test-results.md).
