# Reparto Pivalsan (Android · iOS · Linux)

App móvil **Flutter/Dart** para que los repartidores de Panadería Pivalsan
consulten sus pedidos, marquen entregas y registren cobros desde el celular,
conectándose al servidor del sistema (backend Express + PostgreSQL): puede ser
la PC de la empresa en la red local (`http://IP:3000`) o una dirección pública
con HTTPS si el servidor se publica en Internet (nube o túnel).

- Nombre visible: **Reparto Pivalsan**
- Org / paquete: `com.pivalsan` → Android `com.pivalsan.reparto_pivalsan`,
  iOS `com.pivalsan.repartoPivalsan`
- Plataformas del proyecto: `android`, `ios`, `linux`
- Flutter usado: **3.50.3** (stable, Dart 3.14.3)

## Qué hace

- **Configuración inicial**: pide la dirección de la PC
  (ej. `http://192.168.1.50:3000`), prueba `/api/health` y la guarda con
  `shared_preferences`. Se puede cambiar después desde el icono ⚙ del encabezado.
- **Lista de pedidos** (`GET /api/pedidos/reparto?filtro=todos`): tarjetas con
  cliente, estado, estado de pago, fecha de entrega, nota, teléfono, productos,
  total / pagado / saldo. Se expanden para ver todos los productos.
- **Filtros** Pendientes / Hoy / Todos y **búsqueda** por cliente, número de
  pedido, teléfono u observación (sin distinguir tildes ni mayúsculas).
- **Nuevo pedido** (botón flotante **Nuevo pedido**): elige el cliente con
  buscador, la **fecha de entrega** (Hoy / Mañana / Elegir fecha con calendario),
  productos con cantidades (− / +), observaciones y total; guarda con
  `POST /api/pedidos` usando el usuario admin (`usuario_id: 1`) y el pedido
  aparece enseguida en **Pendientes**. Sirve para dejar anotados desde el celular
  los pedidos del día siguiente sin usar papel.
- **Acciones**: Marcar entregado, En preparación, Cancelar, Reactivar, y
  **Cobrar** con hoja inferior para monto parcial o total + método de pago
  (`POST /api/pagos`).
- **Llamar** (`tel:`) y **WhatsApp** (`https://wa.me/...`, antepone `51` a
  celulares peruanos de 9 dígitos).
- **Tirar para actualizar** y botón de refresco; modo claro/oscuro del sistema;
  `SafeArea` para notch/Dynamic Island y barra de gestos.
- **Funciona con Wi-Fi o datos móviles**: no exige estar en la misma red; solo
  necesita que la dirección configurada sea accesible. Se puede dejar la
  dirección fija al compilar con
  `--dart-define=PIVALSAN_SERVER_URL=https://tu-servidor` para que el
  repartidor abra la app y entre directo a los pedidos sin configurar nada.
- Errores de red claros (sin conexión, IP incorrecta o servidor apagado) con
  botón **Reintentar** y acceso directo a **Cambiar dirección del servidor**.

## Estructura

```
reparto_pivalsan/
├── lib/
│   ├── main.dart                    App, tema y decisión configuración/reparto
│   ├── api/pivalsan_api.dart        Cliente HTTP (health, pedidos, clientes, productos, pagos)
│   ├── models/pedido.dart           Pedido, PedidoItem, MetodoPago, Cliente, Producto
│   ├── screens/config_screen.dart   Configuración y prueba del servidor
│   ├── screens/reparto_screen.dart  Lista, filtros, acciones y hoja de cobro
│   ├── screens/nuevo_pedido_screen.dart  Formulario de pedido nuevo con fecha de entrega
│   ├── widgets/pedido_card.dart     Tarjeta de pedido
│   └── utils/formato.dart           Moneda, fechas, búsqueda, teléfono
├── test/widget_test.dart            Pruebas de formato, API, modelo y widget
├── android/                         Proyecto Android (Gradle Kotlin DSL)
├── ios/                             Proyecto iOS (Runner + Swift Package Manager)
├── linux/                           Proyecto Linux de escritorio (pruebas)
├── codemagic.yaml                   CI/CD iOS + Android en Codemagic
└── .github/workflows/build.yml      CI/CD Android + iOS en GitHub Actions
```

