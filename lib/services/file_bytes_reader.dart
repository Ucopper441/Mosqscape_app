import 'dart:typed_data';

import 'package:cross_file/cross_file.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:path_provider/path_provider.dart';

Future<String> createTempRecordingPath() async {
  if (kIsWeb) return '';
  final dir = await getTemporaryDirectory();
  return '${dir.path}/mosqscape-query.wav';
}

Future<Uint8List> readRecordedAudioBytes(String path) =>
    XFile(path).readAsBytes();
