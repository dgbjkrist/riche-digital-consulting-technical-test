import 'package:flutter_test/flutter_test.dart';
import 'package:mobilleapp/core/config/app_config.dart';

void main() {
  test('AppConfig resolves dev base URL', () {
    final config = AppConfig.resolve(
      flavor: AppFlavor.dev,
      apiBaseUrl: AppConfig.devBaseUrl,
    );
    expect(config.flavor, AppFlavor.dev);
    expect(config.apiBaseUrl, 'http://127.0.0.1:3001/api/v1');
    expect(config.enableSimulationLab, isTrue);
  });
}
