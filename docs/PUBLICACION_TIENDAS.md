# Guía de Publicación en Google Play Store y Apple App Store — MONEVA

La aplicación **MONEVA** ya tiene configurados:
- **Nombre visible:** `MONEVA` en Android (`AndroidManifest.xml`) e iOS (`Info.plist`).
- **Application ID (Android):** `com.moneva.app` (`android/app/build.gradle.kts`).
- **Íconos oficiales:** generados para Android (`mipmap-*`), iOS (`AppIcon.appiconset` RGB sin transparencia), Web y maestros de tienda (`assets/icon/moneva_icon_1024.png` y `moneva_playstore_512.png`).
- **Política de Privacidad:** lista en `docs/privacy_policy.html` (reemplazar correo de soporte antes de publicar).
- **Firma de release preparada:** lee automáticamente `android/key.properties` si existe (sin subir llaves privadas a Git).
- **CI automático:** GitHub Actions genera **`.apk`**, **`.aab` (Google Play)** y valida la compilación de **iOS** en `macos-latest`.

---

## 1. Google Play Store (Android)

1. **Cuenta:** Crear cuenta en [Google Play Console](https://play.google.com/console) (pago único de \$25).
2. **Generar tu llave privada (keystore)** *(en tu computadora, guardarla en un lugar seguro y nunca subirla a GitHub)*:
   ```bash
   keytool -genkey -v -keystore upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```
3. **Crear `android/key.properties`** (ya está ignorado o mantenerlo fuera de Git):
   ```properties
   storePassword=<TU_PASSWORD>
   keyPassword=<TU_PASSWORD>
   keyAlias=upload
   storeFile=<RUTA_A_upload-keystore.jks>
   ```
4. **Compilar el App Bundle firmado (`.aab`):**
   ```bash
   flutter build appbundle --release
   ```
   Archivo generado: `build/app/outputs/bundle/release/app-release.aab`.
5. **Subir a Google Play Console:**
   - Completar ficha de la app (nombre **MONEVA**, descripción corta/larga, capturas, ícono `512×512`, banner `1024×500`).
   - Agregar **URL de Política de Privacidad** (obligatoria para apps de finanzas).
   - Declarar clasificación de contenido y seguridad de datos.
   - Publicar primero en **Prueba interna / cerrada** y luego en **Producción**.

---

## 2. Apple App Store (iOS)

1. **Cuenta:** Unirse al [Apple Developer Program](https://developer.apple.com/programs/) (\$99/año).
2. **Configurar Bundle ID y firma en Xcode** (desde una Mac con Xcode):
   - Abrir `ios/Runner.xcworkspace`.
   - En **Signing & Capabilities**, elegir tu **Team** y definir el **Bundle Identifier** (`com.moneva.app`).
3. **Generar y subir el build (`.ipa`):**
   ```bash
   flutter build ipa --release
   ```
   Subir el `.ipa` usando **Transporter** o **Xcode → Organizer → Distribute App**.
4. **En [App Store Connect](https://appstoreconnect.apple.com/):**
   - Subir ícono `1024×1024` (sin transparencia), capturas de iPhone (y iPad si aplica).
   - Completar **App Privacy**, categoría **Finanzas** y **URL de Política de Privacidad**.
   - Probar en **TestFlight** antes de enviar a revisión oficial.

---

## 3. Versionado (`pubspec.yaml`)
Antes de cada nueva actualización en tiendas, incrementa `version:` en `pubspec.yaml`:
- Ejemplo: `1.0.0+1` → `1.0.1+2` (la parte después del `+` siempre debe subir).

## 4. Recomendación de seguridad
- Nunca subas `upload-keystore.jks`, `android/key.properties`, certificados `.p12` ni perfiles `.mobileprovision` al repositorio.
- Agrega `android/key.properties` y `*.jks` a `.gitignore` (verificado antes de producción).
