// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:gg_json/gg_json.dart';
import 'package:gg_shell_core/gg_shell_core.dart';
import 'package:gg_tree_supply_chain/gg_tree_supply_chain.dart';
import 'package:supply_chain/supply_chain.dart';
import 'package:test/test.dart';

import '../garden.dart';

void main() {
  late Shell shell;
  late Scope scope;
  late TreeSupplyChain bridge;
  late ShellSupply supply;

  setUp(() {
    shell = gardenShell();
    scope = Scope.root(key: 'app', scm: Scm());
    bridge = TreeSupplyChain(tree: shell.tree, parent: scope);
    supply = ShellSupply(shell: shell, parent: scope);
  });

  tearDown(() {
    supply.dispose();
    bridge.dispose();
  });

  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 30));
  T read<T>(String path) => scope.findNode<T>('shell/$path')!.product;
  void send(String input, List<Json> commands) =>
      scope.findNode<List<Json>>('shell/$input')!.product = commands;

  test('the nodes mirror what the shell shows', () async {
    expect(read<Object?>('slots/title'), 'Garden');
    shell.navigate('/beds');
    await settle();
    expect(read<Object?>('slots/title'), 'sand: Herbs');
    expect(read<Object?>('navigation/uri'), startsWith('/beds?'));
    expect(read<Object?>('undo'), {'canUndo': false, 'canRedo': false});
    expect(read<LazyJson>('screen').json['uri'], startsWith('/beds?'));
    expect(read<LazyJson>('uiTree').json, shell.tree.toJson());
  });

  test('the nodes follow when the history is cleared', () async {
    shell
      ..onStateChange = supply.refresh
      ..navigate('/beds')
      ..setValue(shell.tree.childByPath('/beds/water'), 40);
    await settle();
    expect(read<Object?>('undo'), {'canUndo': true, 'canRedo': false});

    shell.clearHistory(shell.tree);
    await settle();
    expect(read<Object?>('undo'), {'canUndo': false, 'canRedo': false});
  });

  test('a node only produces when its part has changed', () async {
    await settle();
    final title = scope.findNode<Object?>('shell/slots/title')!;
    var changes = 0;
    NodeBluePrint<int>(
      key: 'listener',
      initialProduct: 0,
      suppliers: const ['shell/slots/title'],
      produce: (_, _, _) => changes++,
    ).addTo(scope);
    await settle();
    final before = changes;

    supply.refresh();
    await settle();
    expect(changes, before);
    shell.navigate('/plan');
    await settle();
    expect(title.product, 'Plan');
    expect(changes, before + 1);
  });

  test('commands are carried out and answered one after the other', () async {
    final heard = <bool>[];
    supply.onCommand = (_, result) => heard.add(result.isOk);
    send('navigation/request', [
      {'id': 1, 'target': '/beds'},
      {'id': 2, 'target': '/nope'},
    ]);
    await settle();
    send('values/set', [
      {'id': 3, 'element': '/beds/water', 'value': 45},
      {'id': 4, 'element': '/nope', 'value': 1},
    ]);
    await settle();
    send('actions/run', [
      {'id': 5, 'action': 'undo'},
      {'id': 6, 'action': 'undo', 'place': '/nope'},
      // Nobody can read this one
      {'id': 7, 'action': 5},
    ]);
    await settle();

    expect(supply.log.product.map((e) => e['isOk']), [
      true,
      false,
      true,
      false,
      true,
      false,
      false,
    ]);
    expect(heard, hasLength(7));
    expect(read<Json>('lastResult')['id'], 7);
    expect(supply.log.product[3]['reason'], contains('/nope'));
    expect(shell.tree.childByPath('/beds').get<int>('#values/water'), 30);
  });

  test('the outside may be limited, and reads its own language', () async {
    shell.access = const ShellAccess(isReadOnly: true);
    supply.outsideLanguage.product = 'de';
    send('navigation/request', [
      {'target': '/beds'},
    ]);
    await settle();
    final answer = supply.log.product.single;
    expect(
      answer['reason'],
      shell.texts[ShellText.notAllowedFromOutside]['de'],
    );
    expect(read<LazyJson>('screen').json['places'], [
      containsPair('label', 'Garten'),
    ]);
  });

  test('the log keeps the last answers only', () async {
    send('navigation/request', [
      for (var i = 0; i < 60; i++) {'id': i, 'target': '/'},
    ]);
    await Future<void>.delayed(const Duration(milliseconds: 200));
    expect(supply.log.product, hasLength(50));
    expect(supply.log.product.last['id'], 59);
  });

  test('nothing happens after dispose()', () async {
    send('navigation/request', [
      {'target': '/beds'},
    ]);
    supply.dispose();
    supply.refresh();
    await settle();
    expect(shell.navigation.positions['main'], '/');
  });
}
