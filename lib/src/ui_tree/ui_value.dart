// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:gg_json/gg_json.dart';
import 'package:gg_tree/gg_tree.dart';

import 'ui_node.dart';

// .............................................................................
/// The controls of a place: its own ones, and those of the data it shows
Iterable<Tree<Json>> elementsOf(Tree<Json> place) sync* {
  yield* UiNode(place).childrenOf(UiKind.element);

  final references = (place.data[UiKey.elementsFrom] as List?) ?? const [];
  for (final reference in references.cast<String>()) {
    final source = UiValue.ownerOf(place, reference);
    if (source != null) {
      yield* UiNode(source).childrenOf(UiKind.element);
    }
  }
}

// .............................................................................
/// Follows the position in a region down to the active node
Tree<Json> activeNodeOf(Tree<Json> region) {
  var node = region;
  while (true) {
    final route = node.data[UiKey.route] as Json?;
    final key = route?['active'] as String?;
    final child = key == null ? null : node.childByKey(key);
    if (child == null) {
      return node;
    }
    node = child;
  }
}

// #############################################################################
/// Why a value is not taken
enum UiRefusal {
  /// Nothing is chosen the value could belong to
  nothingChosen,

  /// The control does not take the value
  notAllowed,

  /// The own value that is stored is of another kind, e.g. a number where
  /// [UiValue.check] is asked for a text. It has to be reset first.
  otherKind,
}

// .............................................................................
/// Returns true if a control takes [value]. [target] is its element.
typedef ControlCheck = bool Function(UiValue target, Object value);

// .............................................................................
/// Which values the ready-made controls take
const uiControlChecks = <String, ControlCheck>{
  UiControl.toggle: _isBool,
  UiControl.choice: _isOption,
  UiControl.number: _isNumberInRange,
  UiControl.text: _isShortText,
};

bool _isBool(UiValue _, Object value) => value is bool;

bool _isOption(UiValue target, Object value) =>
    target.options.any((e) => e[UiKey.value] == value);

bool _isNumberInRange(UiValue target, Object value) {
  final data = target.element.data;
  final min = data[UiKey.min] as num;
  final step = (data[UiKey.step] as num?) ?? 1;
  if (value is! num || value < min || value > (data[UiKey.max] as num)) {
    return false;
  }

  final steps = (value - min) / step;
  return (steps - steps.round()).abs() < 1e-9;
}

bool _isShortText(UiValue target, Object value) =>
    value is String &&
    value.length <= (target.element.data[UiKey.maxLength] as int);

// #############################################################################
/// The value of an element: a piece of app data within the UI tree.
///
/// The element names it with a reference `owner#path`. The owner is
///
/// - empty: the next node above that has values of its own,
/// - `@region`: the active node of the region with this key,
/// - `>input`: what the host has connected to this input of the app.
///
/// A value the owner does not have is inherited from the nodes above it.
class UiValue {
  /// Constructor
  UiValue(this.element)
    : _reference = element.data[UiKey.value] as String? ?? '#';

  /// The element the value belongs to
  final Tree<Json> element;

  // ...........................................................................
  /// The kind of control, e.g. `toggle` or `choice`
  String? get control => element.data[UiKey.control] as String?;

  // ...........................................................................
  /// The path of the value within the values of the owner
  String get path => _reference.split('#').last;

  // ...........................................................................
  /// The node the value is written to. Null while nothing is chosen in the
  /// region the value belongs to.
  Tree<Json>? get owner => ownerOf(element, _reference.split('#').first);

  // ...........................................................................
  /// Does the reference lead somewhere? A region counts, whether something
  /// is chosen in it or not.
  bool get canHaveOwner {
    final reference = _reference.split('#').first;
    return reference.startsWith('@')
        ? _regionOf(element, reference.substring(1)) != null
        : owner != null;
  }

  // ...........................................................................
  /// The effective value, which may be inherited
  Object? get value => _found?.value ?? element.data[UiKey.initial];

  // ...........................................................................
  /// The node a value is inherited from. Null for own and initial values.
  Tree<Json>? get inheritedFrom {
    final origin = _found?.origin;
    return identical(origin, owner) ? null : origin;
  }