## 1. Abrir en Android Studio

1. Instala los plugins **Flutter** y **Dart** en Android Studio.
2. El SDK de Flutter está en `~/development/flutter` (ya agregado al `PATH`
   en `~/.bashrc`). Verifica con `flutter doctor`.
3. En Android Studio: **Open** → selecciona esta carpeta `reparto_pivalsan`.
4. En `Settings > Languages & Frameworks > Flutter` pon el SDK
   `~/development/flutter`.
5. Ejecuta en un emulador Android o dispositivo físico con el botón ▶.

También hay un acceso directo en `~/AndroidStudioProjects/RepartoPivalsan`
apuntando a esta carpeta.

## 2. APK Android ya compilado y cómo recompilarlo

Hay un APK listo en `dist/Reparto-Pivalsan.apk` (49 MB, universal:
arm64-v8a, armeabi-v7a y x86_64; Android 7.0+/API 24; nombre visible
**Reparto Pivalsan**, paquete `com.pivalsan.reparto_pivalsan`) con su suma
SHA-256 en `dist/Reparto-Pivalsan.apk.sha256`. Cópialo al celular e instálalo
permitiendo "instalar apps desconocidas".

Para compilarlo de nuevo en Linux:

```bash
cd reparto_pivalsan
export PATH="$HOME/development/flutter/bin:$PATH"
export ANDROID_HOME="$HOME/Android/Sdk"
export JAVA_HOME=/opt/android-studio/jbr
flutter pub get
flutter build apk --release
# APK: build/app/outputs/flutter-apk/app-release.apk
```

El APK release de este proyecto se firma con la clave de depuración (suficiente
para instalarlo por USB/USB-OTG o enviándolo por WhatsApp). Para publicarlo en
Play Store hay que crear un keystore propio y configurar `signingConfigs` en
`android/app/build.gradle.kts` (no lo subas al repositorio).

La app usa `Http` local (`http://IP:3000`): el manifiesto Android ya incluye
`INTERNET` y `usesCleartextTraffic="true"`, y declara los esquemas `tel` y
`https` para llamar y abrir WhatsApp.

## 3. iOS (iPhone) sin tener una Mac

El proyecto iOS ya está configurado en `ios/`:

- `ios/Runner/Info.plist`:
  - `CFBundleDisplayName` = **Reparto Pivalsan**, `CFBundleName` = Reparto Pivalsan
  - `NSAppTransportSecurity` con `NSAllowsLocalNetworking` y
    `NSAllowsArbitraryLoads` (la PC de la panadería usa HTTP en la red local)
  - `NSLocalNetworkUsageDescription` (permiso de red local, iOS 14+)
  - `LSApplicationQueriesSchemes` con `tel`, `whatsapp`, `https`
- `ios/Runner.xcodeproj/project.pbxproj`: `PRODUCT_BUNDLE_IDENTIFIER =
  com.pivalsan.repartoPivalsan`, `IPHONEOS_DEPLOYMENT_TARGET = 15.0`.
- Flutter 3.50.3 integra los plugins de iOS con **Swift Package Manager**
  (`ios/Flutter/ephemeral/Packages/FlutterGeneratedPluginSwiftPackage`), por eso
  el proyecto generado **no necesita `Podfile`**. Si tu versión de Flutter pide
  CocoaPods, ejecuta `flutter create . --platforms=ios` y `pod install` en macOS.

### Opción A — Codemagic (recomendada, sin configurar nada en GitHub)

1. Sube esta carpeta `reparto_pivalsan` a un repositorio de GitHub/GitLab.
2. Entra a <https://codemagic.io> → **Add application** → elige el repo →
   **Flutter App**.
3. Codemagic detecta `codemagic.yaml` y muestra los workflows
   **iOS - Reparto Pivalsan** y **Android - Reparto Pivalsan**.
4. Ejecuta el workflow iOS. Al terminar descarga el artefacto
   **`RepartoPivalsan_sin_firmar.ipa`**.
