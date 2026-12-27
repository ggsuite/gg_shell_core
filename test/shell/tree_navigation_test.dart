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

  group('a sheet', () {
    late Shell shell;
    setUp(() => shell = greenhouseShell());

    Tree<Json> at(String path) => shell.tree.childByPath(path);
    Map<String, String> positions() => shell.navigation.positions;
    String uri() => '${shell.navigation.uri}'.replaceAll('%2F', '/');
    Json slots() => ShellReader(shell).slots;
    String? actionOf(String slot) =>
        (slots()[slot] as Json?)?['action'] as String?;
    int water() => at('/beds').get<int>('#values/water');

    test('is closed until it is opened', () {
      shell.navigate('/beds/area/soil');
      expect(uri(), '/beds?plants=rose&area=soil');
    });

    test('has an address, and leaves the one of the page below', () {
      shell
        ..navigate('/beds/area/soil/depth')
        ..navigate('/beds/area/tools');
      expect(uri(), '/beds?plants=rose&area=soil/depth&tools=box');

      expect(shell.navigate('/beds?area=soil&tools=rake').isOk, isTrue);
      expect(positions()['tools'], '/beds/area/tools/rake');

      // A link that does not name it closes it
      shell.navigate('/beds?area=soil');
      expect(positions(), isNot(contains('tools')));
    });

    test('is closed by its corner button, and every change stays', () {
      shell
        ..navigate('/beds/area/soil')
        ..navigate('/beds/area/tools');
      expect(actionOf('navLeft'), 'nav.close');
      expect(slots()['title'], 'Box');

      shell
        ..setValue(at('/beds/area/tools/box/water'), 5)
        ..run('nav.close');
      expect(uri(), '/beds?plants=rose&area=soil');
      expect(water(), 5);

      // It is a step of the place the data belong to
      shell.undo();
      expect(water(), 1);
    });

    test('leads back to its first page from the others', () {
      shell.navigate('/beds/area/tools/rake');
      expect(actionOf('navLeft'), 'nav.up');
      shell.run('nav.up');
      expect(positions()['tools'], '/beds/area/tools/box');
    });

    test('stays when something beside it is opened', () {
      shell
        ..navigate('/beds/area/tools')
        ..navigate('/beds/plants/tulip');
      expect(positions()['plants'], '/beds/plants/tulip');
      expect(positions()['tools'], '/beds/area/tools/box');
    });

    test('is closed when a page below it is opened', () {
      shell
        ..navigate('/beds/area/tools')
        ..navigate('/beds/area/soil');
      expect(positions(), isNot(contains('tools')));
    });

    test('is not there again after its place was left', () {
      shell
        ..navigate('/beds/area/tools')
        ..navigate('/plan')
        ..navigate('/beds');
      expect(positions(), isNot(contains('tools')));
    });

    test('is left by escape(), before what lies below', () {
      shell
        ..navigate('/beds/area/tools')
        ..escape();
      expect(positions(), isNot(contains('tools')));
      expect(positions()['area'], '/beds/area/overview');
    });
  });
}
