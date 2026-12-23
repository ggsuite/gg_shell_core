// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:gg_json/gg_json.dart';
import 'package:gg_tree/gg_tree.dart';

import '../ui_tree/ui_node.dart';
import '../ui_tree/ui_value.dart';
import 'ui_position.dart';

// #############################################################################
/// Moves the user within the UI tree without a router, e.g. in tests or in a
/// program without a surface.
///
/// A deep link consists of the keys of the places. The position of a region
/// is a query parameter: `/beds?area=water`. There is no way back.
class TreeNavigation extends UiPosition {
  /// Constructor. The user is at the start afterwards.
  TreeNavigation(super.tree) {
    refresh();
  }

  // ...........................................................................
  @override
  Uri get uri {
    String below(Tree<Json> region) =>
        activeNodeOf(region).path.substring(region.path.length);
    String trimmed(String path) =>
        path.startsWith('/') ? path.substring(1) : path;

    final regions = {
      for (final region in openRegions.skip(1))
        region.key: trimmed(below(region)),
    };
    return Uri(
      path: '/${trimmed(activeNodeOf(tree).path)}',
      queryParameters: regions.isEmpty ? null : regions,
    );
  }

  // ...........................................................................
  @override
  bool openUri(Uri uri) {
    final main = _routeAt(tree, uri.path);
    if (main == null) {
      return false;
    }

    // The regions are looked for from the outside to the inside
    final targets = [main];
    final left = {...uri.queryParameters};
    for (var i = 0; i < targets.length; i++) {
      for (final node in UiNode(targets[i]).upwards.toList()) {
        for (final region in UiNode(node).childrenOf(UiKind.region)) {
          final path = left.remove(region.key);
          final target = path == null ? null : _routeAt(region, path);
          if (path != null && target == null) {
            return false;
          }
          targets.addAll([?target]);
        }
      }
    }
    if (left.isNotEmpty) {
      return false;
    }

    _closeOverlays(except: targets);
    targets.forEach(_show);
    refresh();
    return true;
  }

  // ...........................................................................
  @override
  void open(Tree<Json> node) {
    final place = UiNode(node).upwards.firstWhere(
      (e) => _isRoute(e) || UiNode(e).kind == UiKind.region,
      orElse: () => tree,
    );

    // Who opens a place wants to see it. So no overlay may cover it.
    _closeOverlays(except: [place]);
    _show(place);
    refresh();
  }

  // ...........................................................................
  @override
  void close(Tree<Json> node) {
    final region = UiNode(node).upwards
        .where((e) => UiNode(e).kind == UiKind.region)
        .firstOrNull;
    if (region != null) {
      _activate(region, null);
      refresh();
    }
  }

  // ...........................................................................
  /// Completes the position: every active path ends at a page, and every
  /// region that is no overlay shows a place. Call it when app data have
  /// changed that decide whether a step is skipped.
  void refresh() => _complete(tree);

  // ######################
  // Private
  // ######################

  // ...........................................................................
  static bool _isRoute(Tree<Json> node) =>
      !UiNode(node).isHidden &&
      !const {
        UiKind.element,
        UiKind.data,
        UiKind.region,
      }.contains(UiNode(node).kind);

  // ...........................................................................
  static Tree<Json>? _routeAt(Tree<Json> region, String path) {
    Tree<Json>? node = region;
    for (final key in path.split('/').where((e) => e.isNotEmpty)) {
      final child = node?.childByKey(key);
      node = child != null && _isRoute(child) ? child : null;
    }
    return node;
  }

  // ...........................................................................
  static void _activate(Tree<Json> node, String? key) {
    const path = './#${UiKey.route}/active';
    if (key != null) {
      node.set<String>(path, key, extend: true);
    } else if ((node.data[UiKey.route] as Json?)?['active'] != null) {
      node.remove(path);
    }
  }

  // ...........................................................................
  /// Makes [node] the active one of its region, and shows that region
  static void _show(Tree<Json> node) {
    _activate(node, null);
    for (final child in UiNode(node).upwards.takeWhile((e) => !e.isRoot)) {
      if (UiNode(child).kind != UiKind.region) {
        _activate(child.parent!, child.key);
      }
    }
  }

  // ...........................................................................
  void _closeOverlays({required List<Tree<Json>> except}) {
    final kept = {for (final node in except) ...UiNode(node).upwards};
    for (final region in openRegions.toList()) {
      if (UiNode(region).isOverlay && !kept.contains(region)) {
        _activate(region, null);
      }
    }
  }

  // ...........................................................................
  static void _complete(Tree<Json> region) {
    // A step that is left out now cannot be shown any longer
    final active = UiNode(activeNodeOf(region)).upwards.toList();
    final within = active.take(active.indexOf(region)).toList();
    final hidden = within.where((e) => UiNode(e).isHidden).lastOrNull;
    if (hidden != null) {
      _activate(hidden.parent!, null);
    }

    var node = activeNodeOf(region);
    final isClosed = UiNode(node).isOverlay;
    while (!isClosed && !UiNode(node).isPage) {
      final first = node.children.where(_isRoute).firstOrNull;
      if (first == null) {
        break;
      }
      _activate(node, first.key);
      node = first;
    }

    for (final node in UiNode(activeNodeOf(region)).upwards.toList()) {
      UiNode(node).childrenOf(UiKind.region).toList().forEach(_complete);
      if (identical(node, region)) {
        break;
      }
    }
  }
}
