import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:deborah/utils/local_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final debGetProvider = Provider<DebGet>((ref) => DebGet());

class DebGet {
  static final _ansi = RegExp(r'\x1b\[[0-9;?]*[A-Za-z]');

  Future<List<String>> run(
    List<String> arguments, {
    bool elevate = false,
    void Function(String)? onProgress,
  }) {
    final result = Completer<List<String>>();
    var debget = LocalStorage.get(LocalStorage.debgetpathKey, 'deb-get');
    if (debget.isEmpty) {
      debget = 'deb-get';
    }
    Process.start(
      elevate ? 'pkexec' : debget,
      [if (elevate) debget, ...arguments],
    ).then((process) {
      result.complete(_collect(process, elevate: elevate, onProgress: onProgress));
    }, onError: result.completeError);
    return result.future;
  }

  Future<List<String>> _collect(
    Process process, {
    required bool elevate,
    void Function(String)? onProgress,
  }) async {
    await process.stdin.close();
    final output = <String>[];
    String? diagnostic;
    String? error;
    Future<void> drain(Stream<List<int>> stream, {required bool stderr}) =>
        stream
            .transform(const Utf8Decoder(allowMalformed: true))
            .transform(const LineSplitter())
            .forEach((raw) {
              final line = raw.replaceAll(_ansi, '').trim();
              if (line.isEmpty) return;
              if (stderr) {
                diagnostic ??= line;
              } else {
                output.add(line);
              }
              if (line.startsWith('[!] ERROR!') || line.startsWith('E: ')) {
                error ??= line;
              }
              onProgress?.call(line);
            });

    await Future.wait([
      drain(process.stdout, stderr: false),
      drain(process.stderr, stderr: true),
    ]);
    final code = await process.exitCode;
    if (code != 0 || error != null) {
      final message = elevate && code == 126
          ? 'Authentication cancelled'
          : error ?? diagnostic ?? 'deb-get exited with code $code';
      throw DebGetFailure(message);
    }
    return output;
  }
}

class DebGetFailure implements Exception {
  const DebGetFailure(this.message);
  final String message;
}
