// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:gg_json/gg_json.dart';
import 'package:gg_tree/gg_tree.dart';

import 'shell.dart';

// #############################################################################
/// What an action works on
class ActionContext {
  /// Constructor
  const ActionContext({required this.shell, required this.place});

  /// The shell the action was started in
  final Shell shell;

  /// The place that offers the action
  final Tree<Json> place;
}

// #############################################################################
/// Something the user can do. The UI tree refers to it by an id.
class ShellAction {
  /// Constructor
  /// - [icon] The id of an icon
  /// - [label] and [help] Texts in several languages
  /// - [run] Does it. An action with [children] may do nothing itself.
  /// - [blockedBy] Returns why the action is not possible right now, or null
  /// - [confirmation] A question. The action destroys something, so it only
  ///   runs after the user has answered it with yes.
  /// - [isDestructive] Marks an action that destroys something without asking,
  ///   e.g. because it can be undone or because it asks in its own way
  /// - [children] The ids of the actions of a second menu
  const ShellAction({
    required this.icon,
    required this.label,
    this.help,
    this.run = _doNothing,
    this.blockedBy,
    this.confirmation,
    this.isActive,
    this._isDestructive = false,
    this.children = const [],
  });

  /// The id of an icon
  final String icon;

  /// The name of the action
  final Object label;

  /// Explains the action
  final Object? help;

  /// Does it
  final void Function(ActionContext context) run;

  /// Returns why the action is not possible right now, or null if it is
  final Object? Function(ActionContext context)? blockedBy;

  /// The question to be answered before something is destroyed
  final Object? confirmation;

  /// Returns true while what the action switches on is on
  final bool Function(ActionContext context)? isActive;

  /// The ids of the actions this one opens a second menu with. They are offered
  /// where this action is, as long as it is not blocked. Children of children
  /// are not shown.
  final List<String> children;

  /// Does the action destroy something? One with a [confirmation] always does.
  bool get isDestructive => _isDestructive || confirmation != null;
  final bool _isDestructive;

  // ...........................................................................
  /// Returns the same action with other [children]
  ShellAction withChildren(List<String> children) => ShellAction(
    icon: icon,
    label: label,
    help: help,
    run: run,
    blockedBy: blockedBy,
    confirmation: confirmation,
    isActive: isActive,
    isDestructive: _isDestructive,
    children: children,
  );

  // ...........................................................................
  static void _doNothing(ActionContext context) {}
}
