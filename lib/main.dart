import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'services/selection_manager.dart';
import 'services/duplicate_scanner_service.dart';
import 'views/file_explorer_screen.dart';

void main() {
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => SelectionManager()),
        Provider(create: (_) => DuplicateScannerService()),
      ],
      child: const TidyBoxHubApp(),
    ),
  );
}

class TidyBoxHubApp extends StatelessWidget {
  const TidyBoxHubApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TidyBoxHub',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1E88E5),
          brightness: Brightness.dark,
        ),
      ),
      home: const FileExplorerScreen(),
    );
  }
}
