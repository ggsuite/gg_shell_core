// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:gg_json/gg_json.dart';
import 'package:gg_tree/gg_tree.dart';

import 'ui_node.dart';

// #############################################################################
/// Builds the nodes of a UI tree.
///
/// What comes out is plain JSON data. Only what a place does differently from
/// others of its kind has to be given, see the rule book for the defaults.
abstract final class Ui {
  // ...........................................................................
  /// An independent app
  /// - [texts] What its view says besides label and help, by names of its
  ///   own. A view takes every text from the tree.
  /// - [showsBehind] Does what is behind it show through, and can it be
  ///   touched where the place itself is empty?
  static Tree<Json> app(
    String key, {
    required Object label,
    Object? help,
    String? view,
    Json? tile,
    Map<String, Object>? texts,
    bool showsBehind = false,
    Json rents = const {},
    List<Tree<Json>> children = const [],
  }) => _node(
    key,
    UiKind.app,
    label: label,
    help: help,
    children: children,
    data: {
      UiKey.view: ?view,
      UiKey.tile: ?tile,
      UiKey.texts: ?texts,
      if (showsBehind) UiKey.showsBehind: true,
      ...rents,
    },
  );

  // ...........................................................................
  /// A place that shows a page. Without a [view] its elements are listed.
  static Tree<Json> page(
    String key, {
    required Object label,
    Object? help,
    String? view,
    bool undo = false,
    Json? values,
    Json? tile,
    Map<String, Object>? texts,
    List<String>? elementsFrom,
    bool showsBehind = false,
    Json rents = const {},
    List<Tree<Json>> children = const [],
  }) => _node(
    key,
    UiKind.page,
    label: label,
    help: help,
    children: children,
    data: {
      UiKey.view: ?view,
      if (undo) UiKey.undo: true,
      UiKey.values: ?values,
      UiKey.tile: ?tile,
      UiKey.texts: ?texts,
      UiKey.elementsFrom: ?elementsFrom,
      if (showsBehind) UiKey.showsBehind: true,
      ...rents,
    },
  );

  // ...........................................................................
  /// A workflow. Its children are the steps.
  /// - [isChild] Does it lie over the place it is started from?
  /// - [fromTop] Does a child workflow come from the top?
  /// - [inPlace] Is a child workflow there at once, without moving?
  /// - [onStart] The id of an action that is run when a child workflow is
  ///   opened, however the user gets there. It prepares what is entered.
  /// - [onConfirm] The id of an action that is run when it is finished
  static Tree<Json> workflow(
    String key, {
    required Object label,
    Object? help,
    bool isChild = false,
    bool fromTop = false,
    bool inPlace = false,
    String? onStart,
    String? onConfirm,
    Json? tile,
    Json rents = const {},
    required List<Tree<Json>> steps,
  }) => _node(
    key,
    UiKind.workflow,
    label: label,
    help: help,
    children: steps,
    data: {
      if (isChild) UiKey.presentation: UiKey.modal,
      UiKey.transition: ?_transition(fromTop: fromTop, inPlace: inPlace),
      UiKey.onStart: ?onStart,
      UiKey.onConfirm: ?onConfirm,
      UiKey.tile: ?tile,
      ...rents,
    },
  );

  // ...........................................................................
  /// A step of a workflow
  /// - [status] The key of a supply chain node that knows its status
  /// - [onlyIf] The step is skipped while the value at this path does not
  ///   equal the given one
  static Tree<Json> step(
    String key, {
    required Object label,
    required Object help,
    String? view,
    Object? question,
    String? status,
    (String path, Object value)? onlyIf,
    Map<String, Object>? texts,
    bool showsBehind = false,
    Json rents = const {},
    List<Tree<Json>> children = const [],
  }) => _node(
    key,
    UiKind.step,
    label: label,
    help: help,
    children: children,
    data: {
      UiKey.view: ?view,
      UiKey.question: ?question,
      UiKey.status: ?status,
      if (onlyIf != null)
        UiKey.onlyIf: {UiKey.path: onlyIf.$1, UiKey.value: onlyIf.$2},
      UiKey.texts: ?texts,
      if (showsBehind) UiKey.showsBehind: true,
      ...rents,
    },
  );

  // ...........................................................................
  /// A dialog: a child workflow with a single page.
  ///
  /// With [inPlace] and [showsBehind] it is a mode of the place below: that
  /// place stays as it is and is used, while the corner buttons cancel or
  /// confirm what is changed.
  /// - [fromTop] Does it come from the top?
  /// - [inPlace] Is it there at once, without moving?
  static Tree<Json> dialog(
    String key, {
    required Object label,
    Object? help,
    String? view,
    bool undo = false,
    bool fromTop = false,
    bool inPlace = false,
    String? onStart,
    String? onConfirm,
    Json? values,
    bool showsBehind = false,
    Json rents = const {},
    List<Tree<Json>> children = const [],
  }) => _node(
    key,
    UiKind.dialog,
    label: label,
    help: help,
    children: children,
    data: {
      UiKey.view: ?view,
      if (undo) UiKey.undo: true,
      UiKey.transition: ?_transition(fromTop: fromTop, inPlace: inPlace),
      UiKey.onStart: ?onStart,
      UiKey.onConfirm: ?onConfirm,
      UiKey.values: ?values,
      if (showsBehind) UiKey.showsBehind: true,
      ...rents,
    },
  );

