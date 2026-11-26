import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/auth_routes.dart';
import '../features/gate/gate_routes.dart';
import '../features/home/home_routes.dart';
import '../features/lock/lock_routes.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      ...gateRoutes(),
      ...authRoutes(),
      ...lockRoutes(),
      ...homeRoutes(),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
