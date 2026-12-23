// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:gg_shell_core/gg_shell_core.dart';
import 'package:test/test.dart';

import '../garden.dart';

void main() {
  group('UiNode', () {
    test('isPage says what shows something itself', () {
      expect(UiNode(Ui.page('a', label: 'A')).isPage, isTrue);
      expect(UiNode(Ui.app('a', label: 'A')).isPage, isFalse);
      expect(UiNode(Ui.app('a', label: 'A', view: 'v')).isPage, isTrue);
      expect(UiNode(Ui.region('a', label: 'A')).isPage, isFalse);
    });

    test('reads how a place lies over others', () {
      final settings = gardenTree().childByPath('/settings');
      expect(UiNode(settings).isOverlay, isTrue);
      expect(UiNode(settings).comesFromTop, isTrue);
      final dialog = Ui.dialog('a', label: 'A', fromTop: true);
      expect(UiNode(dialog).isModal, isTrue);
      expect(UiNode(dialog).comesFromTop, isTrue);
      expect(UiNode(dialog).showsBehind, isFalse);
    });

    test('reads what a place holds', () {
      final tree = gardenTree();
      final beds = UiNode(tree.childByPath('/beds'));
      expect(beds.label, 'Beds');
      expect(beds.help, isNull);
      expect(beds.hasUndo, isTrue);
      expect(beds.ownsValues, isTrue);
      expect(beds.values['water'], 30);
      expect(UiNode(tree).values, isEmpty);
      expect(beds.childrenOf(UiKind.region).map((e) => e.key), ['bed', 'area']);
      expect(UiNode(tree.childByPath('/beds/bed')).priority, 1);
      expect(beds.priority, 0);
      final basil = UiNode(tree.childByPath('/beds/bed/herbs/basil'));
      expect(basil.upwards.map((e) => e.key), [
        'basil',
        'herbs',
        'bed',
        'beds',
        'garden',
      ]);
    });

    test('isHidden follows the value a step depends on', () {
      final tree = gardenTree();
      final taps = UiNode(tree.childByPath('/plan/setup/taps'));
      expect(taps.isHidden, isFalse);
      tree.childByPath('/plan').set('./#values/source', 'rain');
      expect(taps.isHidden, isTrue);
      expect(UiNode(tree).isHidden, isFalse);
    });

    test('textNamed(name) gives the texts of a view', () {
      final page = Ui.page('a', label: 'A', texts: {'hint': 'Water it'});
      expect(UiNode(page).textNamed('hint'), 'Water it');
      expect(UiNode(page).textNamed('other'), isNull);
    });

    test('setLive(key, value) writes, replaces and removes', () {
      final node = UiNode(Ui.page('a', label: 'A'))
        ..setLive(UiLive.focus, null)
        ..setLive(UiLive.focus, '/a')
        ..setLive(UiLive.focus, '/a');
      expect(node.live, {'focus': '/a'});
      node.setLive(UiLive.focus, 5);
      expect(node.live, {'focus': 5});
      node.setLive(UiLive.focus, null);
      expect(node.live, isEmpty);
    });
  });
}
