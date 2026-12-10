import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/selection_manager.dart';
import 'screens/file_explorer_screen.dart';

void main() {
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => SelectionManager()),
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
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: const FileExplorerScreen(),
    );
  }
}
