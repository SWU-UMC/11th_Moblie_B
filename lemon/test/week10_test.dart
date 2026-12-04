import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:movielog/data/services/app_info_service.dart';
import 'package:movielog/screens/about_screen.dart';
import 'package:movielog/view_models/about_view_model.dart';

import 'fakes/movie_log_fakes.dart';

/// 정해진 결과(또는 오류)를 돌려주고, 응답 시점을 테스트가 정할 수 있는 버전 Service입니다.
class _FakeAppInfoService extends AppInfoService {
  _FakeAppInfoService({this.error, this.gate});

  final Object? error;
  final Completer<void>? gate;

  @override
  Future<String> getVersionLabel() async {
    await gate?.future;
    if (error != null) throw error!;
    return '1.0.0 (1)';
  }
}

void main() {
  setUpAll(() => dotenv.loadFromString(envString: 'TMDB_ACCESS_TOKEN=test'));
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    // 설치된 앱 정보 대신 pubspec.yaml의 version(1.0.0+1)과 같은 값을 넣습니다.
    PackageInfo.setMockInitialValues(
      appName: 'MovieLog',
      packageName: 'com.makeus.movielog.app',
      version: '1.0.0',
      buildNumber: '1',
      buildSignature: '',
    );
  });

  void useTallScreen(WidgetTester tester) {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
  }

  group('AppInfoService', () {
    test('formats version name and build number', () async {
      expect(await AppInfoService().getVersionLabel(), '1.0.0 (1)');
    });
  });

  group('AboutViewModel', () {
    test(
      'starts with a checking label and shows the version after load',
      () async {
        final vm = AboutViewModel(_FakeAppInfoService());
        expect(vm.versionLabel, '확인 중...');
        var notified = 0;
        vm.addListener(() => notified++);

        await vm.load();
        expect(vm.versionLabel, '1.0.0 (1)');
        expect(notified, 1);
      },
    );

    test('a read failure only changes the label', () async {
      final vm = AboutViewModel(_FakeAppInfoService(error: Exception('x')));
      await vm.load();
      expect(vm.versionLabel, '확인할 수 없음');
    });

    test('does not notify after dispose', () async {
      final gate = Completer<void>();
      final vm = AboutViewModel(_FakeAppInfoService(gate: gate));
      final loading = vm.load();
      vm.dispose();
      gate.complete();
      // dispose된 ChangeNotifier에 notifyListeners를 부르면 오류가 납니다.
      await expectLater(loading, completes);
    });
  });

  group('About screen', () {
    Future<TestApp> openMyPage(WidgetTester tester) async {
      useTallScreen(tester);
      final app = TestApp();
      await tester.pumpWidget(app.build(initialLocation: '/my'));
      await tester.pumpAndSettle();
      return app;
    }

    testWidgets('info icon opens /my/about and back returns to my page', (
      tester,
    ) async {
      final app = await openMyPage(tester);
      expect(app.location, '/my');
      // 앱 정보 버튼은 로그아웃 버튼 왼쪽에 있습니다.
      final info = tester.getCenter(find.byTooltip('앱 정보'));
      final logout = tester.getCenter(find.widgetWithText(TextButton, '로그아웃'));
      expect(info.dx, lessThan(logout.dx));

      await tester.tap(find.byTooltip('앱 정보'));
      await tester.pumpAndSettle();
      expect(app.location, AboutScreen.routePath);
      expect(find.byType(AboutScreen), findsOneWidget);
      // 자식 화면이라 하단 NavigationBar가 가려집니다.
      expect(find.byType(NavigationBar), findsNothing);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(app.location, '/my');
      expect(find.byType(AboutScreen), findsNothing);
    });

    testWidgets('shows name, package version and TMDB attribution', (
      tester,
    ) async {
      final app = await openMyPage(tester);
      app.router.push(AboutScreen.routePath);
      await tester.pumpAndSettle();

      expect(find.text('앱 정보'), findsOneWidget);
      expect(find.text('MovieLog'), findsOneWidget);
      expect(find.text('버전 1.0.0 (1)'), findsOneWidget);
      expect(
        find.text(
          'This product uses the TMDB API but is not endorsed or certified by TMDB.',
        ),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('TMDB 로고'), findsOneWidget);
      expect(find.bySemanticsLabel('MovieLog 로고'), findsOneWidget);

      // TMDB 로고는 MovieLog 로고보다 넓게 그리지 않습니다. (높이는 원본 비율을 따릅니다)
      Image logo(String label) => tester.widget<Image>(
        find.ancestor(
          of: find.bySemanticsLabel(label),
          matching: find.byType(Image),
        ),
      );
      expect(logo('TMDB 로고').height, isNull);
      expect(
        logo('TMDB 로고').width,
        lessThanOrEqualTo(logo('MovieLog 로고').width!),
      );
    });
  });
}
