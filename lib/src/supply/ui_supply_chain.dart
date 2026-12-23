// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:gg_json/gg_json.dart';
import 'package:gg_tree/gg_tree.dart';
import 'package:gg_tree_supply_chain/gg_tree_supply_chain.dart';
import 'package:supply_chain/supply_chain.dart';

import '../ui_tree/ui_node.dart';

// #############################################################################
/// Connects app data of the UI tree with the supply chain. It is the short
/// form of [TreeSupplyChain] for what lies below [UiKey.values].
abstract final class UiSupplyChain {
  // ...........................................................................
  /// Adds a node delivering the effective value at [node], see
  /// [TreeSupplyChain.addValue]
  static Node<T> addValue<T>({
    required Scope scope,
    required String key,
    required Tree<Json> node,
    required String path,
    required T initial,
  }) => TreeSupplyChain.addValue<T>(
    scope: scope,
    key: key,
    node: node,
    within: UiKey.values,
    path: path,
    initial: initial,
  );

  // ...........................................................................
  /// Adds a node that writes what [supplier] produces into the app data of
  /// [node], see [TreeSupplyChain.addSink]
  static Node<Object?> addSink({
    required Scope scope,
    required String key,
    required String supplier,
    required Tree<Json> node,
    required String path,
  }) => TreeSupplyChain.addSink(
    scope: scope,
    key: key,
    supplier: supplier,
    node: node,
    within: UiKey.values,
    path: path,
  );
}
