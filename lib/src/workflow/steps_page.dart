// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:gg_json/gg_json.dart';
import 'package:gg_tree/gg_tree.dart';

import '../ui_tree/ui.dart';
import '../ui_tree/ui_node.dart';

// #############################################################################
/// The page with all steps of a workflow. It lies in a sheet over the workflow,
/// so it has an address, and closing it changes nothing.
///
/// A runtime adds it to every workflow, see [StepsPage.addTo]. The steps are
/// drawn by the look.
abstract final class StepsPage {
  /// The id of the view that shows the steps
  static const view = 'shell.steps';

  /// The id of the action that opens and closes the page
  static const action = 'workflow.steps';

  /// The key of the page within its sheet
  static const key = 'all';

  // ...........................................................................
  /// Gives each workflow in [tree] that has several steps such a page
  /// - [label] and [help] What the page is called, and what it is for
  static void addTo(Tree<Json> tree, {required Object label, Object? help}) {
    final workflows = tree.lsNodesWhere(
      (e) => UiNode(e).kind == UiKind.workflow && of(e) == null,
    );
    for (final workflow in workflows.toList()) {
      if (UiNode(workflow).childrenOf(UiKind.step).length > 1) {
        workflow.addChildren([_build(workflow, label, help)]);
      }
    }
  }

  // ...........................................................................
  /// The page of a workflow, or null if it has none
  static Tree<Json>? of(Tree<Json> workflow) =>
      workflow.childByPathOrNull('${_sheetKeyOf(workflow)}/$key');

  // ...........................................................................
  /// The workflow whose steps [place] shows, or null if it is another page
  static Tree<Json>? workflowOf(Tree<Json> place) {
    final workflow = place.parent?.parent;
    final isStepsPage =
        workflow != null &&
        UiNode(workflow).kind == UiKind.workflow &&
        identical(of(workflow), place);
    return isStepsPage ? workflow : null;
  }

  // ######################
  // Private
  // ######################

  /// The key is a part of the address. Two workflows may be open at the same
  /// time, so it names the workflow.
  static String _sheetKeyOf(Tree<Json> workflow) => '${workflow.key}Steps';

  // ...........................................................................
  static Tree<Json> _build(Tree<Json> workflow, Object label, Object? help) =>
      Ui.sheet(
        _sheetKeyOf(workflow),
        label: label,
        children: [
          Ui.page(
            key,
            label: label,
            help: help,
            view: view,
            rents: rent(
              navRight: false,
              toolbar: const [],
              search: false,
              crumb: false,
            ),
          ),
        ],
      );
}
