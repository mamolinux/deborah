import 'package:deborah/providers.dart';
import 'package:deborah/utils/deb_get.dart';
import 'package:deborah/utils/deb_get_output.dart';
import 'package:deborah/widgets/app_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeCli extends DebGet {
  String version = '1.0';
  bool fail = false;
  final commands = <String>[];

  @override
  Future<List<String>> run(
    List<String> arguments, {
    bool elevate = false,
    void Function(String)? onProgress,
  }) async {
    final command = arguments.join(' ');
    commands.add(command);
    if (elevate && fail) throw const DebGetFailure('Authentication cancelled');
    switch (command) {
      case 'csvlist':
        return ['"demo","Demo","$version","amd64","gitlab","Example, Inc."'];
      case 'list --raw':
        return ['demo'];
      case 'update --quiet':
        expect(elevate, isTrue);
        return [
          '[+] demo (1.0) has an update pending. 2.0 is available.',
          '[+] other (1.0) has an update pending. 3.0 is available.',
        ];
      case 'install demo':
        expect(elevate, isTrue);
        version = '2.0';
        return [];
      case 'remove demo':
        expect(elevate, isTrue);
        version = '';
        return [];
      default:
        throw StateError(command);
    }
  }
}

void main() {
  test('supported packages and installed exceptions retain CSV metadata', () {
    final apps = parseCatalog(
      [
        'warning',
        '"broken"',
        '"demo","Demo","","amd64","website","Example, Inc."',
        '"hidden","Hidden","","arm64","github","Unsupported"',
        '"old","Old","1:2-3","amd64","apt","Old version"',
      ],
      {'demo'},
    );
    expect(apps.map((a) => a.packageName), ['demo', 'old']);
    expect(apps.first.description, 'Example, Inc.');
    expect(apps.first.installed, isFalse);
    expect(apps.last.installed, isTrue);
  });

  test('details preserve duplicate repository fields and URL punctuation', () {
    expect(
      parseDetails([
        '[+] Checking',
        'Demo',
        '  Repository:\t01-main',
        '  Repository: https://example.org:8080',
        '  Summary:\tDemo',
      ]),
      'Repository:\t01-main\nRepository:\thttps://example.org:8080',
    );
  });

  test(
    'updates survive cancellation and successful changes reload versions',
    () async {
      final cli = FakeCli();
      final container = ProviderContainer(
        overrides: [
          debGetProvider.overrideWithValue(cli),
        ],
      );
      addTearDown(container.dispose);
      final notifier = container.read(appsProvider.notifier);
      await notifier.refresh();
      await notifier.checkUpdates();
      final app = container.read(appsProvider).single;
      expect(app.updateAvailable, isTrue);
      cli.fail = true;
      await notifier.update(app);
      expect(container.read(menuEnabledProvider), isTrue);
      expect(container.read(statusLineProvider), 'Authentication cancelled');
      expect(container.read(appsProvider).single.updateAvailable, isTrue);
      cli.fail = false;
      await notifier.update(app);
      final updated = container.read(appsProvider).single;
      expect(updated.updateAvailable, isFalse);
      expect(updated.installedVersion, '2.0');
      await notifier.remove(updated);
      expect(container.read(appsProvider).single.installed, isFalse);
      await notifier.install(container.read(appsProvider).single);
      expect(container.read(appsProvider).single.installed, isTrue);
    },
  );

  testWidgets('expanding an installed package requires no privileged call', (
    tester,
  ) async {
    final cli = FakeCli();
    final app = parseCatalog(await cli.run(['csvlist']), {'demo'}).single;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [debGetProvider.overrideWithValue(cli)],
        child: MaterialApp(home: Scaffold(body: AppCard(app))),
      ),
    );
    await tester.tap(find.text('Demo'));
    await tester.pumpAndSettle();
    expect(find.text('Remove'), findsOneWidget);
    expect(find.text('Install'), findsNothing);
    expect(cli.commands, ['csvlist']);
  });
}
