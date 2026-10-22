# T-530 · Borrar transacción (modo editar y tarjeta) con «Deshacer»

> Lee primero `docs/STATUS.md`, `AGENTS.md` (§6: nada desaparece; el borrado es lógico) y la skill `.claude/skills/cashew-form-transaccion/SKILL.md`.

- **Agente:** Codex `gpt-6.1-sol`, esfuerzo medium.
- **Rama:** `codex/T-530-delete-transaction`, sale de `master-dev`.
- **Decisión:** Adrian, 2026-10-21 (plan aprobado; TODO de F2 «borrar transacción desde el modo editar»).

## Contexto
- El modo editar existe (T-522, `lib/pages/new_transaction_page.dart` + `lib/api/new_transaction_controller.dart`). Transferencias y préstamos se abren en **solo lectura** (`TODO(F2)`): no se borran desde aquí.
- La tarjeta de transacción ya tiene un botón de borrar (`lib/widgets/transaction_card.dart`, `onDelete` en `transaction_card_list.dart`), hoy solo conectado en la página de demostración (`lib/main.dart`). Revisa si Transacciones/Inicio lo conectan; si no, conéctalo allí también.
- Contrato 0.8.0: `DELETE /api/v1/transactions/{id}` (borrado **lógico**) y `POST /api/v1/transactions/{id}/restore`. `ApiClient` (`lib/api/api_client.dart`) aún no tiene estos métodos. Comprueba en el backend (`services/api`, solo lectura) qué responde al borrar una pierna de transferencia, de préstamo o de corrección de saldo, y trata esos errores con mensaje claro.
- Cashew (solo lectura): `/home/dev/propio2/Monetae/reference/Cashew/budget/lib/pages/addTransactionPage.dart` (botón de borrar en modo editar) y la ventana de confirmación de borrado (`deleteTransactionPopup`, búscala). Clave existente `deleteTransaction` en los `.arb`. **Prohibido** `reference/backups/`.

## Qué hacer
1. En modo editar de una transacción normal (o pierna de corrección, si el backend lo permite), botón de borrar como Cashew → confirmación → `DELETE` → vuelve a la pantalla anterior, que se refresca, y muestra un **SnackBar «Transacción eliminada» con «Deshacer»** que llama a `restore` y vuelve a refrescar.
2. Lo mismo desde el botón de borrar de la tarjeta en Transacciones e Inicio (si existe allí).
3. Sin botón de borrar en transferencias y préstamos (solo lectura).
4. Errores del backend (409/404…) con mensaje legible; nunca se quita la transacción de la lista si el `DELETE` falló.
5. i18n es/en: inserta tus claves **justo después de la clave `deleteTransaction`**.
6. Pruebas: borrar desde editar y desde la tarjeta llama a `DELETE`, refresca y ofrece Deshacer → `restore`; cancelar la confirmación no llama a nada; error del backend se muestra y no borra; transferencias sin botón.

## Archivos permitidos
`apps/web/lib/pages/new_transaction_page.dart`, `apps/web/lib/api/new_transaction_controller.dart`, `apps/web/lib/widgets/transaction_form/**`, `apps/web/lib/api/api_client.dart` (solo añadir `deleteTransaction`/`restoreTransaction`), `apps/web/lib/pages/transactions_page.dart`, `apps/web/lib/widgets/transaction_card.dart`, `apps/web/lib/widgets/transaction_card_list.dart`, `apps/web/lib/l10n/**`, `apps/web/test/**`. **No** toques `home_page.dart`, `budgets_page.dart`, `budget_card.dart`, `budget_goal_lists.dart` (los usa T-528 en paralelo): si Inicio necesita conectar el borrado, pregunta (`ask`). **No** toques backend ni contrato.

## Criterios de aceptación
1. `cd apps/web && dart analyze` sin avisos; `flutter test` todo verde (pega el resumen).
2. `flutter build web --release` compila.
3. Formatea solo los archivos que tocas. Un commit `feat(web): delete transaction with undo (T-530)`, sin push, sin merge ni rebase sobre `master-dev`. `worker_done` con archivos tocados, decisiones de fidelidad (citando Cashew), respuestas del backend comprobadas y la salida de verificación.

## Entorno
`export PATH="$HOME/flutter/bin:$HOME/.local/bin:$PATH"`.
