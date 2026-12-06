import 'widgets/favorite_button.dart';
import 'view_models/auth_view_model.dart';
import 'view_models/movie_detail_view_model.dart';
import 'view_models/submit_status.dart';
import 'widgets/rating_dialog.dart';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';

import 'movie.dart';

import 'package:provider/provider.dart';

import 'view_models/movie_home_view_model.dart';
import 'widgets/tmdb_poster_image.dart';
import 'view_models/movie_list_view_model.dart';

void showNotice(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
}

class MainScreen extends StatefulWidget {
  const MainScreen({
    super.key,
    required this.currentIndex,
    required this.child,
  });
  final int currentIndex;
  final Widget child;

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<AuthViewModel>().loadMember();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: widget.child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: widget.currentIndex,
        onDestinationSelected: (index) {
          const paths = ['/home', '/movies', '/my'];
          context.go(paths[index]);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: '홈',
          ),
          NavigationDestination(
            icon: Icon(Icons.movie_outlined),
            selectedIcon: Icon(Icons.movie),
            label: '영화',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: '마이',
          ),
        ],
      ),
    );
  }
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Consumer<MovieHomeViewModel>(
      builder: (context, viewModel, child) {
        if (viewModel.status != MovieHomeLoadStatus.success) {
          return Scaffold(
            appBar: AppBar(title: const Text('MovieLog')),
            body: switch (viewModel.status) {
              MovieHomeLoadStatus.error => MovieListError(
                onRetry: viewModel.loadPopular,
              ),
              MovieHomeLoadStatus.empty => const MovieListEmpty(),
              _ => const MovieListLoading(),
            },
          );
        }
        final movies = viewModel.popularMovies
            .map((dto) => Movie.fromTmdb(dto))
            .toList();
        final movie = movies.first;
        return Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: false,
            title: const Text('MovieLog'),
            actions: [
              IconButton(
                tooltip: '영화 목록 보기',
                onPressed: () => context.go('/movies'),
                icon: const Icon(Icons.search),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('오늘은 어떤\n영화를 볼까요?', style: theme.textTheme.headlineLarge),
              const SizedBox(height: 24),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () =>
                    context.push('/movies/${movie.id}', extra: movie.tmdbMovie),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: Stack(
                    children: [
                      AspectRatio(
                        aspectRatio: 2 / 3,
                        child: movie.isTmdb
                            ? TmdbPosterImage(
                                posterPath: movie.posterPath,
                                width: double.infinity,
                                height: double.infinity,
                              )
                            : Image.asset(movie.posterAsset, fit: BoxFit.cover),
                      ),
                      Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                theme.colorScheme.scrim.withValues(alpha: 0),
                                theme.colorScheme.scrim,
                              ],
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 24,
                        right: 24,
                        bottom: 24,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Chip(
                              label: const Text('추천 신작'),
                              backgroundColor:
                                  theme.colorScheme.primaryContainer,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              movie.title,
                              style: theme.textTheme.headlineLarge?.copyWith(
                                color: theme.colorScheme.onPrimary,
                              ),
                            ),
                            Text(
                              movie.genre,
                              style: theme.textTheme.bodyLarge?.copyWith(
                                color: theme.colorScheme.onPrimary,
                              ),
                            ),
                            const SizedBox(height: 16),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                onPressed: () => context.push(
                                  '/movies/${movie.id}',
                                  extra: movie.tmdbMovie,
                                ),
                                icon: const Icon(Icons.info),
                                label: const Text('상세보기'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: Text('인기 영화', style: theme.textTheme.headlineMedium),
                  ),
                  TextButton(
                    onPressed: () => context.go('/movies'),
                    child: const Text('전체보기 ›'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 320,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: movies.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(width: 12),
                  itemBuilder: (context, index) => SizedBox(
                    width: 164,
                    child: MovieCard(movie: movies[index]),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// Guided Practice의 공통 카드. 홈과 목록에서 모두 사용합니다.
class MovieCard extends StatelessWidget {
  const MovieCard({super.key, required this.movie});
  final Movie movie;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => context.push('/movies/${movie.id}', extra: movie.tmdbMovie),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: movie.isTmdb
                      ? TmdbPosterImage(
                          posterPath: movie.posterPath,
                          width: double.infinity,
                          height: double.infinity,
                        )
                      : Image.asset(movie.posterAsset, fit: BoxFit.cover),
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.scrim,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '★ ${movie.averageRating.toStringAsFixed(1)}',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onPrimary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            movie.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            [if (movie.year > 0) '${movie.year}', movie.genre].join(' · '),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }
}

class MovieListScreen extends StatelessWidget {
  const MovieListScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(automaticallyImplyLeading: false, title: const Text('영화')),
    body: Consumer<MovieListViewModel>(
      builder: (context, viewModel, child) => Column(
        children: [
          SizedBox(
            height: 60,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: viewModel.genres.length + 1,
              separatorBuilder: (_, index) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final genre = index == 0 ? null : viewModel.genres[index - 1];
                return ChoiceChip(
                  label: Text(genre?.name ?? '전체'),
                  selected: viewModel.selectedGenreId == genre?.id,
                  showCheckmark: false,
                  onSelected: viewModel.status == MovieListLoadStatus.loading
                      ? null
                      : (_) => viewModel.selectGenre(genre?.id),
                );
              },
            ),
          ),
          if (viewModel.status == MovieListLoadStatus.success)
            Text('${viewModel.movies.length}개의 영화'),
          Expanded(
            child: switch (viewModel.status) {
              MovieListLoadStatus.idle ||
              MovieListLoadStatus.loading => const MovieListLoading(),
              MovieListLoadStatus.error => MovieListError(
                onRetry: viewModel.loadInitial,
              ),
              MovieListLoadStatus.empty => const MovieListEmpty(),
              MovieListLoadStatus.success => MovieGrid(
                movies: viewModel.movies
                    .map((dto) => Movie.fromTmdb(dto, genres: viewModel.genres))
                    .toList(),
              ),
            },
          ),
        ],
      ),
    ),
  );
}

// 3주차의 GridView를 그대로 옮겨 성공 상태에서 재사용합니다.
class MovieGrid extends StatelessWidget {
  const MovieGrid({super.key, required this.movies});

  final List<Movie> movies;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: movies.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 20,
        childAspectRatio: 0.58,
      ),
      itemBuilder: (context, index) => MovieCard(movie: movies[index]),
    );
  }
}

class MovieListLoading extends StatelessWidget {
  const MovieListLoading({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text('영화를 불러오는 중입니다.'),
        ],
      ),
    );
  }
}