  // ...........................................................................
  /// A navigation hierarchy of its own
  /// - [isOverlay] Does it cover everything else and may it be closed?
  /// - [keepsHistory] Can the browser go back through it?
  /// - [priority] Which of the regions of a place rents first
  static Tree<Json> region(
    String key, {
    required Object label,
    bool isOverlay = false,
    bool keepsHistory = true,
    int priority = 0,
    Json rents = const {},
    List<Tree<Json>> children = const [],
  }) => _node(
    key,
    UiKind.region,
    label: label,
    children: children,
    data: {
      if (isOverlay) ...{
        UiKey.presentation: UiKey.overlay,
        UiKey.transition: UiKey.slideDown,
      },
      if (!keepsHistory) UiKey.keepsHistory: false,
      if (priority != 0) UiKey.priority: priority,
      ...rents,
    },
  );

  // ...........................................................................
  /// Pages that come from below and lie over the place the sheet hangs on.
  /// What is beside that place stays where it is and can be used.
  ///
  /// The first page has a button that only closes the sheet: every change
  /// stays, and the user is back at the page that was there before. The other
  /// pages come from the side and lead back to the first one.
  ///
  /// A child workflow or dialog in a sheet can be opened from several places,
  /// see `Shell.openFlow`.
  ///
  /// It is a region of its own, so its position is a part of the address:
  /// `/beds/south?tools=rake`.
  /// - [keepsHistory] Can the browser go back through it?
  static Tree<Json> sheet(
    String key, {
    required Object label,
    bool keepsHistory = true,
    Json rents = const {},
    required List<Tree<Json>> children,
  }) => _node(
    key,
    UiKind.region,
    label: label,
    children: children,
    data: {
      UiKey.presentation: UiKey.sheet,
      if (!keepsHistory) UiKey.keepsHistory: false,
      ...rents,
    },
  );

  // ...........................................................................
  /// A place that is chosen and not opened, with the data of the app
  static Tree<Json> item(
    String key, {
    required Object label,
    Json values = const {},
    Json? tile,
    Json rents = const {},
    List<Tree<Json>> children = const [],
  }) => _node(
    key,
    UiKind.item,
    label: label,
    children: children,
    data: {
      UiKey.values: <String, dynamic>{...values},
      UiKey.tile: ?tile,
      ...rents,
    },
  );

  // ...........................................................................
  /// Data of an app that are no part of the navigation
  static Tree<Json> data(
    String key, {
    Object? label,
    Json values = const {},
    List<Tree<Json>> children = const [],
  }) => _node(
    key,
    UiKind.data,
    label: label,
    children: children,
    data: {
      UiKey.values: <String, dynamic>{...values},
    },
  );

  // ######################
  // Elements
  // ######################

  // ...........................................................................
  /// Something that is explained in the help and found by the search
  static Tree<Json> element(
    String key, {
    required Object label,
    Object? help,
    Object? keywords,
    Json data = const {},
  }) => _node(
    key,
    UiKind.element,
    label: label,
    help: help,
    data: {UiKey.keywords: ?keywords, ...data},
  );

  // ...........................................................................
  /// A switch
  static Tree<Json> toggle(
    String key, {
    required Object label,
    Object? help,
    required String value,
    bool initial = false,
  }) => _control(key, UiControl.toggle, label, help, value, initial);

  // ...........................................................................
  /// A choice of one of several [options].
  /// - [optionsFrom] Offers the nodes below the node this reference names
  ///   instead, e.g. `>items` for an input of the app. The key of a node is
  ///   the value, its label the text.
  static Tree<Json> choice(
    String key, {
    required Object label,
    Object? help,
    required String value,
    List<UiOption> options = const [],
    String? optionsFrom,
    Object? initial,
    UiChoiceStyle style = UiChoiceStyle.segments,
  }) => _control(key, UiControl.choice, label, help, value, initial, {
    if (optionsFrom == null)
      UiKey.options: [for (final option in options) option.toJson()],
    UiKey.optionsFrom: ?optionsFrom,
    UiKey.style: style.name,
  });

  // ...........................................................................
  /// A number within limits
  static Tree<Json> number(
    String key, {
    required Object label,
    Object? help,
    required String value,
    required num min,
    required num max,
    num step = 1,
    num? initial,
    String? unit,
  }) => _control(key, UiControl.number, label, help, value, initial, {
    UiKey.min: min,
    UiKey.max: max,
    UiKey.step: step,
    UiKey.unit: ?unit,
  });

  // ...........................................................................
  /// A text to be typed
  static Tree<Json> textField(
    String key, {
    required Object label,
    Object? help,
    required String value,
    String? initial,
    int maxLength = 40,
  }) => _control(key, UiControl.text, label, help, value, initial, {
    UiKey.maxLength: maxLength,
  });