5. Instálalo en el iPhone con **Sideloadly** o **AltStore** usando tu Apple ID
   gratuito (la app queda firmada por 7 días; se renueva desde la misma PC con
   iTunes/Apple Devices instalado).
6. Con cuenta **Apple Developer de pago** (US$ 99/año): agrega la integración
   App Store Connect / certificados en Codemagic y cambia el script por
   `flutter build ipa --release` para subir a TestFlight.

### Opción B — GitHub Actions (Android + iOS juntos)

El archivo `.github/workflows/build.yml` compila **las dos plataformas** en
cada push a `main` (o manualmente desde la pestaña **Actions** → *Compilar
Reparto Pivalsan (Android + iOS)* → **Run workflow**):

- **Android APK** (`ubuntu-latest`): ejecuta `flutter analyze`, `flutter test`
  y `flutter build apk --release`. Artefacto: **Reparto-Pivalsan-android-apk**
  (contiene `Reparto-Pivalsan.apk`).
- **iOS IPA sin firmar** (`macos-latest`): ejecuta
  `flutter build ios --release --no-codesign` y empaqueta el `.ipa`.
  Artefacto: **RepartoPivalsan-ios-ipa** (contiene
  `RepartoPivalsan_sin_firmar.ipa`).

Para tener **enlaces de descarga fijos** (útiles para abrirlos desde el
celular), sube una etiqueta de versión:

```bash
git tag v1.0.0
git push origin v1.0.0
```

Eso crea una **Release** en GitHub con el APK y el IPA adjuntos. La URL de
descarga del APK queda como
`https://github.com/<tu-usuario>/<tu-repo>/releases/latest/download/Reparto-Pivalsan.apk`.

> El repositorio debe tener como raíz la carpeta `reparto_pivalsan` (es la que
> contiene `.github/workflows/build.yml` y `pubspec.yaml`). Si prefieres subir
> todo `panaderia-emanuel`, mueve el workflow a la raíz del repo y agrega
> `defaults.run.working-directory: reparto_pivalsan` a cada job.

### Instalar en el celular

- **Android**: descarga `Reparto-Pivalsan.apk` (del artefacto de Actions, de la
  Release o de `dist/` por USB/WhatsApp), ábrelo y permite "instalar apps
  desconocidas". La app pide la dirección de la PC (p. ej.
  `http://192.168.1.50:3000`) y la guarda.
- **iPhone**: el `.ipa` de Actions va **sin firmar**, así que iOS no lo instala
  directo. Descárgalo en una PC con Windows/Mac y fírmalo con **Sideloadly** o
  **AltStore** usando tu Apple ID gratuito (dura 7 días y se renueva). Con
  cuenta Apple Developer de pago (US$ 99/año) puedes usar TestFlight para
  instalarlo sin PC y por 90 días. Desde Linux no es posible firmar ni instalar
  un `.ipa`.

### Permisos iOS

La app solo usa **red local** (HTTP a la PC), **teléfono** (`tel:`) y
**WhatsApp/navegador** (`https:`). No usa cámara, ubicación, micrófono,
contactos ni Bluetooth, por lo que no se declaran esos permisos (Apple los
rechaza si se piden sin usarlos). Si más adelante se agregan funciones con esos
sensores, hay que añadir sus claves `NS...UsageDescription` en `Info.plist`.

## 4. Probar en Linux de escritorio

```bash
flutter run -d linux
```

Útil para revisar la interfaz sin emulador; la app se conecta igual a
`http://localhost:3000` o a la IP de la PC.

## 5. API que consume

