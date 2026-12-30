// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:gg_json/gg_json.dart';
import 'package:gg_tree/gg_tree.dart';
import 'package:gg_tree_undo/gg_tree_undo.dart';

import '../ui_tree/ui_node.dart';
import '../ui_tree/ui_rules.dart';
import '../ui_tree/ui_text.dart';
import '../ui_tree/ui_value.dart';
import '../workflow/steps_page.dart';
import '../workflow/ui_flow.dart';
import 'place.dart';
import 'shell_action.dart';
import 'shell_texts.dart';
import 'slot_resolver.dart';

// #############################################################################
/// The answer to a command
class ShellResult {
  /// The command was carried out
  const ShellResult.ok() : reason = null;

  /// The command was refused
  const ShellResult.refused(Object this.reason);

  /// Why the command was refused, a text in several languages
  final Object? reason;

  /// Was the command carried out?
  bool get isOk => reason == null;
}

// #############################################################################
/// What an app says about a step of a workflow
class StepReport {
  /// Constructor
  const StepReport({required this.status, this.blockedBy});

  /// `done`, `problem` or `pending`
  final String status;

  /// Why the user cannot go on yet
  final Object? blockedBy;
}

// #############################################################################
/// The shell: takes commands and keeps the state of the surface in the UI
/// tree. It shows nothing itself and knows neither widgets nor a router.
class Shell {
  /// Constructor
  /// - [tree] The UI tree
  /// - [navigation] Moves the user within the tree
  /// - [actions] All actions the tree refers to, by their ids
  /// - [rules] What places rent by their kind
  /// - [texts] What the shell says itself
  /// - [checks] The kinds of controls there are, with the values they take
  Shell({
    required this.tree,
    required this.navigation,
    required this.actions,
    UiRules? rules,
    this.texts = const ShellTexts(),
    this.checks = uiControlChecks,
    this._languages = const [fallbackLanguage],
  }) : _resolver = SlotResolver(rules ?? UiRules());

  /// The UI tree
  final Tree<Json> tree;

  /// Moves the user within the tree
  final ShellNavigation navigation;

  /// All actions the tree refers to
  final Map<String, ShellAction> actions;

  /// What the shell says itself
  final ShellTexts texts;

  /// The kinds of controls there are, with the values they take
  final Map<String, ControlCheck> checks;

  /// The languages of the user, the preferred one first
  List<String> get languages => _languages;
  set languages(List<String> value) {
    _languages = value;
    onLanguagesChange(value);
  }

  /// Is called when the user has chosen other languages
  void Function(List<String> languages) onLanguagesChange = (_) {};

  /// Asks the app for the status of a step
  StepReport? Function(Tree<Json> step) reportOf = (_) => null;

  /// Outside control may be limited, see [ShellAccess]
  ShellAccess access = const ShellAccess();

  /// Is called when something has changed the tree does not know about: the
  /// history of a place, or app data a step depends on
  void Function() onStateChange = () {};

  // ######################
  // Slots
  // ######################

  // ...........................................................................
  /// Returns who rents which slot right now
  Map<String, SlotRent> get rents => _resolver.resolve(navigation.places);

  // ...........................................................................
  /// Returns a text in the first language of the user it has
  String textOf(Object? value) => pickText(value, languages);

  // ######################
  // Commands
  // ######################

  // ...........................................................................
  /// Opens a deep link or the path of a node in the UI tree
  ShellResult navigate(String target) {
    final node = tree.childByPathOrNull(target);
    var exists = true;
    if (node != null) {
      navigation.open(node);
    } else {
      exists = navigation.openUri(Uri.parse(target));
    }
    _onNavigated();

    return exists
        ? const ShellResult.ok()
        : ShellResult.refused(texts[ShellText.noSuchPlace]);
  }

