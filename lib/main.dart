import 'package:material_ui/material_ui.dart';

import 'data/fitai_repository.dart';
import 'providers/fitai_provider.dart';
import 'screens/main_shell_screen.dart';
import 'theme/fitai_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(FitAiApp());
}

/// Root FitAI application widget ("Your Intelligent Fitness Companion.").
class FitAiApp extends StatefulWidget {
  FitAiApp({
    super.key,
    FitAiRepository? repository,
    DateTime Function()? nowProvider,
  }) : _repository = repository,
       _nowProvider = nowProvider;

  final FitAiRepository? _repository;
  final DateTime Function()? _nowProvider;

  @override
  State<FitAiApp> createState() => _FitAiAppState();
}

class _FitAiAppState extends State<FitAiApp> {
  late final FitAiProvider _provider;

  @override
  void initState() {
    super.initState();
    _provider = FitAiProvider(
      repository: widget._repository ?? FitAiRepository(),
      nowProvider: widget._nowProvider,
    )..load();
  }

  @override
  void dispose() {
    _provider.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FitAiScope(
      provider: _provider,
      child: MaterialApp(
        title: FitAiTheme.brandName,
        debugShowCheckedModeBanner: false,
        theme: FitAiTheme.darkTheme,
        home: const MainShellScreen(),
      ),
    );
  }
}
