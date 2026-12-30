// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:gg_json/gg_json.dart';
import 'package:gg_tree/gg_tree.dart';

import '../ui_tree/ui_node.dart';
import '../ui_tree/ui_text.dart';
import '../ui_tree/ui_value.dart' as ui show elementsOf;
import '../ui_tree/ui_value.dart';
import '../workflow/steps_page.dart';
import '../workflow/ui_flow.dart';
import 'place.dart';
import 'shell.dart';
import 'shell_action.dart';
import 'shell_texts.dart';
import 'slot_resolver.dart';

// #############################################################################
/// Reads what the shell shows right now as JSON.
///
/// The widgets of the shell show it, and code outside reads the same. Texts
/// are given in the language asked for, whatever the screen shows.
class ShellReader {
  /// Constructor
  /// - [languages] By default the languages of the user
  ShellReader(this.shell, {List<String>? languages})
    : _languages = languages ?? shell.languages,
      _places = shell.navigation.places,
      _rents = shell.rents;

  /// The shell to be read
  final Shell shell;

  // ######################
  // Slots
  // ######################

  // ...........................................................................
  /// What is shown in the slots
  Json get slots => {
    UiSlot.navLeft: _button(UiSlot.navLeft),
    UiSlot.navRight: _button(UiSlot.navRight),
    UiSlot.icon: _valueOf(UiSlot.icon),
    UiSlot.title: _title,
    UiSlot.subtitle: _subtitle,
    UiSlot.toolbar: _toolbar(UiSlot.toolbar),
    UiSlot.toolbarGlobal: _toolbar(UiSlot.toolbarGlobal),
    UiSlot.menu: _menu(UiSlot.menu),
    UiSlot.menuGlobal: _menu(UiSlot.menuGlobal),
    UiSlot.search: _search,
    UiSlot.help: _help,
  };

  // ...........................................................................
  /// Which place rents which slot, and how
  Json get origins => {
    for (final MapEntry(:key, :value) in _rents.entries)
      key: '${value.place.node.path} (${value.by.name})',
  };

  // ######################
  // Workflow
  // ######################

  // ...........................................................................
  /// The steps of the workflow the user is in, or null
  Json? get workflow {
    final place = _places.firstOf(UiKind.workflow);
    return place == null
        ? null
        : {
            'path': place.node.path,
            'label': _text(UiNode(place.node).label),
            'steps': _stepsOf(place.node),
          };
  }

  // ######################
  // Screen
  // ######################

  // ...........................................................................
  /// Everything that is shown, as one document
  Json get screen => {
    'uri': '${shell.navigation.uri}',
    'positions': shell.navigation.positions,
    'slots': slots,
    'workflow': ?workflow,
    'prompt': ?prompt,
    'places': [for (final place in _places.visible) _describe(place)],
  };

  // ...........................................................................
  /// The question waiting for an answer
  Json? get prompt {
    final prompt = shell.prompt;
    return prompt == null
        ? null
        : {...prompt, 'question': _text(prompt['question'])};
  }

  // ...........................................................................
  /// Describes a control for somebody who does not see it
  Json describeElement(Tree<Json> element) {
    final node = UiNode(element);
    final value = UiValue(element);
    final inheritedFrom = value.inheritedFrom;
    final action = element.data[UiKey.action] as String?;

    return {
      'path': element.path,
      'label': _text(node.label),
      if (node.help != null) 'help': _text(node.help),
      'control': ?value.control,
      if (action != null)
        // The action works on the place the button is on
        ..._describeAction(action, element.parent!)
      else if (value.control != null) ...{
        'value': value.value,
        if (inheritedFrom != null)
          'inheritedFrom': _text(UiNode(inheritedFrom).label),
        for (final limit in [
          UiKey.min,
          UiKey.max,
          UiKey.step,
          UiKey.unit,
          UiKey.maxLength,
        ])
          limit: ?element.data[limit],
        if (value.control == UiControl.choice)
          'options': [
            for (final option in value.options)
              {
                'value': option[UiKey.value],
                'label': _text(option[UiKey.label] ?? option[UiKey.value]),
              },
          ],
      },
    };
  }

