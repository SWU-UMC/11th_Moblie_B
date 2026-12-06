import 'package:flutter/material.dart';

/// 화면에서 반복해 쓰는 글자 스타일입니다. 폰트는 Theme의 Manrope를 그대로 따릅니다.
///
/// 색만 바꿀 때는 `AppTextStyles.titleMedium.copyWith(color: ...)`처럼 씁니다.
class AppTextStyles {
  AppTextStyles._();

  static const Color _text = Color(0xFF1C1B1F);
  static const Color _subText = Color(0xFF49454F);

  /// 화면의 큰 제목 (예: 앱 정보의 MovieLog)
  static const TextStyle titleLarge = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w700,
    color: _text,
  );

  /// 구역 제목 (예: 영화 정보 · TMDB, 오픈소스 라이선스)
  static const TextStyle titleMedium = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w700,
    color: _text,
  );

  /// 본문
  static const TextStyle bodyMedium = TextStyle(
    fontSize: 14,
    height: 1.5,
    color: _subText,
  );

  /// 보조 문구 (예: 버전, 주소)
  static const TextStyle bodySmall = TextStyle(fontSize: 14, color: _subText);
}
