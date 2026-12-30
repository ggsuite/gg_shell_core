// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:gg_json/gg_json.dart';
import 'package:gg_tree/gg_tree.dart';

// #############################################################################
/// What a node of the UI tree stands for
enum UiKind {
  /// An independent app. It may be a place itself or only contain some.
  app,

  /// A place that shows a page
  page,

  /// A place whose children are steps. It shows none itself.
  workflow,

  /// A step of a workflow
  step,

  /// A child workflow with a single page
  dialog,

  /// A place that is chosen and not opened, e.g. a plant in a tree of plants
  item,

  /// A navigation hierarchy of its own
  region,

  /// A control, a label or something else that is explained and found, but
  /// is no place
  element,

  /// Data of an app that are no part of the navigation
  data,
}

// #############################################################################
/// The keys of the data the UI tree consists of
abstract final class UiKey {
  /// The [UiKind] of the node
  static const kind = 'kind';

  /// The name of a place or element
  static const label = 'label';

  /// The help text of a place or element
  static const help = 'help';

  /// Words the search finds the node by, besides label and help
  static const keywords = 'keywords';

  /// The id of the widget showing the place
  static const view = 'view';

  /// What the app stores at the node. Nothing else is app data.
  static const values = 'values';

  /// What the shell writes while the app runs: live rents, focus, prompts.
  /// It is never saved.
  static const live = 'live';

  /// The position, written by the router only
  static const route = 'route';

  /// The languages the texts of the tree should have. At the root only.
  static const languages = 'languages';

  // ######################
  // Places
  // ######################

  /// How a place lies over others: [modal], [overlay] or [sheet]
  static const presentation = 'presentation';

  /// The [presentation] of a child workflow
  static const modal = 'modal';

  /// The [presentation] of a region that covers everything else
  static const overlay = 'overlay';

  /// The [presentation] of a region that comes from below and covers only the
  /// place it hangs on
  static const sheet = 'sheet';

  /// How a place appears: [slideDown] or [inPlace]. By default it comes from
  /// below.
  static const transition = 'transition';

  /// The [transition] of a place that comes from the top
  static const slideDown = 'slideDown';

  /// The [transition] of a place that is there at once and does not move
  static const inPlace = 'inPlace';

  /// Does what is behind the place show through, and can it be touched?
  static const showsBehind = 'showsBehind';

  /// Does the place keep a history of changes?
  static const undo = 'undo';

  /// Can the browser go back through the region?
  static const keepsHistory = 'keepsHistory';

  /// Which of several regions of a place comes first
  static const priority = 'priority';

  /// Is the place named in the `{crumbs}` of a title?
  static const crumb = 'crumb';

  /// How the place looks in a list, see the function `tile`
  static const tile = 'tile';

  /// The texts of the view of the place, by names of its own
  static const texts = 'texts';

  /// References to the nodes whose elements the place shows as well
  static const elementsFrom = 'elementsFrom';

  /// What the inputs of an app are connected to
  static const inputs = 'inputs';

  // ######################
  // Workflows
  // ######################

  /// The question a step asks
  static const question = 'question';

  /// The key of a supply chain node that knows the status of a step
  static const status = 'status';

  /// The condition a step is shown under, with a [path] and a [value]
  static const onlyIf = 'onlyIf';

  /// The path of a value within the app data
  static const path = 'path';

  /// The id of the action that is run when a workflow is opened
  static const onStart = 'onStart';

  /// The id of the action that is run when a workflow is finished
  static const onConfirm = 'onConfirm';

  // ######################
  // Elements
  // ######################

  /// The kind of control, see [UiControl]
  static const control = 'control';

  /// The value of an element or of an option
  static const value = 'value';

  /// The value while nobody has set one
  static const initial = 'initial';

  /// The options of a choice
  static const options = 'options';

  /// A reference to the node whose children are the options of a choice
  static const optionsFrom = 'optionsFrom';

  /// How a choice is shown
  static const style = 'style';

  /// The smallest number
  static const min = 'min';

  /// The largest number
  static const max = 'max';

  /// The distance of two numbers
  static const step = 'step';

  /// The unit of a number
  static const unit = 'unit';

  /// The largest number of characters
  static const maxLength = 'maxLength';

  /// The id of the action a button runs
  static const action = 'action';

  // ######################
  // Slots and tiles
  // ######################

  /// The id of an icon
  static const icon = 'icon';

  /// The color of the icon of a tile
  static const color = 'color';

  /// What a tile says below the name
  static const summary = 'summary';

  /// The id of the search a place rents the search field for
  static const tenant = 'tenant';

  /// What an empty search field says
  static const hint = 'hint';

  /// Is the search field open as soon as the place is opened?
  static const isOpen = 'isOpen';

  /// Is the search field always open while the place is shown?
  static const isPinned = 'isPinned';

  /// What the search field says about the result, e.g. `3 / 28`
  static const count = 'count';

  /// Does a subtitle show the steps of the workflow?
  static const progress = 'progress';

  /// The text of a subtitle with [progress]
  static const text = 'text';
}

// #############################################################################
/// What the shell keeps below [UiKey.live] while the app runs
abstract final class UiLive {
  /// What mounted views rent
  static const rents = 'rents';

  /// The steps of a workflow the user has been at
  static const visited = 'visited';

  /// The path of the element whose help is shown
  static const focus = 'focus';

  /// The question that waits for an answer
  static const prompt = 'prompt';

  /// Is the search field shown?
  static const isSearching = 'isSearching';

  /// What a child workflow was opened with
  static const start = 'start';

  /// What a child workflow hands back
  static const result = 'result';
}

// #############################################################################
/// The kinds of controls every app can use. An app can add kinds of its own.
abstract final class UiControl {
  /// No control: something that only has a name and a help text
  static const label = 'label';

