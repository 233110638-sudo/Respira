# Respira
Respira es una aplicación hecha con Flutter que acompaña a personas que atraviesan días de ánimo bajo o síntomas relacionados con la depresión. Ofrece herramientas sencillas e interactivas y siempre recomienda acudir con un psicólogo.

## Integrantes
- Missael
- Aldo
- Randy

## Funciones principales
- Registro de ánimo diario con caritas interactivas.
- Chequeo de bienestar de 9 preguntas con sugerencias personalizadas (sin diagnósticos ni puntajes).
- Recomendación obligatoria de acudir con un psicólogo en el inicio, en los resultados y en las lecturas.
- Pregunta de seguridad sobre pensamientos de quitarse la vida: muestra la Línea de la Vida en pantalla y, si la respuesta no es "Nunca", abre la pantalla de ayuda.
- "Pequeños pasos": actividades breves que se marcan como hechas, con progreso.
- "Tres cosas buenas": ejercicio para escribir momentos positivos del día.
- Ejercicio guiado de respiración: empieza en 4-4-4 y se puede subir a 6-6-6 y 8-8-8.
- Lecturas breves sobre ánimo, autocuidado y búsqueda de ayuda.
- Consejos para acompañar a alguien con ánimo bajo.
- Botón "Necesito ayuda ahora" con la Línea de la Vida (800 911 2000) y el 911.

## Cómo ejecutar la aplicación

flutter pub get
flutter run

## Base de datos (Firebase)
Los "Pequeños pasos" se leen de la colección `pasos` de Cloud Firestore (proyecto `respira-ed56d`). Si no hay conexión, la app usa la lista local de `lib/data/small_steps.dart`.

Cada documento de `pasos` usa su id como identificador del paso (por ejemplo `caminar`) y tiene estos campos:

| Campo | Tipo | Ejemplo |
|---|---|---|
| `texto` | string | "Camina 5 minutos, aunque sea dentro de casa" |
| `grupo` | string | "Mover el cuerpo" |
| `minutos` | number | 5 |
| `imagenUrl` | string | "" (opcional) |

Las reglas de seguridad están en `firestore.rules`: los pasos solo se pueden leer.

### Cuentas
La app abre en **Iniciar sesión**; quien no tiene cuenta puede **registrarse** con nombre, correo y contraseña. El perfil se guarda en la colección `usuarios` (id = UID) con `nombre`, `correo` y `creado`. La sesión queda guardada y se cierra desde Inicio.

### Administradores
Si quien inicia sesión es administrador, se abre un panel para agregar, editar o borrar pasos.

Para dar de alta a un administrador (desde la consola de Firebase):
1. En **Authentication**, activar el proveedor **Correo electrónico/contraseña** y agregar el usuario.
2. Copiar el **UID** de ese usuario.
3. En Firestore, crear en la colección `administradores` un documento cuyo **id sea ese UID**, con los campos `nombre`, `correo`, `rol` (string) y `activo` (boolean, `true`).
4. Publicar las reglas de `firestore.rules`.

Para generar la configuración de Firebase en una computadora nueva:

    dart pub global activate flutterfire_cli
    flutterfire configure --project=respira-ed56d

## Estructura de carpetas


lib/
	data/         Datos y estado de la app (registro de ánimo, pasos)
	screens/      Pantallas de la aplicación
	widgets/      Componentes reutilizables
	core_theme.dart
	main.dart
test/           Pruebas
img/            Capturas de pantalla
android/        Archivos para Android
ios/            Archivos para iOS
web/            Archivos para web


## Aviso importante
Respira no da diagnósticos ni sustituye la atención de un profesional de la salud. Si necesitas ayuda urgente, contacta a los servicios de emergencia de tu localidad.

