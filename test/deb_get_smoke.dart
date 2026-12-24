import 'package:deborah/utils/deb_get.dart';
import 'package:deborah/utils/deb_get_output.dart';
import 'package:flutter_test/flutter_test.dart';

// Opt in with "flutter test test/deb_get_smoke.dart" on a configured host.
void main() {
  test('read the installed deb-get catalog without elevation', () async {
    final cli = DebGet();
    final version = await cli.run(['version']);
    expect(version.single, matches(r'^\d+\.\d+\.\d+'));
    final rows = await cli.run(['csvlist']);
    final supported = (await cli.run(['list', '--raw'])).toSet();
    final apps = parseCatalog(rows, supported);
    expect(apps, isNotEmpty);
    expect(
      apps.every((app) => app.installed || supported.contains(app.packageName)),
      isTrue,
    );
    expect(apps.map((app) => app.packageName), contains('deb-get'));
  });
}
