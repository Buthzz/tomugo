import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tomugo_app/core/config/app_config.dart';
import 'package:tomugo_app/presentation/widgets/about_app_dialog.dart';

void main() {
  group('Pencatatan Versi & Dialog Tentang Aplikasi', () {
    test('Versi AppConfig sinkron dengan pubspec.yaml dan VERSIONS.md', () {
      final pubspecFile = File('pubspec.yaml');
      expect(pubspecFile.existsSync(), isTrue);
      final pubspecContent = pubspecFile.readAsStringSync();
      final match = RegExp(r'^version:\s*(\S+)', multiLine: true)
          .firstMatch(pubspecContent);
      expect(match, isNotNull,
          reason: 'pubspec.yaml wajib mendefinisikan field version:');
      expect(
        match!.group(1),
        '${AppConfig.frontendVersion}+${AppConfig.frontendBuildNumber}',
      );

      final versionsRegistry = File('../../VERSIONS.md');
      expect(versionsRegistry.existsSync(), isTrue);
      final registryText = versionsRegistry.readAsStringSync();
      expect(
        registryText,
        contains(
            '${AppConfig.frontendVersion}+${AppConfig.frontendBuildNumber}'),
      );
    });

    testWidgets(
        'AboutAppDialog menampilkan versi Frontend dan versi Backend dari /health',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AboutAppDialog(
              healthFetcher: () async => {
                'success': true,
                'data': {
                  'status': 'ok',
                  'version': '1.1.0',
                  'database': 'connected',
                },
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('about_frontend_version')),
        findsOneWidget,
      );
      expect(
        find.text(AppConfig.frontendVersionLabel),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('about_backend_version')),
        findsOneWidget,
      );
      expect(
        find.text('v1.1.0 · Online (DB connected)'),
        findsOneWidget,
      );
    });

    testWidgets(
        'AboutAppDialog menampilkan status offline jujur saat /health gagal',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AboutAppDialog(
              healthFetcher: () async => throw Exception('Server offline'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Tidak terhubung (offline)'), findsOneWidget);
      expect(find.text('Coba Lagi'), findsOneWidget);
    });
  });
}
