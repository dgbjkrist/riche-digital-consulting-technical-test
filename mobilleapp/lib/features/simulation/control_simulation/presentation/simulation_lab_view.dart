import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_theme.dart';
import 'simulation_lab_view_model.dart';

class SimulationLabView extends ConsumerStatefulWidget {
  const SimulationLabView({super.key});

  @override
  ConsumerState<SimulationLabView> createState() => _SimulationLabViewState();
}

class _SimulationLabViewState extends ConsumerState<SimulationLabView> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(simulationLabProvider.notifier).load());
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(simulationLabProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Labo simulation'),
        actions: [
          IconButton(
            tooltip: 'Rafraîchir',
            onPressed: state.loading
                ? null
                : () => ref.read(simulationLabProvider.notifier).load(),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'API : ${AppConfig.current.apiBaseUrl}',
            style: const TextStyle(fontSize: 12, color: Colors.black54),
          ),
          const SizedBox(height: 8),
          const Text(
            'Choisis un scénario, puis refais un transfert dans l’app pour observer le comportement (timeout, 500, doublon évité, etc.).',
            style: TextStyle(height: 1.35),
          ),
          const SizedBox(height: 16),
          if (state.loading) const LinearProgressIndicator(),
          if (state.error != null) ...[
            const SizedBox(height: 8),
            Text(state.error!, style: const TextStyle(color: WalletColors.danger)),
          ],
          if (state.message != null) ...[
            const SizedBox(height: 8),
            Text(state.message!, style: const TextStyle(color: WalletColors.navy)),
          ],
          const SizedBox(height: 12),
          ...state.scenarios.map((s) {
            final selected = s.active;
            return Card(
              child: ListTile(
                leading: Icon(
                  selected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                  color: selected ? WalletColors.navy : Colors.black45,
                ),
                title: Text(
                  s.scenario,
                  style: TextStyle(
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
                subtitle: Text(s.description),
                onTap: state.loading
                    ? null
                    : () => ref
                        .read(simulationLabProvider.notifier)
                        .activate(s.scenario),
              ),
            );
          }),
          const SizedBox(height: 16),
          OutlinedButton(
            onPressed: state.loading
                ? null
                : () => ref.read(simulationLabProvider.notifier).reset(),
            child: const Text('Reset → NORMAL'),
          ),
        ],
      ),
    );
  }
}
