import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

class DuplicateGroup {
  final String hash;
  final int fileSize;
  final List<File> files;

  DuplicateGroup({required this.hash, required this.fileSize, required this.files});
}

class DuplicateScannerService {
  static Future<List<DuplicateGroup>> scanDuplicates(List<File> files) async {
    Map<int, List<File>> sizeGroups = {};
    for (var file in files) {
      try {
        int length = await file.length();
        if (length > 0) {
          sizeGroups.putIfAbsent(length, () => []).add(file);
        }
      } catch (e) {
        debugPrint("Skipping unreadable file: ${file.path}");
      }
    }

    List<File> candidateFiles = [];
    sizeGroups.forEach((size, group) {
      if (group.length > 1) {
        candidateFiles.addAll(group);
      }
    });

    Map<String, List<File>> hashGroups = {};
    for (var file in candidateFiles) {
      try {
        String fileHash = await _calculateSHA256(file);
        hashGroups.putIfAbsent(fileHash, () => []).add(file);
      } catch (e) {
        debugPrint("Error hashing file: ${file.path}");
      }
    }

    List<DuplicateGroup> result = [];
    for (var entry in hashGroups.entries) {
      if (entry.value.length > 1) {
        int size = await entry.value.first.length();
        result.add(DuplicateGroup(hash: entry.key, fileSize: size, files: entry.value));
      }
    }

    return result;
  }

  static Future<String> _calculateSHA256(File file) async {
    var stream = file.openRead();
    var digest = await sha256.bind(stream).first;
    return digest.toString();
  }
}
