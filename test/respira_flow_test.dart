import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:respira/core_theme.dart';
import 'package:respira/data/pasos_store.dart';
import 'package:respira/data/respira_store.dart';
import 'package:respira/screens/login_screen.dart';
import 'package:respira/screens/register_screen.dart';
import 'package:respira/screens/welcome_screen.dart';
import 'package:respira/screens/breathing_screen.dart';
import 'package:respira/data/auth_service.dart';
import 'package:respira/widgets/sesion_bar.dart';
import 'package:respira/widgets/calm_scene.dart';

Widget _app() {
  // En las pruebas no se llama a cargar(): se usan los pasos locales.
  return MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => RespiraStore()),
      ChangeNotifierProvider(create: (_) => PasosStore()),
    ],
    child: MaterialApp(theme: buildRespiraTheme(), home: const WelcomeScreen()),
  );
}

Future<void> _llegarAlChequeo(WidgetTester tester) async {
  // Pantalla grande para que todas las opciones quepan sin desplazarse.
  tester.view.physicalSize = const Size(1200, 2000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(_app());

  expect(find.text('Respira'), findsOneWidget);
  await tester.tap(find.text('Comenzar'));
  await tester.pumpAndSettle();

  expect(find.text('Antes de empezar'), findsOneWidget);
  expect(find.text('No es un diagnóstico'), findsOneWidget);
  await tester.tap(find.byType(Checkbox));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Continuar'));
  await tester.pumpAndSettle();
}

Future<void> _responder(WidgetTester tester, String opcion, String boton) async {
  await tester.tap(find.text(opcion));
  await tester.pumpAndSettle();
  await tester.tap(find.text(boton));
  await tester.pumpAndSettle();
}

void main() {
  // Los paisajes animados se detienen en las pruebas para que
  // pumpAndSettle no espere una animación infinita.
  setUp(() => CalmScene.animate = false);

  testWidgets('el chequeo termina en sugerencias con la recomendación del psicólogo', (
    tester,
  ) async {
    await _llegarAlChequeo(tester);

    expect(find.text('1 de 9 · últimas 2 semanas'), findsOneWidget);
    expect(find.text('Necesito ayuda ahora'), findsOneWidget);
    // Los ejemplos solo aparecen en la pregunta de seguridad.
    expect(find.text('Por ejemplo, nos referimos a:'), findsNothing);

    // No se puede avanzar sin seleccionar una respuesta.
    await tester.tap(find.text('Siguiente'));
    await tester.pumpAndSettle();
    expect(find.text('1 de 9 · últimas 2 semanas'), findsOneWidget);

    for (var i = 1; i <= 8; i++) {
      expect(find.text('$i de 9 · últimas 2 semanas'), findsOneWidget);
      await _responder(tester, 'Algunos días', 'Siguiente');
    }

    // Pregunta de seguridad: la Línea de la Vida siempre está en pantalla.
    expect(find.text('9 de 9 · últimas 2 semanas'), findsOneWidget);
    expect(find.text('Línea de la Vida'), findsOneWidget);
    expect(find.text('Por ejemplo, nos referimos a:'), findsOneWidget);
    expect(find.text('Sentir que los demás estarían mejor sin ti.'), findsOneWidget);
    await _responder(tester, 'Nunca', 'Ver mis sugerencias');

    // Resultados: sin diagnóstico y con el psicólogo siempre presente.
    expect(find.text('Esto es para ti'), findsOneWidget);
    expect(find.text('Habla con un psicólogo'), findsOneWidget);
    expect(find.text('Ideas para empezar'), findsOneWidget);
    expect(find.text('Línea de la Vida'), findsNothing);
  });

  testWidgets('una respuesta de riesgo abre la ayuda y deja visible la Línea de la Vida', (
    tester,
  ) async {
    await _llegarAlChequeo(tester);

    for (var i = 1; i <= 8; i++) {
      await _responder(tester, 'Nunca', 'Siguiente');
    }

    expect(find.text('9 de 9 · últimas 2 semanas'), findsOneWidget);
    await _responder(tester, 'Algunos días', 'Ver mis sugerencias');

    // Se abre de inmediato la pantalla de ayuda.
    expect(find.text('Gracias por contarnos'), findsOneWidget);
    expect(find.text('Llamar a la Línea de la Vida'), findsOneWidget);
    expect(find.text('800 911 2000 · gratis, 24 horas'), findsOneWidget);

    // Al volver, las sugerencias muestran la Línea de la Vida y el psicólogo.
    await tester.tap(find.text('Ya estoy mejor, volver'));
    await tester.pumpAndSettle();
    expect(find.text('Esto es para ti'), findsOneWidget);
    expect(find.text('Línea de la Vida'), findsOneWidget);
    expect(find.text('Habla con un psicólogo'), findsOneWidget);
  });

  testWidgets('el inicio de sesión pide correo y contraseña antes de enviar', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 2000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(theme: buildRespiraTheme(), home: const LoginScreen()),
    );

    // Sin datos no se intenta iniciar sesión.
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();
    expect(find.text('Escribe tu correo'), findsOneWidget);
    expect(find.text('Escribe tu contraseña'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).first, 'correo-sin-arroba');
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();
    expect(find.text('Escribe un correo válido'), findsOneWidget);
  });

  testWidgets('el registro revisa los datos antes de crear la cuenta', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 2000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(theme: buildRespiraTheme(), home: const LoginScreen()),
    );
    await tester.tap(find.text('Regístrate'));
    await tester.pumpAndSettle();
    expect(find.byType(RegisterScreen), findsOneWidget);

    await tester.tap(find.widgetWithText(ElevatedButton, 'Crear cuenta'));
    await tester.pumpAndSettle();
    expect(find.text('Escribe tu nombre'), findsOneWidget);
    expect(find.text('Escribe tu correo'), findsOneWidget);
    expect(find.text('Escribe una contraseña'), findsOneWidget);

    final campos = find.byType(TextFormField);
    await tester.enterText(campos.at(0), 'Ana');
    await tester.enterText(campos.at(1), 'ana@correo.com');
    await tester.enterText(campos.at(2), '123');
    await tester.enterText(campos.at(3), '456');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Crear cuenta'));
    await tester.pumpAndSettle();
    expect(find.text('Usa al menos 6 caracteres'), findsOneWidget);
    expect(find.text('Las contraseñas no coinciden'), findsOneWidget);
  });

  testWidgets('con sesión abierta se ve la barra y pide confirmar antes de salir', (
    tester,
  ) async {
    final llave = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: llave,
        theme: buildRespiraTheme(),
        home: const Scaffold(body: Text('Pantalla')),
        builder: (context, child) => SesionBar(
          navigatorKey: llave,
          authService: _SesionDePrueba(),
          child: child!,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Pantalla'), findsOneWidget);
    await tester.tap(find.text('Cerrar sesión'));
    await tester.pumpAndSettle();
    expect(find.text('¿Quieres cerrar tu sesión en Respira?'), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(find.text('Pantalla'), findsOneWidget);
  });

  testWidgets('la respiración empieza en 4-4-4 y sube a 6-6-6 y 8-8-8', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 2000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(theme: buildRespiraTheme(), home: const BreathingScreen()),
    );
    expect(find.text('Respiración 4-4-4'), findsOneWidget);
    expect(find.text('Inhala'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);

    // A los 4 segundos pasa a sostener, también por 4 segundos.
    await tester.pump(const Duration(seconds: 4));
    expect(find.text('Sostén'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);

    await tester.tap(find.text('Subir dificultad a 6-6-6'));
    await tester.pump();
    expect(find.text('Respiración 6-6-6'), findsOneWidget);
    expect(find.text('Inhala'), findsOneWidget);
    expect(find.text('6'), findsOneWidget);

    await tester.tap(find.text('Subir dificultad a 8-8-8'));
    await tester.pump();
    expect(find.text('Respiración 8-8-8'), findsOneWidget);
    expect(find.textContaining('Subir dificultad'), findsNothing);
    expect(find.text('Estás en el nivel más alto. Ve a tu ritmo.'), findsOneWidget);

    await tester.tap(find.text('Bajar a 6-6-6'));
    await tester.pump();
    expect(find.text('Respiración 6-6-6'), findsOneWidget);

    // Se cierra la pantalla para detener el temporizador.
    await tester.pumpWidget(const SizedBox.shrink());
  });
}


/// Simula una sesión abierta sin usar Firebase.
class _SesionDePrueba extends AuthService {
  @override
  Stream<bool> get sesionAbierta => Stream.value(true);
}
