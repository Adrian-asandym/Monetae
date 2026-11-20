# STATUS — Monetae (documento de traspaso)

> **Lo primero que debe leer cualquier agente.** Coordinador: Claude (Opus 5.5) · Dueño del producto: Adrian.
> Después de este archivo: `AGENTS.md` (contrato común), `CLAUDE.md` (rol del coordinador y **§10 Protocolo de sesión**) y `docs/SPEC.md` (qué se construye).
> Para reanudar: Adrian dice «Continuemos con el trabajo» y se aplica el Comando 2 de `CLAUDE.md` §10.
> **Repositorio público:** en los documentos solo marcadores (`<DOMINIO_ALFA>`, `<DOMINIO_RAIZ>`, `<RUTA_PRODUCCION>`, `<USUARIO_ADMIN>`, `<USUARIO_DEV>`, `<IP_VPS>`); nunca dominios, IPs, usuarios del servidor, correos ni secretos reales.

## 1. Fecha, hora y hashes

| | |
|---|---|
| **Última actualización** | **2026-11-20 17:34 (America/Lima)** — cierre («Continuamos en otro momento»). **Proyecto en pausa** por presupuesto: Adrian cancela el VPS. Cómo volver a levantarlo: `README.md`. |
| **`origin`** | `origin/master-dev` = **el commit de este cierre (`git log -1 master-dev`)**, publicado para que nada se pierda con el VPS (pedido de Adrian, 2026-11-20). `origin/main` = `dbdd806`. |
| **`main`** | `dbdd806` (T-531). **Alfa:** la última versión conocida es `9e1b6f4`; Adrian configuraba el autodespliegue desde `main` (no confirmado). |
| **`master-dev`** | `main` + T-532, T-703, T-530, T-528, T-529, docs y README de reactivación. Árbol limpio. |
| **Ramas de tarea** | `claude/T-531…`, `claude/T-532…`, `codex/T-703…`, `codex/T-530…`, `codex/T-528…`, `codex/T-529…`: fusionadas en `master-dev`; solo existían en el VPS (no hace falta conservarlas). |
| **Gate** | **G10** (publicar `master-dev` en `main`): **propuesta sin resolver**. T-528/T-529/T-530/T-532/T-703 no llegaron a probarse en el 8091. |
| **SPEC / ARCHITECTURE / contrato** | SPEC **v0.7** · `docs/ARCHITECTURE.md` v0.3 · `docs/api/openapi.json` **0.8.0** (T-521: filtros `budget_id`, `goal_id` y `category_id` múltiple en `GET /transactions`; 90 paths, 133 operaciones). ADR-009. |

## 2. Fase actual

| Estado | Contenido |
|---|---|
| ✅ **Completo** | Fases 0–4. **Fase 5:** T-501…T-515, T-518, T-519, **T-520** (TAM), **T-522** (F2), **F1 completo: T-523** (crear cuenta), **T-524** (crear objetivo), **T-525** (crear presupuesto), **T-526** (detalle de categorías), **T-527** (editar Inicio). **Adelantado de la Fase 6:** T-601…T-604, **T-521** (D12, contrato 0.8.0). **Hito alfa:** T-701 y alfa desplegada (2026-10-16). |
| ⏸️ **En pausa** (2026-11-20) | Nada en curso. Ningún worker vivo. VPS cancelado: al volver, nuevo VPS según `README.md`. Integradas en `master-dev` y **sin probar por Adrian**: T-528 (detalle de presupuesto), T-529 (detalle de objetivo), T-530 (borrar con «Deshacer»), T-532 (no-cache), T-703 (respaldos). |
| ⏳ **Pendiente** | G10 · reactivar el entorno (`README.md`) y restaurar el dump de alfa · instalar respaldos en producción (T-703) · ALFA-IP y Cloudflare Access en el VPS nuevo · ALFA-AUTODEPLOY · `/reports/budgets|goals` · periodos pasados de presupuesto · lista de objetivos desde «Más» · TODO (§5) · beta (pospuesta) · resto de la Fase 5 · Fase 6 · Fase 7 · importación real (D9-A; antes, respaldos). |

Backend: **1211 pruebas**, migraciones hasta **`0012`** (sin cambios esta sesión). UI `apps/web`: **509 pruebas** (2026-10-21, coordinador).

## 3. Trabajo hecho en esta sesión (2026-11-14 → 2026-11-20, en el VPS)

- **Reanudación** (Comando 2, 2026-11-14): git y Orca coincidían con el STATUS de `master-dev` (2026-10-21, que no tenía cierre formal): `main` = `origin` = `dbdd806`, `master-dev` 15 commits por delante sin push, Run `run_4b9f0cfbce1e` con 4 tareas `completed`, sin workers ni gates, pila del 8091 encendida. Se detectó que el §5 seguía listando como pendientes decisiones ya tomadas el 2026-10-21 (corregido en este cierre). El plan propuesto (G10, T-704 autodespliegue, `/reports/budgets|goals`, periodos pasados, lista de objetivos) **no se ejecutó**.
- **Pausa del proyecto** (2026-11-20): Adrian cancela el VPS por presupuesto. Sin código nuevo. `README.md` reescrito con: qué guardar antes de cancelar (dump de alfa, `.env`, Caddyfile), desarrollo local, preparación de un VPS nuevo, despliegue (`docs/deploy-alfa.md`), restauración (`docs/backup-alfa.md`) y cómo retomar con los agentes. Historial auditado y **push de `master-dev`** a `origin`.
- En el VPS no había datos reales: `reference/` solo tenía el clon de Cashew (se vuelve a clonar) y una carpeta vacía; no existía `reference/backups/`.

## 3b. Sesión anterior (2026-10-21, en el VPS)

- **Reanudación** (Comando 2): STATUS coincidía con git/Orca; worktrees de Orca ya borrados por Adrian; corregidas líneas obsoletas (G8, conteos de pruebas).
- **T-531** (coordinador, a pedido de Adrian): botón «+» de Inicio con colores invertidos (fondo blanco, «+» gris). Publicado en `main`/`origin` `dbdd806` para probar el autodespliegue de alfa. En tema claro el «+» queda con poco contraste (avisado).
- **T-532** (coordinador): el 8091 no mostraba el cambio porque nginx servía `main.dart.js` **sin `Cache-Control`** (caché heurística del navegador; en alfa también Cloudflare). Ahora todo lo estático sale con `no-cache` (revalidación 304). Además, el 8091 **no se actualiza solo**: hay que recompilar la web y reiniciar `web` (§7).
- **T-703** (Codex medium): `infra/backup/` (pg_dump diario 03:30 Lima, 7 diarios + 4 semanales, validación, verificación por restauración en BD temporal, unidades systemd) y `docs/backup-alfa.md`. Coordinador: corrió la prueba de integración completa (35 días, fallos sin borrado, BD temporal limpia) y `shellcheck`; corrigió `rg`→`grep` y una frase de la guía. **Instalación en producción: Adrian.**
- **T-530** (Codex medium): borrar transacción con confirmación y «Deshacer» (`DELETE` lógico + `restore`) desde editar y desde la tarjeta (con «Mostrar acciones»); transferencias/préstamos sin borrar.
- **T-528** (Codex high): detalle de presupuesto (ciclo actual equivalente a `domain/budgets.py`, circular por categoría, lista D12 paginada). El circular excluye otras monedas y movimientos `kind=loan` (el DTO trae capital + interés), con avisos.
- **T-529** (Codex high): detalle de objetivo fiel a `objectivePage.dart` (círculo 250 dp), progreso del servidor, lista `goal_id` paginada. Acceso solo desde Inicio.
- **Hallazgo:** `/api/v1/reports/budgets` y `/api/v1/reports/goals` están en el contrato 0.8.0 pero **no tienen handler** en el backend (las pantallas usan el `report_total` embebido en `GET /budgets|goals/{id}`).

## 3b. Sesión anterior (2026-10-18, en el VPS)

