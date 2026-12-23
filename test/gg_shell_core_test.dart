// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:gg_shell_core/gg_shell_core.dart';
import 'package:test/test.dart' show expect, group, test;

void main() {
  group('GgShellCore', () {
    test('greets with the greeting', () {
      expect(const GgShellCore(greeting: 'Hi').greet('Ada'), 'Hi, Ada!');
    });

    test('example() greets with Hello', () {
      expect(GgShellCore.example().greet('Ada'), 'Hello, Ada!');
      expect(GgShellCore.example(greeting: 'Hey').greeting, 'Hey');
    });
  });
}
