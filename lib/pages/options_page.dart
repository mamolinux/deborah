import 'package:deborah/providers/show_token_warning_provider.dart';
import 'package:deborah/utils/deb_get_process.dart';
import 'package:deborah/utils/local_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class OptionsPage extends ConsumerWidget {
  const OptionsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final formKey = GlobalKey<FormBuilderState>();
    final controller = TextEditingController(
      text: LocalStorage.get(
        LocalStorage.debgetpathKey,
        '',
      ),
    );

    final hasToken = DebGetProcess.hasToken;

    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(8).copyWith(left: 0, top: 16),
            child: Text(
              'Options',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Column(
              children: [
                FormBuilder(
                  key: formKey,
                  child: Column(
                    children: [
                      const SizedBox(height: 16),
                      FormBuilderTextField(
                        autovalidateMode: AutovalidateMode.always,
                        name: 'debgetpath',
                        controller: controller,
                        decoration: InputDecoration(
                          floatingLabelBehavior: FloatingLabelBehavior.always,
                          labelText:
                              'deb-get path '
                              '(including executable name, '
                              'leave empty for default)',
                          suffixIcon: IconButton(
                            icon: const Icon(Icons.close),
                            onPressed: controller.clear,
                          ),
                        ),
                        onChanged: (value) async {
                          await LocalStorage.set(
                            LocalStorage.debgetpathKey,
                            value ?? '',
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(
            height: 8,
          ),
          const Divider(
            thickness: 1,
          ),
          Padding(
            padding: const EdgeInsets.all(8).copyWith(left: 0),
            child: Text(
              'GitHub API Rate Limits',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          if (!hasToken)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'For higher GitHub API limits, set DEBGET_TOKEN, GH_TOKEN '
                  'or GITHUB_TOKEN before launching Deborah. deb-get checks '
                  'them in that order. Deborah also checks Bash when '
                  'the desktop has no token. Tokens are never saved.',
                ),
                const SizedBox(
                  height: 8,
                ),
                const Divider(
                  thickness: 1,
                ),
                Row(
                  children: [
                    const Text(
                      'Show warning on apps page if token is not set',
                    ),
                    Switch(
                      value: ref.watch(showTokenWarningProvider),
                      onChanged: (value) async {
                        ref.read(showTokenWarningProvider.notifier).state =
                            value;
                        await LocalStorage.set(
                          LocalStorage.showTokenWarningKey,
                          value,
                        );
                      },
                    ),
                  ],
                ),
              ],
            ),
          if (hasToken)
            const Text(
              'GitHub token detected. Elevated token forwarding '
              'requires the packaged helper and system deb-get.',
            ),
        ],
      ),
    );
  }
}
