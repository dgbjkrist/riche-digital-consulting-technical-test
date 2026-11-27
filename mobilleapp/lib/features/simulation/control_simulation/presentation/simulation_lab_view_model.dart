import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/ports.dart';
import '../data/remote_simulation_lab.dart';

final simulationLabProvider =
    NotifierProvider<SimulationLabViewModel, SimulationLabState>(
      SimulationLabViewModel.new,
    );

class SimulationLabState {
  const SimulationLabState({
    this.loading = false,
    this.scenarios = const [],
    this.error,
    this.message,
  });

  final bool loading;
  final List<SimulationScenarioInfo> scenarios;
  final String? error;
  final String? message;

  String? get activeScenario {
    for (final s in scenarios) {
      if (s.active) return s.scenario;
    }
    return null;
  }

  SimulationLabState copyWith({
    bool? loading,
    List<SimulationScenarioInfo>? scenarios,
    String? error,
    String? message,
    bool clearError = false,
    bool clearMessage = false,
  }) {
    return SimulationLabState(
      loading: loading ?? this.loading,
      scenarios: scenarios ?? this.scenarios,
      error: clearError ? null : (error ?? this.error),
      message: clearMessage ? null : (message ?? this.message),
    );
  }
}

class SimulationLabViewModel extends Notifier<SimulationLabState> {
  late final RemoteSimulationLab _lab;

  @override
  SimulationLabState build() {
    _lab = RemoteSimulationLab(ref.read(dioClientProvider).dio);
    return const SimulationLabState();
  }

  Future<void> load() async {
    state = state.copyWith(loading: true, clearError: true, clearMessage: true);
    try {
      final scenarios = await _lab.listScenarios();
      state = state.copyWith(loading: false, scenarios: scenarios);
    } catch (e) {
      state = state.copyWith(
        loading: false,
        error:
            'Labo indisponible. Sur Render, mets SIMULATION_ENABLED=true.\n$e',
      );
    }
  }

  Future<void> activate(String scenario) async {
    state = state.copyWith(loading: true, clearError: true, clearMessage: true);
    try {
      await _lab.activate(scenario);
      final scenarios = await _lab.listScenarios();
      state = state.copyWith(
        loading: false,
        scenarios: scenarios,
        message: 'Scénario actif : $scenario',
      );
    } catch (e) {
      state = state.copyWith(loading: false, error: e.toString());
    }
  }

  Future<void> reset() async {
    state = state.copyWith(loading: true, clearError: true, clearMessage: true);
    try {
      await _lab.reset();
      final scenarios = await _lab.listScenarios();
      state = state.copyWith(
        loading: false,
        scenarios: scenarios,
        message: 'Remis sur NORMAL',
      );
    } catch (e) {
      state = state.copyWith(loading: false, error: e.toString());
    }
  }
}