- **Reanudación** (Comando 2): STATUS de `master-dev` coincidía con git y Orca (Run `run_05f27056ac71`, G8 pendiente, sin workers, pila apagada, sin capturas en `reference/cashew-inicio-ui/`).
- **G8 publicado** tras auditar el historial (solo marcadores): `main` = `origin` = `44cdd26`.
- **`worker-start` funciona desde el Orca del VPS** (`--worktree new-child --base-branch master-dev`): crea `~/orca/workspaces/Monetae/<nombre>` con rama `Adrian-asandym/<nombre>`; los workers la renombran a `codex/T-XXX-…`.
- **7 tareas con Codex `gpt-6.1-sol`**, cada una verificada por el coordinador (diff, `dart analyze`, `flutter test`, goldens mirados; backend con BD propia) e integrada con `--no-ff`:
  - **T-520** (medium) TAM: categoría 18 dp/2 líneas; filas de cuenta 18 dp, radio 15, padding 16/7 (citas de Cashew comprobadas).
  - **T-521** (high) D12: `budget_id`/`goal_id` con el **mismo predicado** que los reportes (extraído a `BUDGET_ENTRY_PREDICATE_SQL`/`GOAL_TRANSACTION_PREDICATE_SQL`), `category_id` múltiple (OR, ampliación del coordinador para el botón «Corrección De Saldo»), contrato **0.8.0**, DTO regenerados. Coordinador: ruff, mypy, **1211 pruebas**, alembic check, check_openapi.
  - **T-523** (high) **crear cuenta** (pedido de Adrian): tarjeta «añadir» al final del carrusel de cuentas (también con 0 cuentas), página «Añadir cuenta» fiel a `addWalletPage.dart`: nombre, color, «Empieza en» (por defecto **0.00**, negativo permitido, precisión por moneda) y moneda (base primero). Envía `type: "other"` (el contrato lo exige; Cashew no lo pide).
  - **T-524** (high) crear objetivo (ahorro/gasto, importe, fecha límite, moneda, color; ícono TODO).
  - **T-525** (high) crear presupuesto desde Inicio y Presupuestos (periodo diario/semanal/mensual/personalizado, inicio/fin, moneda, color, «solo transacciones añadidas», categorías incluidas: cada una con `limit_amount` = importe total = «sin límite propio»).
  - **T-522** (high) F2: editar transacciones guardadas (PATCH solo con cambios; piernas de corrección con tipo/categoría bloqueados; transferencias/préstamos en solo lectura) y filtro por categoría (botón del diálogo ⓘ conectado).
  - **T-527** (medium) «Editar Inicio»: reordenar por arrastre y ocultar componentes, guardado inmediato en `home_widgets`.
  - **T-526** (high) detalle de categorías: mes, circular, ranking; tocar categoría abre Transacciones por categoría y mes (Lima explícita, TODO timezone; «Sin categoría» sin navegación).
- **Sondas HTTP reales** contra la pila del 8091 (los mismos JSON de la UI): crear cuenta 201 con `0.00`, duplicado 409 `duplicate_name`, crear meta 201, filtros 200, presupuesto ajeno 404; datos de prueba borrados.
- **No se pudo** probar en navegador: el navegador de Orca da `browser_unavailable` en el VPS y Chromium (Playwright) necesita `libnspr4`/`nss`, que `<USUARIO_DEV>` no puede instalar.
- Conflictos de integración: solo líneas de `import` en `home_page.dart` (resueltos conservando ambas; `flutter gen-l10n` sin diferencias).

## 3b. Sesión anterior (2026-10-16, en el VPS)

- **Reanudación en el VPS** (Comando 2), verificado por el coordinador: `main` = `master-dev` = `origin` = `c8c8e42`; backend (ruff, mypy, **1190**, alembic `0012`, `check_openapi`) y UI (`dart analyze`, **343**, `flutter build web`) en verde con Docker rootless; Codex con sesión y los mismos modelos; `gh` autenticado; Orca responde. Diferencias con el STATUS anterior:
  - el Run `run_c2cebe1745b9` **no existe** en el Orca del VPS (runtime nuevo; solo `run_legacy_local`, de solo lectura) → crear un Run nuevo al orquestar;
  - Orca había creado un worktree propio (`…/orca/workspaces/Monetae/cuskeel`, sin cambios); al cierre ya no aparece en `git worktree list`;
  - **faltan las capturas `reference/cashew-inicio-ui/`** (se copian por `scp`); el clon de Cashew sí está y es **reciente** (puede traer los controles ✕/↓/ⓘ que el clon viejo no tenía).
- **T-701** (Adrian pidió dejar Docker listo para Cloudflare → Caddy → `127.0.0.1:8090`; lo hizo el coordinador con su autorización, «si no está compleja solo hazla tú»): ver `docs/deploy-alfa.md` §«Cambios…». Hallazgos corregidos:
  - el login daba **403 de CSRF detrás de Caddy**: nginx informaba `http` y la API comparaba el Origin `https` con `http`;
  - la imagen de la API no arrancaba con un clon hecho con umask 077 (`Permission denied: pyproject.toml`).
  Verificado: los 3 servicios `healthy`, `127.0.0.1:8090` (nunca `0.0.0.0`), login con cabeceras de Caddy simuladas 200, Origin ajeno 403, sonda e2e existente en verde. Fusionada (`9e1b6f4`) y **publicada en `main`** con OK de Adrian.
- **Alfa desplegada por Adrian** en producción (`<RUTA_PRODUCCION>`, Docker del sistema) siguiendo lo que ahora es `docs/deploy-alfa.md`; login verificado de extremo a extremo.
- **T-702 (esta documentación):** ADR-009, `docs/deploy-alfa.md`, ARCHITECTURE §9/§10.10, AGENTS §4, tabla de ADR en CLAUDE.md, README de la web; usuarios del servidor de este archivo cambiados por marcadores.
- **Hallazgo (probado en local con Caddy v2.11.7):** `trusted_proxies` solo **no basta** para la IP real: Caddy añade al final la IP del borde de Cloudflare y nginx toma esa. Corrección propuesta en `docs/deploy-alfa.md` paso 9 (pendiente de aplicar; §5).

## 3b. Sesión anterior (2026-10-13)

- **Sin cambios de código.** Guía de preparación del VPS (AlmaLinux 10) para Adrian:
  - Como root: Docker CE del repositorio oficial (`docker-ce.repo` de RHEL) con `docker-ce-rootless-extras fuse-overlayfs shadow-utils iptables`; `systemctl enable --now docker` (= Docker de **producción**); `xz zip which file jq tmux nodejs npm gh`.
  - Usuario **`<USUARIO_DEV>`** (desarrollo, agentes, Orca): **sin `sudo` y fuera del grupo `docker`** (ese grupo equivale a root), con `/etc/subuid`/`subgid` y `loginctl enable-linger <USUARIO_DEV>`.
  - Como `<USUARIO_DEV>` (entrando por SSH, no con `su`): **Docker rootless** (`dockerd-rootless-setuptool.sh install`, `DOCKER_HOST=unix:///run/user/$(id -u)/docker.sock`, `systemctl --user enable --now docker`), uv, Flutter **3.47.6** en `~/flutter`, Codex CLI (prefijo npm `~/.local`), Claude Code (instalador nativo), `gh`.
  - Separación comprobada: `<USUARIO_DEV>` recibe «permission denied» en `/var/run/docker.sock`.
- **Adrian confirmó (2026-10-13):** todo configurado y ambos Docker verificados (usuario administrador con sudo = `<USUARIO_ADMIN>`; desarrollo = `<USUARIO_DEV>`). Borró los 4 worktrees ya fusionados.

## 3b. Sesión anterior (2026-10-12)

- **Reanudación:** STATUS coincidía con git. Pila de revisión levantada; **pasada al puerto 8090** (el 8080 es de Tomcat/Lupuna de Adrian).
- **Respuestas a Adrian:** el formulario guarda en la BD (`POST /transactions`); tipo de cambio solo manual (proveedor en la Fase 6); transferencias: API sí, UI no (resuelto con T-519). Plan VPS (VPS1-C).
- **Pautas v2 del formulario (capturas 20–25)** repartidas así:
  - **T-515 piezas 7–9** (Codex `gpt-6.1-sol` high, una por lanzamiento): `fdb955e` nombre de categoría bajo el monto + «Agregar transacción»; `3fa1af9` hoja «Seleccionar Cuenta» reutilizable (también apilada sobre la hoja de importe); `dbdc2eb` menú ⋮ (a y b funcionales, en memoria; c y d diseño). Investigación: (c) en Cashew guarda asociaciones título-categoría (no controla la hoja de título, `editAssociatedTitlesPage.dart:323`); (d) no existe en el clon local (versión anterior), equivalentes `askForTransactionTitle`/`askForTransactionNoteWithTitle`.
  - **T-604** (Codex high): migración `0012` (2 categorías de sistema «Corrección de saldo», CHECK de `transfer_group_id` ampliado), `POST/GET /balance-corrections` atómico e idempotente con `to_occurred_at` (llegada diferida), piernas editables por separado (PATCH conserva kind/categoría), exclusión en reportes/presupuestos/Inicio, metas como `transfer` (igual que Cashew `watchTotalTowardsObjective`), importador (categoría 0 de Cashew → correcciones). Verificado por el coordinador: ruff, mypy, **1190 pruebas**, `alembic` up/check/down/up, `check_openapi`.
  - **T-519** (Codex high; **pieza 11 terminada por el coordinador**: Codex se quedó sin continuar y Adrian autorizó la excepción): pieza 11 `21bfc63` hoja «Tipo De Cambio» (convención peruana «1 USD = x PEN», edición bidireccional exacta, sugerencia 1→2→3→5; el 4 «mercado» y «Ver todos los tipos de cambio» esperan a la Fase 6); verificada con 343 pruebas, golden y consulta real. Pieza 10 `1fb2c4b` pantalla «Transferir saldo» (tarjetas, ✕, ↓, ⓘ, línea «Llegada: igual que la salida», guardado exacto con idempotencia, ícono `swap_horiz`). Verificada: 321 pruebas, golden vs captura 24, **POST real** contra la pila (201; piernas borradas después). El clon de Cashew es **anterior** a las capturas 24–25: ✕ = limpiar importe, ↓ = intercambiar cuentas, «Corrección De Saldo» = TODO (la lista no filtra por categoría).
