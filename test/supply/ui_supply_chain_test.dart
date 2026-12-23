// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:gg_shell_core/gg_shell_core.dart';
import 'package:gg_tree_supply_chain/gg_tree_supply_chain.dart';
import 'package:supply_chain/supply_chain.dart';
import 'package:test/test.dart';

void main() {
  test('addValue and addSink work on app data', () async {
    final herbs = Ui.item('herbs', label: 'Herbs', values: {'water': 30});
    final scope = Scope.root(key: 'app', scm: Scm());
    TreeSupplyChain(tree: herbs, parent: scope);

    final water = UiSupplyChain.addValue<int>(
      scope: scope,
      key: 'water',
      node: herbs,
      path: 'water',
      initial: 0,
    );
    UiSupplyChain.addSink(
      scope: scope,
      key: 'sink',
      supplier: 'water',
      node: herbs,
      path: 'copy',
    );
    herbs.set('./#values/water', 50);
    await Future<void>.delayed(Duration.zero);
    expect(water.product, 50);
    expect(UiNode(herbs).values['copy'], 50);
  });
}
