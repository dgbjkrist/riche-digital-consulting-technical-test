import 'package:dio/dio.dart';

class SimulationScenarioInfo {
  const SimulationScenarioInfo({
    required this.scenario,
    required this.description,
    required this.active,
  });

  final String scenario;
  final String description;
  final bool active;

  factory SimulationScenarioInfo.fromJson(Map<String, dynamic> json) {
    return SimulationScenarioInfo(
      scenario: json['scenario'] as String,
      description: json['description'] as String? ?? '',
      active: json['active'] as bool? ?? false,
    );
  }
}

/// Talks to Nest `/dev/simulation/*` (requires SIMULATION_ENABLED on the API).
class RemoteSimulationLab {
  RemoteSimulationLab(this._dio);

  final Dio _dio;

  Future<List<SimulationScenarioInfo>> listScenarios() async {
    final response = await _dio.get<List<dynamic>>('dev/simulation/scenarios');
    final raw = response.data ?? const [];
    return raw
        .whereType<Map>()
        .map((e) => SimulationScenarioInfo.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<void> activate(String scenario) async {
    await _dio.post<Map<String, dynamic>>(
      'dev/simulation/activate',
      data: {'scenario': scenario},
    );
  }

  Future<void> reset() async {
    await _dio.post<Map<String, dynamic>>('dev/simulation/reset');
  }
}
