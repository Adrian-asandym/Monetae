# Monetae para Android · 1.0.0 (2)

Versión de prueba basada en [Cashew 5.4.3](https://github.com/jameskokoska/Cashew/tree/9cfbe50c16d95429891d44faf5f2c77a3abdb93b), de James Kokoska. Conserva la interfaz Flutter de Cashew y modifica la gestión de préstamos directos y deudas. Esta rama independiente, `monetae-v1`, no contiene el proyecto web de `main`.

## Probar con Juan

1. Crea las cuentas **Efectivo** y **Yape** en soles, con dos decimales. Yape se usa como cuenta contable. La app no se conecta al servicio de pagos.
2. En **Préstamos**, toca **+** y elige **Préstamo directo**. Selecciona **Presté**, registra S/ 100 en Efectivo, escribe Juan y elige una categoría. En la entrada rápida, toca **Continuar** tras indicar el importe. Revisa la cuenta y el sentido del préstamo. Deja **Sin interés** y guarda.
3. En **Directos**, abre Juan y toca **Registrar cobro**. Selecciona Yape, la fecha y S/ 100. También puedes registrar varios abonos.
4. Comprueba los cambios de saldo. Efectivo baja S/ 100 y Yape sube S/ 100. El historial muestra los dos movimientos y el préstamo queda **Saldado**. El capital recuperado no aumenta los ingresos.
5. Para una deuda elige **Me prestaron** y, al devolver dinero, **Registrar pago**.

## Intereses y correcciones

- **Monto fijo** y **Porcentaje único** se aplican una sola vez al inicio.
- Las tasas diaria, semanal y mensual generan interés simple por periodos completos sobre el capital pendiente. El mes vence en el aniversario del desembolso o el último día disponible. Los intereses pendientes no se capitalizan.
- Los abonos cubren primero intereses y luego capital. Solo la parte de intereses cobrada o pagada se reconoce como ingreso o gasto en **Intereses**. El historial agrupa ambos componentes del abono.
- Se admiten cuentas de la misma moneda y precisión. Registra los abonos en orden cronológico, hasta hoy. Puedes deshacer el último abono completo y volver a registrarlo. Para cambiar el desembolso o la tasa, deshaz primero los abonos posteriores.
- El flujo anterior **A largo plazo** sigue disponible para los objetivos de Cashew. Usa **Préstamo directo** para la nueva gestión de intereses y abonos.
- La migración local de la versión 46 a la 47 conserva los datos existentes. No puede reconstruir cobros que Cashew no guardó. Conserva una copia de seguridad antes de importar. No restaures bases de Monetae en Cashew.

## Compilar y probar

Se usaron Flutter 3.19.6, Dart 3.3.4, JDK 17, Gradle 7.5 y el SDK de Android 34. Con el SDK y las licencias de Android configurados, ejecuta desde la raíz de esta rama los comandos siguientes. Las pruebas de escritorio requieren SQLite, en Linux con `libsqlite3.so`.

```sh
cd budget
flutter pub get
flutter test --concurrency=1
flutter build apk --release --no-tree-shake-icons
```

El APK universal usa el identificador `pe.monetae.prestamos` y se instala junto a Cashew desde Android 6. La compilación sin `android/key.properties` usa la firma local de pruebas. Para distribuir actualizaciones, configura y conserva tu propia clave de firma. Una firma distinta requiere reinstalar tras hacer una copia de los datos. Ninguna clave privada se incluye en el repositorio.

Esta versión está pensada para probar los préstamos localmente. No transfiere la compra de Cashew Pro. Los servicios de Google, facturación y sincronización de Cashew no están validados para este identificador. La tarea de despliegue de Firebase del proyecto original se ha excluido de esta rama.

## Licencia

Código derivado bajo [GPL v3](LICENSE). Consulta los [créditos y la documentación del proyecto original](CASHEW.md). Los cambios de Monetae figuran en el historial de esta rama.
