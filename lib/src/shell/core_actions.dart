// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import '../workflow/steps_page.dart';
import '../workflow/ui_flow.dart';
import 'shell_action.dart';
import 'shell_texts.dart';

// .............................................................................
/// The actions every shell has.
/// - [texts] What they are called
Map<String, ShellAction> coreActionsOf(ShellTexts texts) => {
  'nav.up': ShellAction(
    icon: 'chevronLeft',
    label: texts[ShellText.back],
    run: (c) {
      final above = c.shell.navigation.above(c.place);
      if (above != null) {
        c.shell.navigation.open(above);
      }
    },
  ),
  'nav.close': ShellAction(
    icon: 'x',
    label: texts[ShellText.close],
    run: (c) => c.shell.navigation.close(c.place),
  ),
  'workflow.back': ShellAction(
    icon: 'arrowLeft',
    label: texts[ShellText.stepBack],
    run: (c) {
      final step = UiFlow(c.place).previous;
      if (step != null) {
        c.shell.navigation.open(step);
      }
    },
  ),
  'workflow.leave': ShellAction(
    icon: 'chevronLeft',
    label: texts[ShellText.leaveWorkflow],
    run: (c) => c.shell.leaveFlow(c.place),
  ),
  StepsPage.action: ShellAction(
    // The dots of the workflow are its button. So no look has to bring an icon.
    icon: 'check',
    label: texts[ShellText.allSteps],
    help: texts[ShellText.allStepsHelp],
    blockedBy: (c) =>
        StepsPage.of(c.place) == null ? texts[ShellText.noSuchPlace] : null,
    isActive: _isStepsPageOpen,
    run: (c) {
      final page = StepsPage.of(c.place)!;
      _isStepsPageOpen(c)
          ? c.shell.navigation.close(page)
          : c.shell.navigation.open(page);
    },
  ),
  'workflow.next': ShellAction(
    icon: 'arrowRight',
    label: texts[ShellText.stepOn],
    blockedBy: _reasonOfStep,
    run: (c) {
      final step = UiFlow(c.place).next;
      if (step != null) {
        c.shell.navigation.open(step);
      }
    },
  ),
  'flow.cancel': ShellAction(
    icon: 'x',
    label: texts[ShellText.cancel],
    help: texts[ShellText.cancelHelp],
    run: (c) => c.shell.cancelFlow(c.place),
  ),
  'flow.confirm': ShellAction(
    icon: 'check',
    label: texts[ShellText.ok],
    blockedBy: _reasonOfFlow,
    run: (c) => c.shell.confirmFlow(c.place),
  ),
  'undo': ShellAction(
    icon: 'undo2',
    label: texts[ShellText.undo],
    blockedBy: (c) => c.shell.canUndo ? null : texts[ShellText.nothingToUndo],
    run: (c) => c.shell.undo(),
  ),
  'redo': ShellAction(
    icon: 'redo2',
    label: texts[ShellText.redo],
    blockedBy: (c) => c.shell.canRedo ? null : texts[ShellText.nothingToRedo],
    run: (c) => c.shell.redo(),
  ),
  'prompt.yes': ShellAction(
    icon: 'check',
    label: texts[ShellText.yes],
    run: (c) => c.shell.answer(yes: true),
  ),
  'prompt.no': ShellAction(
    icon: 'x',
    label: texts[ShellText.no],
    run: (c) => c.shell.answer(yes: false),
  ),
  'search': ShellAction(
    icon: 'search',
    label: texts[ShellText.search],
    isActive: (c) => c.shell.isSearching,
    run: (c) => c.shell.isSearching = !c.shell.isSearching,
  ),
};

// .............................................................................
bool _isStepsPageOpen(ActionContext context) {
  final page = StepsPage.of(context.place);
  return context.shell.navigation.places.any((e) => identical(e.node, page));
}

// .............................................................................
/// Why the user cannot go on from the current step of a workflow
Object? _reasonOfStep(ActionContext context) {
  final step = UiFlow(context.place).current;
  return step == null ? null : context.shell.reportOf(step)?.blockedBy;
}

// .............................................................................
/// Why a workflow cannot be finished: the first of its steps that is not
/// complete, wherever the user is. A dialog has no steps and is never blocked.
Object? _reasonOfFlow(ActionContext context) =>
    UiFlow(context.place).steps
        .map((step) => context.shell.reportOf(step)?.blockedBy)
        .nonNulls
        .firstOrNull;
