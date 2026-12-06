import 'dart:async';

/// 진행 중인 즐겨찾기 등록·해제 요청을 기록합니다.
///
/// 상세에서 해제 요청이 끝나기 전에 뒤로 가면, 내 즐겨찾기 목록이 DELETE 반영 전의
/// 목록을 받아 해제한 영화가 남을 수 있습니다. 목록은 [whenIdle]로 진행 중인 요청이
/// 끝날 때까지 기다린 뒤 조회합니다.
class FavoriteWriteTracker {
  int _pending = 0;
  Completer<void>? _idle;

  bool get hasPending => _pending > 0;

  /// [write]가 끝날 때까지(성공·실패 모두) 진행 중으로 기록합니다.
  Future<T> track<T>(Future<T> Function() write) async {
    _pending++;
    try {
      return await write();
    } finally {
      _pending--;
      if (_pending == 0) {
        _idle?.complete();
        _idle = null;
      }
    }
  }

  /// 진행 중인 요청이 없으면 바로, 있으면 모두 끝난 뒤 완료됩니다.
  Future<void> whenIdle() {
    if (_pending == 0) return Future.value();
    return (_idle ??= Completer<void>()).future;
  }
}
