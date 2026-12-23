// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'dart:async';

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

  group('ShellRemote', () {
    test('reads the screen, gives commands and waits', () async {
      final remote = ShellRemote(scope, language: 'de');
      expect((await remote.navigate('/beds'))['isOk'], isTrue);
      expect((await remote.setValue('/beds/water', 45))['isOk'], isTrue);
      expect((await remote.run('undo', place: '/beds'))['isOk'], isTrue);
      expect(remote.screen['uri'], startsWith('/beds?'));
      expect(remote.uiTree, shell.tree.toJson());
      remote.dispose();
    });

    test('waitUntilSettled() completes when everything rests', () async {
      final remote = ShellRemote(scope);
      await remote.waitUntilSettled();

      supply.settled.product = false;
      var isSettled = false;
      final waiting = remote.waitUntilSettled().then((_) => isSettled = true);
      await Future<void>.delayed(const Duration(milliseconds: 5));
      expect(isSettled, isFalse);
      supply.settled.product = true;
      await waiting;
      expect(isSettled, isTrue);
      remote.dispose();
    });

    test('carries nothing out after dispose()', () async {
      final remote = ShellRemote(scope);
      unawaited(remote.navigate('/beds'));
      remote.dispose();
      await Future<void>.delayed(const Duration(milliseconds: 5));
      expect(shell.navigation.positions['main'], '/');
    });
  });
}
