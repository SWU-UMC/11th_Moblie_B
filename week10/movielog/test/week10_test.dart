import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movielog/data/services/app_info_service.dart';
import 'package:movielog/router/app_routes.dart';
import 'package:movielog/screens/about_screen.dart';
import 'package:movielog/view_models/about_view_model.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'support/app_harness.dart';

/// 정해둔 값으로 버전 주는 Fake
class _FakeAppInfo extends AppInfoService {
  _FakeAppInfo({this.label, this.gate});

  final String? label;
  final Completer<void>? gate;

  @override
  Future<String> getVersionLabel() async {
    final pending = gate;
    if (pending != null) await pending.future;
    final value = label;
    if (value == null) throw StateError('플러그인 없음');
    return value;
  }
}

void _mockPackageInfo() {
  PackageInfo.setMockInitialValues(
    appName: 'MovieLog',
    packageName: 'com.makeus.movielog.app',
    version: '1.0.0',
    buildNumber: '1',
    buildSignature: '',
  );
}

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    _mockPackageInfo();
  });

  group('AppInfoService · AboutViewModel', () {
    test('package_info_plus 값으로 "1.0.0 (1)" 만듦', () async {
      expect(await const AppInfoService().getVersionLabel(), '1.0.0 (1)');
    });

    test('처음엔 확인 중, 성공하면 버전, 실패하면 확인할 수 없음', () async {
      final ok = AboutViewModel(_FakeAppInfo(label: '1.0.0 (1)'));
      expect(ok.versionLabel, '확인 중...');
      await ok.load();
      expect(ok.versionLabel, '1.0.0 (1)');

      final failed = AboutViewModel(_FakeAppInfo());
      await failed.load();
      expect(failed.versionLabel, '확인할 수 없음');
    });

    test('읽는 중에 화면이 사라져도(dispose) 에러 없이 끝남', () async {
      final gate = Completer<void>();
      final vm = AboutViewModel(_FakeAppInfo(label: '1.0.0 (1)', gate: gate));
      final loading = vm.load();
      vm.dispose();
      gate.complete();
      await loading;
    });
  });

  group('앱 정보 화면', () {
    testWidgets('마이페이지 ⓘ → 앱 정보(하단 바 없음) → 뒤로가기로 마이페이지', (tester) async {
      final app = await pumpApp(tester, location: AppRoutes.my);

      // 로그아웃 왼쪽에 ⓘ
      final infoX = tester.getCenter(find.byTooltip('앱 정보')).dx;
      final logoutX = tester.getCenter(find.text('로그아웃')).dx;
      expect(infoX, lessThan(logoutX));

      await tester.tap(find.byTooltip('앱 정보'));
      await tester.pumpAndSettle();
      expect(find.byType(AboutScreen), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
      expect(find.text('앱 정보'), findsOneWidget);
      expect(find.text('MovieLog'), findsOneWidget);
      expect(find.text('버전 1.0.0 (1)'), findsOneWidget);
      expect(find.text('영화 정보 · TMDB'), findsOneWidget);
      expect(find.text(AboutScreen.tmdbNotice), findsOneWidget);
      expect(find.bySemanticsLabel('TMDB 로고'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(AboutScreen), findsNothing);
      expect(find.text('내 프로필'), findsOneWidget);
      expect(app.router.canPop(), isFalse);
    });

    testWidgets('작은 화면(360x640)에서도 Overflow 없음', (tester) async {
      await pumpApp(
        tester,
        location: AppRoutes.myAbout,
        size: const Size(360, 640),
      );
      expect(find.byType(AboutScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('릴리스 설정 점검 (파일 내용)', () {
    String read(String path) => File(path).readAsStringSync();

    test('pubspec version 1.0.0+1, .env asset 등록, 아이콘·Splash 설정', () {
      final pubspec = read('pubspec.yaml');
      expect(pubspec, contains('\nversion: 1.0.0+1'));
      expect(pubspec, contains('    - .env'));
      expect(pubspec, contains('flutter_launcher_icons:'));
      expect(pubspec, contains('flutter_native_splash:'));
      expect(pubspec, contains('color: "#FAF9F5"'));
    });

    test(
      'Android: applicationId·namespace com.example 아님, 앱 이름, INTERNET 권한',
      () {
        final gradle = read('android/app/build.gradle.kts');
        expect(gradle, contains('applicationId = "com.makeus.movielog.app"'));
        expect(gradle, contains('namespace = "com.makeus.movielog"'));
        expect(gradle, contains('signingConfigs.getByName("release")'));

        final manifest = read('android/app/src/main/AndroidManifest.xml');
        expect(manifest, contains('android:label="MovieLog"'));
        expect(manifest, contains('android.permission.INTERNET'));

        final activity = read(
          'android/app/src/main/kotlin/com/makeus/movielog/MainActivity.kt',
        );
        expect(activity, startsWith('package com.makeus.movielog'));
        expect(
          Directory('android/app/src/main/kotlin/com/example').existsSync(),
          isFalse,
        );
      },
    );

    test('서명 파일·.env는 gitignore 대상', () {
      expect(read('.gitignore'), contains('\n.env'));
      final androidIgnore = read('android/.gitignore');
      expect(androidIgnore, contains('key.properties'));
      expect(androidIgnore, contains('**/*.jks'));
    });
  });
}
