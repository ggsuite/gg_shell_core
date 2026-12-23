// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:gg_shell_core/gg_shell_core.dart';
import 'package:test/test.dart';

void main() {
  group('ShellTexts', () {
    test('ship three languages completely', () {
      expect(const ShellTexts().missing(['en', 'de', 'fr']), isEmpty);
    });

    test('take languages and words of the host', () {
      const texts = ShellTexts({
        'es': {ShellText.search: 'Buscar'},
        'en': {ShellText.search: 'Find'},
      });
      final search = texts[ShellText.search];
      expect(pickText(search, ['es']), 'Buscar');
      expect(pickText(search, ['en']), 'Find');
      expect(pickText(search, ['de']), 'Suchen');

      // What is missing is shown in the next language of the user
      expect(pickText(texts[ShellText.yes], ['es', 'de']), 'Ja');
      expect(texts.missing(['es']), contains('es: yes'));
      expect(texts.missing(['es']), isNot(contains('es: search')));
    });

    test('filled(id, values) fills all languages', () {
      final text = const ShellTexts().filled(ShellText.noSuchAction, {
        'id': 'fly',
      });
      expect(text.keys, containsAll(['en', 'de', 'fr']));
      expect(text.values, everyElement(contains('fly')));
    });
  });
}