- **T-518** (Codex medium): reloj inyectable `PresentationClock`; 10 goldens ya no dependen del día.
- **Integrado en `master-dev`:** T-518, T-604, T-515 (M1), **T-519** (`1b559c8`). UI **343 pruebas verdes**. Pila del 8090 recompilada con `master-dev`.
- **Skill `cashew-form-transaccion` actualizada** (`0e1508e`) con los ajustes v2, la regla de medidas (px vs dp) y lo que quedó como diseño.
- **SPEC v0.7** (RF-03 y §9.4) por T1-B.
- **Incidente:** tras subir la API de revisión a `0012`, la UI mostraba «no se pudo conectar con el servidor»: los DTO (contrato 0.6.0) rechazaban `system_key` `balance_correction_*` y fallaba toda la lista de categorías. Corregido regenerando DTO con `apps/web/tool/generate_dtos.py` (`eeb622a`, 4 líneas). Ver lección en el Anexo C.

## 3b. Sesión anterior (2026-10-11)

- T-515 piezas 2–6 con Codex; prueba de punta a punta en la pila; hallazgo de los 10 goldens dependientes de la fecha (resuelto hoy con T-518).

## 3b. Sesión anterior (2026-10-10, noche — 2.ª sesión)

- **Reanudación:** STATUS coincidía con git y Orca. Docker no respondía (integración WSL); Adrian lo reactivó y liberó disco (borró los worktrees T-513/T-514 y cachés). Pila de revisión levantada y login verificado por nginx.
- **T-515 (formulario de transacción fiel a Cashew):** plan aprobado (plan mode). Adrian añadió la skill `.claude/skills/cashew-form-transaccion` (versionada en `d835d1b`) y las capturas `reference/cashew-inicio-ui/11–19.png` (coinciden con la tabla de la skill). La skill `cashew-ui` que citaba **no existe**: se usa `cashew-inicio-ui`.
  - **Pieza 1 (formulario base, capturas 12/13)** en `83a3e62`: pestañas Gasto/Ingreso/Transferir, cabecera de importe, caja de fecha «Hoy · HH : MM», 5 filas de chips, título/notas rellenos, adjunto, píldora «Más opciones», barra inferior; tokens `TransactionFormColors`/`TransactionFormTokens` medidos sobre las capturas. Verificada: `flutter analyze` limpio, **217 pruebas** verdes, goldens revisados, captura en `localhost:8080` a 400×642 (oscuro) fiel a 12/13. **La escribió el coordinador** antes de que Adrian recordara que el código se delega (ver §4).
  - **Spec de las piezas 2–6** en `docs/tasks/T-515-ui-transaction-form.md` (rama de la tarea).
- **Orca bloqueado:** `run-use`, `task-create`, `worker-list` fallan con «not available to the orca CLI on SSH host `ssh-1790983388010-x1ugta`» (`orca status` sí funciona). No se creó ninguna tarea ni se lanzó ningún worker. Un intento de lanzar `codex exec` directamente fue **rechazado por Adrian**.

## 3b. Trabajo de la sesión anterior (2026-10-10, día)

- **Reanudación:** STATUS coincidía con git y Orca; Docker volvió tras reactivarlo Adrian. **G6 publicado** (`8b8688e`) tras auditoría.
- **Integrado en `master-dev`** (cada tarea verificada por el coordinador: pruebas completas, goldens, sondas HTTP reales por nginx):
  - **T-509** Inicio + barra de 4 botones · **T-510** formulario de transacción (decimales exactos, idempotencia, tasas con 6 decimales).
  - **T-601** API de presupuestos (`0009`, ciclos anclados, gasto = clasificación de reportes) · **T-602** API de metas (`0010`, progreso con signo como Cashew, préstamos rechazados) · **T-603** `display_name` (`0011`; el coordinador corrigió la limpieza de su prueba de servidor, que rompía `test_ip_limit_and_purge`).
  - **T-512** Inicio fiel a Cashew con la skill (Antigravity Pro; dos entregas fallidas: goldens sin texto, afirmó pruebas verdes con 12 fallos; el coordinador versionó los goldens) · **T-513** 4 detalles (Codex) · **T-514** ajustes v2 de Adrian (tarjeta «añadir», circular de ingresos, eje Y de 4 etiquetas, píldora «Editar»).
- **Docs:** SPEC v0.6 + contrato 0.6.0 (`display_name`, RF-50); skill `cashew-inicio-ui` versionada y actualizada con v2; `docs/api/README.md` (claves de `home_widgets`, 0.6.0); specs T-509…T-514, T-601…T-603; `scripts/seed_review_data.py` (datos sintéticos por la API).
- **Workers:** Codex resolvió todas sus tareas; las preguntas atraparon dos errores de spec del coordinador (tasa con 6 decimales; caso «sin convertir»). **Antigravity suspendido** a pedido de Adrian (lento y poco fiable en T-512).

## 4. Decisiones tomadas por Adrian