  // ...........................................................................
  /// The controls of a place: its own ones, and those of the data it shows
  static Iterable<Tree<Json>> elementsOf(Tree<Json> place) =>
      ui.elementsOf(place);

  // ######################
  // Private
  // ######################

  final List<String> _languages;
  final List<Place> _places;
  final Map<String, SlotRent> _rents;

  // ...........................................................................
  String _text(Object? value) => pickText(value, _languages);

  // ...........................................................................
  Object? _valueOf(String slot) {
    final rent = _rents[slot];
    return rent == null || rent.isEmpty ? null : rent.value;
  }

  // ...........................................................................
  Json? _button(String slot) {
    final value = _valueOf(slot) as Json?;
    final action = value?[UiKey.action] as String?;
    return action == null
        ? null
        : {
            ..._describeAction(action, _rents[slot]!.place.node),
            // A place may show the action with another icon or name
            'icon': ?value![UiKey.icon],
            if (value[UiKey.label] != null) 'label': _text(value[UiKey.label]),
          };
  }

  // ...........................................................................
  List<Json> _toolbar(String slot) =>
      _describeAll((_valueOf(slot) as List?) ?? const [], slot);

  // ...........................................................................
  /// The groups of a menu. One without an action is left out.
  List<List<Json>> _menu(String slot) => [
    for (final group in (_valueOf(slot) as List?) ?? const [])
      _describeAll(group as List, slot),
  ].where((e) => e.isNotEmpty).toList();

  // ...........................................................................
  List<Json> _describeAll(List<Object?> ids, String slot) => [
    for (final id in ids.cast<String>())
      if (id != 'search' || _canOpenSearch)
        _describeAction(id, _rents[slot]!.place.node),
  ];

  // ...........................................................................
  /// Without a place renting the search there is nothing to be opened, and a
  /// field that is pinned is always open
  bool get _canOpenSearch {
    final search = _valueOf(UiSlot.search) as Json?;
    return search != null && search[UiKey.isPinned] != true;
  }

  // ...........................................................................
  /// - [withChildren] False for the actions of a second menu, which have none
  Json _describeAction(
    String id,
    Tree<Json> place, {
    bool withChildren = true,
  }) {
    final action = shell.actions[id];
    final context = ActionContext(shell: shell, place: place);
    final reason = action?.blockedBy?.call(context);

    return {
      'action': id,
      'place': place.path,
      'icon': action?.icon ?? 'circleHelp',
      'label': _text(action?.label ?? id),
      if (action?.help != null) 'help': _text(action!.help),
      'isEnabled': reason == null,
      if (reason != null) 'reason': _text(reason),
      if (action?.isActive?.call(context) ?? false) 'isActive': true,
      if (action?.isDestructive ?? false) 'isDestructive': true,
      if (withChildren && (action?.children.isNotEmpty ?? false))
        'children': [
          for (final child in action!.children)
            _describeAction(child, place, withChildren: false),
        ],
    };
  }

  // ...........................................................................
  String get _title => _filled(UiSlot.title, _valueOf(UiSlot.title));

  // ...........................................................................
  Json? get _subtitle {
    final value = _valueOf(UiSlot.subtitle);
    if (value == null) {
      return null;
    }

    final place = _rents[UiSlot.subtitle]!.place.node;
    final hasProgress = value is Json && value[UiKey.progress] == true;
    final action = !hasProgress
        ? null
        : value[UiKey.action] as String? ??
              (StepsPage.of(place) == null ? null : StepsPage.action);
    return {
      'text': _filled(UiSlot.subtitle, hasProgress ? value[UiKey.text] : value),
      if (hasProgress) 'steps': _stepsOf(place),
      if (action != null) 'action': _describeAction(action, place),
    };
  }