  // ...........................................................................
  /// Runs an action. It has to be offered: a place rents it for a slot, a page
  /// that is shown has a button for it, or it is one of the
  /// [ShellAction.children] of such an action. While a question waits, only its
  /// answers are offered.
  /// - [place] The place offering it. By default the one renting it.
  ShellResult run(String id, {Tree<Json>? place}) {
    final action = actions[id];
    if (action == null) {
      return ShellResult.refused(
        texts.filled(ShellText.noSuchAction, {'id': id}),
      );
    }

    final offering = _placeOffering(id, place);
    if (offering == null) {
      return ShellResult.refused(
        texts[prompt == null ? ShellText.notOffered : ShellText.waitsForAnswer],
      );
    }

    final context = ActionContext(shell: this, place: offering);
    final reason = action.blockedBy?.call(context);
    if (reason != null) {
      return ShellResult.refused(reason);
    }

    if (action.confirmation != null) {
      _prompt = context;
      UiNode(tree).setLive(UiLive.prompt, {
        'action': id,
        'place': context.place.path,
        'question': action.confirmation,
      });
      return ShellResult.refused(texts[ShellText.waitsForAnswer]);
    }

    action.run(context);
    _onNavigated();
    return const ShellResult.ok();
  }

  // ...........................................................................
  /// Returns why an action is not possible right now, or null if it is
  Object? blockedBy(String id, Tree<Json> place) =>
      actions[id]?.blockedBy?.call(ActionContext(shell: this, place: place));

  // ...........................................................................
  /// Sets the value of an element. Null brings the inherited value back.
  /// - [gesture] Changes made with the same gesture are undone together
  ShellResult setValue(Tree<Json> element, Object? value, {Object? gesture}) {
    final target = UiValue(element);
    final refusal = target.check(value, checks: checks);
    if (refusal != null) {
      return ShellResult.refused(
        texts[switch (refusal) {
          UiRefusal.nothingChosen => ShellText.nothingChosen,
          UiRefusal.notAllowed => ShellText.valueNotAllowed,
          UiRefusal.otherKind => ShellText.valueOfOtherKind,
        }],
      );
    }

    edit(
      () => value == null ? target.reset() : target.set(value),
      gesture: gesture,
    );
    return const ShellResult.ok();
  }

  // ######################
  // Prompt
  // ######################

  // ...........................................................................
  /// The question waiting for an answer
  Json? get prompt => UiNode(tree).live[UiLive.prompt] as Json?;

  // ...........................................................................
  /// Answers the question. Yes runs the action.
  void answer({required bool yes}) {
    final context = _prompt;
    final id = prompt?['action'] as String?;
    _dropPrompt();

    if (yes && context != null && id != null) {
      actions[id]!.run(context);
      _onNavigated();
    }
  }

  // ######################
  // Changing app data
  // ######################

  // ...........................................................................
  /// Changes app data in the tree. The change goes into the history of the
  /// place the data belong to: the next one above them that keeps a history.
  /// While a child workflow or dialog is open, it goes into its history, so
  /// that cancelling takes everything back. A [change] that fails is taken
  /// back as a whole.
  /// - [gesture] Changes made with the same gesture are undone together
  void edit(void Function() change, {Object? gesture}) {
    if (_isEditing) {
      change();
      return;
    }

    _isEditing = true;
    try {
      final step = UndoStep.record(tree, change, isRecorded: _isAppData);
      final owner = _ownerOf(step);
      final flow = navigation.places.modal.firstOrNull?.node;
      final place = flow ?? owner;
      if (place != null && !_isChangeDropped) {
        _historyOf(place).add(step, gesture: gesture);
      }
      if (flow != null) {
        _owners[flow] ??= owner;
      }
    } finally {
      _isEditing = false;
      _isChangeDropped = false;
      onStateChange();
    }
  }

  // ...........................................................................
  /// Can the last change at the current place be taken back?
  bool get canUndo => _historyOf(_undoPlace).canUndo;

  /// Can a change taken back at the current place be made again?
  bool get canRedo => _historyOf(_undoPlace).canRedo;

  /// Takes the last change at the current place back
  void undo() {
    _historyOf(_undoPlace).undo();
    onStateChange();
  }

  /// Makes the change again that was taken back last
  void redo() {
    _historyOf(_undoPlace).redo();
    onStateChange();
  }