| Método | Ruta | Uso |
| --- | --- | --- |
| GET | `/api/health` | Probar conexión (`{"ok":true,"db":"conectada"}`) |
| GET | `/api/pedidos/reparto?filtro=todos` | Lista de pedidos del reparto |
| POST | `/api/pedidos` | Pedido nuevo: `{ "cliente_id", "usuario_id": 1, "fecha_entrega": "AAAA-MM-DD", "observaciones", "items": [{ "producto_id", "cantidad" }] }` |
| GET | `/api/clientes` | Clientes para el formulario de pedido nuevo |
| GET | `/api/productos` | Productos activos con precio y stock |
| GET | `/api/red` | IPs locales, `publica` y `reparto_publico` (si hay `PUBLIC_URL`) |
| PATCH | `/api/pedidos/:id/estado` | `{ "estado": "en_preparacion\|entregado\|cancelado\|reservado" }` |
| GET | `/api/metodos-pago` | Efectivo, Yape, Plin, Tarjeta… |
| POST | `/api/pagos` | `{ "pedido_id", "metodo_pago_id", "usuario_id": 1, "monto" }` |

## 6. Pruebas, análisis y verificación contra el servidor

```bash
flutter analyze
flutter test
# Con el sistema encendido en la PC (backend en :3000):
dart run tool/smoke_api.dart http://localhost:3000
# o contra la IP de la PC, p. ej. http://192.168.1.50:3000
```

`tool/smoke_api.dart` comprueba `/api/health`, descarga los pedidos de
`/api/pedidos/reparto?filtro=todos` y los métodos de pago usando el mismo
cliente Dart de la app.

## 7. Notas

- La app anterior en `../android/` (WebView “Pivalsan Reparto”) sigue en el
  repositorio como respaldo; esta app Flutter la reemplaza para Android e iOS.
- La carpeta `~/AndroidStudioProjects/AlmacenLM` era una plantilla vacía
  “Hello World” de Android Studio sin iOS; no se usó. Su equivalente es este
  proyecto `reparto_pivalsan`.
- No hay Mac en este entorno: el `.ipa` no se puede generar localmente, solo en
  la nube con Codemagic o GitHub Actions. El APK sí se compila y firma aquí.


## 8. Acceso desde fuera de la empresa (recomendado: todo en la nube)

> **Plan gratis (Neon + Render):** guía paso a paso en
> [`../DESPLIEGUE_GRATIS.md`](../DESPLIEGUE_GRATIS.md). En GitHub Actions la URL
> se toma de la variable del repositorio `PIVALSAN_SERVER_URL`
> (Settings → Secrets and variables → Actions → Variables).

Para que los repartidores usen la app con **datos móviles** sin depender de que
la PC de la empresa esté encendida ni de su Wi-Fi:

1. **Base de datos**: PostgreSQL administrado, p. ej. **Neon** (plan gratuito,
   0.5 GB; se suspende por inactividad y despierta solo) o **Supabase**
   (500 MB gratis; se pausa tras una semana sin uso y se reactiva en el panel).
   En `backend/.env`:
   `DB_HOST`, `DB_PORT`, `DB_USER`, `DB_PASSWORD`, `DB_NAME` y `DB_SSL=true`.
   Luego `npm run db:init` crea las tablas y la semilla.
2. **Servidor**: el backend Node (que también sirve `frontend/dist`) en Render,
   Railway o un VPS pequeño. El plan gratuito de Render duerme el servicio a los
   15 minutos sin tráfico (el primer repartidor esperaría ~50 s); para
   producción conviene un plan pago pequeño o un VPS.
3. **HTTPS**: los hostings anteriores ya dan una URL `https://…` con
   certificado; no hay que abrir puertos ni tocar el router.
4. **App preconfigurada**: compila el APK/IPA con la URL fija:
   `flutter build apk --release --dart-define=PIVALSAN_SERVER_URL=https://tu-servidor`
   (el workflow de GitHub Actions se puede ajustar con `--dart-define`). Así el
   repartidor instala la app, la abre y ya está dentro de la lista de pedidos.

Alternativa sin nube: dejar la PC encendida siempre y publicar solo el servidor
con **Cloudflare Tunnel** (URL fija `https://reparto.tudominio.com`) o
**Tailscale** (instalar la app VPN en cada celular y usar `http://100.x.y.z:3000`).
En ambos casos escribe la dirección pública en `PUBLIC_URL=` dentro de
`backend/.env` para que la pestaña **Reparto** la muestre y se pueda copiar.
