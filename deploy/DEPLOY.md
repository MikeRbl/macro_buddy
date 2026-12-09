# Despliegue de prueba (para el profesor)

Todo gratis. Qué corre dónde:

| Pieza | Dónde | URL de ejemplo |
|---|---|---|
| Base de datos | MongoDB Atlas, cluster M0 (gratis, 512 MB) | — |
| Backend (API + WebSocket `/ws`) y web (`/panel`, `/pro`) | Render, web service `macrobuddy-api` (free) | `https://macrobuddy-api-0yhx.onrender.com` |
| App móvil como web (para iPhone) | Render, static site `macrobuddy-app` (free) | `https://macrobuddy-app-0yhx.onrender.com` |
| App Android | Google Play, pista de **prueba interna** | link de invitación de Play |

> El plan free de Render **se duerme tras 15 min sin tráfico** y tarda ~1 min en
> despertar. Antes de la demo abre `https://macrobuddy-api-0yhx.onrender.com/api/health`
> y espera a ver `{"ok":true,"db":"up"}`. El sitio estático no se duerme.

## 1. MongoDB Atlas

1. Crea cuenta en https://cloud.mongodb.com y un cluster **M0 (Free)**.
2. *Database Access*: crea un usuario con contraseña (solo letras y números,
   para no tener que escapar caracteres en la URI).
3. *Network Access*: agrega `0.0.0.0/0` (Render free no tiene IP fija).
4. *Connect > Drivers*: copia la URI y agrégale el nombre de la base:
   `mongodb+srv://USUARIO:PASS@cluster0.xxxxx.mongodb.net/macrobuddy?retryWrites=true&w=majority`

## 2. Render (backend, web y app web)

1. Crea cuenta en https://render.com con tu GitHub y dale acceso al repo
   `macro_buddy`.
2. *New > Blueprint*, elige el repo y la rama que vas a mostrar. Render lee
   `render.yaml` y propone los dos servicios.
3. Te pedirá `MONGODB_URI` (pega la de Atlas), `ADMIN_EMAILS` (tu correo, para
   el panel `/admin`) y `DEMO_PASSWORD` (opcional). `JWT_SECRET` se genera solo. `GOOGLE_CLIENT_IDS` es para
   "Continuar con Google" (puedes dejarlo vacío y el botón no funcionará).
   `EMAIL_VERIFICATION` queda en `off` porque Render free bloquea el envío de
   correo por SMTP; las cuentas nuevas quedan verificadas sin código.
4. *Apply*. El backend tarda ~3-5 min; la app web ~5-8 min (descarga Flutter).
5. Si tus servicios quedan con otro nombre (porque `macrobuddy-api` ya existía),
   la app web toma la URL del backend sola; solo revisa que abra.

### Cargar datos iniciales (una vez, desde tu compu)

```bash
cd backend
echo 'MONGODB_URI=mongodb+srv://...' > .env   # la URI de Atlas
npm install
npm run seed        # ejercicios + programa base. OJO: borra TODOS los usuarios
npm run seed:demo   # usuarios demo (entrenador y pacientes) para la demo
```

## 3. Google Play (prueba interna)

La **prueba interna** no tiene revisión larga ni la regla de "12 testers por 14
días" (esa aplica solo para pasar a producción con una cuenta personal nueva).
Hasta 100 testers por correo.

1. **Llave de subida** (una sola vez; guarda el `.jks` y las contraseñas, sin
   ellos no puedes subir actualizaciones):
   ```bash
   keytool -genkey -v -keystore ~/macrobuddy-upload.jks -keyalg RSA \
     -keysize 2048 -validity 10000 -alias upload
   cp frontend/android/key.properties.example frontend/android/key.properties
   # edita key.properties con tus contraseñas y la ruta al .jks
   ```
2. **Compila el .aab** apuntando al backend de Render:
   ```bash
   API_BASE_URL=https://macrobuddy-api-0yhx.onrender.com bash deploy/build-aab.sh
   ```
   Sale en `frontend/build/app/outputs/bundle/release/app-release.aab`.
   Antes de cada subida nueva, sube el número tras el `+` en
   `frontend/pubspec.yaml` (`version: 1.0.0+38` → `+39`).
3. **Play Console** (https://play.google.com/console):
   - *Crear app*: nombre MacroBuddy, idioma es-MX, App, Gratis.
   - *Prueba > Prueba interna > Testers*: crea una lista con tu correo y el del
     profesor (cuentas Google).
   - *Crear versión*: acepta **Play App Signing**, sube el `.aab`, guarda y
     *Enviar a prueba interna*.
   - *Panel > Configurar tu app*: llena lo mínimo que pide para la prueba:
     política de privacidad (URL pública; sirve la página que hará la web),
     acceso a la app (da un usuario demo), anuncios (no), clasificación de
     contenido, público objetivo (18+), seguridad de los datos (correo, nombre,
     datos de salud y fitness, fotos), y la declaración de **permisos de cámara
     y reconocimiento de actividad**.
   - Copia el **link de invitación** de la pista y mándalo al profesor: lo abre
     en su Android, acepta y descarga desde Play.

El ID de la app es `com.macrobuddy.app` (`frontend/android/app/build.gradle.kts`).
**Una vez subido el primer .aab ya no se puede cambiar.**

## 4. Para el iPhone

Abrir `https://macrobuddy-app-0yhx.onrender.com` en Safari > Compartir > *Agregar a
pantalla de inicio*. Abre a pantalla completa como si fuera app. Funciones nativas como el escáner
de código de barras o el podómetro pueden no funcionar igual que en Android.

## Local con Docker (opcional)

```bash
docker compose up --build   # Mongo + API/web en http://localhost:3000
```
