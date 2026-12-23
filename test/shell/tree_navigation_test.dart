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
  late TreeNavigation navigation;

  setUp(() {
    tree = gardenTree();
    navigation = TreeNavigation(tree);
  });

  List<String> places() => [for (final e in navigation.places) e.node.path];
  void open(String path) => navigation.open(tree.childByPath(path));

  group('TreeNavigation', () {
    test('starts at the root', () {
      expect('${navigation.uri}', '/');
      expect(places(), ['/']);
      expect(navigation.positions, {'main': '/'});
    });

    test('open(node) shows the regions of a place as well', () {
      open('/beds');
      expect('${navigation.uri}', '/beds?bed=herbs&area=overview');
      expect(places(), [
        // The region with the higher priority comes first
        '/beds/bed/herbs',
        '/beds/bed',
        '/beds/area/overview',
        '/beds/area',
        '/beds',
        '/',
      ]);
      expect(navigation.positions, {
        'main': '/beds',
        'bed': '/beds/bed/herbs',
        'area': '/beds/area/overview',
      });
    });

    test('open(node) goes to the place an element is on', () {
      open('/beds/area/soil/kind');
      expect(navigation.positions['area'], '/beds/area/soil');
    });

    test('open(node) starts at the root when nothing above is a place', () {
      final data = Ui.data('data', children: [Ui.element('x', label: 'X')]);
      final navigation = TreeNavigation(data)..open(data.childByPath('/x'));
      expect(navigation.positions, {'main': '/'});
    });

    test('open(node) goes to the first step of a workflow', () {
      open('/plan/setup');
      expect('${navigation.uri}', '/plan/setup/source');
    });

    test('open(node) closes the overlay above, close(node) does as well', () {
      open('/settings/language');
      expect('${navigation.uri}', '/?settings=language');
      expect(places().first, '/settings/language');
      open('/beds');
      expect(navigation.positions, isNot(contains('settings')));

      open('/settings/menu');
      navigation.close(tree.childByPath('/settings/menu'));
      expect(navigation.positions, isNot(contains('settings')));
      navigation.close(tree);
      expect(navigation.positions['main'], '/beds');
    });

    test('openUri(uri) opens all regions, or none', () {
      final uri = Uri.parse('/beds?bed=herbs/basil&area=soil&settings=menu');
      expect(navigation.openUri(uri), isTrue);
      expect(navigation.positions, {
        'main': '/beds',
        'bed': '/beds/bed/herbs/basil',
        'area': '/beds/area/soil',
        'settings': '/settings/menu',
      });

      for (final wrong in [
        '/nope',
        '/beds?area=nope',
        '/beds?nope=x',
        '/beds/water',
      ]) {
        expect(navigation.openUri(Uri.parse(wrong)), isFalse);
      }
      expect(navigation.positions['bed'], '/beds/bed/herbs/basil');
    });

    test('refresh() leaves a step that is skipped now', () {
      open('/plan/setup/taps/addTap');
      expect('${navigation.uri}', '/plan/setup/taps/addTap/cans');
      tree.childByPath('/plan').set('./#values/source', 'can');
      navigation.refresh();
      expect('${navigation.uri}', '/plan/setup/source');
    });

    test('stays where it is when a place has no page', () {
      final empty = Ui.app('empty', label: 'Empty');
      expect(TreeNavigation(empty).positions, {'main': '/'});
    });
  });
}
