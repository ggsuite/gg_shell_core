// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:gg_json/gg_json.dart';
import 'package:gg_tree/gg_tree.dart';

import '../ui_tree/ui_node.dart';

// #############################################################################
/// The status of a step
enum StepStatus {
  /// The user is here
  current,

  /// The step is finished
  done,

  /// Something is wrong with what was entered
  problem,

  /// The user has not been here yet
  pending,
}

// #############################################################################
/// Reads a workflow: the steps, and where the user is. For a child workflow or
/// a dialog also what it was opened with, and what it hands back.
extension type const UiFlow(Tree<Json> workflow) {
  // ...........................................................................
  /// The steps that are not skipped, in order
  List<Tree<Json>> get steps =>
      UiNode(workflow).childrenOf(UiKind.step).where(isStepVisible).toList();

  // ...........................................................................
  /// The step the user is at
  Tree<Json>? get current {
    final route = workflow.data[UiKey.route] as Json?;
    final key = route?['active'] as String?;
    return key == null ? null : workflow.childByKey(key);
  }

  // ...........................................................................
  /// The position of the current step among the visible ones
  int get index => steps.indexWhere((e) => identical(e, current));

  /// Is the user at the first step?
  bool get isAtFirst => index <= 0;

  /// Is the user at the last step?
  bool get isAtLast => index == steps.length - 1;

  /// The step after the current one
  Tree<Json>? get next => steps.elementAtOrNull(index + 1);

  /// The step before the current one
  Tree<Json>? get previous => index > 0 ? steps[index - 1] : null;

  // ...........................................................................
  /// The keys of the steps the user has been at
  List<String> get visited =>
      ((UiNode(workflow).live[UiLive.visited] as List?) ?? const [])
          .cast<String>();

  // ...........................................................................
  /// Remembers that the user has been at the current step
  void markVisited() {
    final key = current?.key;
    if (key != null && !visited.contains(key)) {
      UiNode(workflow).setLive(UiLive.visited, <String>[...visited, key]);
    }
  }

  // ...........................................................................
  /// What the workflow was opened with, see `Shell.openFlow`. Its `onStart`
  /// reads it. Null if somebody else has opened it, e.g. a link.
  Object? get start => UiNode(workflow).live[UiLive.start];

  /// What the workflow hands back when it is confirmed. Its `onConfirm` sets
  /// it, or whoever calls `Shell.confirmFlow`.
  Object? get result => UiNode(workflow).live[UiLive.result];
  set result(Object? value) => UiNode(workflow).setLive(UiLive.result, value);

  // ...........................................................................
  /// Returns the status of a step.
  /// - [reported] What the app says about the step: `done`, `problem` or
  ///   `pending`. Without it a visited step is done.
  StepStatus statusOf(Tree<Json> step, String? reported) {
    if (identical(step, current)) {
      return StepStatus.current;
    }
    if (!visited.contains(step.key)) {
      return StepStatus.pending;
    }
    return switch (reported) {
      'problem' => StepStatus.problem,
      'pending' => StepStatus.pending,
      _ => StepStatus.done,
    };
  }
}

// .............................................................................
/// Returns false while the condition of a step does not hold
bool isStepVisible(Tree<Json> step) => !UiNode(step).isHidden;
