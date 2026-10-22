# T-703: resultados de verificación

Fecha: 2026-10-21. Solo datos sintéticos, Docker rootless, PostgreSQL 16. Proyecto exclusivo `monetae-t703`, puerto `127.0.0.1:5446`; no se levantaron API ni web ni se accedió a producción.

## Comandos y resultados

- `bash -n` para cada script de `infra/backup/`: código 0.
- `uvx --from shellcheck-py shellcheck -x infra/backup/*.sh`: código 0, sin avisos.
- `systemd-analyze verify infra/backup/monetae-backup.service infra/backup/monetae-backup.timer`: código 0, sin salida.
- `systemd-analyze calendar '*-*-* 03:30:00 America/Lima'`: expresión válida, siguiente ejecución 03:30 −05 = 08:30 UTC.
- `bash infra/backup/test-backup.sh`: código 0. Migraciones `0001`…`0012`; una fila sintética por tabla clave. Dump custom validado mediante `pg_restore --list` en el contenedor.

Salida principal del test:

```text
PASS: 35 days, exactly 7 daily + 4 weekly, correct dates, files 600/directories 700
Validating archive table of contents
Creating temporary database: monetae_restore_check_<pid>
Restoring archive into temporary database
Row counts (includes soft-deleted records)
users=1
accounts=1
transactions=1
budgets=1
goals=1
Restore verification succeeded
Temporary database removed
PASS: restored five populated tables; no temporary database remains
PASS: stopped container returns nonzero; no deletion or partial archive
PASS: empty/corrupt dump rejected without rotation
PASS: failed verification removes temporary database
All backup integration checks passed
```

Simulación del 1 de octubre al 4 de noviembre de 2026: diarios finales del **29 de octubre al 4 de noviembre**; semanales del **11, 18 y 25 de octubre y 1 de noviembre**. La prueba compara los nombres exactos. Tras los fallos compara nombres y SHA-256 de todas las copias: no cambian. La prueba de fallo del verificador usa un dump válido sin la tabla `goals`: devuelve error y una consulta a `pg_database` confirma cero BD con el prefijo temporal (también se comprueba tras el éxito).

Limpieza: `docker compose … down -v` eliminó contenedor, red y volumen del proyecto de prueba; los respaldos y wrappers de prueba se eliminaron mediante el trap. Se borró el `.env` sintético creado para esta tarea.

Pendiente operativo: `<USUARIO_ADMIN>` debe instalar las unidades y ejecutar el primer respaldo y restauración temporal en alfa. La copia externa sigue pendiente por decisión; no se instaló ningún servicio en producción.