| Fecha | Decisión |
|---|---|
| 2026-11-20 | «Por razones de presupuesto **suspenderé el proyecto** por un tiempo, **cancelaré el VPS**; quiero que todo lo avanzado lo guardes en `master-dev`, y en el `README.md` indiques cómo levantar de nuevo la app cuando vuelva a pagar el VPS» → push de `master-dev` a `origin`; `main` sin tocar (G10 queda propuesto). |
| 2026-10-21 | Reanudación: «proseguiremos con **todas tus recomendaciones**» → **ALFA-BACKUP = A** (`pg_dump` diario en carpeta local del VPS fuera del repo, permisos 600, 7 diarios + 4 semanales; copia externa más adelante), **ALFA-IP = A** (Caddyfile, lo aplica Adrian), **Cloudflare Access = sí** (OTP por correo, lo configura Adrian), plan T-703/T-528/T-529/T-530 aprobado. **Capturas `reference/cashew-inicio-ui/` descartadas:** la UI ya es fiel a Cashew; si pide cambios de UI subirá capturas nuevas con otros nombres. **Revisión visual (R2/R4 y T-520…T-527) aprobada.** Pidió al coordinador un cambio sencillo para probar su autodespliegue de alfa desde `main` (cada 5 min; luego webhook): **T-531** (invertir colores del botón «+» de Inicio), publicado en `main`/`origin` `dbdd806`. **Nuevo flujo:** todo cambio se ve primero en la pila **8091**; Adrian aprueba y solo entonces el coordinador lo pasa a `main` y hace push. |
| 2026-10-18 (cierre) | **G9 = A:** «Súbelo a main y haz el push. Continuaremos el resto en otro momento» → auditoría del historial, fast-forward de `main` y push. Antes, mientras trabajaban los workers: «**si el agente se queda sin crédito, completa tú las tareas que no pueden quedar a medio hacer**; las no urgentes ni complejas se delegarán de nuevo en otro momento» (no hizo falta en esta sesión). |
| 2026-10-18 | «**OK todo A** de las tareas que no dependen de tareas manuales suyas»: **G8 = A** (publicar T-702), **TAM = A**, **D12 = A**, **F2 = A**, **F1 = A** (una tarea Codex por pantalla), **BETA = A** (posponer). Quedan pendientes porque dependen de él: **ALFA-IP**, **ALFA-BACKUP**, **Cloudflare Access**, capturas por `scp`, borrar worktrees T-701/T-702. **Pedido nuevo (F1):** botón para **crear cuentas** en el carrusel de cuentas de Inicio (como la tarjeta «añadir» de objetivos y presupuestos) con formulario: nombre, color, moneda y saldo inicial (por defecto 0). Autoriza lanzar los workers necesarios eligiendo modelo y esfuerzo; el coordinador supervisa y verifica. Túnel para revisar el diseño: hacerlo sin pasos manuales suyos si se puede; si no, explicarle qué hacer. |
| 2026-10-16 (cierre) | **SSL/TLS de Cloudflare = Full (strict)** (ALFA-SSL resuelto; ADR-009 c). **Cierre** («Continuaremos en otro momento») sin responder a: OK de T-702 para `main` (G8), ALFA-IP, plan de reanudación (R4, TAM, F2, D12). |
| 2026-10-16 (noche) | **Documentar el despliegue alfa (T-702)** sin datos reales (solo marcadores), en rama de tarea, sin push a `main` sin su OK. Registra las decisiones de **ADR-009**: (a) subdominio de un nivel; (b) Caddy en el host; (c) evitar «Flexible» (zona hoy en «Automático», modo efectivo por confirmar; recomendado Full (strict)); (d) `trusted_proxies` de Cloudflare en Caddy; (e) un solo repo, alfa desde `main`, beta como instancia aparte fijada a un tag (**plan**); (f) producción separada de desarrollo, 8090 = alfa, revisión en 8091; (g) datos en el volumen `postgres_data`, respaldos pendientes. |
| 2026-10-16 (noche) | «**OK: revisa el historial, pasa master-dev a main y haz push a GitHub**» → `main` = `origin` = `9e1b6f4` (T-701). |
| 2026-10-16 (noche) | Pide dejar la app Docker lista para Cloudflare → Caddy (host) → `127.0.0.1:8090`, sin tocar Caddy, DNS ni firewall; autoriza al coordinador a hacerlo él si no es complejo (T-701). Él despliega producción. |
| 2026-10-16 | **G7 = A** (publicar): «pases de master a main y luego hagas push al repo público», tras levantar otra vez la pila del 8090 para revisar la UI. **Repo al VPS = B**: Adrian clonará Monetae desde GitHub y Cashew (`github.com/jameskokoska/Cashew`) en `reference/Cashew` (ignorado por git), como `<USUARIO_DEV>`; iniciará sesión con los agentes y conectará Orca por SSH desde su laptop. **`reference/` sigue haciendo falta**: el clon de Cashew para toda tarea de UI (TAM, F1, F2) y las capturas `reference/cashew-inicio-ui/` para comparar (no están en git: contienen datos reales; se copian por `scp`). `reference/backups/` nunca sale de su máquina. |
| 2026-10-13 | **VPS preparado** por Adrian con la separación propuesta: producción = Docker del sistema, solo `root`/`<USUARIO_ADMIN>` (sudo); desarrollo = usuario `<USUARIO_DEV>` sin sudo con Docker rootless. SELinux en `enforcing`. Datos de producción, cuando lleguen, en `<RUTA_PRODUCCION>` (root, `chmod 700`; ver ADR-009 g: los de PostgreSQL quedaron en el volumen `postgres_data`). Todos los puertos de compose siguen en `127.0.0.1` (el Docker del sistema puede saltarse firewalld). |
| 2026-10-12 (tarde) | **Cierre** («Continuaremos en otro momento») con la pieza 11 de T-519 cerrándose en su rama. Antes, Adrian autorizó: «**si te quedas sin cuota con Codex, completa su trabajo solo por esta vez**» (excepción puntual; la regla sigue siendo que el código lo escribe Codex). Reportó el error «no se pudo conectar con el servidor» en Inicio y al crear transacción (corregido, `eeb622a`). TAM sigue sin respuesta. |
| 2026-10-12 | «**OK todo A**» al plan T1-B: **Z1-A** (correcciones excluidas de ingresos/gastos, presupuestos e Inicio), **Z2-A** (el importador trae las «Correcciones de saldo» de Cashew como tales), **Z3**: por defecto ambas piernas con la misma fecha y hora, pero **la de llegada debe poder editarse** (transferencias diferidas). Por eso el par se enlaza con el `transfer_group_id` existente (pauta de Adrian: usar el campo de enlace si existe) en vez de emparejar por fecha. SPEC v0.7. T-604 lanzada. |
| 2026-10-12 | Pautas de diseño v2 del formulario (capturas 20–25; 5 ajustes) delegadas a Codex: piezas 7–9 de T-515 (`docs/tasks/T-515-ui-transaction-form.md`, sección «Ajustes v2»). **M1 = sí** (fusionar T-515 al terminar los ajustes). **T-518 = A** (lanzada, Codex `gpt-6.1-sol` medium, rama `codex/T-518-date-goldens`). **T1 = B**: transferencia «a lo Cashew» = dos transacciones independientes gasto/ingreso con la categoría **«Corrección de saldo»** (no `/transfers`). Como la categoría no existe, el coordinador presenta el plan para añadirla y **espera confirmación** antes de implementarla; no se cambian los totales hasta su OK. |
| 2026-10-12 | **VPS1-C**: contratará un VPS Contabo (6 vCPU, 12 GB RAM, 200 GB SSD o 100 GB NVMe) con **AlmaLinux 10**; primero para **desarrollo** (Orca por SSH, usuario sin root) y después también para **producción** en el mismo VPS (alternativas que evaluará: datos reales aislados solo para root, o PaaS tipo Supabase). Exposición con **Cloudflare Tunnel + Cloudflare Access** (Adrian gestiona sus subdominios en Cloudflare; el coordinador le dará los pasos). La pila de revisión local pasa al puerto **8090** (el 8080 queda para Tomcat/Lupuna). |
| 2026-10-12 | Reanudación: STATUS coincide con git; pila de revisión levantada (8080, luego 8090) y login verificado. Adrian preguntó por el guardado del formulario (sí, `POST /transactions`), tipo de cambio (solo manual; proveedor en la Fase 6) y transferencias (API sí; pestaña web «Transferir» solo diseño). Sus pautas de diseño de T-515 siguen pendientes. |
| 2026-10-11 (noche) | **Cierre** («Continuaremos en otro momento»). Adrian **terminará de verificar T-515** y dará su opinión del diseño y si hay que modificar algo más del formulario. Pide que **al reanudar se levante la interfaz en el 8080** para terminar de verificarla. M1 (fusionar) y T-518 (goldens por fecha) quedan sin respuesta. |
| 2026-10-11 | Reanudación: STATUS coincide con git; Adrian reactivó Docker y dio permiso SSH a Orca (O1 resuelto: `run-use`/`worker-list` funcionan). «**Apruebo todo A con el OK**»: **O1-A** (orquestación normal), **aviso A** (nota bajo la fila de tipos para los tipos solo de diseño, en la pieza 6) y el plan T-515 piezas 2–6 con Codex `gpt-6.1-sol` high, una por lanzamiento. |
| 2026-10-10 (noche, 2.ª) | **Cierre** («Continuaremos en otro momento») tras rechazar el lanzamiento de `codex exec`. |
| 2026-10-10 (noche, 2.ª) | Adrian recuerda: **el código lo escribe un agente (Codex de preferencia); el coordinador solo planifica y monitorea**, aunque la petición diga «implementa» (guardado en memoria). |
| 2026-10-10 (noche, 2.ª) | **Plan T-515 aprobado**: solo presentación; una pieza a la vez (base 12/13 → título 11 → categorías 15 → importe 16 → Más opciones 14 → modal de tipos 17–19), verificar cada una en `localhost:8080` a 400×642 y un commit por pieza; Suscripción, Repetitivo, Prestar, Deuda, Transferir, adjunto, calculadora, «Incluir importe» y «Excluir del presupuesto» quedan como diseño con TODO; selección de presupuesto/objetivo solo visual; Predeterminado/Próximamente = estado `posted`/`scheduled` (vía fecha). |
| 2026-10-10 (noche, 2.ª) | Reanudación: Adrian borró los worktrees T-513/T-514 y liberó disco; pidió levantar la pila para revisar el diseño. F1/D12/G7 siguen sin respuesta. |
| 2026-10-10 (noche) | **Cierre de sesión** («Continuamos en otro momento»). Pendientes: revisión visual (R2), G7, F1, D12. Adrian ya borró la mayoría de los worktrees integrados. |
| 2026-10-10 (noche) | Adrian pide **4 ajustes v2 de Inicio** (tarjeta «añadir» en carruseles, 2.ª página del circular = ingresos, eje Y con 4 etiquetas, ⋮ → botón «Editar») con capturas `reference/cashew-inicio-ui/v2-*.png`, y **actualizar la skill** al terminar. Lanzada **T-514** (Codex `gpt-6.1-sol` high). El coordinador actualizará la skill al integrar. |
| 2026-10-10 (noche) | Por la demora de Antigravity en T-512, Adrian pide **suspenderlo y pasar la UI a Codex** (esfuerzo según la tarea). T-513 (4 detalles de Inicio) lanzada con Codex `gpt-6.1-sol` high. La terminal de Antigravity no se puede liberar desde Orca (externa): Adrian la cierra. |
| 2026-10-10 (noche) | «**OK**» al plan de T-512 (9 componentes, valores calibrados del código de Cashew; corrección del coordinador: tarjeta de cuenta = `widgets/walletEntry.dart`). |
| 2026-10-10 (noche) | **S1:** capturas en `reference/cashew-inicio-ui/1.png…6.png` (ignoradas por git). **S2:** la skill manda sobre preferencias anteriores de UI. **S3-A:** `display_name` (contrato 0.6.0, SPEC v0.6, RF-50). **S4:** hacer en la UI los cálculos «X/día para N días» que muestra la skill (solo presentación). **S5-A:** DM Sans. **S6:** Antigravity Pro (Adrian da permiso y fija el modelo). D12 sigue sin confirmar. |
| 2026-10-10 (noche) | Adrian añade la skill **`.claude/skills/cashew-inicio-ui/SKILL.md`** (fidelidad de Inicio con Cashew; versionada en `11c82bf`) y pide seguirla: Antigravity (modelo Pro) si el esfuerzo es alto, Codex si no; avisar antes de usar Antigravity. La skill **sustituye** dos preferencias anteriores: fondo oscuro **neutro** (antes azul) y formato de montos **«100,46 S/.»** (antes «S/ 1,234.50»). |
| 2026-10-10 (tarde) | **G7-B:** no publicar aún; esperar a su revisión visual de Inicio (el gate `gate_ecde8d19a53a` queda abierto). **D12:** prefiere **no** crear un historial aparte: reutilizar la lista de transacciones **filtrada** por presupuesto o meta. El coordinador reformula D12 en §5 y pide confirmación. Pregunta si la UI ya está lo bastante cerca de producción para dar indicaciones sobre Inicio. |
| 2026-10-10 | Reanudación: STATUS contrastado con git y Orca (coincide); Docker volvió a estar accesible tras reactivarlo Adrian. «**OK para continuar**» al plan propuesto = **G6-A** (publicar) y **P1-A** (T-509 Inicio ∥ T-601 API presupuestos → T-602 API metas → T-510 formulario de transacción). |
| 2026-10-09 (noche) | **Cierre de sesión** («Continuaremos en otro momento»). Adrian **eliminó los worktrees de Codex** de la Fase 5. G6 queda como propuesta sin resolver. |
| 2026-10-09 (noche) | «**OK**» a **G5** (publicar T-504/T-506) y **T-507**. El diseño «sigue bien, como prueba». Adrian describe la **disposición de Cashew** que quiere (detalle en `docs/ui/home-layout.md`): barra inferior de 4 botones (Inicio, Transacciones, Presupuestos, Más) y, en Inicio, de arriba abajo: saludo, cuentas (nombre, saldo, nº de transacciones, color y **cuenta por defecto elegible desde Inicio**, resaltada con su color), objetivos, presupuestos (color y barra), circular de gastos con leyenda de las 3 categorías con más gasto y **deslizar a la izquierda** para ingresos, gráfico de líneas que **sube con ingresos y baja con gastos**, las **25 últimas transacciones** y un botón cuadrado «+» destacado para crear transacción. Esperará a que estén todas las integraciones para revisar posiciones y fidelidad. |
| 2026-10-09 (noche) | Revisión de T-503 en Chrome: «**OK, me parece bien (como prueba)**». OK a **G4** (publicar), **T-504** (gráficas) ∥ **T-506** (API de reportes) y luego **T-507** (presupuestos y metas). Ajustes pedidos: (1) la **etiqueta de la cuenta** (método de pago) se muestra con **su color** (distinto por cuenta); (2) **sin etiqueta de tipo de moneda**: la moneda se percibe por el **símbolo** del importe (S/, US$, €…), nunca por el código ISO. Van en T-504. |
| 2026-10-09 (noche) | «**OK, todo A**»: **G3-A** (publicar T-501 e imágenes), **D10-A** (íconos SVG propios en V1: contrato 0.4.0 ya, API en la Fase 6 con adjuntos, SVG saneado; catálogo base abierto, sin copiar los PNG de Cashew), **D11-A** (detalles de la tarjeta de transacción como preferencia en el servidor). Plan: SPEC v0.4 + contrato 0.4.0, luego T-502 (marca + tarjeta configurable) ∥ T-503 (cliente HTTP + sesión), después T-504+. |
| 2026-10-09 (noche) | **Revisión visual de T-501 por Adrian: le agrada.** Preferencias: **superficie azul en modo oscuro** (mantener); la UI debe ser **siempre fiel a Cashew** (colores, barras de progreso, íconos) en gráficas de ingresos/gastos, objetivos y presupuestos. Pide: (1) **subir SVG propios como íconos de categoría**; (2) **favicon e ícono de la app según el modo** con `img/icono-Monetae.svg` y `img/icono-Monetae-dark.svg` (añadió también `Monetae-Logo-dark.jpg` y `Monetae-Logo-Nombre-dark.jpg`, versionados en `f31f19c`); (3) **personalizar qué detalles muestra la tarjeta de transacción** (fecha/hora, botones de acción, notas…). (1) y (3) cambian SPEC y contrato: ver D10 y D11. |
| 2026-10-09 (tarde) | «**OK, todo A**»: **G2-A** (publicar T-405 en `main`), **D9-A** (la importación real definitiva espera a una base persistente y a las primeras pantallas de la Fase 5), y OK a arrancar la Fase 5 con `T-501`. **Adrian borró él mismo el worktree de T-405** y su rama; sus commits siguen en `master-dev`. |
| 2026-10-09 | «**OK, todo A**»: **G1-A** (aprobar merge a `main` y push de la Fase 4), **L1-A** (T-405: préstamos de largo plazo sin desembolso con desembolso sin dinero, principal = suma de pagos, ítem `principal_assumed`), **X1-A** (transferencias entre monedas distintas, después de V1), **X2** (borrar los 4 worktrees de la Fase 4: **los borró Adrian él mismo**, junto con sus ramas `codex/T-40x`; el coordinador comprobó que sus 4 commits están en `master-dev`). |
| 2026-10-08 (noche) | «**Acepto todas tus recomendaciones. OK, puedes continuar con el Paso 3**»: ADR-008 **J1-A, J2-C, J3-A**; autorizó un `--dry-run` sobre una **copia** del respaldo real **solo con conteos y saldos**; lanzó la Fase 4. |
| 2026-10-08 (noche) | **«Acepto todas tus recomendaciones. OK, puedes continuar con el Paso 3».** Queda **ADR-008 ACEPTADO** con **J1-A, J2-C, J3-A** (la letra de J2 se aclaró: la recomendada es la C). **Autoriza un `--dry-run` sobre una copia de su respaldo real al final de la Fase 4** (solo conteos y saldos, nunca filas). **Lanza la Fase 4.** |
| 2026-10-08 (noche) | **«Todo A»** a las recomendaciones: **D1-A** (publicar tras verificar), **D2-A** (cancelar todas las programadas sin publicar), **D3-A**, **D4-A**, **D4b-A**, **D5: J1-A y J3-A**, **D8-A** (tasa de importación: `--fx-rate`, o la de `app_settings` como provisional). **J2 queda por aclarar**: la recomendada es la **C** y «A» es otra opción (ver §5). Confirmó que **el push de las 17:36 fue suyo**. Ejecutó `wsl --shutdown` para restablecer Docker. |
| 2026-10-08 (tarde) | **«OK»** al plan de reanudación (Pasos 1 y 2) y al conjunto de recomendaciones D1–D6, interpretado por el coordinador como **«todo A»**: D1 publicar docs, D2 cancelar todas las programadas sin publicar al archivar, D3 contrato, D4 alcance acotado de la Fase 4, D4b `/imports` diferido, D5 ADR por redactar, D6 limpieza. *Si no era esa la intención, Adrian debe decirlo.* |
| 2026-10-08 (tarde) | **D6 ejecutada por Adrian:** eliminó los 10 worktrees restantes (y antes, 8); quedan solo `main` y `master-dev`. |
| 2026-10-08 (tarde) | Adrian abrió Docker Desktop; el coordinador comprobó que **sigue sin ser accesible** desde WSL (D0). |
| 2026-10-08 (mañana) | Continuar la Fase 3; aprobar el merge a `main` (gate `gate_621dc454eeee`); protocolo de sesión en `CLAUDE.md` §10. El push de `main` lo hizo alguien a las 17:36. |
| 2026-10-07 | ADR-001 **A** (UI propia en Flutter Web reutilizando widgets de Cashew), ADR-002 **A** (sesión en servidor + cookie), ADR-003 **A** (interés en base caja; pago primero a interés), ADR-004 **A** (tipo de cambio manual manda), ADR-006 **A** (PIN, luego WebAuthn), ADR-007 **A** (SQLAlchemy síncrono). |
| Fases 0–2 (oct 2026) | Importador **SQLite primero**, CSV solo como rescate, siempre sobre una copia; el respaldo real es Cashew **v48**. Etiquetas en V1. Nombres duplicados permitidos en categorías y personas (únicos solo en cuentas y etiquetas). Usuarios solo por CLI en V1. `PATCH /transactions/{id}` admite `account_id` (misma moneda) y `kind`. |
| Fases 0–2 (oct 2026) | Agentes: **Codex** (`gpt-6.1-sol` general / `gpt-6-astra` el más potente / `gpt-6-luna` ligero) para backend y, después, UI; **Antigravity** solo como relevo; **Command Code** de reserva. |

