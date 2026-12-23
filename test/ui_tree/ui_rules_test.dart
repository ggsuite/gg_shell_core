// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:gg_shell_core/gg_shell_core.dart';
import 'package:test/test.dart';

void main() {
  group('UiRules.rentsOf(place, facts)', () {
    test('depends on the kind and the facts', () {
      final rules = UiRules();
      final page = Ui.page('a', label: 'A');
      expect(rules.rentsOf(page, {}), {'title': '{self}'});
      expect(rules.rentsOf(page, {UiFact.hasAbove})['navLeft'], {
        'action': 'nav.up',
      });
    });

    test('takes other rules', () {
      final rules = UiRules(
        rules: {
          'title': [
            {
              'selector': {'./#kind': 'page'},
              'value': 'Mine',
            },
          ],
        },
      );
      expect(rules.rentsOf(Ui.page('a', label: 'A'), {}), {'title': 'Mine'});
    });
  });
}
