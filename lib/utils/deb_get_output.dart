import 'package:csv/csv.dart';
import 'package:deborah/models/app.dart';

List<App> parseCatalog(List<String> lines, Set<String> supported) {
  final apps = <String, App>{};
  const converter = CsvToListConverter(shouldParseNumbers: false);
  for (final line in lines) {
    if (!line.startsWith('"')) continue;
    final rows = converter.convert<String>(line);
    if (rows.isEmpty || rows.first.length != 6) continue;
    final [name, title, version, arches, method, summary] = rows.first
        .map((field) => field.trim())
        .toList();
    if (name.isEmpty || (!supported.contains(name) && version.isEmpty)) {
      continue;
    }
    apps.putIfAbsent(
      name,
      () => App(
        packageName: name,
        prettyName: title,
        description: summary,
        icon: switch (method) {
          'apt' => 'debian.png',
          'github' => 'github.png',
          'ppa' => 'launchpad.png',
          _ => 'direct.png',
        },
        installedVersion: version,
        architecture: arches,
      ),
    );
  }
  if (apps.isEmpty) throw const FormatException('No usable packages returned');
  return apps.values.toList()..sort(
    (a, b) => a.prettyName.toLowerCase().compareTo(b.prettyName.toLowerCase()),
  );
}

final _pending = RegExp(r'(?:^|\s)(\S+) \([^)]+\) has an update pending\b');

Set<String> pendingUpdates(List<String> lines) => {
  for (final line in lines)
    if (_pending.firstMatch(line) case final match?) match[1]!,
};

String parseDetails(List<String> lines) {
  final fields = <String>[];
  for (final line in lines) {
    final match = RegExp(r'^([\w ]+:)\s*(.*)$').firstMatch(line.trim());
    if (match != null && match[1] != 'Summary:') {
      fields.add('${match[1]}\t${match[2]}');
    }
  }
  if (fields.isEmpty) {
    throw const FormatException('No package details returned');
  }
  return fields.join('\n');
}