## 5. Decisiones pendientes

Cada una: contexto → opciones (la más recomendable primero) → impacto.

**G10 · Publicar `master-dev` en `main`** (T-528, T-529, T-530, T-532, T-703, docs, README).
- **A (recomendada):** al retomar, levantar la pila de revisión, que Adrian pruebe esas pantallas y luego publicar. *Razón:* es el flujo acordado el 2026-10-21 (todo se ve antes de llegar a `main`).
- B: publicar ya en `main` sin probar (el código está verificado por el coordinador, pero sin la revisión visual de Adrian).

**Producción en el VPS nuevo** (decisiones ya tomadas el 2026-10-21, falta aplicarlas): instalar los respaldos (T-703, `docs/backup-alfa.md`), ALFA-IP = A (Caddyfile del paso 9 de `docs/deploy-alfa.md`), Cloudflare Access con OTP por correo. Desde aquí no se pudo confirmar si llegaron a aplicarse en el VPS cancelado.

**BETA · Despliegue de beta** (ADR-009 e; **pospuesta** por Adrian el 2026-10-18): instancia aparte, fijada a un tag promovido desde alfa.

**ALFA-AUTODEPLOY · Autodespliegue de alfa desde `main`** (Adrian lo está configurando: sondeo cada 5 min, luego webhook). `git pull` + `compose up --build` **no recompila la web** (`apps/web/build/web` no está en git y root no tiene Flutter, `docs/deploy-alfa.md` paso 3).
- **A (recomendada):** que el proceso compile la web como `<USUARIO_DEV>` desde un clon limpio de `main` e instale `build/web` en producción (script + guía; tarea Codex medium). *Razón:* mantiene la separación de usuarios ya decidida en ADR-009.
- B: compilar Flutter dentro de una imagen Docker (etapa de build en el compose). Más autónomo, pero imagen grande y cambio de arquitectura del despliegue.

