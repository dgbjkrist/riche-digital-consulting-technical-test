import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/ports.dart';
import '../../../../core/network/api_error.dart';

class RequestOtpState {
  const RequestOtpState({
    this.busy = false,
    this.error,
    this.devCode,
    this.phone = '',
  });

  final bool busy;
  final String? error;
  final String? devCode;
  final String phone;

  RequestOtpState copyWith({
    bool? busy,
    String? error,
    String? devCode,
    String? phone,
    bool clearError = false,
  }) {
    return RequestOtpState(
      busy: busy ?? this.busy,
      error: clearError ? null : (error ?? this.error),
      devCode: devCode ?? this.devCode,
      phone: phone ?? this.phone,
    );
  }
}

class RequestOtpViewModel extends Notifier<RequestOtpState> {
  @override
  RequestOtpState build() => const RequestOtpState();

  void setPhone(String value) => state = state.copyWith(phone: value);

  Future<bool> submit() async {
    final phone = _normalize(state.phone);
    if (phone == null) {
      state = state.copyWith(error: 'Numéro invalide (format +225...)');
      return false;
    }
    state = state.copyWith(busy: true, clearError: true);
    try {
      final challenge = await ref
          .read(requestOtpRepositoryProvider)
          .requestOtp(phone);
      state = state.copyWith(
        busy: false,
        phone: phone,
        devCode: challenge.devCode,
      );
      return true;
    } catch (error) {
      debugPrint('OTP request failed: $error');
      state = state.copyWith(busy: false, error: friendlyApiError(error));
      return false;
    }
  }

  String? _normalize(String raw) {
    final trimmed = raw.trim().replaceAll(' ', '');
    if (trimmed.startsWith('+') && trimmed.length >= 10) return trimmed;
    if (trimmed.startsWith('0') && trimmed.length >= 10) {
      return '+225${trimmed.substring(1)}';
    }
    return null;
  }
}

final requestOtpProvider =
    NotifierProvider<RequestOtpViewModel, RequestOtpState>(
      RequestOtpViewModel.new,
    );
