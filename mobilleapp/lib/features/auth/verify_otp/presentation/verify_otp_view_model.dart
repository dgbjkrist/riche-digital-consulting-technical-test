import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/ports.dart';
import '../../../../core/network/api_error.dart';

class VerifyOtpState {
  const VerifyOtpState({this.busy = false, this.error, this.code = ''});

  final bool busy;
  final String? error;
  final String code;

  VerifyOtpState copyWith({
    bool? busy,
    String? error,
    String? code,
    bool clearError = false,
  }) {
    return VerifyOtpState(
      busy: busy ?? this.busy,
      error: clearError ? null : (error ?? this.error),
      code: code ?? this.code,
    );
  }
}

class VerifyOtpViewModel extends Notifier<VerifyOtpState> {
  @override
  VerifyOtpState build() => const VerifyOtpState();

  void setCode(String value) => state = state.copyWith(code: value);

  Future<bool> submit(String phoneNumber) async {
    if (state.code.trim().length < 4) {
      state = state.copyWith(error: 'Code OTP invalide');
      return false;
    }
    state = state.copyWith(busy: true, clearError: true);
    try {
      final deviceId = await ref.read(sessionStoreProvider).deviceId();
      final session = await ref
          .read(verifyOtpRepositoryProvider)
          .verifyOtp(
            phoneNumber: phoneNumber,
            code: state.code.trim(),
            deviceId: deviceId,
          );
      await ref.read(sessionManagerProvider).adopt(session);
      state = state.copyWith(busy: false);
      return true;
    } catch (error) {
      state = state.copyWith(busy: false, error: friendlyApiError(error));
      return false;
    }
  }
}

final verifyOtpProvider = NotifierProvider<VerifyOtpViewModel, VerifyOtpState>(
  VerifyOtpViewModel.new,
);