**Contrato vs. backend (`/reports/budgets`, `/reports/goals`):** A (recomendada) implementarlos en el backend (Codex high) para el historial de periodos pasados; B quitarlos del contrato hasta necesitarlos.

**Nuevos TODO (2026-10-21):** periodos pasados de presupuesto (`pastBudgetsPage`, ícono de historial de la tarjeta); lista de objetivos desde «Más» (`objectivesListPage`); contraste del «+» en tema claro (T-531).

**TODO de la sesión 2026-10-18 (delegables más adelante):** ícono del objetivo; «cada N» periodos y límites por categoría editables (`editBudgetLimitsPage`); filtro «Sin categoría» (requiere contrato); crear presupuesto/objetivo desde las filas del formulario de transacción (`new_transaction_page.dart`, TODO(F1)); UI del historial de presupuesto/meta con D12; borrar transacción desde el modo editar; editar transferencias/préstamos desde su recurso.

**D7 · Para más adelante:** ADR-005 · orden de categorías · OAuth Google y proveedor de tipo de cambio (Fase 6; habilita el paso 4 «mercado» de la sugerencia y «Ver todos los tipos de cambio») · zona horaria de la UI · radio de tarjetas 20 vs 15 dp · persistir los ajustes del menú ⋮ (hoy en memoria).

## 6. Siguiente paso concreto

1. **Adrian, antes de cancelar el VPS:** guardar en la laptop el dump de la BD de alfa (y anotar su commit), el `.env` de producción, el Caddyfile y `/etc/monetae/backup.conf` si existe; pausar el DNS de `<DOMINIO_ALFA>` en Cloudflare (`README.md` «Antes de cancelar el VPS»).
2. **Al volver:** nuevo VPS según `README.md`; desplegar, restaurar el dump, instalar respaldos, ALFA-IP y Cloudflare Access.
3. **Coordinador (Comando 2):** crear un Run nuevo; levantar la pila de revisión para que Adrian pruebe T-528/T-529/T-530/T-532 y resolver **G10**.
4. **Siguiente ronda** (Codex `gpt-6.1-sol` o el modelo equivalente que exista entonces, desde `master-dev`; comprobar antes los modelos disponibles): **T-704** ALFA-AUTODEPLOY A (medium) ∥ **T-605** `/reports/budgets|goals` en backend (high) ∥ **T-533** lista de objetivos desde «Más» + contraste del «+» claro (medium); después **T-534** periodos pasados de presupuesto (high, depende de T-605).
5. Reglas vigentes: todo cambio se ve primero en la pila de revisión; a `main` solo con OK de Adrian; si un worker se queda sin crédito, el coordinador termina lo que no puede quedar a medias.

## 7. Estado del Run, de los worktrees y de los agentes abiertos

**Todo esto desaparece con el VPS.** Última foto (2026-11-20):
- **Orca:** Run `run_4b9f0cfbce1e` (T-703 `task_b0e2ec8aedba`, T-528 `task_c7b834a77077`, T-530 `task_678240fd4420`, T-529 `task_dac617fde435`: `completed`; workers liberados). Gate G10 `gate_e0eb8118b6d3` (pendiente, tarea marcador `task_ab59396c10ef`) en ese Run. Run anterior `run_05f27056ac71` (G8/G9 resueltos). En un entorno nuevo **no existirán**: crear un Run nuevo y volver a proponer G10.
- **Worktrees:** `~/propio2/Monetae` (`main`), `~/propio2/Monetae-master-dev` (`master-dev`) y 4 de Orca ya fusionados y limpios (`codex-T-528/529/530/703`). Nada sin commit.
- **Pila de revisión `monetae-review`** (8091, datos sintéticos): encendida hasta que se cancele el VPS. Para levantarla en otro entorno, desde un clon de `master-dev`:
```bash
(cd apps/web && flutter build web --release && chmod -R a+rX build/web)
cp .env.example .env && sed -i 's/^MONETAE_COOKIE_SECURE=true$/MONETAE_COOKIE_SECURE=false/' .env
export MONETAE_WEB_PORT=8091 COMPOSE_PROJECT_NAME=monetae-review   # compose no lee el .env de la raíz para interpolar
docker compose -f infra/docker-compose.yml up -d --build db api web
docker compose -f infra/docker-compose.yml exec api python -m monetae.cli create-user --email revision@example.test
rm -f .env
# tras cada integración: recompilar la web y `docker compose … restart web`
```
- **Producción alfa:** en el VPS cancelado (`<RUTA_PRODUCCION>`, Docker del sistema, `<USUARIO_ADMIN>`). Sus datos solo sobreviven en el dump que guarde Adrian.

## 8. Limitaciones y riesgos conocidos