  // ...........................................................................
  Json? get _search {
    final value = _valueOf(UiSlot.search) as Json?;
    return value == null
        ? null
        : {
            'tenant': value[UiKey.tenant],
            'place': _rents[UiSlot.search]!.place.node.path,
            'hint': _text(value[UiKey.hint] ?? shell.texts[ShellText.search]),
            'isOpen': shell.isSearching,
            'takesFocus': shell.searchTakesFocus,
            if (value[UiKey.isPinned] == true) 'isPinned': true,
            if (value[UiKey.count] != null) 'count': _text(value[UiKey.count]),
          };
  }

  // ...........................................................................
  /// The help of the element the user has touched, else the one of the place
  Json? get _help {
    final focused = shell.focused;
    if (focused != null && UiNode(focused).help != null) {
      return {
        'label': _text(UiNode(focused).label),
        'text': _text(UiNode(focused).help),
        'path': focused.path,
      };
    }

    final rent = _rents[UiSlot.help];
    return rent == null || rent.isEmpty
        ? null
        : {
            'label': _text(UiNode(rent.place.node).label),
            'text': _text(rent.value),
            'path': rent.place.node.path,
          };
  }

  // ...........................................................................
  List<Json> _stepsOf(Tree<Json> workflow) {
    final flow = UiFlow(workflow);
    return [
      for (final step in flow.steps)
        {
          'path': step.path,
          'label': _text(UiNode(step).label),
          'status': flow.statusOf(step, shell.reportOf(step)?.status).name,
          if (shell.lockOf(step) case final reason?) 'lockedBy': _text(reason),
        },
    ];
  }

  // ...........................................................................
  /// Fills the placeholders of a text shown in a slot
  String _filled(String slot, Object? value) {
    final rent = _rents[slot];
    if (rent == null || value == null) {
      return '';
    }

    final Place(:node, :active) = rent.place;
    return fillText(
      _text(value),
      (name) => switch (name) {
        'self' => _text(UiNode(node).label),
        'label' => _text(UiNode(active).label),
        'crumbs' => _crumbs(from: node, to: active),
        // Everything else is app data of the active place
        _ => _text(active.getOrNull<Object>('#${UiKey.values}/$name')),
      },
    );
  }

  // ...........................................................................
  String _crumbs({required Tree<Json> from, required Tree<Json> to}) => [
    for (final place in to.ancestors(includeSelf: true, startAtRoot: true))
      if (_isCrumb(place, below: from)) _text(UiNode(place).label),
  ].join(' · ');

  // ...........................................................................
  static bool _isCrumb(Tree<Json> place, {required Tree<Json> below}) =>
      place.data[UiKey.crumb] != false &&
      UiNode(place).label != null &&
      place.ancestors(includeSelf: true).contains(below);

  // ...........................................................................
  Json _describe(Tree<Json> place) => {
    'path': place.path,
    'label': _text(UiNode(place).label),
    if (UiNode(place).help != null) 'help': _text(UiNode(place).help),
    if (place.data[UiKey.question] != null)
      'question': _text(place.data[UiKey.question]),
    'elements': [for (final e in elementsOf(place)) describeElement(e)],
    'leadsTo': [
      for (final target in _targetsOf(place))
        {'path': target.path, 'label': _text(UiNode(target).label)},
    ],
  };

  // ...........................................................................
  /// The places the user can open from [place]
  Iterable<Tree<Json>> _targetsOf(Tree<Json> place) sync* {
    final region = UiNode(place).region;
    final workflow = StepsPage.workflowOf(place);
    if (workflow != null) {
      yield* UiFlow(workflow).steps.where((e) => shell.lockOf(e) == null);
      return;
    }

    if (UiNode(place).kind == UiKind.item && region != null) {
      yield* region.lsNodesWhere(
        (e) => UiNode(e).kind == UiKind.item && !identical(e, place),
      );
      return;
    }

    const notOpened = {UiKind.element, UiKind.data, UiKind.region, UiKind.step};
    final beside = identical(place.parent, region)
        ? place.parent?.children ?? const <Tree<Json>>[]
        : const <Tree<Json>>[];
    yield* [
      ...place.children,
      ...beside,
    ].where((e) => !identical(e, place) && !notOpened.contains(UiNode(e).kind));
  }
}
