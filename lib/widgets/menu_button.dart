import 'package:deborah/providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class MenuButton extends ConsumerWidget {
  const MenuButton({
    required this.label,
    required this.menuItem,
    super.key,
  });

  final String label;
  final SelectedMenuItemEnum menuItem;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final menuEnabled = ref.watch(menuEnabledProvider);
    final selected = ref.watch(selectedMenuItemProvider) == menuItem;

    return TextButton(
      onPressed: menuEnabled
          ? () {
              ref.read(selectedMenuItemProvider.notifier).state = menuItem;
            }
          : null,
      style: Theme.of(context).textButtonTheme.style!.copyWith(
        foregroundColor: WidgetStateProperty.resolveWith<Color?>(
          (states) => states.contains(WidgetState.hovered)
              ? Theme.of(context).colorScheme.onPrimary
              : selected && menuEnabled
              ? Theme.of(context).colorScheme.onPrimary
              : null,
        ),
        backgroundColor: WidgetStateProperty.resolveWith<Color?>(
          (states) => states.contains(WidgetState.hovered)
              ? Theme.of(context).colorScheme.primary
              : selected && menuEnabled
              ? Theme.of(context).colorScheme.primary
              : null,
        ),
      ),
      child: Text(
        label,
      ),
    );
  }
}