- **Pausa (2026-11-20):** sin VPS no hay alfa ni entorno de agentes. Si no se guarda el dump de alfa antes de cancelar, sus datos se pierden. Al volver, las versiones (Flutter 3.47.x, modelos de Codex, Orca, imágenes Docker) pueden haber cambiado: verificar todo con §9 antes de lanzar workers.
- **VPS:** `<USUARIO_DEV>` no tiene sudo: los paquetes del sistema los instala Adrian (`<USUARIO_ADMIN>`). Docker rootless no publica puertos < 1024. No mezclar nunca el Docker de producción (sistema) con el de desarrollo: comparten el loopback (el **8090 es de alfa**). El shell de los agentes puede tener **umask 077**: los archivos nuevos quedan ilegibles para los contenedores (ver §7).
- **Docker Desktop / WSL:** ya no aplica en el VPS (Docker rootless con `systemctl --user`, linger activo). Solo si se vuelve a trabajar en la laptop: reactivar *Settings → Resources → WSL integration* y `wsl --shutdown`.
- **Importación real:** el `apply` nunca se ha ejecutado (solo `--dry-run` sobre copias, cuadre exacto); espera a D9-A. El importador es **solo inserción**. Préstamos con principal supuesto (L1-A) aparecen `settled` hasta corregirlos con `adjustment` (el `PUT` del desembolso crea efectivo).
- **UI:** Inicio sigue la skill `cashew-inicio-ui`; sus botones «añadir» y «Editar» y el detalle de categorías son TODO (F1). Formato de montos de Cashew («1.234,50 S/.») fijado a mano en `currency_format.dart`. El favicon sigue el modo del **sistema/navegador**, no el tema de la app. Las transacciones en moneda extranjera muestran solo el original (el contrato no trae el convertido).
- **Agentes:** Antigravity resultó poco fiable (afirmó pruebas verdes con 12 fallos; ignora mensajes que no son respuestas a su `ask`). Verificar siempre por cuenta propia; preferir Codex.
- **Íconos de Cashew:** sus 277 PNG de categoría tienen licencia dudosa; **no** copiarlos (SPEC RF-46).
- **Presupuestos y metas en moneda distinta de la base:** toda conversión pasa por la base (PEN). Un presupuesto o meta en USD con gastos en USD muestra 0.00 hasta que exista una tasa PEN→USD en `exchange_rates` (proveedor en la Fase 6 o tasa manual).
- **Reportes:** sin proveedor de tipo de cambio (Fase 6), con moneda de reporte ≠ base todo cae en `unconverted_count` salvo tasas insertadas a mano en `exchange_rates`.
- **Sin auditoría de seguridad externa** (Fase 7). La BD admite un `income` negativo por SQL directo (`ARCHITECTURE.md` §10.12). Límite de login detrás de proxy (§10.10). `501 google_login_not_available` fuera del contrato (§10.11).
- **Zona horaria en la UI:** la presentación asume America/Lima (UTC−5 fijo) aunque `CurrentUser.timezone` admite cualquier zona IANA. Generalizarlo es una tarea aparte (decidido en T-513, 2026-10-10).
- **Disco:** en el VPS ≈ 92 GB libres de 99 GB (2026-10-16). Aun así, borrar artefactos ignorados (`build/`, `.dart_tool/`, `.venv/`) de worktrees ya fusionados. Playwright + Chromium para capturas ocupa ≈ 600 MB (instalarlo en el scratchpad de la sesión).
- **Repositorio público:** todo push se audita antes; los datos reales solo viven en `reference/backups/` (ignorado).
- **Ajustes del menú ⋮** (pestaña Transferir, adjunto) solo en memoria: se pierden al recargar la página.
- **Clon de Cashew anterior** a las capturas 20–25: varios controles nuevos (menú ⋮ (d), ✕/↓/ⓘ de «Transferir saldo») siguen las capturas, no el código.
- La cuota de Claude Pro es limitada: delegar generación de código; reservar al coordinador specs, revisión e integración.

## 9. Cómo retomar (comandos exactos)

```bash
# 0) Leer: este archivo, AGENTS.md, CLAUDE.md (§10), docs/SPEC.md v0.7, docs/ui/home-layout.md, ADRs y tareas. Luego:
# Entorno nuevo (tras la pausa): preparar según README.md y clonar ambas ramas:
#   git clone https://github.com/Adrian-asandym/Monetae.git ~/propio2/Monetae
#   git -C ~/propio2/Monetae worktree add ~/propio2/Monetae-master-dev master-dev
cd ~/propio2/Monetae-master-dev                      # como <USUARIO_DEV>; main está en ../Monetae
git status -sb && git log --oneline -5 && git worktree list
git -C ../Monetae log --oneline -1 && GIT_TERMINAL_PROMPT=0 git -c credential.helper= -c credential.helper='!gh auth git-credential' ls-remote origin refs/heads/main refs/heads/master-dev

# 1) Herramientas (en el VPS el Python del sistema es 3.12; el proyecto usa el de uv)
export PATH="$HOME/.local/bin:$HOME/flutter/bin:$PATH"
uv --version && docker compose version && flutter --version | head -1
orca status --json | head -5     # Orca nuevo: crear un Run (`orchestration run-create`); los Runs del VPS anterior no existen
orca orchestration gate-list --json | grep -E '"(id|status)"'      # gates abiertos


# 2) Backend (≈ 8 min; BD propia)
cp .env.example .env && MONETAE_DB_PORT=5433 COMPOSE_PROJECT_NAME=monetae-check docker compose -f infra/docker-compose.yml -f infra/docker-compose.dev.yml up -d db   # el override publica la BD (T-701)
cd services/api
export MONETAE_TEST_DATABASE_URL=postgresql+psycopg://monetae:change-me@127.0.0.1:5433/postgres MONETAE_REQUIRE_DB=1
export MONETAE_DATABASE_URL=$MONETAE_TEST_DATABASE_URL
uv sync --frozen && uv lock --check && uv run ruff check . && uv run ruff format --check . && uv run mypy
uv run pytest -q                                        # esperado: 1211 passed (usar MONETAE_DB_PORT=5434 si la pila de revisión ocupa el 5433)
uv run alembic upgrade head && uv run alembic check     # cabeza: 0012
cd ../.. && python3 -I scripts/check_openapi.py         # 90 paths, 133 operaciones
COMPOSE_PROJECT_NAME=monetae-check docker compose -f infra/docker-compose.yml down -v && rm -f .env

# 3) UI
cd apps/web && flutter pub get && dart analyze && flutter test && flutter build web --release   # esperado: 509 pruebas (master-dev)
grep -rE "drift|firebase|appStateSettings|package:budget/" lib || echo limpio

# 4) Recorrido real web+API por nginx (sin navegador): apps/web/tool/e2e_session.sh (proyecto monetae-t503, puertos 5444/8001/8081)
```

## Anexo A · Qué incluye el backend (verificado sobre la cabeza de `master-dev`)

FastAPI síncrono (ADR-007) en `services/api`: **46 de 89 rutas = 73 de 131 operaciones**.

- **Acceso:**
  - login por correo y contraseña (argon2id);
  - sesiones opacas con cookie `HttpOnly` y CSRF con HMAC + `Origin`;
  - límite de intentos;
  - `users/me` con preferencias: tema, acento, widgets, `transaction_card` (RF-47) y `default_account_id` (RF-48).
  - Usuarios solo por CLI.
- **Catálogos:** cuentas (con saldo y `transaction_count` calculados), categorías (2 de sistema de interés), personas con alias y etiquetas.
- **Libro mayor:** transacciones, transferencias (también entre monedas), lotes y programadas.
- **Préstamos (T-301/T-302):** saldo y estado calculados; interés primero; exceso con `adjustment` o `income_expense`; revalidación del libro.
- **Suscripciones (T-303/T-304):** archivado reversible y totales por moneda.
- **Reportes (T-506/T-508):** `cash-flow` (con `cumulative_net`) y `categories`.
  - **Base caja:** el interés cuenta en la fecha del pago y el capital nunca.
  - **Multimoneda:** `fx_rate_to_base` + `exchange_rates` del día o anterior, con `unconverted_count`.
  - **Periodos:** zona horaria del usuario, semanas ISO.
- **Base de datos:**
  - Migraciones: `0001` identidad y catálogos, `0002` intentos, `0003` transacciones, `0004` transferencias, `0005` préstamos, `0006` suscripciones, `0007` importador, `0008` `exchange_rates` (tabla global).
  - FK compuestas con `user_id`.
- **Importador de Cashew** (`python -m monetae.cli import-cashew`): SQLite v48 en solo lectura sobre una copia; idempotente; `--dry-run`; cuadre atómico; préstamos ADR-008 + L1-A. Documentación en `docs/importers/`.
- **Calidad:** 1032 pruebas con PostgreSQL real; `ruff`, `mypy --strict` y `alembic check` limpios; cero `type: ignore`.
- **No implementado (operaciones del contrato):** usuarios 9 (PIN/WebAuthn), reportes 6, notificaciones 6, metas 6, presupuestos 6, reglas de categoría 5, reglas recurrentes 5, importaciones 4, adjuntos 4, íconos 4, Google OIDC 1, exportaciones 1 y sugerencia de tipo de cambio 1.

