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
    _groups = List.from(widget.duplicates);
  }

  @override
  Widget build(BuildContext context) {
    int totalDuplicateFiles = _groups.fold(0, (sum, g) => sum + g.files.length - 1);
    int wastedBytes = _groups.fold(0, (sum, g) => sum + (g.sizeBytes * (g.files.length - 1)));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Duplicate Scan Results'),
      ),
      body: _groups.isEmpty
          ? const Center(child: Text('🎉 No duplicate files found!'))
          : Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  color: Colors.amber.withOpacity(0.15),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      Column(
                        children: [
                          const Text('Duplicate Groups', style: TextStyle(fontSize: 12, color: Colors.grey)),
                          Text('\${_groups.length}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                        ],
                      ),
                      Column(
                        children: [
                          const Text('Redundant Files', style: TextStyle(fontSize: 12, color: Colors.grey)),
                          Text('\$totalDuplicateFiles', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.orangeAccent)),
                        ],
                      ),
                      Column(
                        children: [
                          const Text('Wasted Space', style: TextStyle(fontSize: 12, color: Colors.grey)),
                          Text(_formatSize(wastedBytes), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.redAccent)),
                        ],
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    itemCount: _groups.length,
                    itemBuilder: (context, groupIndex) {
                      final group = _groups[groupIndex];
                      return Card(
                        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        child: ExpansionTile(
                          title: Text('Group \${groupIndex + 1}: \${group.files.length} Copy Matches'),
                          subtitle: Text('SHA-256: \${group.hash.substring(0, 16)}... | Size: \${_formatSize(group.sizeBytes)}'),
                          children: group.files.map((file) {
                            return ListTile(
                              dense: true,
                              iconColor: Colors.blueAccent,
                              leading: const Icon(Icons.insert_drive_file),
                              title: Text(file.path, style: const TextStyle(fontSize: 12)),
                              trailing: IconButton(
                                icon: const Icon(Icons.delete, color: Colors.redAccent),
                                onPressed: () => _deleteFile(groupIndex, file),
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

  void _deleteFile(int groupIndex, File file) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Safe Removal'),
        content: Text('Are you sure you want to delete this file?\n\n\${file.path}'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              try {
                if (file.existsSync()) file.deleteSync();
                setState(() {
                  _groups[groupIndex].files.remove(file);
                  if (_groups[groupIndex].files.length <= 1) {
                    _groups.removeAt(groupIndex);
                  }
                });
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: \$e')));
              }
              Navigator.pop(context);
            },
            child: const Text('Delete', style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
  }

  String _formatSize(int bytes) {
    if (bytes < 1024) return '\$bytes B';
    if (bytes < 1024 * 1024) return '\${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) return '\${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    return '\${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }
}
