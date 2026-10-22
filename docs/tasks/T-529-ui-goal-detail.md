# T-529 · Pantalla de detalle de objetivo

> Lee primero `docs/STATUS.md`, `AGENTS.md` y la skill `.claude/skills/cashew-inicio-ui/SKILL.md`.

- **Agente:** Codex `gpt-6.1-sol`, esfuerzo high.
- **Rama:** `codex/T-529-goal-detail`, sale de `master-dev` **después** de integrar T-528 (reutiliza su página y controlador como patrón).
- **Decisión:** Adrian, 2026-10-21 (plan aprobado).

## Contexto
- Tarjetas de objetivo: `lib/widgets/goal_card.dart`, `lib/widgets/budget_goal_lists.dart`, en Inicio y en la pestaña de objetivos. Tocar una todavía no abre nada.
- Contrato 0.8.0: `GET /api/v1/goals/{id}`, `GET /api/v1/reports/goals` (progreso) y `GET /api/v1/transactions?goal_id=…` (D12: mismo predicado que el reporte).
- Cashew (solo lectura): `/home/dev/propio2/Monetae/reference/Cashew/budget/lib/pages/objectivePage.dart` (cabecera con progreso, importe y fecha límite, lista de transacciones del objetivo). **Prohibido** `reference/backups/`.
- Patrón: `lib/pages/budget_detail_page.dart` y `lib/api/budget_detail_controller.dart` (T-528).
- **Hallazgos de T-528 que aplican aquí:** `/api/v1/reports/goals` está en el contrato pero **no tiene handler** en el backend: usa el progreso embebido en `GET /goals/{id}` (`progress_amount`, `report_total`), como Inicio. Los movimientos `kind=loan` traen el pago completo (capital + interés): **nunca** los sumes como ahorro/gasto en la UI (capital ≠ gasto); si muestras algún cálculo propio, exclúyelos con aviso. Otras monedas: no se suman ni se convierten.

## Qué hacer
1. Tocar una tarjeta de objetivo (Inicio y pestaña de objetivos) abre **«Detalle de objetivo»** fiel a `objectivePage.dart`: cabecera (nombre, ahorrado/gastado vs. meta, porcentaje, barra, fecha límite y «X/día para N días» si aplica, como la tarjeta) y la **lista de todas las transacciones del objetivo** (`goal_id`, paginada; tocar una abre la edición y al volver se refresca).
2. Distingue objetivo de ahorro y de gasto como la tarjeta. Monedas como en T-528.
3. Estados: cargando, error con reintento, sin transacciones.
4. i18n es/en: inserta tus claves **justo después de la clave `goalComplete`**.
5. Pruebas: abre desde ambos sitios; pide `goal_id`; volver de editar refresca; goldens claro/oscuro (ahorro y gasto).

## Archivos permitidos
Nuevos `apps/web/lib/pages/goal_detail_page.dart` y `apps/web/lib/api/goal_detail_controller.dart`; `apps/web/lib/widgets/goal_card.dart`, `apps/web/lib/widgets/budget_goal_lists.dart` (solo el toque de objetivos), `apps/web/lib/pages/budgets_page.dart` y `apps/web/lib/pages/home_page.dart` (solo pasar el toque de objetivos), `apps/web/lib/api/transaction_feed.dart` y `apps/web/lib/api/api_client.dart` (solo `goal(id)` y el parámetro `goal_id`), `apps/web/lib/pages/app_shell.dart` (solo si hay que pasar la sesión a la página de objetivos), `apps/web/lib/l10n/**`, `apps/web/test/**`. Si te conviene extraer piezas comunes de `budget_detail_page.dart`, pregunta antes (`ask`). **No** toques backend ni contrato.

## Criterios de aceptación
1. `cd apps/web && dart analyze` sin avisos; `flutter test` todo verde (pega el resumen).
2. `flutter build web --release` compila.
3. Goldens revisables. Si un golden existente cambia, explica por qué.
4. Formatea solo los archivos que tocas. Un commit `feat(web): goal detail screen (T-529)`, sin push, sin merge ni rebase sobre `master-dev`. `worker_done` con archivos tocados, decisiones de fidelidad (citando Cashew) y la salida de verificación.

## Entorno
`export PATH="$HOME/flutter/bin:$HOME/.local/bin:$PATH"`.
