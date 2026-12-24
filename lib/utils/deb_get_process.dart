import 'dart:convert';
import 'dart:io';

class DebGetProcess {
  static const helper = '/opt/deborah/libexec/deborah-deb-get';
  static String? _token;
  static String? get token => _token;
  static bool get hasToken => _token != null;

  static String? selectToken(Map<String, String> env) {
    for (final key in ['DEBGET_TOKEN', 'GH_TOKEN', 'GITHUB_TOKEN']) {
      final value = env[key] ?? '';
      if (RegExp(r'^[A-Za-z0-9_]{1,512}$').hasMatch(value)) return value;
    }
    return null;
  }

  static Future<void> initialize() async {
    _token = selectToken(Platform.environment);
    if (_token != null || !Platform.isLinux) return;
    // Desktop sessions often skip .bashrc. Only run it as the desktop user.
    try {
      final shell = await Process.run(
        '/usr/bin/timeout',
        [
          '--kill-after=1',
          '4',
          '/bin/bash',
          '-ic',
          r'set +x; printf "\0"; exec /usr/bin/printenv DEBGET_TOKEN GH_TOKEN GITHUB_TOKEN',
        ],
        environment: {'HISTFILE': '/dev/null'},
        stdoutEncoding: const Utf8Codec(allowMalformed: true),
        stderrEncoding: null,
      );
      // printenv exits 1 when any requested name is absent.
      if (shell.exitCode != 0 && shell.exitCode != 1) return;
      final text = shell.stdout as String;
      final marker = text.lastIndexOf('\x00');
      if (marker < 0) return;
      for (final line in const LineSplitter().convert(
        text.substring(marker + 1),
      )) {
        _token = selectToken({'DEBGET_TOKEN': line});
        if (_token != null) break;
      }
    } on IOException {
      return;
    }
  }

  static Future<Process> start(
    Future<Process> Function(
      String,
      List<String>, {
      Map<String, String>? environment,
    })
    spawn,
    String executable,
    List<String> arguments, {
    required bool elevate,
  }) async {
    final token = _token;
    final system = executable == 'deb-get' || executable == '/usr/bin/deb-get';
    if (!elevate) {
      return spawn(
        system ? '/usr/bin/deb-get' : executable,
        arguments,
        environment: {
          if (system && token != null) 'DEBGET_TOKEN': token,
        },
      );
    }
    if (token == null || !system || !File(helper).existsSync()) {
      return spawn('/usr/bin/pkexec', [executable, ...arguments]);
    }
    // Disable pkexec's terminal fallback so only the helper reads the pipe.
    final process = await spawn('/usr/bin/pkexec', [
      '--disable-internal-agent',
      helper,
      ...arguments,
    ]);
    process.stdin.writeln(token);
    await process.stdin.flush();
    return process;
  }
}
