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
  late Tree<Json> tree;
  setUp(() => tree = gardenTree());

  UiValue at(String path) => UiValue(tree.childByPath(path));

  group('UiValue', () {
    test('finds its owner next to it or in a region', () {
      expect(at('/beds/water').owner?.key, 'beds');
      final kind = at('/beds/area/soil/kind');
      expect(kind.owner, isNull);
      expect(kind.canHaveOwner, isTrue);
      expect(kind.check('clay'), UiRefusal.nothingChosen);
      TreeNavigation(tree).open(tree.childByPath('/beds/bed/herbs/basil'));
      expect(kind.owner?.key, 'basil');
      expect(kind.value, 'sand');
      expect(kind.inheritedFrom?.key, 'herbs');
      expect(kind.isOwn, isFalse);
    });

    test('knows whether its reference leads somewhere', () {
      expect(at('/beds/water').canHaveOwner, isTrue);
      final lost = Ui.toggle('a', label: 'A', value: '#x');
      expect(UiValue(lost).canHaveOwner, isFalse);
    });

    test('says which values are taken', () {
      for (final (path, value, isOk) in <(String, Object?, bool)>[
        ('/beds/water', 45, true),
        ('/beds/water', 45.0, true),
        ('/beds/water', 46, false),
        ('/beds/water', 105, false),
        ('/beds/water', 'much', false),
        ('/beds/water', null, true),
        ('/beds/mulch', true, true),
        ('/beds/mulch', 1, false),
        ('/beds/name', 'East', true),
        ('/beds/name', 'Far too long', false),
        ('/beds/area/soil/clear', 1, false),
      ]) {
        expect(at(path).check(value) == null, isOk, reason: '$path $value');
      }
    });

    test('stores a value the way the element gives it', () {
      at('/beds/water').set(45.0);
      expect(at('/beds/water').value, isA<int>());
      at('/beds/water').reset();
      expect(at('/beds/water').value, isNull);
      expect(at('/beds/mulch').value, isFalse);
    });

    test('an input leads to what the host has connected', () {
      final app = Ui.app(
        'app',
        label: 'App',
        children: [
          Ui.page(
            'page',
            label: 'Page',
            values: {'tap': 'well'},
            elementsFrom: const ['>taps', '>nothing'],
            children: [
              Ui.choice(
                'tap',
                label: 'Tap',
                value: '#tap',
                optionsFrom: '>taps',
              ),
            ],
          ),
        ],
      )..data['inputs'] = {'taps': '>all'};
      final host = Ui.page(
        'host',
        label: 'Host',
        children: [
          app,
          Ui.data(
            'store',
            children: [
              Ui.element('well', label: 'Well'),
              Ui.element('barrel', label: 'Barrel'),
            ],
          ),
        ],
      )..data['inputs'] = {'all': 'store'};

      final tap = UiValue(host.childByPath('/app/page/tap'));
      expect(tap.options, [
        {'value': 'well', 'label': 'Well'},
        {'value': 'barrel', 'label': 'Barrel'},
      ]);
      expect(tap.check('barrel'), isNull);
      expect(elementsOf(host.childByPath('/app/page')).map((e) => e.key), [
        'tap',
        'well',
        'barrel',
      ]);
    });

    test('stores the number of an option or a decimal as it is', () {
      final page = Ui.page(
        'page',
        label: 'Page',
        values: {},
        children: [
          Ui.choice(
            'n',
            label: 'N',
            value: '#n',
            options: UiOption.range(1, 3),
          ),
          Ui.number('x', label: 'X', value: '#x', min: 0, max: 1, step: 0.5),
        ],
      );
      UiValue(page.childByPath('/n')).set(2.0);
      UiValue(page.childByPath('/x')).set(0.5);
      expect(UiNode(page).values, {'n': 2, 'x': 0.5});
      expect(UiNode(page).values['n'], isA<int>());
    });
  });
}
