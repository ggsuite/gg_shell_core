// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:gg_json/gg_json.dart';
import 'package:gg_tree/gg_tree.dart';

import '../ui_tree/ui_node.dart';
import '../ui_tree/ui_rules.dart';
import '../ui_tree/ui_value.dart';
import '../workflow/ui_flow.dart';
import 'place.dart';

// #############################################################################
/// Reads the position of the user from the UI tree.
///
/// Every node keeps the key of its active child below [UiKey.route]. Whoever
/// writes it, a router or a `TreeNavigation`, extends this class.
abstract class UiPosition implements ShellNavigation {
  /// Constructor
  const UiPosition(this.tree);

  /// The UI tree
  final Tree<Json> tree;

  // ...........................................................................
  @override
  List<Place> get places {
    final overlays = <Tree<Json>>[];
    final base = _placesOf(tree, overlays);

    // An overlay may contain regions, and even overlays, of its own
    final covering = <Place>[];
    while (overlays.isNotEmpty) {
      covering.insertAll(0, _placesOf(overlays.removeAt(0), overlays));
    }
    return [...covering, ...base];
  }

  // ...........................................................................
  @override
  Map<String, String> get positions => {
    for (final region in openRegions)
      identical(region, tree) ? 'main' : region.key: activeNodeOf(region).path,
  };

  // ...........................................................................
  /// The root and all regions that show a place, from the outside to the
  /// inside
  Iterable<Tree<Json>> get openRegions => _openWithin(tree);

  // ...........................................................................
  /// The overlays and sheets that have to be closed when the user has gone to
  /// [place]: who opens a place wants to see it. A link gives null, for it
  /// names itself what is open.
  /// - [before] The regions that were open before. Those hanging on a place
  ///   that was left are closed as well, else they would be there again when
  ///   the user comes back.
  List<Tree<Json>> coveringRegions(
    Tree<Json>? place, {
    Iterable<Tree<Json>> before = const [],
  }) {
    final open = openRegions.toList();
    return [
      for (final region in open)
        if (place != null && UiNode(region).covers(place)) region,
      for (final region in before)
        if (UiNode(region).isSheet && !open.contains(region)) region,
    ];
  }

  // ...........................................................................
  @override
  Tree<Json>? above(Tree<Json> node) {
    for (final parent in node.ancestors()) {
      if (UiNode(parent).isPage) {
        return parent;
      }
      if (UiNode(parent).kind == UiKind.region) {
        // The first page of a region is the start of it
        final start = parent.children
            .where((e) => UiNode(e).isPage)
            .firstOrNull;
        return identical(start, node) ? null : start;
      }
    }
    return null;
  }

  // ######################
  // Private
  // ######################

  // ...........................................................................
  static Iterable<Tree<Json>> _openWithin(Tree<Json> region) sync* {
    yield region;
    for (final node in _pathOf(region)) {
      for (final inner in _openRegionsAt(node)) {
        yield* _openWithin(inner);
      }
    }
  }

  // ...........................................................................
  /// The nodes from a region down to its active one
  static List<Tree<Json>> _pathOf(Tree<Json> region) {
    final path = UiNode(activeNodeOf(region)).upwards.toList();
    return path.take(path.indexOf(region) + 1).toList().reversed.toList();
  }

  // ...........................................................................
  static Iterable<Tree<Json>> _openRegionsAt(Tree<Json> node) =>
      UiNode(node)
          .childrenOf(UiKind.region)
          .where((e) => !identical(activeNodeOf(e), e));

  // ...........................................................................
  /// The places of a region, from the active one up to its root. The regions
  /// hanging on a place are more specific than the place itself. A sheet
  /// covers all that belongs to its place, so it comes before all of it.
  /// Overlays cover everything, so they are handed back separately.
  List<Place> _placesOf(Tree<Json> region, List<Tree<Json>> overlays) {
    final active = activeNodeOf(region);
    final path = _pathOf(region);
    final result = <Place>[
      for (final node in path)
        for (final sheet in _openRegionsAt(node))
          if (UiNode(sheet).isSheet) ..._placesOf(sheet, overlays),
    ];

    for (final node in path.reversed) {
      final open = _openRegionsAt(node).toList();
      overlays.addAll(open.where((e) => UiNode(e).isOverlay));

      final beside = open.where((e) => !UiNode(e).isClosable).toList();
      for (final region in _byPriority(beside)) {
        result.addAll(_placesOf(region, overlays));
      }
      result.add(Place(node: node, active: active, facts: _factsOf(node)));
    }
    return result;
  }

  // ...........................................................................
  /// Sorts regions by priority. Equal ones stay in the order of the tree.
  static List<Tree<Json>> _byPriority(List<Tree<Json>> regions) {
    final indexed = regions.indexed.toList()
      ..sort((a, b) {
        final byPriority = UiNode(b.$2).priority
            .compareTo(UiNode(a.$2).priority);
        return byPriority != 0 ? byPriority : a.$1.compareTo(b.$1);
      });
    return [for (final (_, region) in indexed) region];
  }

  // ...........................................................................
  Set<UiFact> _factsOf(Tree<Json> node) {
    if (UiNode(node).kind == UiKind.workflow) {
      final flow = UiFlow(node);
      return {
        if (flow.isAtFirst) UiFact.isAtFirst,
        if (flow.isAtLast) UiFact.isAtLast,
        if (flow.steps.length > 1) UiFact.hasSteps,
      };
    }

    final parent = node.parent;
    final hasAbove = above(node) != null;
    return {
      if (hasAbove) UiFact.hasAbove,
      if (!hasAbove && parent != null && UiNode(parent).isClosable)
        UiFact.isOverlayStart,
    };
  }
}