  /// A switch
  static const toggle = 'toggle';

  /// One of several options
  static const choice = 'choice';

  /// A number within limits
  static const number = 'number';

  /// A text to be typed
  static const text = 'text';

  /// A button that runs an action
  static const trigger = 'trigger';
}

// #############################################################################
/// The parts of the shell a place can rent
abstract final class UiSlot {
  /// The button at the left, which leads back
  static const navLeft = 'navLeft';

  /// The button at the right, which leads on
  static const navRight = 'navRight';

  /// The icon next to the title
  static const icon = 'icon';

  /// The title
  static const title = 'title';

  /// The subtitle
  static const subtitle = 'subtitle';

  /// The buttons of the place
  static const toolbar = 'toolbar';

  /// The buttons that are there on many places
  static const toolbarGlobal = 'toolbarGlobal';

  /// The menu of the place: groups of actions
  static const menu = 'menu';

  /// The groups of the menu that are there on many places. They come last.
  static const menuGlobal = 'menuGlobal';

  /// The search field
  static const search = 'search';

  /// The help text
  static const help = 'help';

  /// All slots
  static const all = [
    navLeft,
    navRight,
    icon,
    title,
    subtitle,
    toolbar,
    toolbarGlobal,
    menu,
    menuGlobal,
    search,
    help,
  ];
}

// #############################################################################
/// Reads the data of a node of the UI tree
extension type const UiNode(Tree<Json> tree) {
  /// What the node stands for
  UiKind get kind =>
      UiKind.values.asNameMap()[tree.data[UiKey.kind]] ?? UiKind.page;

  /// The name of the node, a map of languages or a plain name
  Object? get label => tree.data[UiKey.label];

  /// The help text of the node
  Object? get help => tree.data[UiKey.help];

  /// The id of the widget showing the place
  String? get view => tree.data[UiKey.view] as String?;

  /// Does the node own a history of changes?
  bool get hasUndo => tree.data[UiKey.undo] == true;

  /// Does the place lie over the one it was started from?
  bool get isModal =>
      kind == UiKind.dialog || tree.data[UiKey.presentation] == UiKey.modal;

  /// Is it a region that covers everything else?
  bool get isOverlay =>
      kind == UiKind.region && tree.data[UiKey.presentation] == UiKey.overlay;

  /// Is it a region that comes from below and covers only the place it hangs
  /// on?
  bool get isSheet =>
      kind == UiKind.region && tree.data[UiKey.presentation] == UiKey.sheet;

  /// Is it a region that is opened and closed, and not always there?
  bool get isClosable => isOverlay || isSheet;

  /// Does the region lie over [place]? An overlay covers everything outside
  /// of it. A sheet covers the place it hangs on with all that belongs to it.
  bool covers(Tree<Json> place) {
    final path = UiNode(place).upwards.toList();
    final isWithin = path.contains(tree);
    return !isWithin && (isOverlay || (isSheet && path.contains(tree.parent)));
  }

  /// Does what is behind the place show through, and can it be touched? The
  /// places below do not take it over.
  bool get showsBehind => tree.data[UiKey.showsBehind] == true;

  /// Does the place show something itself?
  bool get isPage => switch (kind) {
    UiKind.app => view != null,
    UiKind.page || UiKind.step || UiKind.dialog || UiKind.item => true,
    _ => false,
  };

  /// Can the user be at the node, or on the way to a place below it?
  bool get isPlace =>
      !const {UiKind.element, UiKind.data, UiKind.region}.contains(kind) &&
      !isHidden;

  /// Where a modal place or an overlay slides in from
  bool get comesFromTop => tree.data[UiKey.transition] == UiKey.slideDown;

  /// Is a modal place there at once, without sliding in?
  bool get comesInPlace => tree.data[UiKey.transition] == UiKey.inPlace;

  /// Does the node own the app data its elements refer to?
  bool get ownsValues => tree.data.containsKey(UiKey.values);

  /// The app data of the node
  Json get values => (tree.data[UiKey.values] as Json?) ?? const {};

  /// What the shell keeps at the node while the app runs
  Json get live => (tree.data[UiKey.live] as Json?) ?? const {};

  /// Which of several regions of a place comes first
  int get priority => (tree.data[UiKey.priority] as int?) ?? 0;

  /// A text the view of the place shows, by the name the place gives it
  Object? textNamed(String name) => (tree.data[UiKey.texts] as Json?)?[name];

  /// Is the node left out right now, because its condition does not hold?
  bool get isHidden {
    final condition = tree.data[UiKey.onlyIf] as Json?;
    return condition != null &&
        tree.getOrNull<Object>('#${UiKey.values}/${condition[UiKey.path]}') !=
            condition[UiKey.value];
  }

  /// The nodes from this one up to the root
  Iterable<Tree<Json>> get upwards => tree.ancestors(includeSelf: true);

  /// The region the node lies in. Null in the main region.
  Tree<Json>? get region =>
      upwards.where((e) => UiNode(e).kind == UiKind.region).firstOrNull;

  /// The children of a certain kind
  Iterable<Tree<Json>> childrenOf(UiKind kind) =>
      tree.children.where((e) => UiNode(e).kind == kind);

  // ...........................................................................
  /// Writes a value the shell keeps while the app runs. Null removes it.
  void setLive(String key, Object? value) {
    final current = live[key];
    if (value == null) {
      if (current != null) {
        tree.remove('./#${UiKey.live}/$key');
      }
      return;
    }
    if (current != null && current.runtimeType != value.runtimeType) {
      tree.remove('./#${UiKey.live}/$key');
    }
    if (current != value) {
      tree.set<Object>('./#${UiKey.live}/$key', value, extend: true);
    }
  }
}
