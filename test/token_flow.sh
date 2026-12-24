#!/bin/bash
# Exercise desktop launch and the actual pipe protocol without authentication.
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
printf '%s\n' 'echo "startup output"' 'export DEBGET_TOKEN=ghp_fixture' >"$tmp/.bashrc"
sed "s|/usr/bin/deb-get|$tmp/check|" linux/deborah-deb-get >"$tmp/helper"
cat >"$tmp/check" <<'CHECK'
#!/bin/sh
test "$DEBGET_TOKEN" = ghp_fixture && test "$*" = "install demo"
CHECK
chmod +x "$tmp/check" "$tmp/helper"
sed "s|/opt/deborah/libexec/deborah-deb-get|$tmp/helper|" lib/utils/deb_get_process.dart >"$tmp/deb_get_process.dart"
cat >"$tmp/check.dart" <<'DART'
import 'dart:io';
import 'deb_get_process.dart';

Future<void> main() async {
  await DebGetProcess.initialize();
  assert(DebGetProcess.hasToken);
  assert(DebGetProcess.selectToken({'GH_TOKEN':'a', 'GITHUB_TOKEN':'b'}) == 'a');
  assert(DebGetProcess.selectToken({'DEBGET_TOKEN':'bad\nvalue'}) == null);
  final process = await DebGetProcess.start((command, args, {environment}) {
    assert(command == '/usr/bin/pkexec');
    assert(args.first == '--disable-internal-agent');
    assert(!args.join(' ').contains('ghp_fixture'));
    assert(environment == null);
    return Process.start(args[1], args.skip(2).toList());
  }, 'deb-get', ['install', 'demo'], elevate:true);
  await process.stdin.close();
  assert(await process.exitCode == 0);
}
DART
env -u DEBGET_TOKEN -u GH_TOKEN -u GITHUB_TOKEN HOME="$tmp" dart --enable-asserts "$tmp/check.dart"
if "$tmp/helper" install --invalid </dev/null; then exit 1; else test "$?" = 64; fi