**UI `apps/web` (Flutter Web):**
- **Componentes de Cashew desacoplados:** tema, tarjeta, circular, líneas, resumen, selector, presupuestos y objetivos. Cada uno conserva su procedencia y el aviso GPL; `NOTICE` y `LICENSE` vienen de Cashew.
- **Datos:** DTO generados del contrato y cliente HTTP con CSRF.
- **Pantallas:** acceso, lista de transacciones e Inicio provisional.
- **Demos:** `/#/demo/home` y `/#/demo/budgets-goals`.
- **Textos y marca:** i18n es/en; marca por modo.
- **Despliegue:** servida por nginx (`infra/web/default.conf`) en el mismo origen que la API.

## Anexo B · GitHub

`origin` = `https://github.com/Adrian-asandym/Monetae.git` (público). Antes de cada push se verifica el historial (sin `.env`, claves, `reference/`, respaldos; únicos `.sqlite`/`.csv` versionados: los 3 fixtures sintéticos de `services/api/tests/fixtures/cashew_v48/`; sin correos reales). `origin/main` está en `dbdd806` (T-531, 2026-10-21); `origin/master-dev` en el commit del cierre del 2026-11-20. Comando: `GIT_TERMINAL_PROMPT=0 git -c credential.helper= -c credential.helper='!gh auth git-credential' push origin main master-dev` (sin `--force`; `gh` autenticado como `Adrian-asandym`).

## Anexo C · Lecciones operativas (no repetir errores)

- **Verificar, no confiar en el resumen del worker:** correr yo `ruff`, `mypy`, `pytest`, leer el servicio entero y hacer pruebas manuales. Así aparecieron: un bloqueo `FOR UPDATE` por petición (5,6 s → 0,03 s), duplicados de nombre mal aplicados, citas inventadas, errores de conteo y el `commit` posterior a la respuesta.
- **`TestClient` no es un servidor:** espera a que la app termine por completo y oculta errores de orden respuesta/commit. Probar además con `uvicorn` real y `httpx`.
- **Releer la spec contra el contrato y el código antes de lanzar:** en la Fase 3 corregí mi propia spec dos veces al lanzar. Las preguntas del worker (`ask`) fueron todas legítimas: responderlas con el contrato abierto.
- **Reglas de bloqueo:** las lecturas no toman bloqueos de fila; las escrituras usan bloqueos consultivos con orden fijo.
- **Orca:** `worker-start` puede devolver `outcome_unknown` aunque el worker trabaje; Antigravity pide «trust workspace» en cada worktree; Codex puede mostrar un menú «Update available» que solo Adrian puede saltar; `gate-create` no acepta `--run` y deja la tarea en `ready` (marcarla `completed` a mano); al abrir sesión hay que re-vincular el Run (`run-use --id`); solo **una** espera `check --wait` por Run (`waiter_exists` si queda una colgada), y menos de 10 min por llamada; no se pueden editar las especificaciones de una tarea ya creada (crear otra y marcar la vieja `failed/superseded`).
- **Shell:** nunca `pkill -f` ni `pgrep -f` con un texto que aparezca en el propio comando (mata el shell, código 144); parar servidores por puerto con `ss -ltnp`.
- **Modelos Codex** (`~/.codex/models_cache.json`): `gpt-6.1-sol` (general), `gpt-6-astra` (el más potente), `gpt-6-luna` (ligero; sirve para CRUD pero exige revisar las reglas).
- **Privacidad:** nunca leer filas de `reference/backups/`; trabajar sobre una copia; los fixtures son sintéticos.
- **La fixture sintética no basta:** en la Fase 4 ocultó tres supuestos falsos sobre los datos reales de Cashew (series de ocurrencias, emparejado unidireccional, préstamos sin desembolso). Antes de dar por buena una suposición sobre datos ajenos, leer el código de referencia (`reference/Cashew`) y correr un `--dry-run` real agregado. **No poner cifras del respaldo real en archivos versionados** (el repositorio es público).
- **Orca/Codex:** si `worker-start` falla en `agent_readiness` por el aviso «Update available», enviar *Esc* a la terminal (`orca terminal send --terminal <h> --text $'\x1b'`; nunca «Update now» ni «Skip until next version») y reintentar con `worker-start --task <id> --retry-of <dispatch> --worktree path:<dir> --terminal <h>`. Para un seguimiento en la misma terminal: `worker-start --spec ... --worktree path:<dir> --terminal <h>`.
- **Shell:** en `--body "..."` no usar acentos graves (el shell los ejecuta); usar comillas simples.
- **Bases de datos en paralelo:** nunca compartir proyecto/puerto de Compose entre workers; asignar `MONETAE_DB_PORT` y `COMPOSE_PROJECT_NAME` propios.
- **Orca, entregas:** `check --wait` vuelve a entregar la misma *Delivery* hasta confirmarla con `check --ack <delivery_id>`; tras responder (`reply --id <msg> --run <run>`) o procesar un `worker_done`, confirmar en la siguiente llamada.
- **`reference/` no existe en los worktrees** (está ignorado): dar a los workers la ruta absoluta del clon principal (en el VPS, `~/propio2/Monetae/reference/Cashew/budget/` del home de `<USUARIO_DEV>`, escrita como ruta absoluta en la spec) y **prohibir** `reference/backups/` en cada spec de UI.
- **Revisar las capturas (goldens) yo mismo:** así apareció la regresión del formato de importes («170,00 S/»). `intl` no trae el formato peruano ni con `es_PE`.
- **Contrato por delante del backend:** al cambiar un esquema ya implementado, `test_contract_subset` falla a propósito hasta integrar la tarea del backend; decirlo en `STATUS` y en la spec.
- **Adrian deja a veces archivos sin commit en ambas carpetas** (p. ej. imágenes en `img/`): versionarlos en `master-dev` y, antes del ff de `main`, quitar las copias **idénticas** (comprobar hash) de la carpeta de `main`.
- **Disco:** borrar solo artefactos ignorados (`git check-ignore`) de worktrees fusionados; las carpetas las borra Adrian.
- **Pila de revisión:** proyecto Compose propio (`monetae-review`), usuario `@example.test`, datos de la **fixture sintética**, contraseña solo en el chat; para servidores locales por HTTP, `MONETAE_COOKIE_SECURE=false` solo en `.env`.
- **Capturas de Flutter Web sin navegador visible:** `uv venv` + `pip install playwright pillow` + `playwright install chromium` en el scratchpad; iniciar sesión **por la API antes** de cargar la app (health → cookie `monetae_csrf` → `POST /auth/login` con `Origin` y `X-CSRF-Token`), luego `goto /`; `color_scheme="dark"` para el tema; la ruta `#/transactions/new` no se abre por URL (abrir con «+»); en canvaskit usar `mouse.move` + `down` + `up` (un `click` simple a veces solo muestra el tooltip). Medir colores/alturas de las capturas de Adrian con Pillow (Cashew a 400 dp ≈ 500 px: escala 1,25).
- **Nunca `dart format lib` entero:** reformatea archivos ajenos a la tarea; formatear solo los tocados.
- **El código lo escribe Codex**, aunque la petición diga «implementa»; el coordinador planifica, especifica y verifica (memoria `delegate-code-to-codex`).
- **Codex en Orca:** si `worker-start` deja la terminal con `account/read failed … timed out`, la terminal queda en el shell (`agent_unconfigured`): `worker-stop --dispatch <id>` y `worker-start --task <id> --retry-of <id> --worktree path:<dir> --agent codex --model … --effort …` en terminal nueva. Para las piezas siguientes reutilizar la terminal con `worker-start --task <nueva> --worktree path:<dir> --terminal <h>` (sin «Update available»). Los latidos (`heartbeat`) llegan como mensajes: confirmarlos con `--ack`.
- **Goldens que dependen de `DateTime.now()`** se rompen solos al cambiar el día: antes de culpar a un worker, correr la misma suite en `master-dev` (T-518).
- **Contrato cambiado ⇒ regenerar DTO de la UI en la misma integración** (`python3 -I apps/web/tool/generate_dtos.py`, sin `dart format`) y probar la UI contra la **API real** antes de publicar en la pila: un `enum` nuevo (`system_key`) hizo fallar toda la lista de categorías y la UI lo mostró como «no se pudo conectar» (2026-10-12). Las pruebas con `ApiClient` falso no lo detectan.
- **Medidas de Adrian en dp:** suelen ser px de la captura (escala 1,25); manda el código de Cashew + la captura (pieza 9).
- **`rm -rf "$VAR"/*`** está bloqueado por seguridad: usar rutas literales.

- **Detrás de un proxy, probar la cadena real de cabeceras:** `trusted_proxies` en Caddy no basta para la IP del cliente (añade la IP de Cloudflare al final de `X-Forwarded-For`). Simular con `caddy run` en un puerto alto y un servidor que imprima cabeceras antes de dar por buena una configuración (2026-10-16).