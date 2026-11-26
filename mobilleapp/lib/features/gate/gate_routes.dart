import 'package:go_router/go_router.dart';

import 'show_splash/presentation/splash_view.dart';

List<RouteBase> gateRoutes() => [
  GoRoute(path: '/', builder: (context, state) => const SplashView()),
];
