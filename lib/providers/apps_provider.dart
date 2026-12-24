import 'dart:io';

import 'package:deborah/models/app.dart';
import 'package:deborah/providers/debget_status_provider.dart';
import 'package:deborah/providers/debget_version_provider.dart';
import 'package:deborah/providers/menu_enabled_provider.dart';
import 'package:deborah/providers/status_line_provider.dart';
import 'package:deborah/utils/deb_get.dart';
import 'package:deborah/utils/deb_get_output.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AppsNotifier extends StateNotifier<List<App>> {
  AppsNotifier(this.ref) : super([]);

  final Ref ref;
  DebGet get _cli => ref.read(debGetProvider);

  Future<void> _perform(String label, Future<String> Function() task) async {
    if (!ref.read(menuEnabledProvider)) return;
    final menu = ref.read(menuEnabledProvider.notifier);
    final status = ref.read(statusLineProvider.notifier);
    menu.state = false;
    status.state = label;
    try {
      status.state = await task();
    } on ProcessException catch (e) {
      if (e.executable != 'pkexec') {
        ref.read(debgetStatusProvider.notifier).state = false;
      }
      status.state = 'Cannot start ${e.executable} — ${e.message}';
    } on DebGetFailure catch (e) {
      status.state = e.message;
    } on FormatException catch (e) {
      status.state = e.message;
    } finally {
      menu.state = true;
    }
  }

  Future<List<String>> _admin(List<String> args) => _cli.run(
    args,
    elevate: true,
    onProgress: (line) {
      ref.read(statusLineProvider.notifier).state = line;
    },
  );

  Future<void> _load({Set<String>? pending}) async {
    final rows = await _cli.run(['csvlist']);
    ref.read(debgetStatusProvider.notifier).state = true;
    final supported = await _cli.run(['list', '--raw']);
    final previous = {for (final app in state) app.packageName: app};
    final apps = parseCatalog(rows, supported.toSet());
    for (final app in apps) {
      final old = previous[app.packageName];
      app.expanded = old?.expanded ?? false;
      app.updateAvailable =
          app.installed &&
          (pending?.contains(app.packageName) ??
              (old?.updateAvailable == true &&
                  old?.installedVersion == app.installedVersion));
    }
    state = apps;
  }

  Future<void> refresh() => _perform('Loading packages…', () async {
    ref.invalidate(debgetVersionProvider);
    await _load();
    return 'Ready';
  });

  Future<void> details(App app) =>
      _perform('Loading ${app.prettyName}…', () async {
        final info = parseDetails(await _admin(['show', app.packageName]));
        state = [
          for (final item in state)
            if (item == app) item.copyWith(info: info) else item,
        ];
        return 'Ready';
      });

  Future<void> install(App app) => _change(app, 'install', 'Installed');
  Future<void> update(App app) => _change(app, 'install', 'Updated');
  Future<void> remove(App app) => _change(app, 'remove', 'Removed');

  Future<void> _change(App app, String command, String result) =>
      _perform('deb-get $command ${app.packageName}', () async {
        await _admin([command, app.packageName]);
        await _load();
        final version =
            state
                .where((item) => item.packageName == app.packageName)
                .firstOrNull
                ?.installedVersion ??
            '';
        if (version.isNotEmpty != (command == 'install') ||
            version == app.installedVersion) {
          return 'Could not verify $command for ${app.prettyName}';
        }
        return '$result ${app.prettyName}';
      });

  Future<void> checkUpdates() => _perform('Checking for updates…', () async {
    final lines = await _admin(['update', '--quiet']);
    await _load(pending: pendingUpdates(lines));
    final count = state.where((app) => app.updateAvailable).length;
    return 'deb-get reported $count pending update${count == 1 ? '' : 's'}';
  });
}

final appsProvider = StateNotifierProvider<AppsNotifier, List<App>>(
  AppsNotifier.new,
);
