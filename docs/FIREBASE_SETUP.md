# Guía de Integración Firebase — MONEVA

La arquitectura de MONEVA desacopla la persistencia mediante la interfaz [`FinanceRepository`](../lib/data/repositories/finance_repository.dart). Actualmente funciona en modo **local-first** con [`LocalFinanceRepository`](../lib/data/repositories/local_finance_repository.dart).

## Pasos para activar la nube (Auth + Cloud Firestore)

1. Crear el proyecto en [Firebase Console](https://console.firebase.google.com/) y habilitar:
   - **Authentication** (Correo/contraseña y/o Google Sign-In).
   - **Cloud Firestore** (modo producción).
   - **Cloud Messaging (FCM)** si se usarán notificaciones push.
2. Instalar y ejecutar FlutterFire CLI:
   ```bash
   dart pub global activate flutterfire_cli
   flutterfire configure --project=<TU_PROJECT_ID>
   ```
   Esto generará `lib/firebase_options.dart`, `android/app/google-services.json` e `ios/Runner/GoogleService-Info.plist`.
3. Agregar los paquetes en `pubspec.yaml`:
   ```bash
   flutter pub add firebase_core firebase_auth cloud_firestore
   ```
4. Desplegar las reglas incluidas en [`firestore.rules`](../firestore.rules):
   ```bash
   firebase deploy --only firestore:rules
   ```
5. Implementar `FirestoreFinanceRepository implements FinanceRepository` usando la ruta `users/{userId}/{coleccion}` (aislada por usuario) y reemplazar el override de `financeRepositoryProvider` en `lib/main.dart`.

## Seguridad del asistente IA (Sección 16)
- Nunca almacenar claves de API de modelos IA dentro del cliente Flutter.
- Exponer el asistente mediante una **Firebase Cloud Function** autenticada que verifique `context.auth.uid`, lea únicamente los datos autorizados del usuario y devuelva respuestas sin ejecutar operaciones financieras automáticas.
