import 'package:flutter/foundation.dart';

import '../core/utils/safe_notify.dart';
import '../data/services/app_info_service.dart';

/// 앱 정보 화면의 버전 문구
/// 읽기 실패해도 화면 전체를 오류로 만들지 않고 문구만 바꿈
class AboutViewModel extends ChangeNotifier with SafeNotify {
  AboutViewModel(this._service);

  final AppInfoService _service;

  String _versionLabel = '확인 중...';
  String get versionLabel => _versionLabel;

  Future<void> load() async {
    try {
      _versionLabel = await _service.getVersionLabel();
    } catch (_) {
      _versionLabel = '확인할 수 없음';
    }
    // 읽는 동안 화면 나갔으면 알림 안 보냄 (9주차 SafeNotify)
    notifyIfAlive();
  }
}
