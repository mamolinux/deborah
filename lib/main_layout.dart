import 'package:deborah/pages/applications_page.dart';
import 'package:deborah/pages/options_page.dart';
import 'package:deborah/providers.dart';
import 'package:deborah/widgets/left_menu.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class MainLayout extends ConsumerStatefulWidget {
  const MainLayout({super.key});

  @override
  ConsumerState<MainLayout> createState() => _MainLayoutState();
}

class _MainLayoutState extends ConsumerState<MainLayout> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (mounted) await ref.read(appsProvider.notifier).refresh();
    });
  }

  @override
  Widget build(BuildContext context) {
    final selectedMenuItem = ref.watch(selectedMenuItemProvider);

    return Row(
      children: [
        const LeftMenu(),
        const VerticalDivider(
          thickness: 2,
        ),
        if (selectedMenuItem == SelectedMenuItemEnum.applications)
          const ApplicationsPage(),
        if (selectedMenuItem == SelectedMenuItemEnum.updates)
          const Expanded(
            child: Center(
              child: Text('Updated'),
            ),
          ),
        if (selectedMenuItem == SelectedMenuItemEnum.options)
          const OptionsPage(),
      ],
    );
  }
}
