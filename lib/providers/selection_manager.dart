import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

class SelectionManager extends ChangeNotifier {
  final Map<String, FileSystemEntity> _selectedEntities = {};

  Map<String, FileSystemEntity> get selectedEntities => _selectedEntities;
  int get selectedCount => _selectedEntities.length;

  bool isSelected(String path) => _selectedEntities.containsKey(path);

  void toggleSelection(FileSystemEntity entity) {
    if (_selectedEntities.containsKey(entity.path)) {
      _selectedEntities.remove(entity.path);
    } else {
      _selectedEntities[entity.path] = entity;
    }
    notifyListeners();
  }

  void clearSelection() {
    _selectedEntities.clear();
    notifyListeners();
  }

  List<File> getAllFlattenedFiles() {
    List<File> allFiles = [];
    for (var entity in _selectedEntities.values) {
      if (entity is File) {
        allFiles.add(entity);
      } else if (entity is Directory) {
        _extractFilesRecursively(entity, allFiles);
      }
    }
    return allFiles;
  }

  void _extractFilesRecursively(Directory dir, List<File> fileList) {
    try {
      final List<FileSystemEntity> entities = dir.listSync(recursive: true, followLinks: false);
      for (var item in entities) {
        if (item is File) {
          fileList.add(item);
        }
      }
    } catch (e) {
      debugPrint("Error reading directory ${dir.path}: $e");
    }
  }
}
