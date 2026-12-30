# Seguimiento de Desarrollo — MONEVA

> Actualizado: 2026-12-30

## Funciones terminadas
- **Fase 1 (Base y arquitectura):** Proyecto Flutter 3.50 / Dart 3.14 (`android`, `ios`, `web`), estructura por capas (`core`, `domain`, `data`, `features`), `Money` entero exacto (CRC/USD/EUR), `DatePeriods` (quincenas 1–15 / 16–fin de mes, años bisiestos).
- **Fase 2 (Identidad visual Dark Premium):** Paleta exacta (`#080B0D`, `#121719`, `#1A2220`, `#00D69A`, `#008F6B`, `#F5F7F6`, `#89938F`, `#E9AD50`, `#E46D70`), modo claro opcional, `MonevaCard`, `AnimatedMoneyText`, `ProgressRing`, `MonevaEmptyState`, `StatusBadge`.
- **Motor financiero puro (`lib/domain/services/`):**
  - `AvailableMoneyCalculator` (sin doble conteo de obligaciones pagadas o vinculadas).
  - `IncomeDistributionEngine` (distribución antes del próximo ingreso + alertas de déficit).
  - `ObligationStatusEngine` (`scheduled`, `pending`, `upcoming`, `paid`, `overdue`).
  - `BudgetRecoveryEngine` (planes de recuperación multi-mes exactos).
- **Persistencia local (`LocalFinanceRepository`) y estado (`FinanceController`):**
  - Contrato abstracto `FinanceRepository` listo para migrar a Cloud Firestore.
- **Navegación y pantallas base conectadas a datos reales:**
  - Onboarding (2 pasos).
  - Inicio (`DashboardScreen`) con desglose de dinero disponible, acciones rápidas, próximos pagos con botón **Pagar** y metas.
  - Plan (`PlanScreen`) con distribución quincenal y alertas de déficit.
  - Registrar (`RegisterScreen`) para gastos, ingresos y obligaciones.
  - Ahorro (`SavingsScreen`) con metas, fondo de emergencias, aportes y retiros.
  - Análisis (`AnalysisScreen`) con gráfico `fl_chart` ingresos vs. gastos y desglose por categoría.
  - Perfil (`ProfileScreen`) con tema oscuro/claro, moneda y preferencias de notificaciones.
- **Fase 4–6 (Cuentas, presupuestos, categorías y calendario interactivo):**
  - Múltiples cuentas en `AccountsScreen` (`/cuentas`) con ajuste de saldo real y toggle `includeInAvailable`.
  - Presupuestos por categoría (quincenal/mensual) en `PlanScreen` con progreso, restante y alertas (`Cerca del límite` ≥ 80%, `Excedido` ≥ 100%).
  - Categorías personalizadas en `ProfileScreen` con protección referencial (no eliminables si tienen movimientos/presupuestos).
  - Calendario mensual interactivo (`CalendarScreen`, `/calendario`) con indicadores por estado, filtros (`Todos`, `Pendientes`, `Pagados`, `Vencidos`) y diálogo de pago 1:1.
  - Operaciones seguras en `FinanceController`: `markIncomeReceived` (idempotente), `deleteExpense` (restaura saldo y reabre obligación vinculada), `deleteIncome` y `deleteObligation`.
- **Fase 7–8 (Ahorro avanzado, comparaciones e insights automáticos):**
  - `FinancialInsightsEngine` (`comparePeriods`, `generateInsights`, `recommendedMonthlySaving`) con etiquetas explícitas del periodo.
  - `SavingsScreen` con historial detallado de aportes/retiros por meta y aporte mensual sugerido.
  - `AnalysisScreen` con selector **Mensual / Quincenal**, comparación contra periodo anterior, observaciones automáticas, ingresos previstos con botón **Marcar recibido** y gastos recientes con eliminación segura.
- **Fase 9–10 (V2 núcleo local):**
  - `SimulationEngine` (`simulatePurchase`, `simulateInstallments`, `simulateSavings`) y `SimulatorScreen` (`/simulador`) sin modificar datos reales.
  - Entidad `Subscription` (costo mensual/anual equivalente), CRUD en `FinanceController` y `SubscriptionsScreen` (`/suscripciones`).
  - Plan de recuperación presupuestaria interactivo (`showRecoverySheet`) en `PlanScreen`.
  - Exportación CSV RFC 4180 (`CsvExportService`) con vista previa y copia al portapapeles desde `ProfileScreen`.
  - Reglas de seguridad `firestore.rules` (aislamiento estricto por `request.auth.uid == userId`) y guía `docs/FIREBASE_SETUP.md`.
  - Motor `ReminderPlanner` y centro de alertas `NotificationsScreen` (`/notificaciones`) con campana y contador en vivo en `DashboardScreen`.
  - Asistente financiero local (`FinancialAssistantEngine` + `AssistantScreen`, `/asistente`) basado en datos reales y sin ejecutar operaciones automáticas.
  - Compilación `flutter build web --release` verificada (incluyendo Wasm dry run exitoso).
  - Exportación PDF real A4 (`PdfExportService`) accesible desde `ProfileScreen`.
  - Pantalla de autenticación (`AuthScreen`) lista para `FirebaseAuth`.
  - Contratos/parsers listos para integraciones nativas: `ReminderService` (`America/Costa_Rica`) y `ReceiptScannerService` + `ReceiptTextParser`.
- **Pruebas:** **26 pruebas aprobadas** (motor financiero, simulador, insights, CSV, PDF, recordatorios, asistente, parser OCR, `FinanceController` y widget test).

## Funciones en desarrollo
- Ninguna.

## Integraciones externas pendientes de credenciales/dispositivo
- **Firebase real:** conectar `Project ID` / `firebase_options.dart` según `docs/FIREBASE_SETUP.md`.
- **Notificaciones nativas:** conectar `ReminderService` a `flutter_local_notifications` + `timezone`.
- **OCR nativo:** conectar `ReceiptScannerService` a `google_mlkit_text_recognition` en Android/iOS real.

## Errores detectados
- Ninguno tras `flutter analyze` y `flutter test`.

## Dependencias necesarias para próximas fases
- Proyecto Firebase (`google-services.json`, `GoogleService-Info.plist`, `firebase_options.dart`) para nube/Auth/FCM.
- `flutter_local_notifications` + `timezone` para recordatorios locales.
- `google_mlkit_text_recognition`, `pdf`, `excel`, `csv` en V2.
