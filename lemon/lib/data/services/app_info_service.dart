import 'package:package_info_plus/package_info_plus.dart';

/// 설치된 앱의 버전 정보를 읽습니다.
///
/// pubspec.yaml의 `version: 1.0.0+1`에서 만들어진 버전 이름과 빌드 번호를
/// `1.0.0 (1)` 형태로 돌려줍니다. 화면에 버전을 직접 적지 않습니다.
class AppInfoService {
  Future<String> getVersionLabel() async {
    final info = await PackageInfo.fromPlatform();
    return '${info.version} (${info.buildNumber})';
  }
}
