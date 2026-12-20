# Reparto Pivalsan en iPhone / App Store

Guía para publicar la app nativa Flutter en iPhone de forma **permanente**
(sin volver a firmar cada 7 días).

## 1. Requisito obligatorio: cuenta Apple Developer

- Inscribirse en <https://developer.apple.com/programs/enroll/>
  (99 USD al año).
- Se necesita un Apple ID con verificación en dos pasos.
- Como persona natural se inscribe con DNI; como empresa pide D-U-N-S.
- La aprobación suele tardar entre 1 y 2 días.

Sin esta cuenta, Apple solo permite firmas de 7 días con Apple ID gratis
(Sideloadly / AltStore).

## 2. Crear la app en App Store Connect

1. Entrar a <https://appstoreconnect.apple.com> → **Apps** → **+** → Nueva app.
2. Plataforma: **iOS**.
3. Nombre: **Reparto Pivalsan** (si está ocupado, usar *Pivalsan Reparto*).
4. Idioma principal: **Español (Perú)**.
5. Bundle ID: **com.pivalsan.repartoPivalsan** (si no aparece, crearlo en
   <https://developer.apple.com/account/resources/identifiers>).
6. SKU: `pivalsan-reparto`.
7. Anotar el **Apple ID numérico** de la app (Información de la app).

## 3. Crear la clave de API de App Store Connect

1. App Store Connect → **Usuarios y acceso** → **Integraciones** →
   **App Store Connect API** → **Claves de equipo** → **+**.
2. Nombre: `Codemagic Pivalsan`, acceso: **App Manager**.
3. Descargar el archivo `.p8` (solo se puede descargar una vez).
4. Anotar **Issuer ID** y **Key ID**.
5. No compartir ni pegar estos datos en chats.

## 4. Configurar Codemagic

1. Entrar a <https://codemagic.io> con la cuenta de GitHub.
2. **Add application** → repositorio `emanuelanahua-cpu/RepartoPivalsan`
   → Flutter App.
3. En **Teams / Integrations** → **App Store Connect** → agregar integración
   con el nombre exacto **PIVALSAN_ASC** (Issuer ID, Key ID y archivo `.p8`).
4. En las variables de entorno de la app crear:
   - `APP_STORE_APP_ID` = Apple ID numérico de la app.
5. Ejecutar el flujo **iOS TestFlight - Reparto Pivalsan**.

El flujo compila el IPA firmado, lo sube a TestFlight y Apple lo procesa en
unos minutos. En App Store Connect → TestFlight se agregan los probadores
(internos o externos) y se envía la invitación.

## 5. Permanencia

- **TestFlight:** cada build instalada dura 90 días; al subir una versión
  nueva se renueva. No requiere volver a firmar en el iPhone.
- **App Store (permanente):** enviar la build a revisión desde App Store
  Connect. Requiere completar la ficha:
  - Capturas de pantalla de iPhone (6.7" y 6.5").
  - Descripción, palabras clave, categoría (Comida y bebida / Negocios).
  - URL de soporte y privacidad: `https://pivalsan.onrender.com/privacidad`.
  - Política de privacidad y cumplimiento de privacidad de la app.
  - Clasificación por edades.
- **Distribución no listada:** en App Store Connect se puede elegir
  distribución no listada para que solo entren quienes tengan el enlace.
- **Ad Hoc (opcional):** instalar directo en iPhones registrados; el perfil
  dura 1 año y no pasa por revisión de Apple.

## Alternativa gratuita y permanente (sin cuenta Apple)

La versión web móvil ya tiene las dos áreas (Reparto y Producción con PIN):

1. Safari → `https://pivalsan.onrender.com/reparto`
2. **Compartir** → **Agregar a pantalla de inicio**.

No caduca, no requiere cuenta de pago y se actualiza sola.
