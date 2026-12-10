import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/selection_manager.dart';
import '../services/duplicate_scanner_service.dart';
import 'duplicate_results_screen.dart';

class FileExplorerScreen extends StatefulWidget {
  const FileExplorerScreen({super.key});

  @override
  State<FileExplorerScreen> createState() => _FileExplorerScreenState();
}

class _FileExplorerScreenState extends State<FileExplorerScreen> {
  Directory currentDir = Directory.current;
  List<FileSystemEntity> items = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadDirectory(currentDir);
  }

  void _loadDirectory(Directory dir) {
    setState(() => isLoading = true);
    try {
      final list = dir.listSync();
      setState(() {
        currentDir = dir;
        items = list;
        isLoading = false;
      });
    } catch (e) {
      setState(() => isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Cannot open folder: $e')),
      );
    }
  }

  void _scanDuplicates() async {
    final selectionManager = Provider.of<SelectionManager>(context, listen: false);
    final allFiles = selectionManager.getAllFlattenedFiles();

    if (allFiles.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least one folder or file first!')),
      );
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(
        child: Card(
          child: Padding(
            padding: EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text('Deep Scanning across all subfolders...'),
              ],
            ),
          ),
        ),
      ),
    );

    final duplicates = await DuplicateScannerService.scanDuplicates(allFiles);
    if (mounted) {
      Navigator.pop(context); // Close dialog
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => DuplicateResultsScreen(duplicates: duplicates),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectionManager = Provider.of<SelectionManager>(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(currentDir.path, style: const TextStyle(fontSize: 14)),
        leading: currentDir.parent.path != currentDir.path
            ? IconButton(
                icon: const Icon(Icons.arrow_upward),
                onPressed: () => _loadDirectory(currentDir.parent),
              )
            : null,
        actions: [
          IconButton(
            icon: const Icon(Icons.clear_all),
            onPressed: selectionManager.clearSelection,
            tooltip: 'Clear Selection',
          ),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              itemCount: items.length,
              itemBuilder: (context, index) {
                final item = items[index];
                final isSelected = selectionManager.isSelected(item.path);
                final isDir = item is Directory;

                return ListTile(
                  leading: Icon(
                    isDir ? Icons.folder : Icons.insert_drive_file,
                    color: isDir ? Colors.amber : Colors.blueGrey,
                  ),
                  title: Text(item.path.split(Platform.pathSeparator).last),
                  subtitle: isDir ? const Text('Folder') : const Text('File'),
                  trailing: Checkbox(
                    value: isSelected,
                    onChanged: (_) => selectionManager.toggleSelection(item),
                  ),
                  onTap: () {
                    if (isDir) {
                      _loadDirectory(item as Directory);
                    } else {
                      selectionManager.toggleSelection(item);
                    }
                  },
                );
              },
            ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(16.0),
        color: Colors.teal.shade50,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Selected: ${selectionManager.selectedCount}',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            ElevatedButton.icon(
              onPressed: _scanDuplicates,
              icon: const Icon(Icons.search),
              label: const Text('Scan Duplicates'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.teal,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
