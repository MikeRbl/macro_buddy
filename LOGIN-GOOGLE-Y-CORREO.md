# Inicio de sesión con Google y verificación de correo

## Qué hace

- **Registro**: pide correo, usuario y contraseña; después peso y estatura
  (obligatorios) y grasa corporal (opcional).
- **Verificación de correo**: al crear la cuenta el backend manda un código de
  6 dígitos (vence en 15 min, 5 intentos, reenvío cada 60 s). La app y la web
  no dejan pasar hasta escribirlo. Las cuentas que ya existían cuentan como
  verificadas.
- **Login**: la app y la web piden el correo (el backend sigue aceptando el
  nombre de usuario para cuentas viejas).
- **Continuar con Google**: en Android y en la web (la de Flutter y el panel
  Next). Si el correo ya tiene cuenta, se le vincula Google. Si es nuevo, se
  crea la cuenta y la app pide peso y estatura antes de entrar.

## Correo (SMTP)

En `backend/.env` (ver `backend/.env.example`):

```
SMTP_HOST=smtp.gmail.com
SMTP_PORT=465
SMTP_USER=tu-correo@gmail.com
SMTP_PASS=<contraseña de aplicación de 16 letras>
MAIL_FROM="MacroBuddy <tu-correo@gmail.com>"
```

Con Gmail: activa la verificación en 2 pasos de la cuenta y crea una
contraseña de aplicación en https://myaccount.google.com/apppasswords.
Gmail permite unos 500 correos al día, de sobra para la prueba.

Sin `SMTP_HOST` el código **no se envía**: se imprime en la consola del
backend (`[mail] ...`). Para una demo sin correo pon `EMAIL_VERIFICATION=off`.

## Google: lo que hay que configurar

1. En https://console.cloud.google.com crea un proyecto (o usa el de Firebase
   si ya tienes uno).
2. **Pantalla de consentimiento OAuth** (Google Auth Platform → Branding):
   tipo *Externo*, nombre "MacroBuddy", correo de soporte. Mientras esté en
   modo *Prueba* solo entran los correos que agregues como usuarios de prueba;
   para que entre cualquiera, publícala (con solo correo y perfil no pide
   revisión de Google).
3. **Cliente "Aplicación web"** (Clients → Create client → Web application):
   - Orígenes de JavaScript autorizados: la URL donde corra la web, p. ej.
     `https://macrobuddy.tudominio.com`, y `http://localhost:3000` para
     probar. (Google no acepta IPs como `http://192.168.x.x`.)
   - Copia el **Client ID**: va en `GOOGLE_CLIENT_IDS` del backend.
4. **Cliente "Android"** (uno por cada huella SHA-1):
   - Nombre del paquete: `com.macrobuddy.app` (el `applicationId` de
     `frontend/android/app/build.gradle.kts`, que fija el PR de despliegue).
   - SHA-1 de **debug** (para probar con `flutter run`):
     `keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android`
   - SHA-1 de **Play**: Play Console → tu app → Prueba y lanzamiento →
     Integridad de la app → *Certificado de la clave de firma de apps*.
     Play vuelve a firmar el APK/AAB, así que sin este SHA-1 Google falla en
     la versión que bajen de la tienda.
   - Si firmas tú una versión release fuera de Play, agrega también el SHA-1
     de tu keystore de subida.
   No hay que copiar nada de estos clientes a la app: Google los reconoce por
   paquete + firma.
5. Reinicia el backend. La app pide el ID a `GET /api/auth/config`, así que no
   hay que recompilarla (también se puede fijar con
   `--dart-define=GOOGLE_WEB_CLIENT_ID=...`).

iOS no está configurado (no se necesita para la entrega). En un iPhone se usa
la versión web.

> **Nombre del paquete:** el cliente Android de Google se crea con
> `com.macrobuddy.app`. Asegúrate de que el PR de despliegue (que cambia
> `com.example.macrobuddy` por ese ID) esté integrado antes de generar el
> SHA-1 y subir la app a Play.
