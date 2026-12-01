import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../view_models/about_view_model.dart';

/// W10 앱 정보 (/my/about, 하단 바 없음)
/// Figma "W10 앱 정보·출처 안내": 로고 84, MovieLog, 버전, TMDB 출처 카드, 오픈소스 라이선스
/// 글자 스타일은 TextStyle 새로 안 만들고 AppTextStyles + copyWith
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  /// TMDB FAQ 안내 문구 그대로
  static const tmdbNotice =
      'This product uses the TMDB API but is not endorsed or certified by TMDB.';

  @override
  Widget build(BuildContext context) {
    final versionLabel = context.watch<AboutViewModel>().versionLabel;

    return Scaffold(
      backgroundColor: AppColors.screenBackground,
      appBar: AppBar(
        title: Text(
          '앱 정보',
          style: AppTextStyles.titleLarge.copyWith(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: AppColors.violet,
          ),
        ),
        centerTitle: true,
        backgroundColor: AppColors.screenBackground,
        foregroundColor: AppColors.textPrimary,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 48, 24, 32),
        children: [
          Center(
            child: Image.asset(
              'assets/logos/movielog_logo.png',
              width: 84,
              semanticLabel: 'MovieLog 로고',
            ),
          ),
          const SizedBox(height: 32),
          Text(
            'MovieLog',
            textAlign: TextAlign.center,
            style: AppTextStyles.titleLarge.copyWith(
              fontSize: 26,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '버전 $versionLabel',
            key: const ValueKey('about-version'),
            textAlign: TextAlign.center,
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 32),
          const _TmdbCard(),
          const SizedBox(height: 36),
          Text(
            '오픈소스 라이선스',
            style: AppTextStyles.titleMedium.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Manrope · Material Symbols',
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            '영화 데이터·이미지 출처를 확인합니다.',
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => showLicensePage(
                context: context,
                applicationName: 'MovieLog',
                applicationVersion: versionLabel,
              ),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.violet,
                padding: EdgeInsets.zero,
                textStyle: AppTextStyles.labelLarge.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              child: const Text('Flutter/패키지 라이선스 보기'),
            ),
          ),
        ],
      ),
    );
  }
}

/// "영화 정보 · TMDB" 출처 카드
/// TMDB 로고는 색·비율 안 바꾸고 MovieLog 로고(84)보다 작게 (높이 16)
class _TmdbCard extends StatelessWidget {
  const _TmdbCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
      decoration: BoxDecoration(
        color: AppColors.white,
        border: Border.all(color: AppColors.cardBorder),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '영화 정보 · TMDB',
            style: AppTextStyles.titleMedium.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.violet,
            ),
          ),
          const SizedBox(height: 10),
          SvgPicture.asset(
            'assets/logos/tmdb_logo.svg',
            width: 120,
            semanticsLabel: 'TMDB 로고',
          ),
          const SizedBox(height: 14),
          Text(
            AboutScreen.tmdbNotice,
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          SelectableText(
            'https://www.themoviedb.org',
            style: AppTextStyles.bodySmall.copyWith(color: AppColors.violet),
          ),
        ],
      ),
    );
  }
}
