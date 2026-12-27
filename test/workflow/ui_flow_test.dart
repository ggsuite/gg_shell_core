// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:gg_json/gg_json.dart';
import 'package:gg_shell_core/gg_shell_core.dart';
import 'package:gg_tree/gg_tree.dart';
import 'package:test/test.dart';

import '../garden.dart';

void main() {
  late Tree<Json> tree;
  late UiFlow flow;
  setUp(() {
    tree = gardenTree();
    flow = UiFlow(tree.childByPath('/plan/setup'));
  });

  void open(String step) =>
      TreeNavigation(tree).open(flow.workflow.childByKey(step)!);

  group('UiFlow', () {
    test('leaves out steps whose condition does not hold', () {
      expect(flow.steps.map((e) => e.key), ['source', 'taps', 'days']);
      tree.childByPath('/plan').set('./#values/source', 'can');
      expect(flow.steps.map((e) => e.key), ['source', 'days']);
    });

    test('knows where the user is', () {
      expect(flow.current, isNull);
      open('source');
      expect(flow.isAtFirst, isTrue);
      expect(flow.previous, isNull);
      expect(flow.next?.key, 'taps');
      open('days');
      expect(flow.isAtLast, isTrue);
      expect(flow.previous?.key, 'taps');
      expect(flow.next, isNull);
    });

    test('statusOf(step, reported) depends on where the user has been', () {
      flow.markVisited();
      expect(flow.visited, isEmpty);
      open('source');
      flow
        ..markVisited()
        ..markVisited();
      expect(flow.visited, ['source']);
      final source = flow.steps.first;
      expect(flow.statusOf(source, null), StepStatus.current);
      open('taps');
      expect(flow.statusOf(source, null), StepStatus.done);
      expect(flow.statusOf(source, 'problem'), StepStatus.problem);
      expect(flow.statusOf(source, 'pending'), StepStatus.pending);
      expect(flow.statusOf(flow.steps.last, null), StepStatus.pending);
    });

    test('start and result are what a flow was given and hands back', () {
      final tap = tree.childByPath('/plan/setup/taps/addTap');
      expect(UiFlow(tap).start, isNull);
      UiNode(tap).setLive(UiLive.start, {'at': 'well'});
      expect(UiFlow(tap).start, {'at': 'well'});
      UiFlow(tap).result = 3;
      expect(UiFlow(tap).result, 3);
      UiFlow(tap).result = null;
      expect(UiFlow(tap).result, isNull);
    });
  });
}
