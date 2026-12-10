import 'package:flutter_test/flutter_test.dart';
import 'package:respira/data/respira_store.dart';

void main() {
  group('RespiraStore', () {
    late RespiraStore store;

    setUp(() {
      store = RespiraStore();
    });

    test('empieza sin registros', () {
      expect(store.moods, isEmpty);
      expect(store.todayMood, isNull);
      expect(store.completedStepsCount, 0);
      expect(store.gratitude, isEmpty);
    });

    test('registra el ánimo de hoy', () {
      store.registerMood(3);

      expect(store.todayMood, isNotNull);
      expect(store.todayMood!.level, 3);
      expect(store.moods, hasLength(1));
    });

    test('si se registra el ánimo dos veces el mismo día, se reemplaza', () {
      store.registerMood(1);
      store.registerMood(4);

      expect(store.moods, hasLength(1));
      expect(store.todayMood!.level, 4);
    });

    test('marca y desmarca un paso', () {
      store.toggleStep('agua');
      expect(store.isStepDone('agua'), isTrue);
      expect(store.completedStepsCount, 1);

      store.toggleStep('agua');
      expect(store.isStepDone('agua'), isFalse);
      expect(store.completedStepsCount, 0);
    });

    test('guarda las respuestas de Tres cosas buenas', () {
      store.addGratitude(['Desayuné rico', 'Hablé con mi mamá', 'Salió el sol']);

      expect(store.gratitude, hasLength(1));
      expect(store.gratitude.first.answers, hasLength(3));
      expect(store.gratitude.first.answers.first, 'Desayuné rico');
    });

    test('clearAll borra todo lo registrado', () {
      store.registerMood(2);
      store.toggleStep('agua');
      store.addGratitude(['Una', 'Dos', 'Tres']);

      store.clearAll();

      expect(store.moods, isEmpty);
      expect(store.todayMood, isNull);
      expect(store.completedStepsCount, 0);
      expect(store.gratitude, isEmpty);
    });

    test('avisa a la pantalla cada vez que cambia algo', () {
      var avisos = 0;
      store.addListener(() => avisos++);

      store.registerMood(2);
      store.toggleStep('agua');
      store.addGratitude(['Una', 'Dos', 'Tres']);
      store.clearAll();

      expect(avisos, 4);
    });

    test('las listas no se pueden modificar desde fuera', () {
      store.registerMood(2);

      expect(
        () => store.moods.add(MoodEntry(level: 0, date: DateTime.now())),
        throwsUnsupportedError,
      );
      expect(store.moods, hasLength(1));
    });
  });
}
