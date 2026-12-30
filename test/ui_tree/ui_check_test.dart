// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:gg_json/gg_json.dart';
import 'package:gg_shell_core/gg_shell_core.dart';
import 'package:gg_tree/gg_tree.dart';
import 'package:test/test.dart';

import '../garden.dart';

void main() {
  group('UiCheck', () {
    test('finds nothing wrong in a garden', () {
      final check = UiCheck(
        gardenTree(),
        actions: gardenActions().keys.toSet(),
      );
      expect(check.errors, isEmpty);
    });

    test('knows the kinds of controls it is told', () {
      final tree = Ui.page(
        'page',
        label: 'Page',
        values: {'color': 'red'},
        children: [
          Ui.control('color', kind: 'color', label: 'Color', value: '#color'),
        ],
      );
      expect(UiCheck(tree).errors, ['/color: the control "color" is unknown']);
      expect(UiCheck(tree, checks: {'color': (_, _) => true}).errors, isEmpty);
    });

    test('finds texts without English, but accepts names', () {
      final tree = Ui.page(
        'page',
        label: const {'de': 'Seite'},
        children: [Ui.item('plan', label: 'South Terrace')],
      );
      expect(UiCheck(tree).errors, ['/#label: has no English text']);
    });

    test('lists missing translations without calling them errors', () {
      final tree = Ui.page('page', label: text('Page', de: 'Seite'));
      final check = UiCheck(tree, languages: const ['en', 'de', 'fr']);
      expect(check.errors, isEmpty);
      expect(check.missingTranslations, ['/#label: fr']);
    });

    test('finds an unknown action of a subtitle', () {
      final tree = Ui.page(
        'page',
        label: 'Page',
        rents: rent(subtitle: {'progress': true, 'action': 'fly'}),
      );
      expect(UiCheck(tree).errors, ['/: there is no action "fly"']);
    });

    test('finds unknown actions in the groups of a menu', () {
      final tree = Ui.page(
        'page',
        label: 'Page',
        rents: {
          ...rent(
            menu: [
              ['dig', 'sow'],
              ['burn'],
            ],
            menuGlobal: [
              ['fly'],
            ],
          ),
          // A place may empty a slot
          UiSlot.toolbar: false,
        },
      );
      expect(UiCheck(tree, actions: {'dig', 'burn'}).errors, [
        '/: there is no action "sow"',
        '/: there is no action "fly"',
      ]);
    });

    test('finds unknown actions and values nobody owns', () {
      final tree = Ui.page(
        'page',
        label: 'Page',
        rents: rent(navLeft: 'unknown'),
        children: [Ui.toggle('toggle', label: 'Toggle', value: '@nowhere#x')],
      );
      expect(UiCheck(tree).errors, [
        '/: there is no action "unknown"',
        '/toggle: nobody owns the value "@nowhere#x"',
      ]);
    });

    test('finds nodes without kind or label', () {
      final tree = Tree<Json>(key: 'root', data: {});
      expect(UiCheck(tree).errors, [
        '/: the kind "null" is unknown',
        '/: has no label',
      ]);
    });

    test('finds regions that would share a query parameter', () {
      Tree<Json> withRegion(String key) => Ui.page(
        key,
        label: key,
        children: [Ui.region('area', label: 'Area')],
      );

      // Never open at the same time
      final apart = Ui.page(
        'root',
        label: 'Root',
        children: [withRegion('a'), withRegion('b')],
      );
      expect(UiCheck(apart).errors, isEmpty);

      final together = Ui.page(
        'root',
        label: 'Root',
        children: [
          Ui.region('area', label: 'Area'),
          withRegion('a'),
        ],
      );
      expect(UiCheck(together).errors, [
        '/area and /a/area have the same name',
      ]);
    });
  });
}
