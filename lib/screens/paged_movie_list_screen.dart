import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../data/models/tmdb_genre_dto.dart';
import '../data/services/tmdb_movie_service.dart';
import '../view_models/paged_movies_view_model.dart';
import '../view_models/load_phase.dart';
import '../widgets/movie_page_footer.dart';
import '../movie.dart';
import '../movie_screens.dart';

class PagedMovieListScreen extends StatefulWidget {
  const PagedMovieListScreen({super.key});
  @override
  State<PagedMovieListScreen> createState() => _PagedMovieListScreenState();
}

class _PagedMovieListScreenState extends State<PagedMovieListScreen> {
  List<TmdbGenreDto> genres = [];
  int? genreId;
  bool genreError = false;
  @override
  void initState() {
    super.initState();
    loadGenres();
  }

  Future<void> loadGenres() async {
    try {
      final result = await context.read<TmdbMovieService>().fetchGenres();
      if (mounted) {
        setState(() {
          genres = result;
          genreError = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => genreError = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<PagedMoviesViewModel>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('영화'),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            tooltip: '영화 검색',
            onPressed: () => context.push('/movies/search'),
            icon: const Icon(Icons.search),
          ),
        ],
      ),
      body: Column(
        children: [
          SizedBox(
            height: 60,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                ChoiceChip(
                  label: const Text('전체'),
                  selected: genreId == null,
                  onSelected: (_) {
                    setState(() => genreId = null);
                    vm.loadInitial();
                  },
                ),
                for (final genre in genres)
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: ChoiceChip(
                      label: Text(genre.name),
                      selected: genreId == genre.id,
                      onSelected: (_) {
                        setState(() => genreId = genre.id);
                        vm.loadInitial(genreId: genreId);
                      },
                    ),
                  ),
                if (genreError)
                  TextButton(
                    onPressed: loadGenres,
                    child: const Text('장르 다시 불러오기'),
                  ),
              ],
            ),
          ),
          Expanded(
            child: switch (vm.phase) {
              LoadPhase.idle || LoadPhase.loading => const MovieListLoading(),
              LoadPhase.error => MovieListError(
                onRetry: () => vm.loadInitial(genreId: genreId),
              ),
              LoadPhase.empty => const MovieListEmpty(),
              LoadPhase.ready => CustomScrollView(
                key: ValueKey(genreId),
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.all(16),
                    sliver: SliverGrid(
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 20,
                            childAspectRatio: .58,
                          ),
                      delegate: SliverChildBuilderDelegate(
                        (context, i) => MovieCard(
                          key: ValueKey(vm.movies[i].id),
                          movie: Movie.fromTmdb(vm.movies[i], genres: genres),
                        ),
                        childCount: vm.movies.length,
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(child: MoviePageFooter(vm: vm)),
                ],
              ),
            },
          ),
        ],
      ),
    );
  }
}
