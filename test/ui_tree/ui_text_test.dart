// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:gg_shell_core/gg_shell_core.dart';
import 'package:test/test.dart';

void main() {
  group('pickText(value, languages)', () {
    final hello = text('Hello', de: 'Hallo');

    for (final (languages, expected) in [
      (['de', 'en'], 'Hallo'),
      (['fr', 'de'], 'Hallo'),
      (['fr'], 'Hello'),
      (<String>[], 'Hello'),
    ]) {
      test('returns $expected for $languages', () {
        expect(pickText(hello, languages), expected);
      });
    }

    test('returns names as they are and nothing for null', () {
      expect(pickText('South Terrace', ['de']), 'South Terrace');
      expect(pickText(7, ['de']), '7');
      expect(pickText(null, ['de']), '');
      expect(pickText(const {'fr': 'Salut'}, ['de']), '');
    });
  });

  group('isText(value)', () {
    for (final (value, expected) in <(Object?, bool)>[
      ({'en': 'Bed'}, true),
      ({'zh-Hant': '花圃'}, true),
      ({'en': 'Bed', 'fil': 'Kama'}, true),
      // It looks like the data of a tile
      ({'fil': 'Kama'}, false),
      ({'icon': 'leaf'}, false),
      ({'en': 1}, false),
      (<String, String>{}, false),
      ('Bed', false),
    ]) {
      test('returns $expected for $value', () {
        expect(isText(value), expected);
      });
    }
  });

  test('text(en, more) takes any language', () {
    final bed = text('Bed', fr: 'Parterre', more: {'zh-Hant': '花圃'});
    expect(pickText(bed, ['zh-Hant']), '花圃');
    expect(pickText(bed, ['es', 'fr']), 'Parterre');
  });

  group('fillText(template, valueOf)', () {
    test('replaces what is known and leaves the rest', () {
      final values = {'a': '1', 'b/c': '2'};
      expect(fillText('{a} {b/c} {d}', (name) => values[name]), '1 2 {d}');
    });
  });
}
