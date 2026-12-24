import 'package:deborah/utils/deb_get.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final debgetVersionProvider = FutureProvider<String>((ref) async {
  final lines = await ref.watch(debGetProvider).run(['version']);
  return lines.firstWhere((line) => !line.startsWith('['));
});
