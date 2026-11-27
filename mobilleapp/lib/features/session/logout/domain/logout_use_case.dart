import '../../shared/domain/session_manager.dart';
import 'logout_remote.dart';

class LogoutUseCase {
  LogoutUseCase({
    required LogoutRemote remote,
    required SessionManager sessionManager,
  }) : _remote = remote,
       _sessionManager = sessionManager;

  final LogoutRemote _remote;
  final SessionManager _sessionManager;

  Future<void> call() async {
    try {
      await _remote.logout();
    } catch (_) {
      // Always clear local session even if the API call fails.
    }
    await _sessionManager.close(clearLocalAccountData: true);
  }
}
