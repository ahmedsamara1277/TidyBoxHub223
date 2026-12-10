import 'dart:collection';
import 'dart:io';
import 'package:flutter/foundation.dart';

class SelectedItem {
  final String path;
  final String name;
  final bool isDirectory;
  final int sizeBytes;

  SelectedItem({
    required this.path,
    required this.name,
    required this.isDirectory,
    this.sizeBytes = 0,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SelectedItem &&
          runtimeType == other.runtimeType &&
          path == other.path;

  @override
  int get hashCode => path.hashCode;
}

class SelectionManager extends ChangeNotifier {
  final Map<String, SelectedItem> _selectedMap = LinkedHashMap<String, SelectedItem>();

  List<SelectedItem> get selectedItems => _selectedMap.values.toList();
  int get selectedCount => _selectedMap.length;

  bool isSelected(String path) => _selectedMap.containsKey(path);

  bool toggleSelection(SelectedItem item) {
    bool added = false;
    if (_selectedMap.containsKey(item.path)) {
      _selectedMap.remove(item.path);
    } else {
      _selectedMap[item.path] = item;
      added = true;
    }
    notifyListeners();
    return added;
  }

  void removeItem(String path) {
    if (_selectedMap.remove(path) != null) {
      notifyListeners();
    }
  }

  void clearAll() {
    _selectedMap.clear();
    notifyListeners();
  }

  List<File> getAllFlattenedFiles({bool recursive = true}) {
    List<File> files = [];
    for (var item in _selectedMap.values) {
      if (item.isDirectory) {
        final dir = Directory(item.path);
        if (dir.existsSync()) {
          final entities = dir.listSync(recursive: recursive, followLinks: false);
          for (var entity in entities) {
            if (entity is File) {
              files.add(entity);
            }
          }
        }
      } else {
        final file = File(item.path);
        if (file.existsSync()) {
          files.add(file);
        }
      }
    }
    return files;
  }
}