  // ...........................................................................
  /// Empties undo and redo after app data were replaced as a whole, e.g.
  /// because another document was opened. Without it, old changes would be
  /// taken back in the new data. The data themselves stay as they are.
  ///
  /// It empties the histories of [node] and all places below it, of the next
  /// place above that keeps one, and of all open dialogs and child workflows.
  /// They are emptied as a whole: changes of other data are forgotten too, and
  /// cancelling an open dialog takes back only what is changed afterwards.
  ///
  /// Called within [edit], it also keeps that change out of the history.
  /// - [node] The node whose app data were replaced. The root of the tree
  ///   stands for all places.
  void clearHistory(Tree<Json> node) {
    final above = UiNode(node).upwards.where(_keepsHistory).firstOrNull;
    final open = navigation.places.modal.map((e) => e.node);
    for (final place in [?above, ..._openFlows, ...open]) {
      _histories[place] = null;
    }
    _clearHistoriesBelow(node);

    _isChangeDropped = _isEditing;
    onStateChange();
  }

  // ######################
  // Steps
  // ######################

  // ...........................................................................
  /// Why a step cannot be opened yet: what is missing in the first step before
  /// it that cannot be left. Null if it can be opened. The step where something
  /// is missing can be, and so can the one the user is at.
  Object? lockOf(Tree<Json> step) {
    final flow = UiFlow(step.parent!);
    return identical(step, flow.current)
        ? null
        : flow.steps
              .takeWhile((e) => !identical(e, step))
              .map((e) => reportOf(e)?.blockedBy)
              .nonNulls
              .firstOrNull;
  }

  // ...........................................................................
  /// Goes to any step of a workflow, whether the user has been there or not.
  /// What was entered stays. A step behind a missing answer is refused, see
  /// [lockOf].
  ShellResult openStep(Tree<Json> step) {
    final reason = lockOf(step);
    if (reason != null) {
      return ShellResult.refused(reason);
    }
    navigation.open(step);
    _onNavigated();
    return const ShellResult.ok();
  }

  // ######################
  // Child workflows
  // ######################

  // ...........................................................................
  /// Opens a child workflow or dialog over the place the user is at. When it
  /// ends, that place is there again as it was: a workflow keeps its step, its
  /// answers and its dots.
  ///
  /// The flow may lie anywhere, e.g. in a [Ui.sheet] that hangs above all
  /// places needing it. It must not be open already.
  /// - [start] What the flow begins with, as JSON. Its `onStart` reads it from
  ///   [UiFlow.start].
  /// - [onResult] Is called when the flow is confirmed, with its
  ///   [UiFlow.result]. What it changes with [edit] or [setValue] is one step
  ///   of undo together with the changes of the flow. It is not called when the
  ///   user leaves the flow otherwise.
  ShellResult openFlow(
    Tree<Json> flow, {
    Object? start,
    void Function(Object? result)? onResult,
  }) {
    if (navigation.places.any((e) => identical(e.node, flow))) {
      return ShellResult.refused(texts[ShellText.notOffered]);
    }

    final before = _openPages();
    UiNode(flow)
      ..setLive(UiLive.start, start)
      ..setLive(UiLive.result, null);
    navigation.open(flow);

    final after = _openPages();
    final region = UiNode(flow).region;
    _calls[flow] = _FlowCall(
      opened: [
        for (final open in after.keys.nonNulls)
          if (UiNode(open).isClosable && !before.containsKey(open)) open,
      ],
      pages: [
        ?before[region],
        // What had to be closed, so that the flow can be seen. A sheet comes
        // after what it covers.
        for (final MapEntry(key: open, value: page)
            in before.entries.toList().reversed)
          if (open != region && !after.containsKey(open)) page,
      ],
      onResult: onResult,
    );
    _onNavigated();
    return const ShellResult.ok();
  }

  // ...........................................................................
  /// Leaves a child workflow or dialog. All changes made in it are lost.
  void cancelFlow(Tree<Json> flow) {
    // What lies over the flow goes with it, the topmost first
    final open = [for (final place in navigation.places.modal) place.node];
    final above = open.takeWhile((e) => !identical(e, flow));

    for (final place in [if (open.contains(flow)) ...above, flow]) {
      _histories[place]?.undoAll();
      _histories[place] = null;
    }
    leaveFlow(flow);
  }

