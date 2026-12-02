import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:unsaac_charlas_asistencia/app.dart';
import 'package:unsaac_charlas_asistencia/core/database/app_database.dart';
import 'package:unsaac_charlas_asistencia/core/di/app_providers.dart';
import 'package:unsaac_charlas_asistencia/core/network/network_info.dart';

void main() {
  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await initializeDateFormatting('es');
  });

  Future<void> pumpUntilFound(
    WidgetTester tester,
    Finder finder, {
    int maxTicks = 20,
  }) async {
    for (var i = 0; i < maxTicks; i++) {
      if (finder.evaluate().isNotEmpty) return;
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 120)),
      );
      await tester.pump();
    }
  }

  testWidgets('Flujo UI: Login rápido como Estudiante y Docente con catálogo CSV', (
    WidgetTester tester,
  ) async {
    late AppDatabase db;
    late SharedPreferences prefs;
    late NetworkInfo networkInfo;

    await tester.runAsync(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      db = await AppDatabase.openInMemory();
      networkInfo = NetworkInfo(
        platformConnectionChecker: () async => true,
        platformConnectionStream: const Stream.empty(),
      )..setSimulatedOffline(true);
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          sharedPreferencesProvider.overrideWithValue(prefs),
          networkInfoProvider.overrideWithValue(networkInfo),
        ],
        child: const UnsaacCharlasApp(),
      ),
    );

    await pumpUntilFound(tester, find.text('Iniciar Sesión'));

    expect(find.text('Iniciar Sesión'), findsOneWidget);
    expect(find.text('Estudiante (204512)'), findsOneWidget);
    expect(find.text('Docente / Ponente'), findsOneWidget);

    // Ingresar como Estudiante con 1 toque
    await tester.ensureVisible(find.text('Estudiante (204512)'));
    await tester.tap(find.text('Estudiante (204512)'));
    await pumpUntilFound(
      tester,
      find.text(
        'Arquitecturas Offline-First y Sincronización Resiliente en Móviles',
      ),
    );

    expect(find.text('Catálogo de Charlas CC'), findsOneWidget);
    expect(
      find.text(
        'Arquitecturas Offline-First y Sincronización Resiliente en Móviles',
      ),
      findsOneWidget,
    );

    // Cerrar sesión e ingresar como Docente / Administrador
    await tester.tap(find.byTooltip('Cerrar sesión'));
    await pumpUntilFound(tester, find.text('Docente / Ponente'));

    await tester.ensureVisible(find.text('Docente / Ponente'));
    await tester.tap(find.text('Docente / Ponente'));
    await pumpUntilFound(tester, find.text('Carga Masiva CSV'));

    expect(find.text('Gestión de Charlas (Docente)'), findsOneWidget);
    expect(find.text('Carga Masiva CSV'), findsOneWidget);

    await tester.runAsync(() => db.close());
  });
}
