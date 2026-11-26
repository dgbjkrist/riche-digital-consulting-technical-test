import 'dart:async';

import '../../../../core/network/link_status.dart';
import '../../shared/domain/transfer_repository.dart';

/// Observes connectivity and drains pending intents with original idempotency keys.
class TransferSyncService {
  TransferSyncService({
    required TransferRepository repository,
    required LinkStatus linkStatus,
    required void Function() onSynced,
  }) : _repository = repository,
       _linkStatus = linkStatus,
       _onSynced = onSynced;

  final TransferRepository _repository;
  final LinkStatus _linkStatus;
  final void Function() _onSynced;

  StreamSubscription<LinkState>? _sub;
  Timer? _timer;
  bool _running = false;

  Future<void> start() async {
    await syncNow();
    _sub = _linkStatus.changes.listen((state) {
      if (state == LinkState.online) {
        unawaited(syncNow());
      }
    });
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (_linkStatus.online) unawaited(syncNow());
    });
  }

  Future<void> syncNow() async {
    if (_running || !_linkStatus.online) return;
    _running = true;
    try {
      await _repository.syncPending();
      _onSynced();
    } finally {
      _running = false;
    }
  }

  Future<void> dispose() async {
    await _sub?.cancel();
    _timer?.cancel();
  }
}
