enum AppFlavor { dev, prod }

/// Runtime config. Each entrypoint (`main.dart`, `main_dev.dart`) picks defaults.
/// Override with `--dart-define=FLAVOR=dev|prod` and `--dart-define=API_BASE_URL=...`.
class AppConfig {
  const AppConfig({required this.flavor, required this.apiBaseUrl});

  final AppFlavor flavor;
  final String apiBaseUrl;

  /// NestJS: prefix `api` + version `v1`.
  /// Use 127.0.0.1 (not localhost) and port 3001: on macOS, Colima often
  /// occupies IPv4 :3000 while Nest only answers on IPv6 → Flutter gets 404.
  static const devBaseUrl = 'http://127.0.0.1:3001/api/v1';
  static const prodBaseUrl =
      'https://rdc-technical-test-api.onrender.com/api/v1';

  static AppConfig current = const AppConfig(
    flavor: AppFlavor.dev,
    apiBaseUrl: devBaseUrl,
  );

  bool get isDev => flavor == AppFlavor.dev;

  factory AppConfig.resolve({
    required AppFlavor flavor,
    String apiBaseUrl = '',
  }) {
    const definedFlavor = String.fromEnvironment('FLAVOR');
    const definedUrl = String.fromEnvironment('API_BASE_URL');
    final resolved = switch (definedFlavor) {
      'dev' => AppFlavor.dev,
      'prod' => AppFlavor.prod,
      _ => flavor,
    };
    final fallback = resolved == AppFlavor.dev ? devBaseUrl : prodBaseUrl;
    final url = definedUrl.isNotEmpty
        ? definedUrl
        : (apiBaseUrl.isNotEmpty ? apiBaseUrl : fallback);
    return AppConfig(flavor: resolved, apiBaseUrl: url);
  }
}
