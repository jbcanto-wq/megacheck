import 'package:material_ui/material_ui.dart';

import 'screens/home_shell.dart';
import 'state/app_controller.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MegaCheckApp());
}

class MegaCheckApp extends StatefulWidget {
  const MegaCheckApp({super.key, this.controller});

  final AppController? controller;

  @override
  State<MegaCheckApp> createState() => _MegaCheckAppState();
}

class _MegaCheckAppState extends State<MegaCheckApp> {
  late final AppController _controller;

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? AppController();
    _controller.init();
  }

  @override
  void dispose() {
    if (widget.controller == null) {
      _controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        return MaterialApp(
          title: 'MegaCheck',
          debugShowCheckedModeBanner: false,
          theme: buildLightTheme(),
          darkTheme: buildDarkTheme(),
          themeMode: _controller.settings.themeMode,
          home: HomeShell(controller: _controller),
        );
      },
    );
  }
}
