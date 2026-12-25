import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/progress_store.dart';
import 'core/theme.dart';
import 'screens/home_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations(const [DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: AppColors.bgBottomRight,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );

  final progressStore = ProgressStore();
  runApp(ArrowOutApp(progressStore: progressStore));
}

class ArrowOutApp extends StatefulWidget {
  final ProgressStore progressStore;

  const ArrowOutApp({super.key, required this.progressStore});

  @override
  State<ArrowOutApp> createState() => _ArrowOutAppState();
}

class _ArrowOutAppState extends State<ArrowOutApp> {
  @override
  void initState() {
    super.initState();
    // Load saved progress after first frame is scheduled so runApp is instant.
    widget.progressStore.load();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Arrow Out',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      themeMode: ThemeMode.light,
      home: HomeScreen(progressStore: widget.progressStore),
    );
  }
}
