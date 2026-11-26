import 'package:flutter/widgets.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app.dart';
import 'app/wiring.dart';
import 'core/config/app_config.dart';
import 'core/firebase/firebase_bootstrap.dart';

Future<void> bootstrap(AppConfig config) async {
  AppConfig.current = config;
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('fr');
  await bindFirebaseMessaging();
  runApp(const WalletScope(child: WalletApp()));
}
