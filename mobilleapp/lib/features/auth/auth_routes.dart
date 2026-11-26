import 'package:go_router/go_router.dart';

import 'request_otp/presentation/phone_view.dart';
import 'verify_otp/presentation/otp_view.dart';

List<RouteBase> authRoutes() => [
  GoRoute(path: '/auth/phone', builder: (context, state) => const PhoneView()),
  GoRoute(
    path: '/auth/otp',
    builder: (context, state) {
      final extra = state.extra;
      String phone = '';
      String? devCode;
      if (extra is Map) {
        phone = extra['phone'] as String? ?? '';
        devCode = extra['devCode'] as String?;
      }
      return OtpView(phone: phone, devCode: devCode);
    },
  ),
];
