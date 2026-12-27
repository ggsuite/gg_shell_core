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
import '../greenhouse.dart';

void main() {
  final tree = gardenTree();
  final UiPosition position = TreeNavigation(tree);
  Tree<Json> at(String path) => tree.childByPath(path);

  group('above(node)', () {
    for (final (from, to) in [
      ('/beds', '/'),
      ('/beds/bed/herbs/basil', '/beds/bed/herbs'),
      // The first page of a region is the start of it
      ('/beds/area/soil', '/beds/area/overview'),
      ('/plan/setup/days', '/plan'),
    ]) {
      test('leads from $from to $to', () {
        expect(position.above(at(from)), same(at(to)));
      });
    }

    test('leads nowhere from a start', () {
      expect(position.above(tree), isNull);
      expect(position.above(at('/beds/area/overview')), isNull);
    });
  });

  test('positions names the page of every open region', () {
    position.open(at('/beds/bed/roses'));
    expect(position.positions, {
      'main': '/beds',
      'bed': '/beds/bed/roses',
      'area': '/beds/area/overview',
    });
  });

  group('places', () {
    Set<UiFact> factsAt(String path) {
      position.open(at(path));
      return position.places.firstWhere((e) => e.node == at(path)).facts;
    }

    test('know what the rules ask for', () {
      expect(factsAt('/beds'), {UiFact.hasAbove});
      expect(factsAt('/settings/menu'), {UiFact.isOverlayStart});
      expect(factsAt('/settings/language'), {UiFact.hasAbove});

      final setup = at('/plan/setup');
      Set<UiFact> facts() =>
          position.places.firstWhere((e) => e.node == setup).facts;
      position.open(at('/plan/setup/source'));
      expect(facts(), {UiFact.isAtFirst, UiFact.hasSteps});
      position.open(at('/plan/setup/days'));
      expect(facts(), {UiFact.isAtLast, UiFact.hasSteps});
    });

    test('of an overlay come first, those of regions in it, too', () {
      final tree = Ui.page(
        'root',
        label: 'Root',
        children: [
          Ui.region(
            'outer',
            label: 'Outer',
            isOverlay: true,
            children: [
              Ui.page(
                'page',
                label: 'Page',
                children: [
                  Ui.region(
                    'inner',
                    label: 'Inner',
                    isOverlay: true,
                    children: [Ui.page('top', label: 'Top')],
                  ),
                ],
              ),
            ],
          ),
        ],
      );
      final position = TreeNavigation(tree)
        ..open(tree.childByPath('/outer/page/inner/top'));
      expect(
        position.places.join(' '),
        [
          '/outer/page/inner/top',
          '/outer/page/inner',
          '/outer/page',
          '/outer',
          '/',
        ].join(' '),
      );
    });

    test('keep regions of equal priority in the order of the tree', () {
      Tree<Json> region(String key) => Ui.region(
        key,
        label: key,
        children: [Ui.page('p', label: 'P')],
      );
      final tree = Ui.page(
        'root',
        label: 'Root',
        children: [region('a'), region('b')],
      );
      expect(
        [for (final e in TreeNavigation(tree).places) e.node.path],
        ['/a/p', '/a', '/b/p', '/b', '/'],
      );
    });
  });

  test('a sheet comes before what it covers, not before what has priority', () {
    final shell = greenhouseShell()..navigate('/beds/area/tools');
    expect(
      [for (final e in shell.navigation.places) e.node.path],
      [
        '/beds/plants/rose',
        '/beds/plants',
        '/beds/area/tools/box',
        '/beds/area/tools',
        '/beds/area/overview',
        '/beds/area',
        '/beds',
        '/',
      ],
    );
  });

  test('coveringRegions(place, before) names what has to be closed', () {
    final tree = greenhouseTree();
    final position = TreeNavigation(tree)
      ..open(tree.childByPath('/beds/area/tools'));
    final tools = tree.childByPath('/beds/area/tools');
    Iterable<String> covering(String path) =>
        position.coveringRegions(tree.childByPath(path)).map((e) => e.path);
    expect(covering('/beds/area/soil'), ['/beds/area/tools']);
    expect(covering('/beds/plants/rose'), isEmpty);
    expect(position.coveringRegions(null, before: [tools]), isEmpty);
    position.open(tree.childByPath('/plan'));
    expect(position.coveringRegions(null, before: [tools]), [tools]);
  });
}