  // ...........................................................................
  /// Leaves a workflow or dialog. The changes made in a child workflow
  /// become a single step in the history of the place below.
  /// - [result] What the flow hands back to whoever has opened it with
  ///   [openFlow]. Its `onConfirm` can set it as well, see [UiFlow.result].
  void confirmFlow(Tree<Json> flow, {Object? result}) {
    if (result != null) {
      UiFlow(flow).result = result;
    }

    final onConfirm = flow.data[UiKey.onConfirm] as String?;
    final onResult = _calls[flow]?.onResult;
    if (onConfirm != null) {
      edit(
        () => actions[onConfirm]!.run(ActionContext(shell: this, place: flow)),
      );
    }
    if (onResult != null) {
      edit(() => onResult(UiFlow(flow).result));
    }
    leaveFlow(flow);
  }

  // ...........................................................................
  /// Goes to the place below a workflow or dialog, and changes nothing else
  void leaveFlow(Tree<Json> flow) {
    final call = _calls[flow];
    if (call != null) {
      _returnFrom(flow, call);
      return;
    }

    // An overlay or a sheet that starts with the flow has nothing below it
    final parent = flow.parent;
    final isStart =
        parent != null &&
        UiNode(parent).isClosable &&
        identical(parent.children.firstWhere((e) => UiNode(e).isPlace), flow);
    if (isStart) {
      navigation.close(flow);
      return;
    }

    final below = UiNode(flow).isModal ? parent : navigation.above(flow);
    if (below != null) {
      navigation.open(below);
    }
  }

  // ...........................................................................
  /// Leaves whatever lies on top: a question, the search, a child workflow
  /// from any of its steps, a sheet or an overlay. On a desktop the escape key
  /// does it. A search that is pinned stays, only its text is cleared first.
  void escape() {
    if (prompt != null) {
      answer(yes: false);
      return;
    }
    if (isSearchPinned ? currentQuery().isNotEmpty : isSearching) {
      isSearching = false;
      return;
    }

    for (final place in navigation.places) {
      final node = UiNode(place.node);
      if (node.isModal) {
        cancelFlow(place.node);
      } else if (node.isClosable) {
        navigation.close(place.node);
      } else {
        continue;
      }
      _onNavigated();
      return;
    }
  }

  // ...........................................................................
  /// Can [back] go anywhere? At the start of the app it cannot.
  bool get canGoBack => _hasUserOpened || _wayBack != null;

  // ...........................................................................
  /// Goes back one level, as the back button of a phone does: it says no to a
  /// question, ends a search the user has opened, and else does what the left
  /// corner button does. Returns false at the start of the app.
  bool back() {
    final wayBack = _hasUserOpened ? escape : _wayBack;
    wayBack?.call();
    return wayBack != null;
  }

  // ######################
  // Search
  // ######################

  // ...........................................................................
  /// Is the search field shown?
  bool get isSearching => _isSearchOpened || isSearchPinned;

  // ...........................................................................
  /// Shows or hides the search field. Hiding it clears the text. One that is
  /// pinned stays and is only cleared.
  set isSearching(bool value) => _search(isOpen: value, takesFocus: value);

  // ...........................................................................
  /// Does the place renting the search keep the field open? See
  /// [UiKey.isPinned].
  bool get isSearchPinned => _pins(rents[UiSlot.search]?.value);

  // ...........................................................................
  /// Does the search field take the focus when it is shown? One the user has
  /// opened does. One that is open because its place wants it does not: on a
  /// phone the keyboard would cover the place.
  bool get searchTakesFocus => _searchTakesFocus;
  bool _searchTakesFocus = false;

  /// The place renting the search right now
  Tree<Json>? get _tenantOfSearch {
    final rent = rents[UiSlot.search];
    return rent == null || rent.isEmpty ? null : rent.place.node;
  }

  /// Shows the search field without giving it the focus, as a place does that
  /// rents it with `searchIsOpen`. For a place that rents the search only while
  /// it is shown, and moves on without the shell.
  void openSearch() => _search(isOpen: true, takesFocus: false);

  /// The place the search field was shown or hidden for
  Tree<Json>? _searchTenant;

