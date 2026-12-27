// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:gg_json/gg_json.dart';
import 'package:gg_shell_core/gg_shell_core.dart';
import 'package:gg_tree/gg_tree.dart';
import 'package:test/test.dart';

import '../greenhouse.dart';

void main() {
  late Shell shell;
  setUp(() => shell = greenhouseShell());

  Tree<Json> at(String path) => shell.tree.childByPath(path);
  String uri() => '${shell.navigation.uri}';
  Json slots() => ShellReader(shell).slots;
  Json dots() => slots()['subtitle'] as Json;

  group('StepsPage', () {
    test('addTo(tree) gives it to every workflow with several steps', () {
      final page = StepsPage.of(at('/plan/setup'))!;
      expect(page.path, '/plan/setup/setupSteps/all');
      expect(StepsPage.workflowOf(page), same(at('/plan/setup')));
      expect(StepsPage.of(at('/hoses/wizard')), isNotNull);
      for (final other in ['/', '/plan', '/beds/area/soil', '/hoses/list']) {
        expect(StepsPage.workflowOf(at(other)), isNull, reason: other);
      }

      // Once is enough
      final count = shell.tree.lsNodes().length;
      StepsPage.addTo(shell.tree, label: 'Again');
      expect(shell.tree.lsNodes().length, count);

      final short = Ui.workflow(
        'short',
        label: 'Short',
        steps: [Ui.step('one', label: 'One', help: 'O')],
      );
      StepsPage.addTo(short, label: 'All');
      expect(StepsPage.of(short), isNull);
    });

    test('is a tree without mistakes', () {
      final check = UiCheck(
        shell.tree,
        actions: shell.actions.keys.toSet(),
        languages: ['en', 'de', 'fr'],
      );
      expect(check.errors, isEmpty);
      expect(
        check.missingTranslations.where((e) => e.contains('Steps')),
        isEmpty,
      );
    });

    test('is opened and closed by the action of the dots', () {
      shell.navigate('/plan/setup/hose');
      expect((dots()['action'] as Json)['action'], StepsPage.action);
      expect((dots()['action'] as Json)['label'], 'All steps');
      expect(dots()['action'], isNot(contains('isActive')));

      expect(shell.run(StepsPage.action).isOk, isTrue);
      expect(uri(), '/plan/setup/hose?setupSteps=all');
      expect(slots()['title'], 'All steps');
      expect((slots()['navLeft'] as Json)['action'], 'nav.close');
      expect(slots()['navRight'], isNull);
      expect(slots()['toolbar'], isEmpty);
      expect((slots()['help'] as Json)['text'], startsWith('Tap a step'));

      // The dots of the workflow stay, and close it again
      expect(dots()['text'], 'Setup');
      expect((dots()['action'] as Json)['isActive'], isTrue);
      shell.run(StepsPage.action);
      expect(uri(), '/plan/setup/hose');

      shell
        ..run(StepsPage.action)
        ..run('nav.close');
      expect(uri(), '/plan/setup/hose');
    });

    test('can be opened by a link', () {
      shell.navigate('/plan/setup/days?setupSteps=all');
      expect(slots()['title'], 'All steps');
    });

    test('is missing where nobody has added it', () {
      final shell = Shell(
        tree: Ui.workflow(
          'plan',
          label: 'Plan',
          steps: [
            for (final key in ['a', 'b']) Ui.step(key, label: key, help: key),
          ],
        ),
        navigation: TreeNavigation(Ui.data('x')),
        actions: coreActionsOf(const ShellTexts()),
      );
      final own = Shell(
        tree: shell.tree,
        navigation: TreeNavigation(shell.tree),
        actions: shell.actions,
      );
      final subtitle = ShellReader(own).slots['subtitle'] as Json;
      expect(subtitle, isNot(contains('action')));
      final result = own.run(StepsPage.action);
      expect(own.textOf(result.reason), 'There is no such place.');
    });
  });
}
