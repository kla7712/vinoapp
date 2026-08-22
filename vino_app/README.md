# VinoApp

VinoApp es un sommelier personal para descubrir vinos, organizar una bodega y
guardar notas de cata. La aplicacion esta construida con Flutter y utiliza
Firebase para la autenticacion, los perfiles y la persistencia de datos.

## Funcionalidades

- Registro, inicio de sesion, cierre de sesion y recuperacion de contrasena.
- Catalogo de vinos con informacion de regiones, uvas, aromas y maridajes.
- Bodega personal para anadir vinos y consultar sus detalles.
- Lista de deseos.
- Notas de cata con valoraciones y observaciones.
- Estadisticas de la coleccion y del historial de catas.
- Perfil con nivel de experiencia, tipos de vino favoritos y biografia.
- Escaneo de etiquetas mediante la camara y busqueda de vinos.
- Imagenes remotas, compartir contenido y anuncios para usuarios no premium.
- Compra unica para eliminar anuncios, con opcion de restaurar la compra.

## Tecnologia

- Flutter / Dart
- Firebase Core
- Firebase Authentication
- Cloud Firestore
- Firebase Storage
- Google Mobile Ads
- In-App Purchase
- `fl_chart`, `mobile_scanner`, `image_picker` y `cached_network_image`

## Requisitos

- Flutter compatible con Dart `3.9.2` o superior dentro de la version definida
  en `pubspec.yaml`.
- Android Studio y un SDK de Android para ejecutar en Android.
- Xcode para ejecutar en iOS o macOS.
- Una cuenta y un proyecto de Firebase con Authentication, Firestore y Storage
  habilitados.

## Instalacion

1. Clona el repositorio y entra en la carpeta del proyecto:

   ```bash
   cd vino_app
   ```

2. Instala las dependencias:

   ```bash
   flutter pub get
   ```

3. Comprueba que Flutter detecta correctamente tu entorno:

   ```bash
   flutter doctor
   ```

4. Configura Firebase para las plataformas que vayas a utilizar. El proyecto
   incluye `lib/firebase_options.dart`, `android/app/google-services.json` y la
   configuracion de Firebase del proyecto `vinoteca-ea32a`. Para conectar otro
   proyecto, vuelve a generar la configuracion con FlutterFire CLI:

   ```bash
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```

5. Revisa y despliega las reglas de Firestore y Storage antes de usar un
   entorno compartido:

   ```bash
   firebase login
   firebase use <tu-proyecto>
   firebase deploy --only firestore:rules,storage
   ```

## Ejecucion

Lista los dispositivos disponibles y ejecuta la aplicacion en uno de ellos:

```bash
flutter devices
flutter run
```

Para elegir un dispositivo concreto:

```bash
flutter run -d <device-id>
```

La aplicacion muestra una pantalla de error si la inicializacion de Firebase,
la carga de internacionalizacion o los servicios iniciales no se completan.

## Pruebas y calidad

```bash
flutter test
flutter analyze
dart format lib test
```

## Compilacion

```bash
# Android
flutter build apk --release

# Web
flutter build web --release

# iOS, desde macOS con Xcode configurado
flutter build ipa --release
```

La compra para eliminar anuncios usa el identificador `vinoapp_no_ads`. Antes
de publicar, crea ese producto en Google Play Console y App Store Connect y
configura los identificadores de anuncio de produccion.

## Estructura principal

```text
lib/
  main.dart                 Punto de entrada y navegacion principal
  data/                     Servicios Firebase, anuncios, compras y catalogo
  models/                   Modelos de usuario, vino y notas de cata
  screens/                  Pantallas de autenticacion y de la aplicacion
  theme/                    Tema visual global
  widgets/                  Componentes reutilizables
assets/icon/                Iconos de la aplicacion
firestore.rules             Reglas de acceso a Firestore
storage.rules               Reglas de acceso a Storage
```

## Configuracion de Firebase

El flujo de registro guarda perfiles en la coleccion `users` y crea el
catalogo inicial para cada usuario. Firestore tiene persistencia local
habilitada al arrancar la aplicacion. No compartas credenciales privadas ni
modifiques las reglas de seguridad para permitir acceso publico en produccion.

## Licencia

Este proyecto no esta publicado como paquete en `pub.dev` y no incluye una
licencia de distribucion publica.
