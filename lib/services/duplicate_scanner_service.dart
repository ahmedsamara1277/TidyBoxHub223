import 'dart:io';
import 'package:crypto/crypto.dart';

class DuplicateGroup {
  final String hash;
  final int sizeBytes;
  final List<File> files;

  DuplicateGroup({
    required this.hash,
    required this.sizeBytes,
    required this.files,
  });
}

class DuplicateScannerService {
  Future<List<DuplicateGroup>> findDuplicates(
    List<File> fileList, {
    void Function(double progress, String status)? onProgress,
  }) async {
    final Map<int, List<File>> sizeGroups = {};
    int total = fileList.length;
    int count = 0;

    onProgress?.call(0.1, 'Step 1/3: Grouping files by size...');
    for (var file in fileList) {
      try {
        final length = file.lengthSync();
        sizeGroups.putIfAbsent(length, () => []).add(file);
      } catch (_) {}
      count++;
      onProgress?.call(0.1 + 0.2 * (count / total), 'Grouping by size...');
    }

    final List<File> potentialDuplicates = [];
    sizeGroups.forEach((size, files) {
      if (files.length > 1) {
        potentialDuplicates.addAll(files);
      }
    });

    onProgress?.call(0.3, 'Step 2/3: Computing SHA-256 hashes...');
    final Map<String, List<File>> hashGroups = {};
    count = 0;
    total = potentialDuplicates.length;

    for (var file in potentialDuplicates) {
      try {
        final hash = await _computeFileHash(file);
        hashGroups.putIfAbsent(hash, () => []).add(file);
      } catch (_) {}
      count++;
      if (total > 0) {
        onProgress?.call(0.3 + 0.6 * (count / total), 'Hashing: \${file.path}');
      }
    }

    onProgress?.call(0.9, 'Step 3/3: Finalizing report...');
    final List<DuplicateGroup> duplicates = [];
    hashGroups.forEach((hash, files) {
      if (files.length > 1) {
        final size = files.first.lengthSync();
        duplicates.add(DuplicateGroup(hash: hash, sizeBytes: size, files: files));
      }
    });

    onProgress?.call(1.0, 'Scan Complete!');
    return duplicates;
  }

  Future<String> _computeFileHash(File file) async {
    final stream = file.openRead();
    final digest = await sha256.bind(stream).first;
    return digest.toString();
  }
}
