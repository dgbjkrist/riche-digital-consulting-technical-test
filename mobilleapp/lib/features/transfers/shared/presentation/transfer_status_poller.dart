import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/ports.dart';
import '../domain/transfer.dart';

typedef TransferStatusListener = void Function(Transfer transfer);

/// Controlled polling while a transfer is non-terminal.
///
/// Interval: 3s, stops on terminal status, dispose, or [maxTicks].
class TransferStatusPoller extends ConsumerStatefulWidget {
  const TransferStatusPoller({
    super.key,
    required this.transferId,
    required this.child,
    this.onUpdate,
    this.interval = const Duration(seconds: 3),
    this.maxTicks = 40,
  });

  final String transferId;
  final Widget child;
  final TransferStatusListener? onUpdate;
  final Duration interval;
  final int maxTicks;

  @override
  ConsumerState<TransferStatusPoller> createState() =>
      _TransferStatusPollerState();
}

class _TransferStatusPollerState extends ConsumerState<TransferStatusPoller> {
  Timer? _timer;
  var _ticks = 0;
  var _stopped = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(widget.interval, (_) => _tick());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _tick() async {
    if (_stopped || !mounted) return;
    _ticks++;
    if (_ticks > widget.maxTicks) {
      _stop();
      return;
    }
    try {
      final transfer = await ref
          .read(transferRepositoryProvider)
          .getById(widget.transferId);
      if (transfer == null || !mounted) return;
      widget.onUpdate?.call(transfer);
      if (transfer.status.isTerminal) {
        _stop();
      }
    } catch (_) {
      // Keep polling on transient network errors.
    }
  }

  void _stop() {
    _stopped = true;
    _timer?.cancel();
    _timer = null;
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
