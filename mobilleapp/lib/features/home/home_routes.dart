import 'package:go_router/go_router.dart';

import '../simulation/control_simulation/presentation/simulation_lab_view.dart';
import '../transfers/get_transfer_details/presentation/transfer_detail_view.dart';
import '../transfers/list_transfer_history/presentation/history_view.dart';
import '../transfers/submit_transfer/presentation/transfer_form_view.dart';
import '../transfers/submit_transfer/presentation/transfer_result_view.dart';
import 'show_home/presentation/home_shell.dart';
import 'show_home/presentation/home_view.dart';
import 'show_home/presentation/profile_view.dart';

List<RouteBase> homeRoutes() => [
  ShellRoute(
    builder: (context, state, child) => HomeShell(child: child),
    routes: [
      GoRoute(
        path: '/app/home',
        pageBuilder: (context, state) =>
            const NoTransitionPage(child: HomeView()),
      ),
      GoRoute(
        path: '/app/transfer',
        pageBuilder: (context, state) =>
            const NoTransitionPage(child: TransferFormView()),
      ),
      GoRoute(
        path: '/app/history',
        pageBuilder: (context, state) =>
            const NoTransitionPage(child: HistoryView()),
      ),
      GoRoute(
        path: '/app/profile',
        pageBuilder: (context, state) =>
            const NoTransitionPage(child: ProfileView()),
      ),
    ],
  ),
  GoRoute(
    path: '/app/transfer/result',
    builder: (context, state) => const TransferResultView(),
  ),
  GoRoute(
    path: '/app/simulation-lab',
    builder: (context, state) => const SimulationLabView(),
  ),
  GoRoute(
    path: '/transfers/:id',
    builder: (context, state) =>
        TransferDetailView(transferId: state.pathParameters['id']!),
  ),
];
