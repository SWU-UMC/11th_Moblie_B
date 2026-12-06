import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../view_models/about_view_model.dart';
import '../widgets/movielog_app_bar.dart';

/// 앱 정보 화면입니다. 버전과 TMDB 출처를 보여줍니다.
///
/// TMDB 로고는 비율·색을 바꾸지 않고, MovieLog 로고보다 크게 보이지 않게 둡니다.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  static const routePath = '/my/about';

  static const tmdbNotice =
      'This product uses the TMDB API but is not endorsed or certified by TMDB.';

  @override
  Widget build(BuildContext context) {
    final versionLabel = context.watch<AboutViewModel>().versionLabel;
    final border = Theme.of(context).colorScheme.outlineVariant;

    return Scaffold(
      appBar: const MovieLogAppBar(
        title: '앱 정보',
        titleColor: AppColors.primary,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 32),
            Center(
              child: Image.asset(
                'assets/logos/movielog_logo.png',
                width: 120,
                semanticLabel: 'MovieLog 로고',
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'MovieLog',
              textAlign: TextAlign.center,
              style: AppTextStyles.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              '버전 $versionLabel',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodySmall,
            ),
            const SizedBox(height: 32),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                border: Border.all(color: border, width: 1.5),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '영화 정보 · TMDB',
                    style: AppTextStyles.titleMedium.copyWith(
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  // 원본 비율(273.42 : 35.52)을 유지하도록 너비만 지정합니다.
                  Image.asset(
                    'assets/logos/tmdb_logo.png',
                    width: 120,
                    semanticLabel: 'TMDB 로고',
                  ),
                  const SizedBox(height: 16),
                  const Text(tmdbNotice, style: AppTextStyles.bodyMedium),
                  const SizedBox(height: 10),
                  const SelectableText(
                    'https://www.themoviedb.org',
                    style: AppTextStyles.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            const Text('오픈소스 라이선스', style: AppTextStyles.titleMedium),
            const SizedBox(height: 12),
            const Text(
              'Manrope · Material Symbols',
              style: AppTextStyles.bodyMedium,
            ),
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                // SDK 라이선스 화면은 Flutter·패키지 라이선스를 보여줍니다.
                // 폰트·아이콘 원본 라이선스는 licenses/ 폴더에 따로 둡니다.
                onPressed: () => showLicensePage(
                  context: context,
                  applicationName: 'MovieLog',
                  applicationVersion: versionLabel,
                ),
                child: const Text('Flutter/패키지 라이선스 보기'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
