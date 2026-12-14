import 'package:material_ui/material_ui.dart';

import 'data/app_state.dart';
import 'screens/home_screen.dart';
import 'widgets/common.dart';

/// Working name. Change it here (and in the platform configs) once chosen.
const appName = 'خلالة';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final state = AppState()..init();
  runApp(KhlalaApp(state: state));
}

class KhlalaApp extends StatelessWidget {
  const KhlalaApp({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: state,
      child: MaterialApp(
        title: appName,
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        locale: const Locale('ar', 'LY'),
        supportedLocales: const [Locale('ar', 'LY'), Locale('ar')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: const HomeScreen(),
      ),
    );
  }
}