  // ...........................................................................
  /// Returns true if the owner has a value of its own
  bool get isOwn => owner != null && identical(_found?.origin, owner);

  // ...........................................................................
  /// The options of a choice, each with `value` and `label`. An element
  /// with `optionsFrom` offers the nodes below the node it refers to.
  List<Json> get options {
    final reference = element.data[UiKey.optionsFrom] as String?;
    if (reference == null) {
      return ((element.data[UiKey.options] as List?) ?? const []).cast<Json>();
    }

    final source = ownerOf(element, reference);
    return [
      for (final option in source?.children ?? const <Tree<Json>>[])
        {UiKey.value: option.key, UiKey.label: ?UiNode(option).label},
    ];
  }

  // ...........................................................................
  /// Returns why [value] is not allowed, or null if it is. Null is allowed
  /// wherever there is a value: it brings the inherited one back.
  /// - [checks] Says for every kind of control which values it takes
  UiRefusal? check(
    Object? value, {
    Map<String, ControlCheck> checks = uiControlChecks,
  }) {
    final isAllowed = checks[control];
    if (isAllowed == null || path.isEmpty) {
      return UiRefusal.notAllowed;
    }
    if (owner == null) {
      return UiRefusal.nothingChosen;
    }
    if (value == null) {
      return null;
    }
    if (!isAllowed(this, value)) {
      return UiRefusal.notAllowed;
    }
    return _isOfOtherKind(value) ? UiRefusal.otherKind : null;
  }

  // ...........................................................................
  /// Writes a value into the owner. It is stored the way the element gives
  /// it: `5.0` becomes the `5` of the option or of a whole number.
  void set(Object value) => owner?.set<Object>(
    './#${UiKey.values}/$path',
    _normalized(value),
    extend: true,
  );

  // ...........................................................................
  /// Removes the own value. The inherited one comes back.
  void reset() => owner?.remove('./#${UiKey.values}/$path');

  // ...........................................................................
  /// Returns the node an owner reference stands for, seen from [node]
  static Tree<Json>? ownerOf(Tree<Json> node, String reference) {
    final above = UiNode(node).upwards;

    if (reference.startsWith('@')) {
      // While nothing is chosen, there is nobody a value belongs to
      final region = _regionOf(node, reference.substring(1));
      final active = region == null ? null : activeNodeOf(region);
      return identical(active, region) ? null : active;
    }

    if (reference.startsWith('>')) {
      // A host may hand an input of its own on to an app within it
      var name = reference;
      for (final place in above) {
        final inputs = place.data[UiKey.inputs] as Json?;
        name = (inputs?[name.substring(1)] as String?) ?? name;
        if (!name.startsWith('>')) {
          return node.root.childByPathOrNull(name);
        }
      }
      return null;
    }

    return above.where((e) => UiNode(e).ownsValues).firstOrNull;
  }

  // ######################
  // Private
  // ######################

  final String _reference;

  // ...........................................................................
  /// The region with [key] that is nearest to [node]
  static Tree<Json>? _regionOf(Tree<Json> node, String key) =>
      UiNode(node).upwards
          .map((place) => place.childByKey(key))
          .nonNulls
          .where((region) => UiNode(region).kind == UiKind.region)
          .firstOrNull;

  /// The tree replaces a value only by one of the same kind. An inherited
  /// value is not replaced, so its kind does not matter.
  bool _isOfOtherKind(Object value) =>
      isOwn && jsonKindOf(_found?.value) != jsonKindOf(value);

  // ...........................................................................
  Object _normalized(Object value) {
    if (control == UiControl.choice) {
      return options.firstWhere((e) => e[UiKey.value] == value)[UiKey.value]
          as Object;
    }

    final isWholeNumber =
        value is double &&
        element.data[UiKey.min] is int &&
        element.data[UiKey.step] is int;
    return isWholeNumber ? value.round() : value;
  }

  ({Object value, Tree<Json> origin})? get _found =>
      owner?.getWithOriginOrNull<Object>('#${UiKey.values}/$path');
}
