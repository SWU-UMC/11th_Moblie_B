import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:movielog/core/session/favorite_write_tracker.dart';
import 'package:movielog/data/models/tmdb_genre_dto.dart';
import 'package:movielog/data/models/tmdb_movie_page.dart';
import 'package:movielog/data/services/app_info_service.dart';
import 'package:movielog/screens/about_screen.dart';
import 'package:movielog/view_models/about_view_model.dart';
import 'package:movielog/view_models/paged_movies_view_model.dart';
import 'package:movielog/widgets/movie_card.dart';
import 'package:movielog/widgets/movie_row_card.dart';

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

/// 장르 목록·Discover만 바꾼 TMDB Service입니다. (PR #64 CodeRabbit 리뷰 확인용)
class _ReviewTmdbService extends FakeMovieLookupService {
  _ReviewTmdbService({
    super.movies,
    this.totalPages = 1,
    this.genreFailures = 0,
  });

  final int totalPages;

  /// 이 횟수만큼 장르 목록 요청이 실패합니다.
  int genreFailures;
  int genreCalls = 0;
  final discoverCalls = <(int, int?)>[];

  @override
  Future<List<TmdbGenreDto>> fetchGenres() async {
    genreCalls++;
    if (genreFailures > 0) {
      genreFailures--;
      throw fakeDioError('/genre/movie/list');
    }
    return const [TmdbGenreDto(id: 18, name: '드라마')];
  }

  @override
  Future<TmdbMoviePageDto> discoverMovies({
    required int page,
    int? genreId,
  }) async {
    discoverCalls.add((page, genreId));
    final prefix = genreId == null ? '전체' : '장르$genreId';
    return TmdbMoviePageDto(
      page: page,
      results: [fakeMovie(page * 10 + (genreId ?? 0), '$prefix ${page}p')],
      totalPages: totalPages,
      totalResults: totalPages,
    );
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

  group('PR #64 CodeRabbit review fixes', () {
    Future<TestApp> pumpApp(
      WidgetTester tester,
      TestApp app, {
      required String initialLocation,
    }) async {
      useTallScreen(tester);
      await tester.pumpWidget(app.build(initialLocation: initialLocation));
      await tester.pumpAndSettle();
      return app;
    }

    test('write tracker waits until every pending write ends', () async {
      final tracker = FavoriteWriteTracker();
      expect(tracker.hasPending, isFalse);
      final first = Completer<void>();
      final second = Completer<void>();
      final a = tracker.track(() => first.future);
      final b = tracker.track(() => second.future);
      var idle = false;
      final waiting = tracker.whenIdle().then((_) => idle = true);

      first.complete();
      await a;
      await Future<void>.delayed(Duration.zero);
      expect(idle, isFalse); // 아직 하나가 남아 있습니다.

      second.completeError(StateError('failed'));
      await expectLater(b, throwsStateError);
      await waiting;
      expect(idle, isTrue); // 실패한 요청도 끝난 것으로 봅니다.
      expect(tracker.hasPending, isFalse);
    });

    testWidgets('back during a pending DELETE refreshes after it commits', (
      tester,
    ) async {
      final app = TestApp(
        movieService: _ReviewTmdbService(
          movies: {550: fakeMovie(550, '파이트 클럽'), 13: fakeMovie(13, '포레스트 검프')},
        ),
      );
      app.favoriteApi.seed('movie@example.com', [550, 13]);
      await pumpApp(tester, app, initialLocation: '/my/favorites');
      expect(find.widgetWithText(MovieRowCard, '파이트 클럽'), findsOneWidget);

      await tester.tap(find.text('파이트 클럽'));
      await tester.pumpAndSettle();
      final gate = Completer<void>();
      app.favoriteApi.onDelete = (movieId) async {
        await gate.future;
        app.favoriteApi.store['movie@example.com']!.removeWhere(
          (favorite) => favorite.movieId == movieId,
        );
      };
      await tester.tap(find.byTooltip('즐겨찾기 해제'));
      await tester.pump();

      // DELETE가 끝나기 전에 목록으로 돌아갑니다.
      app.router.pop();
      await tester.pump(const Duration(milliseconds: 500));
      app.favoriteApi.log.clear();

      gate.complete();
      await tester.pumpAndSettle();
      // 목록은 DELETE가 반영된 뒤에 조회됩니다.
      expect(app.favoriteApi.log, ['LIST']);
      expect(find.widgetWithText(MovieRowCard, '파이트 클럽'), findsNothing);
      expect(find.widgetWithText(MovieRowCard, '포레스트 검프'), findsOneWidget);
    });

    test('the 500-page cap is marked separately from the real end', () async {
      final capped = PagedMoviesViewModel(
        tmdbApi: _ReviewTmdbService(totalPages: 46000),
      );
      addTearDown(capped.dispose);
      await capped.loadInitial();
      expect(capped.totalPages, 500);
      expect(capped.reachedPageLimit, isTrue);

      final small = PagedMoviesViewModel(
        tmdbApi: _ReviewTmdbService(totalPages: 1),
      );
      addTearDown(small.dispose);
      await small.loadInitial();
      expect(small.reachedPageLimit, isFalse);

      // 새 조건으로 다시 불러오면 상한 표시도 초기화합니다.
      await capped.loadInitial(genreId: 18);
      expect(capped.reachedPageLimit, isTrue);
    });

    testWidgets('the capped end does not claim every movie was shown', (
      tester,
    ) async {
      final app = TestApp(movieService: _ReviewTmdbService(totalPages: 46000));
      await pumpApp(tester, app, initialLocation: '/movies');
      final paged = Provider.of<PagedMoviesViewModel>(
        tester.element(find.byType(MovieCard).first),
        listen: false,
      );
      // 500 page까지 모두 불러온 상태로 만듭니다.
      while (paged.hasMore) {
        await paged.loadNextPage();
      }
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.textContaining('500페이지까지만'),
        2000,
        scrollable: find
            .descendant(
              of: find.byType(CustomScrollView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(find.text('TMDB에서는 500페이지까지만 볼 수 있어요.'), findsOneWidget);
      expect(find.text('모든 영화를 확인했습니다.'), findsNothing);
    });

    testWidgets('a failed genre list can be retried while movies stay', (
      tester,
    ) async {
      final service = _ReviewTmdbService(genreFailures: 1);
      final app = TestApp(movieService: service);
      await pumpApp(tester, app, initialLocation: '/movies');
      // 장르 실패와 상관없이 "전체" 영화는 보입니다.
      expect(find.text('전체 1p'), findsOneWidget);
      expect(find.text('장르 목록을 불러오지 못했어요.'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, '드라마'), findsNothing);

      // 다른 탭에 다녀와도 다시 시도 버튼이 남아 있습니다.
      await tester.tap(find.text('마이'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('영화'));
      await tester.pumpAndSettle();
      expect(find.text('장르 다시 불러오기'), findsOneWidget);

      await tester.tap(find.text('장르 다시 불러오기'));
      await tester.pumpAndSettle();
      expect(service.genreCalls, 2);
      expect(find.text('장르 목록을 불러오지 못했어요.'), findsNothing);
      expect(find.widgetWithText(ChoiceChip, '드라마'), findsOneWidget);
      expect(find.text('전체 1p'), findsOneWidget);
    });
  });
}
