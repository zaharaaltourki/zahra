import 'package:material_ui/material_ui.dart';

import 'data/app_state.dart';
import 'screens/home_screen.dart';
import 'widgets/common.dart';

/// App name. Also set in AndroidManifest.xml, Info.plist and web/manifest.json.
const appName = 'وزنة';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final state = AppState()..init();
  runApp(WaznaApp(state: state));
}

class WaznaApp extends StatelessWidget {
  const WaznaApp({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: state,
      child: ListenableBuilder(
        listenable: state,
        builder: (context, _) => MaterialApp(
          key: ValueKey(state.lang),
          title: state.isEnglish ? 'Wazna' : appName,
          debugShowCheckedModeBanner: false,
          theme: buildTheme(),
          locale: state.isEnglish ? Locale('en') : Locale('ar', 'LY'),
          supportedLocales: [Locale('ar', 'LY'), Locale('ar'), Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: const HomeScreen(),
        ),
      ),
    );
  }
}
