// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:gg_shell_core/gg_shell_core.dart';
import 'package:test/test.dart';

import '../garden.dart';

void main() {
  test('ActionContext says where an action was offered', () {
    final shell = gardenShell();
    final context = ActionContext(shell: shell, place: shell.tree);
    expect(context.shell, same(shell));
    expect(context.place, same(shell.tree));
  });

  test('an action that asks first is destructive', () {
    ShellAction action(String? question) => ShellAction(
      icon: 'trash',
      label: 'Remove',
      confirmation: question,
      run: (_) {},
    );
    expect(action(null).isDestructive, isFalse);
    expect(action('Sure?').isDestructive, isTrue);
  });
}
