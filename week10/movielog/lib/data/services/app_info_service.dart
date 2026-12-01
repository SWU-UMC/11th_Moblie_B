import 'package:package_info_plus/package_info_plus.dart';

/// 설치된 앱 버전 읽기 (pubspec.yaml version: 1.0.0+1 → "1.0.0 (1)")
/// 화면에 버전을 직접 적지 않아서 version 바꾸고 다시 빌드하면 같이 바뀜
class AppInfoService {
  const AppInfoService();

  Future<String> getVersionLabel() async {
    final info = await PackageInfo.fromPlatform();
    return '${info.version} (${info.buildNumber})';
  }
}
