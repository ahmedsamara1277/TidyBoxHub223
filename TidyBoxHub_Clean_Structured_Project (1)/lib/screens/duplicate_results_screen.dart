import 'dart:io';
import 'package:flutter/material.dart';
import '../services/duplicate_scanner_service.dart';

class DuplicateResultsScreen extends StatefulWidget {
  final List<DuplicateGroup> duplicates;

  const DuplicateResultsScreen({super.key, required this.duplicates});

  @override
  State<DuplicateResultsScreen> createState() => _DuplicateResultsScreenState();
}

class _DuplicateResultsScreenState extends State<DuplicateResultsScreen> {
  late List<DuplicateGroup> _groups;

  @override
  void initState() {
    super.initState();
    _groups = widget.duplicates;
  }

  void _deleteFile(File file, DuplicateGroup group) {
    try {
      file.deleteSync();
      setState(() {
        group.files.remove(file);
        if (group.files.length < 2) {
          _groups.remove(group);
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('File safely deleted.')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to delete file: $e')),
      );
    }
  }

  int _calculateWastedSpace() {
    int wasted = 0;
    for (var group in _groups) {
      wasted += (group.files.length - 1) * group.fileSize;
    }
    return wasted;
  }

  String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(2)} KB';
    if (bytes < 1024 * 1024 * 1024) return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }

  @override
  Widget build(BuildContext context) {
    int wastedSpace = _calculateWastedSpace();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Duplicate Results'),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
      ),
      body: _groups.isEmpty
          ? const Center(
              child: Text(
                'No duplicates found! Your files are clean.',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            )
          : Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(16.0),
                  color: Colors.amber.shade100,
                  width: double.infinity,
                  child: Text(
                    'Wasted Space: ${_formatSize(wastedSpace)} across ${_groups.length} groups',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.brown),
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    itemCount: _groups.length,
                    itemBuilder: (context, index) {
                      final group = _groups[index];
                      return Card(
                        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        child: ExpansionTile(
                          title: Text('Duplicate Group #${index + 1} (${group.files.length} copies)'),
                          subtitle: Text('Size per copy: ${_formatSize(group.fileSize)}'),
                          children: group.files.map((file) {
                            return ListTile(
                              dense: true,
                              leading: const Icon(Icons.description, color: Colors.grey),
                              title: Text(file.path),
                              trailing: IconButton(
                                icon: const Icon(Icons.delete_forever, color: Colors.red),
                                onPressed: () => _deleteFile(file, group),
                              ),
                            );
                          }).toList(),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }
}