  // ...........................................................................
  /// A control of a kind the app brings itself, e.g. a color picker
  /// - [kind] The kind. The app says which values are allowed for it.
  /// - [data] What the control needs to know, e.g. its limits
  static Tree<Json> control(
    String key, {
    required String kind,
    required Object label,
    Object? help,
    required String value,
    Object? initial,
    Json data = const {},
  }) => _control(key, kind, label, help, value, initial, data);

  // ...........................................................................
  /// A button that runs an action
  static Tree<Json> trigger(
    String key, {
    required Object label,
    Object? help,
    required String action,
  }) => element(
    key,
    label: label,
    help: help,
    data: {UiKey.control: UiControl.trigger, UiKey.action: action},
  );

  // ######################
  // Private
  // ######################

  static Tree<Json> _control(
    String key,
    String control,
    Object label,
    Object? help,
    String value,
    Object? initial, [
    Json limits = const {},
  ]) => element(
    key,
    label: label,
    help: help,
    data: {
      UiKey.control: control,
      UiKey.value: value,
      UiKey.initial: ?initial,
      ...limits,
    },
  );

  // ...........................................................................
  static String? _transition({required bool fromTop, required bool inPlace}) {
    assert(!(fromTop && inPlace), 'What comes from the top moves');
    return fromTop
        ? UiKey.slideDown
        : inPlace
        ? UiKey.inPlace
        : null;
  }

  // ...........................................................................
  static Tree<Json> _node(
    String key,
    UiKind kind, {
    Object? label,
    Object? help,
    required Json data,
    List<Tree<Json>> children = const [],
  }) => Tree<Json>(
    key: key,
    data: {
      UiKey.kind: kind.name,
      UiKey.label: ?label,
      UiKey.help: ?help,
      ...data,
    },
    children: children,
  );
}

// #############################################################################
/// An option of a choice
class UiOption {
  /// Constructor
  const UiOption(this.value, {this.label});

  /// Creates an option for each number of a range
  static List<UiOption> range(int from, int to) => [
    for (var i = from; i <= to; i++) UiOption(i),
  ];

  /// The value that is stored
  final Object value;

  /// The text that is shown. By default the value itself.
  final Object? label;

  /// Converts the option to JSON
  Json toJson() => {UiKey.value: value, UiKey.label: ?label};
}

// #############################################################################
/// How a choice is shown
enum UiChoiceStyle {
  /// Next to each other, for a few short options
  segments,

  /// In rows of equal buttons, for many short options
  grid,

  /// Below each other, for longer options
  list,
}

// .............................................................................
/// How a place looks like in a list or as a tile
/// - [icon] The id of an icon
/// - [color] The color of the icon as a hex value, e.g. `c4a7f7`
/// - [summary] What is shown below the name
Json tile({required String icon, String? color, Object? summary}) => {
  UiKey.icon: icon,
  UiKey.color: ?color,
  UiKey.summary: ?summary,
};

// #############################################################################
/// Collects what a place rents, see [UiSlot].
///
/// - [navLeft] and [navRight] take the id of an action or `false` to hide the
///   button
/// - [title] and [subtitle] may contain `{label}`, `{self}` and `{crumbs}`
/// - [toolbar] and [toolbarGlobal] take ids of actions
/// - [menu] and [menuGlobal] take groups of ids of actions. The groups of
///   [menuGlobal] come last, and a place without a menu of its own has them
///   too.
/// - [search] takes the id of a search
/// - [searchIsOpen] shows the search field as soon as the place is opened. Else
///   the user opens it.
/// - [searchIsPinned] keeps the search field open as long as the place is
///   shown. Closing it only clears the text.
/// - [searchCount] is what the field says about the result, e.g. `3 / 28`.
///   Mostly a running view rents it, for only that knows the result.
Json rent({
  Object? navLeft,
  Object? navRight,
  String? icon,
  Object? title,
  Object? subtitle,
  List<String>? toolbar,
  List<String>? toolbarGlobal,
  List<List<String>>? menu,
  List<List<String>>? menuGlobal,
  Object? search,
  Object? searchHint,
  bool searchIsOpen = false,
  bool searchIsPinned = false,
  Object? searchCount,
  bool crumb = true,
}) => {
  UiSlot.navLeft: ?_action(navLeft),
  UiSlot.navRight: ?_action(navRight),
  UiSlot.icon: ?icon,
  UiSlot.title: ?title,
  UiSlot.subtitle: ?subtitle,
  UiSlot.toolbar: ?toolbar,
  UiSlot.toolbarGlobal: ?toolbarGlobal,
  UiSlot.menu: ?menu,
  UiSlot.menuGlobal: ?menuGlobal,
  if (search != null)
    UiSlot.search: search == false
        ? false
        : {
            UiKey.tenant: search,
            UiKey.hint: ?searchHint,
            if (searchIsOpen) UiKey.isOpen: true,
            if (searchIsPinned) UiKey.isPinned: true,
            UiKey.count: ?searchCount,
          },
  if (!crumb) UiKey.crumb: false,
};

Object? _action(Object? value) =>
    value is String ? <String, dynamic>{UiKey.action: value} : value;
