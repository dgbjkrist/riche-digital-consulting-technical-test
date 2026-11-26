import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum LinkState { online, offline }

class LinkStatus {
  LinkStatus(this._connectivity);

  final Connectivity _connectivity;
  final _controller = StreamController<LinkState>.broadcast();
  LinkState _state = LinkState.online;
  StreamSubscription<List<ConnectivityResult>>? _sub;

  LinkState get state => _state;
  bool get online => _state == LinkState.online;
  Stream<LinkState> get changes => _controller.stream;

  Future<void> start() async {
    final initial = await _connectivity.checkConnectivity();
    _apply(initial);
    _sub = _connectivity.onConnectivityChanged.listen(_apply);
  }

  void _apply(List<ConnectivityResult> results) {
    final offline =
        results.isEmpty || results.every((r) => r == ConnectivityResult.none);
    final next = offline ? LinkState.offline : LinkState.online;
    if (next == _state) return;
    _state = next;
    _controller.add(next);
  }

  Future<void> dispose() async {
    await _sub?.cancel();
    await _controller.close();
  }
}

final linkStatusProvider = Provider<LinkStatus>((ref) {
  final status = LinkStatus(Connectivity());
  unawaited(status.start());
  ref.onDispose(status.dispose);
  return status;
});
