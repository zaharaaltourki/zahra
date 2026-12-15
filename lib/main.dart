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

class WaznaApp extends StatefulWidget {
  const WaznaApp({super.key, required this.state});
  final AppState state;

  @override
  State<WaznaApp> createState() => _WaznaAppState();
}

class _WaznaAppState extends State<WaznaApp> {
  bool _isDark() => widget.state.themeMode == 'dark';

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    return AppScope(
      state: state,
      child: ListenableBuilder(
        listenable: state,
        builder: (context, _) {
          final dark = _isDark();
          AppColors.dark = dark;
          return MaterialApp(
            // A new key rebuilds every screen with the new language/colours.
            key: ValueKey('${state.lang}-$dark'),
            title: state.isEnglish ? 'Wazna' : appName,
            debugShowCheckedModeBanner: false,
            theme: buildTheme(),
            locale: state.isEnglish ? Locale('en') : Locale('ar', 'LY'),
            supportedLocales: [Locale('ar', 'LY'), Locale('ar'), Locale('en')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            home: const HomeScreen(),
          );
        },
      ),
    );
  }
}
