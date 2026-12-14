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

class _WaznaAppState extends State<WaznaApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Rebuild when the phone switches between light and dark.
  @override
  void didChangePlatformBrightness() {
    if (widget.state.themeMode == 'system') setState(() {});
  }

  bool _isDark() => switch (widget.state.themeMode) {
    'dark' => true,
    'light' => false,
    _ =>
      WidgetsBinding.instance.platformDispatcher.platformBrightness ==
          Brightness.dark,
  };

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