class MovieListEmpty extends StatelessWidget {
  const MovieListEmpty({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(child: Text('조건에 맞는 영화가 없습니다.'));
  }
}

class MovieListError extends StatelessWidget {
  const MovieListError({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, color: theme.colorScheme.error, size: 40),
            const SizedBox(height: 12),
            const Text('영화를 불러오지 못했습니다.', textAlign: TextAlign.center),
            const SizedBox(height: 8),
            const Text('잠시 후 다시 시도해주세요.', textAlign: TextAlign.center),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: onRetry, child: const Text('다시 시도')),
          ],
        ),
      ),
    );
  }
}

class MovieDetailScreen extends StatefulWidget {
  const MovieDetailScreen({super.key});
  @override
  State<MovieDetailScreen> createState() => _MovieDetailScreenState();
}

class _MovieDetailScreenState extends State<MovieDetailScreen> {
  Future<void> openRatingDialog() async {
    final vm = context.read<MovieDetailViewModel>();
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => RatingDialog(
        onSubmit: (score, comment) async {
          await vm.createRating(score: score, comment: comment);
          if (vm.submitStatus != SubmitStatus.success) {
            final message = vm.submitMessage ?? '저장에 실패했습니다.';
            if (mounted) showNotice(context, message);
            throw StateError(message);
          }
        },
      ),
    );
    if (!mounted || saved != true) return;
    showNotice(context, '평점을 등록했습니다. 마이페이지의 "내가 등록한 평점"에서 확인할 수 있습니다.');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final vm = context.watch<MovieDetailViewModel>();
    final movie = Movie.fromTmdb(vm.movie);
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: const Text('Cinema Archive'),
        leading: IconButton(
          tooltip: '뒤로가기',
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/movies');
            }
          },
        ),
        actions: const [
          IconButton(tooltip: '공유', icon: Icon(Icons.share), onPressed: null),
        ],
      ),
      body: ListView(
        children: [
          AspectRatio(
            aspectRatio: 2 / 3,
            child: movie.isTmdb
                ? TmdbPosterImage(
                    posterPath: movie.posterPath,
                    width: double.infinity,
                    height: double.infinity,
                  )
                : Image.asset(movie.posterAsset, fit: BoxFit.cover),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        movie.title,
                        style: theme.textTheme.headlineMedium,
                      ),
                    ),
                    const FavoriteButton(),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  [
                    if (movie.year > 0) '${movie.year}',
                    movie.genre,
                    if (movie.minutes > 0) '${movie.minutes}분',
                  ].join(' · '),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    RatingBarIndicator(
                      rating: movie.averageRating,
                      itemCount: 5,
                      itemSize: 24,
                      itemBuilder: (context, index) =>
                          Icon(Icons.star, color: theme.colorScheme.primary),
                    ),
                    Text(movie.averageRating.toStringAsFixed(1)),
                  ],
                ),
                const SizedBox(height: 16),
                Chip(label: Text(movie.genre)),
                if (!vm.canRate) ...[
                  const Text('평점 등록은 로그인 후 이용할 수 있습니다.'),
                  TextButton(
                    onPressed: () => context.go('/register'),
                    child: const Text('회원가입'),
                  ),
                ],
                const Divider(height: 40),
                Text('시놉시스', style: theme.textTheme.headlineMedium),
                const SizedBox(height: 16),
                Text(movie.synopsis, style: theme.textTheme.bodyLarge),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed:
                      !vm.canRate || vm.submitStatus == SubmitStatus.submitting
                      ? null
                      : openRatingDialog,
                  icon: const Icon(Icons.rate_review_outlined),
                  label: const Text('평점 남기기'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class MyPageScreen extends StatelessWidget {
  const MyPageScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final auth = context.watch<AuthViewModel>();
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('내 프로필'),
        actions: [
          IconButton(
            tooltip: '앱 정보',
            icon: const Icon(Icons.info_outline),
            onPressed: () => context.push('/my/about'),
          ),
          TextButton(onPressed: auth.logout, child: const Text('로그아웃')),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (auth.memberStatus == MemberLoadStatus.error)
            TextButton(
              onPressed: () => auth.loadMember(force: true),
              child: const Text('내 정보 다시 시도'),
            ),
          const SizedBox(height: 24),
          Center(
            child: CircleAvatar(
              radius: 66,
              backgroundColor: theme.colorScheme.primaryContainer,
              child: const CircleAvatar(
                radius: 62,
                backgroundImage: AssetImage(
                  'assets/images/profile/profile_movielog.jpg',
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            auth.member?.nickname ?? '내 정보 확인 중',
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineLarge,
          ),
          const SizedBox(height: 12),
          Text(
            auth.member?.email ?? auth.message ?? '',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge,
          ),
          const SizedBox(height: 24),
          Center(
            child: OutlinedButton(
              onPressed: auth.member == null
                  ? null
                  : () => context.push('/my/profile/edit'),
              child: const Text('프로필 수정'),
            ),
          ),
          const SizedBox(height: 24),
          const Row(
            children: [
              Expanded(
                child: ProfileStat(label: '본 영화', value: '342'),
              ),
              SizedBox(width: 8),
              Expanded(
                child: ProfileStat(label: '평점', value: '4.2'),
              ),
              SizedBox(width: 8),
              Expanded(
                child: ProfileStat(label: '즐겨찾기', value: '58'),
              ),
            ],
          ),
          const SizedBox(height: 32),
          ListTile(
            title: const Text('내가 등록한 평점'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/my/ratings'),
          ),
          ListTile(
            title: const Text('내 즐겨찾기'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/my/favorites'),
          ),
          Text('선호하는 장르', style: theme.textTheme.headlineMedium),
          const SizedBox(height: 12),
          const Wrap(
            spacing: 8,
            children: [
              Chip(label: Text('드라마')),
              Chip(label: Text('SF')),
              Chip(label: Text('애니메이션')),
            ],
          ),
        ],
      ),
    );
  }
}

class ProfileStat extends StatelessWidget {
  const ProfileStat({super.key, required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 4),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Text(label, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 8),
          Text(value, style: theme.textTheme.headlineLarge),
        ],
      ),
    );
  }
}

class MovieNotFoundScreen extends StatelessWidget {
  const MovieNotFoundScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('영화를 찾을 수 없습니다'),
        automaticallyImplyLeading: false,
      ),
      body: Center(
        child: ElevatedButton(
          onPressed: () => context.go('/movies'),
          child: const Text('영화 목록으로'),
        ),
      ),
    );
  }
}