  // ...........................................................................
  void _search({required bool isOpen, required bool takesFocus}) {
    _searchTakesFocus = takesFocus;
    _searchTenant = _tenantOfSearch;
    UiNode(tree).setLive(UiLive.isSearching, isOpen ? true : null);
    if (!isOpen) {
      onQuery('');
    }
  }

  // ...........................................................................
  /// What is typed belongs to the place renting the search. Where another place
  /// rents it, a running search ends, and that place says whether the field is
  /// open.
  void _updateSearch() {
    final tenant = _tenantOfSearch;
    if (identical(tenant, _searchTenant)) {
      return;
    }
    if (_isSearchOpened || _isPinnedBy(_searchTenant)) {
      isSearching = false;
    }
    _searchTenant = tenant;

    final value = rents[UiSlot.search]?.value;
    if (value is Json && value[UiKey.isOpen] == true) {
      _search(isOpen: true, takesFocus: false);
    }
  }

  // ...........................................................................
  bool get _isSearchOpened => UiNode(tree).live[UiLive.isSearching] == true;

  // ...........................................................................
  static bool _pins(Object? search) =>
      search is Json && search[UiKey.isPinned] == true;

  // ...........................................................................
  /// Does a place that rented the search keep the field open? The user may have
  /// left it already, so it is not found among the rents.
  static bool _isPinnedBy(Tree<Json>? place) {
    if (place == null) {
      return false;
    }
    final live = UiNode(place).live[UiLive.rents] as Json?;
    return _pins(live?[UiSlot.search] ?? place.data[UiSlot.search]);
  }

  /// Is called with the text the user searches for
  void Function(String query) onQuery = (_) {};

  /// Asks for the text the user searches for
  String Function() currentQuery = () => '';

  // ######################
  // Help
  // ######################

  // ...........................................................................
  /// The element the user has touched last
  Tree<Json>? get focused {
    final path = UiNode(tree).live[UiLive.focus] as String?;
    return path == null ? null : tree.childByPathOrNull(path);
  }

  // ...........................................................................
  /// Shows the help of [element] because it was tapped. It stays until the
  /// user goes somewhere else or touches another element.
  void focus(Tree<Json>? element) {
    _tapped = element;
    _writeFocus(element);
  }

  // ...........................................................................
  /// Shows the help of [element] while the mouse is over it. Null brings
  /// back what was shown before.
  void hover(Tree<Json>? element) => _writeFocus(element ?? _tapped);

  // ######################
  // Private
  // ######################

  List<String> _languages;
  final SlotResolver _resolver;

  /// The history of a place lives as long as the place does. A place that
  /// was removed keeps it while an undo step can still bring it back.
  final Expando<UndoHistory> _histories = Expando();
  List<Tree<Json>> _openFlows = const [];

  /// The places the data belong to that were changed first in an open flow
  final Expando<Tree<Json>> _owners = Expando();

  /// Who has opened the flows that are open
  final Map<Tree<Json>, _FlowCall> _calls = {};
  ActionContext? _prompt;
  Tree<Json>? _tapped;
  bool _isEditing = false;

  /// Was the history cleared by the change that is being made?
  bool _isChangeDropped = false;
  String? _lastPosition;

  // ...........................................................................
  static bool _isAppData(String dataPath) =>
      !dataPath.startsWith(UiKey.route) && !dataPath.startsWith(UiKey.live);

  // ...........................................................................
  UndoHistory _historyOf(Tree<Json> place) =>
      _histories[place] ??= UndoHistory();

  // ...........................................................................
  void _clearHistoriesBelow(Tree<Json> place) {
    _histories[place] = null;
    place.children.forEach(_clearHistoriesBelow);
  }

  // ...........................................................................
  /// The place the data belong to a step has changed, or null if none of the
  /// places above them keeps a history
  static Tree<Json>? _ownerOf(UndoStep step) => switch (step.place) {
    null => null,
    final changed => UiNode(changed).upwards.where(_keepsHistory).firstOrNull,
  };

  // ...........................................................................
  static bool _keepsHistory(Tree<Json> place) => UiNode(place).hasUndo;

