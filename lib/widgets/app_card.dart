import 'package:deborah/models/app.dart';
import 'package:deborah/providers.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

class AppCard extends ConsumerStatefulWidget {
  const AppCard(App app, {super.key}) : _app = app;

  final App _app;

  @override
  ConsumerState<AppCard> createState() => _AppCardState();
}

class _AppCardState extends ConsumerState<AppCard> {
  @override
  Widget build(BuildContext context) {
    var installedVersion = '';
    if (widget._app.installedVersion != '') {
      installedVersion = widget._app.installedVersion;
      if (widget._app.updateAvailable) {
        installedVersion += ' (update available)';
      }
    }

    return Column(
      children: [
        MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              setState(() {
                widget._app.expanded = !widget._app.expanded;
              });
            },
            child: IntrinsicHeight(
              child: Row(
                children: [
                  SizedBox(
                    width: 48,
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Icon(
                        widget._app.expanded
                            ? Icons.arrow_drop_down
                            : Icons.arrow_right,
                      ),
                    ),
                  ),
                  const VerticalDivider(width: 8),
                  SizedBox(
                    width: 48,
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Image.asset(
                        'assets/icons/${widget._app.icon}',
                        width: 32,
                      ),
                    ),
                  ),
                  const VerticalDivider(width: 8),
                  SizedBox(
                    width: 48,
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: (installedVersion != '')
                          ? Icon(
                              Icons.check_rounded,
                              color: Theme.of(context).colorScheme.primary,
                            )
                          : Container(),
                    ),
                  ),
                  const VerticalDivider(width: 8),
                  SizedBox(
                    width: 230,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            widget._app.prettyName,
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                          if (widget._app.installedVersion != '')
                            Text(
                              installedVersion,
                              style: widget._app.updateAvailable
                                  ? Theme.of(
                                      context,
                                    ).textTheme.bodySmall!.copyWith(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.primary,
                                    )
                                  : null,
                            ),
                        ],
                      ),
                    ),
                  ),
                  const VerticalDivider(width: 8),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(
                        left: 8,
                        right: 16,
                      ),
                      child: Text(
                        widget._app.description,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (widget._app.expanded)
          IntrinsicHeight(
            child: Row(
              children: [
                const SizedBox(width: 48),
                const VerticalDivider(width: 8),
                const SizedBox(width: 48),
                const VerticalDivider(width: 8),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: _AppMeta(widget._app),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _AppMeta extends ConsumerWidget {
  const _AppMeta(App app) : _app = app;

  final App _app;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_app.info == null)
          Text('${_app.packageName}  •  ${_app.architecture}')
        else
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              headingRowHeight: 0,
              horizontalMargin: 0,
              dataTextStyle: Theme.of(context).textTheme.bodySmall,
              columns: const [
                DataColumn(label: Text('Package')),
                DataColumn(label: Text('Summary')),
              ],
              rows: (_app.info ?? '')
                  .split('\n')
                  .where((line) => line.isNotEmpty)
                  .map<DataRow>((line) {
                    final chunks = line.split('\t');
                    final package = Text(chunks[0]);
                    final value = chunks.length == 2 ? chunks[1] : '';
                    final summary = value.startsWith('http')
                        ? Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: value,
                                  style: TextStyle(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.primary,
                                  ),
                                  recognizer: TapGestureRecognizer()
                                    ..onTap = () async {
                                      await launchUrl(
                                        Uri.parse(Uri.encodeFull(value)),
                                      );
                                    },
                                ),
                              ],
                            ),
                          )
                        : (chunks[0] == 'Repository:')
                        ? SelectableText(value)
                        : Text(value);

                    return DataRow(
                      cells: [
                        DataCell(package),
                        DataCell(summary),
                      ],
                    );
                  })
                  .toList(),
            ),
          ),
        const SizedBox(height: 8),
        Wrap(
          children: [
            if (_app.info == null)
              Padding(
                padding: const EdgeInsets.only(right: 8, bottom: 8),
                child: OutlinedButton(
                  onPressed: () =>
                      ref.read(appsProvider.notifier).details(_app),
                  child: const Text('Load details (requires authentication)'),
                ),
              ),
            if (!_app.installed)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: ElevatedButton(
                  onPressed: () =>
                      ref.read(appsProvider.notifier).install(_app),
                  child: const Text(
                    'Install',
                  ),
                ),
              ),
            if (_app.installed && _app.updateAvailable)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ElevatedButton(
                    onPressed: () =>
                        ref.read(appsProvider.notifier).update(_app),
                    child: const Text(
                      'Update',
                    ),
                  ),
                ),
              ),
            if (_app.installed)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: ElevatedButton(
                  onPressed: () => ref.read(appsProvider.notifier).remove(_app),
                  child: const Text(
                    'Remove',
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
