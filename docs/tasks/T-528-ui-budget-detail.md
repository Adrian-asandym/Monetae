# T-528 · Pantalla de detalle de presupuesto

> Lee primero `docs/STATUS.md`, `AGENTS.md` y la skill `.claude/skills/cashew-inicio-ui/SKILL.md`.

- **Agente:** Codex `gpt-6.1-sol`, esfuerzo high.
- **Rama:** `codex/T-528-budget-detail`, sale de `master-dev`.
- **Decisión:** Adrian, 2026-10-21 (plan aprobado: «UI del historial de presupuesto/meta con D12»).

## Contexto
- Inicio y la pestaña Presupuestos muestran tarjetas de presupuesto (`lib/widgets/budget_card.dart`, `lib/widgets/budget_goal_lists.dart`, `lib/pages/budgets_page.dart`, `lib/pages/home_page.dart`). Tocar una tarjeta todavía no abre nada.
- Contrato 0.8.0 (`docs/api/openapi.json`): `GET /api/v1/budgets/{id}`, `GET /api/v1/reports/budgets?date_from&date_to…` (progreso del periodo) y `GET /api/v1/transactions?budget_id=…&date_from&date_to` (D12: **el mismo predicado** que el reporte, así que la lista cuadra con el gastado).
- Cashew (solo lectura): `/home/dev/propio2/Monetae/reference/Cashew/budget/lib/pages/budgetPage.dart` (cabecera con nombre/periodo, gastado/restante y barra, circular por categorías del presupuesto, lista de transacciones del periodo). El ícono de historial de la tarjeta abre `pastBudgetsPage.dart`: **fuera de alcance** (deja `TODO(T-528)`; no conectes ese ícono a nada nuevo). **Prohibido** `reference/backups/`.
- Patrón a seguir: `lib/pages/category_detail_page.dart` + `lib/api/category_detail_controller.dart` (T-526), y la lista de transacciones/filtros de `lib/pages/transactions_page.dart` / `lib/api/transaction_feed.dart`.

## Qué hacer
1. Tocar una tarjeta de presupuesto (Inicio y Presupuestos) abre **«Detalle de presupuesto»** del **periodo actual**: cabecera fiel a Cashew (nombre, fechas del periodo, gastado / restante o excedido, barra y «X/día para N días» como la tarjeta), circular de gasto **por categoría** de las transacciones del presupuesto en el periodo (cálculo en la UI a partir de la lista; solo presentación) y la **lista de transacciones** filtrada con `budget_id` + rango del periodo (paginada como Transacciones; tocar una abre la edición existente y, al volver, se refresca).
2. Monedas como en Inicio: el gastado sale del reporte (moneda del presupuesto); las transacciones muestran su importe original. Si el reporte trae `unconverted_count`, muéstralo como lo hace Inicio.
3. Estados: cargando, error con reintento, presupuesto sin transacciones.
4. i18n es/en: inserta tus claves en los `.arb` **justo después de la clave `customBudget`**.
5. Pruebas: abre desde Inicio y desde Presupuestos; pide `budget_id` y el rango correcto del periodo (zona del usuario, como T-526); el circular agrupa por categoría; volver de editar refresca; goldens claro/oscuro.

## Archivos permitidos
Nuevos `apps/web/lib/pages/budget_detail_page.dart` y `apps/web/lib/api/budget_detail_controller.dart`; `apps/web/lib/widgets/budget_card.dart`, `apps/web/lib/widgets/budget_goal_lists.dart` (solo el toque), `apps/web/lib/pages/budgets_page.dart`, `apps/web/lib/pages/home_page.dart` (solo pasar el toque de presupuestos), `apps/web/lib/api/transaction_feed.dart` (solo si hace falta el filtro `budget_id`), `apps/web/lib/l10n/**`, `apps/web/test/**`. **No** toques `new_transaction_page.dart`, la tarjeta de objetivos, el backend ni el contrato. Otro archivo: pregunta (`ask`).

## Criterios de aceptación
1. `cd apps/web && dart analyze` sin avisos; `flutter test` todo verde (pega el resumen).
2. `flutter build web --release` compila.
3. Goldens revisables (con texto). Si un golden existente cambia, explica por qué.
4. Formatea solo los archivos que tocas (nunca `dart format lib`). Un commit `feat(web): budget detail screen (T-528)`, sin push, sin merge ni rebase sobre `master-dev`. `worker_done` con archivos tocados, decisiones de fidelidad (citando líneas de Cashew) y la salida de verificación.

## Entorno
`export PATH="$HOME/flutter/bin:$HOME/.local/bin:$PATH"`.