  // ...........................................................................
  /// The place whose history is used: the first one having one. A modal
  /// place always has one, so that it can be cancelled.
  Tree<Json> get _undoPlace => navigation.places
      .map((e) => e.node)
      .firstWhere(_hasHistory, orElse: () => tree);

  // ...........................................................................
  /// The place a child workflow hands its changes over to. A sheet may lie over
  /// a place it does not belong to. So what is changed in it goes to the flow
  /// below, else to the place the data belong to.
  /// - [below] The flows that were open below
  Tree<Json>? _undoPlaceBelow(
    Tree<Json> flow, {
    required Iterable<Tree<Json>> below,
  }) {
    final above = flow.ancestors();
    return above.any((e) => UiNode(e).isSheet)
        ? below.firstOrNull ?? _owners[flow]
        : above.where(_hasHistory).firstOrNull;
  }

  // ...........................................................................
  static bool _hasHistory(Tree<Json> place) =>
      UiNode(place).hasUndo || UiNode(place).isModal;

  // ...........................................................................
  /// The place that offers an action right now, or null if nobody does
  Tree<Json>? _placeOffering(String id, Tree<Json>? place) {
    const answers = {'prompt.yes', 'prompt.no'};
    if (prompt != null || answers.contains(id)) {
      return prompt != null && answers.contains(id) ? tree : null;
    }

    bool isMeant(Tree<Json> candidate) =>
        place == null || identical(candidate, place);
    bool leadsTo(Object? action, Tree<Json> at) =>
        action == id ||
        ((actions[action]?.children.contains(id) ?? false) &&
            blockedBy(action! as String, at) == null);
    bool names(Object? value, Tree<Json> at) => switch (value) {
      {UiKey.action: final String action} => leadsTo(action, at),
      {UiKey.progress: true} => id == StepsPage.action,
      // The groups of a menu are lists as well
      List() => value.any((e) => e is List ? names(e, at) : leadsTo(e, at)),
      _ => false,
    };

    final renting = rents.values
        .where((e) => names(e.value, e.place.node))
        .map((e) => e.place.node);
    final places = navigation.places;
    final shown = {for (final e in places) e.active, ...places.visible};
    final withButton = shown.where(
      (e) => elementsOf(e).any((i) => leadsTo(i.data[UiKey.action], e)),
    );

    return [...renting, ...withButton].where(isMeant).firstOrNull;
  }

  // ...........................................................................
  void _dropPrompt() {
    _prompt = null;
    UiNode(tree).setLive(UiLive.prompt, null);
  }

  // ...........................................................................
  /// The region of a place, null for the main one, with the page it shows
  Map<Tree<Json>?, Tree<Json>> _openPages() => {
    for (final place in navigation.places)
      if (identical(place.node, place.active))
        UiNode(place.node).region: place.node,
  };

  // ...........................................................................
  /// Brings back what was there before a flow was opened
  void _returnFrom(Tree<Json> flow, _FlowCall call) {
    call.opened.forEach(navigation.close);
    for (final page in call.pages) {
      // The flow may have removed it
      if (identical(page.root, tree)) {
        navigation.open(page);
      }
    }
    _onNavigated();
  }

  // ...........................................................................
  /// Does a question wait, or has the user opened the search?
  bool get _hasUserOpened =>
      prompt != null || (isSearching && searchTakesFocus);

  // ...........................................................................
  /// What leads back from where the user is. Null at the start of the app: the
  /// left corner button does something else there, if there is one.
  void Function()? get _wayBack {
    final left = rents[UiSlot.navLeft];
    if (left?.value case {UiKey.action: final String action}
        when _isAwayFromStart(left!.place)) {
      return () => run(action, place: left.place.node);
    }

    // A place without that button must not lock the user in
    final places = navigation.places;
    if (places.any((e) => _liesOver(e.node))) {
      return escape;
    }
    final above = navigation.above(places.last.active);
    return above == null ? null : () => navigate(above.path);
  }

  // ...........................................................................
  bool _isAwayFromStart(Place place) =>
      UiNode(place.node).upwards.any(_liesOver) ||
      navigation.above(place.active) != null ||
      UiNode(place.node).kind == UiKind.workflow &&
          !UiFlow(place.node).isAtFirst;

