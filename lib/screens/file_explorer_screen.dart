import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:path/path.dart' as p;
import '../services/selection_manager.dart';
import '../services/duplicate_scanner_service.dart';
import 'duplicate_results_screen.dart';

class FileExplorerScreen extends StatefulWidget {
  const FileExplorerScreen({super.key});

  @override
  State<FileExplorerScreen> createState() => _FileExplorerScreenState();
}

class _FileExplorerScreenState extends State<FileExplorerScreen> {
  Directory _currentDir = Directory.current;
  List<FileSystemEntity> _entities = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadDirectory(_currentDir);
  }

  void _loadDirectory(Directory dir) {
    setState(() => _isLoading = true);
    try {
      final list = dir.listSync().toList();
      list.sort((a, b) {
        if (a is Directory && b is! Directory) return -1;
        if (a is! Directory && b is Directory) return 1;
        return p.basename(a.path).toLowerCase().compareTo(p.basename(b.path).toLowerCase());
      });
      setState(() {
        _currentDir = dir;
        _entities = list;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Access error: \$e')),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectionManager = Provider.of<SelectionManager>(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(p.basename(_currentDir.path).isEmpty ? _currentDir.path : p.basename(_currentDir.path)),
        subtitle: Text(_currentDir.path, style: const TextStyle(fontSize: 11, color: Colors.grey)),
        actions: [
          if (_currentDir.parent.existsSync() && _currentDir.path != _currentDir.parent.path)
            IconButton(
              icon: const Icon(Icons.arrow_upward),
              onPressed: () => _loadDirectory(_currentDir.parent),
              tooltip: 'Parent Folder',
            ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => _loadDirectory(_currentDir),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              itemCount: _entities.length,
              itemBuilder: (context, index) {
                final entity = _entities[index];
                final isDir = entity is Directory;
                final name = p.basename(entity.path);
                final isSelected = selectionManager.isSelected(entity.path);

                return CheckboxListTile(
                  value: isSelected,
                  title: Text(name, style: TextStyle(fontWeight: isDir ? FontWeight.bold : FontWeight.normal)),
                  subtitle: Text(entity.path, style: const TextStyle(fontSize: 11)),
                  secondary: Icon(
                    isDir ? Icons.folder : Icons.insert_drive_file,
                    color: isDir ? Colors.amber : Colors.blueAccent,
                  ),
                  onChanged: (_) {
                    final item = SelectedItem(
                      path: entity.path,
                      name: name,
                      isDirectory: isDir,
                    );
                    selectionManager.toggleSelection(item);
                  },
                );
              },
            ),
      bottomNavigationBar: selectionManager.selectedCount > 0
          ? Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              color: Theme.of(context).colorScheme.surfaceVariant,
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Selected: \${selectionManager.selectedCount} item(s)',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const Text(
                          'Maintains state across folders • Prevents duplicates',
                          style: TextStyle(fontSize: 10, color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                    onPressed: () => selectionManager.clearAll(),
                    tooltip: 'Clear All',
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    onPressed: () => _startScan(context, selectionManager),
                    icon: const Icon(Icons.search),
                    label: const Text('Scan Duplicates'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Theme.of(context).colorScheme.primary,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ),
            )
          : null,
    );
  }

  void _startScan(BuildContext context, SelectionManager selectionManager) async {
    final scanner = Provider.of<DuplicateScannerService>(context, listen: false);
    final files = selectionManager.getAllFlattenedFiles(recursive: true);

    if (files.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No files found in selected targets.')),
      );
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => _ScanProgressDialog(
        files: files,
        scanner: scanner,
      ),
    );
  }
}

class _ScanProgressDialog extends StatefulWidget {
  final List<File> files;
  final DuplicateScannerService scanner;

  const _ScanProgressDialog({required this.files, required this.scanner});

  @override
  State<_ScanProgressDialog> createState() => _ScanProgressDialogState();
}

class _ScanProgressDialogState extends State<_ScanProgressDialog> {
  double _progress = 0;
  String _status = 'Starting scan...';

  @override
  void initState() {
    super.initState();
    _runScan();
  }

  void _runScan() async {
    final results = await widget.scanner.findDuplicates(
      widget.files,
      onProgress: (p, s) {
        setState(() {
          _progress = p;
          _status = s;
        });
      },
    );

    if (mounted) {
      Navigator.of(context).pop();
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => DuplicateResultsScreen(duplicates: results),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Scanning Files Across Folders...'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          LinearProgressIndicator(value: _progress),
          const SizedBox(height: 16),
          Text(_status, style: const TextStyle(fontSize: 12), textAlign: TextAlign.center),
        ],
      ),
    );
  }
}
