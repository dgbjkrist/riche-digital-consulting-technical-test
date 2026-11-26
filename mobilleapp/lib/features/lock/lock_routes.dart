import 'package:go_router/go_router.dart';

import 'local_lock/presentation/lock_views.dart';

List<RouteBase> lockRoutes() => [
  GoRoute(
    path: '/lock/setup',
    builder: (context, state) => const SetupPinView(),
  ),
  GoRoute(path: '/lock', builder: (context, state) => const UnlockView()),
];