  // ...........................................................................
  static bool _liesOver(Tree<Json> node) =>
      UiNode(node).isModal || UiNode(node).isClosable;

  // ...........................................................................
  void _writeFocus(Tree<Json>? element) =>
      UiNode(tree).setLive(UiLive.focus, element?.path);

  // ...........................................................................
  /// Keeps focus, visited steps and histories in line with the position.
  /// Call it whenever the position may have changed.
  void onPositionChange() => _onNavigated();

  // ...........................................................................
  void _onNavigated() {
    final position =
        navigation.uri.replace(query: '').path +
        navigation.positions.toString();
    if (position == _lastPosition) {
      return;
    }
    _lastPosition = position;

    // A question belongs to the place it was asked at
    if (prompt != null) {
      _dropPrompt();
    }
    _updateSearch();

    focus(null);
    _updateFlows();
    final places = [for (final place in navigation.places) place.node];
    for (final place in places) {
      if (UiNode(place).kind == UiKind.workflow) {
        UiFlow(place).markVisited();
      }
    }
    _forgetCalls(except: places);
  }

  // ...........................................................................
  /// Forgets who has opened a flow that was left, and what it was opened with
  void _forgetCalls({required List<Tree<Json>> except}) {
    for (final flow in _calls.keys.toList()) {
      if (!except.contains(flow)) {
        _calls.remove(flow);
        UiNode(flow)
          ..setLive(UiLive.start, null)
          ..setLive(UiLive.result, null);
      }
    }
  }

  // ...........................................................................
  /// Starts a history for each modal place that was opened, and hands the
  /// changes of those that were left over to the place below. Nothing a user
  /// has entered gets lost by leaving a place without cancelling it.
  void _updateFlows() {
    final open = [for (final place in navigation.places.modal) place.node];

    final before = _openFlows;
    final closed = before.where((e) => !open.contains(e)).toList();
    final opened = open.where((e) => !before.contains(e)).toList();
    _openFlows = open;

    for (final flow in closed) {
      final step = _histories[flow]?.takeAll();
      final below = _undoPlaceBelow(
        flow,
        below: before.skip(before.indexOf(flow) + 1),
      );
      _histories[flow] = null;
      _owners[flow] = null;
      if (step != null && below != null) {
        _historyOf(below).add(step);
      }
      UiNode(flow)
        ..setLive(UiLive.visited, null)
        ..setLive(UiLive.result, null);
    }

    // However the user got there, a flow starts with what it has prepared
    for (final flow in opened.reversed) {
      final onStart = flow.data[UiKey.onStart] as String?;
      if (onStart != null) {
        edit(
          () => actions[onStart]!.run(ActionContext(shell: this, place: flow)),
        );
      }
    }
  }
}

// #############################################################################
/// Who has opened a flow
class _FlowCall {
  const _FlowCall({
    required this.opened,
    required this.pages,
    required this.onResult,
  });

  /// The overlays and sheets that were opened with the flow
  final List<Tree<Json>> opened;

  /// The pages to go back to, the one of the region of the flow first
  final List<Tree<Json>> pages;

  /// Takes what the flow hands back
  final void Function(Object? result)? onResult;
}

// #############################################################################
/// Limits what outside code may do with the shell
class ShellAccess {
  /// Constructor
  /// - [isReadOnly] Refuses every command
  /// - [allowedActions] The ids of the actions that may be run. Null allows
  ///   all of them. The list holds for running actions only: opening places
  ///   and setting values stay possible, and an action on the list does all
  ///   it stands for. `flow.confirm` finishes the workflow, `prompt.yes`
  ///   carries out what was asked.
  const ShellAccess({this.isReadOnly = false, this.allowedActions});

  /// Is every command refused?
  final bool isReadOnly;

  /// The ids of the actions that may be run
  final Set<String>? allowedActions;

  // ...........................................................................
  /// Returns why a command is refused, or null if it is allowed.
  /// - [action] The id of the action to be run, if the command runs one
  ShellText? refusalOf({String? action}) {
    final isAllowed =
        !isReadOnly &&
        (action == null || (allowedActions?.contains(action) ?? true));
    return isAllowed ? null : ShellText.notAllowedFromOutside;
  }
}
