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
import '../greenhouse.dart';

void main() {
  late Shell shell;
  setUp(() => shell = gardenShell());

  Json slots() => ShellReader(shell).slots;
  Tree<Json> at(String path) => shell.tree.childByPath(path);

  group('slots', () {
    test('of a place of its own', () {
      expect(slots()['title'], 'Garden');
      expect(slots()['subtitle'], {'text': 'Welcome'});
      expect(slots()['navLeft'], isNull);
      expect(slots()['navRight'], {
        'action': 'openTips',
        'place': '/',
        'icon': 'info',
        'label': 'Tips',
        'help': 'Shows tips',
        'isEnabled': true,
      });
      expect(slots()['icon'], isNull);
      expect((slots()['help'] as Json)['text'], 'Plan your garden.');
    });

    test('fill the title with data and the way to the place', () {
      shell.navigate('/beds');
      expect(slots()['title'], 'sand: Herbs');
      expect((slots()['search'] as Json)['hint'], 'Find a bed');
      expect((slots()['toolbar'] as List).cast<Json>().first, {
        'action': 'undo',
        'place': '/beds',
        'icon': 'undo2',
        'label': 'Undo',
        'isEnabled': false,
        'reason': 'There is nothing to undo here.',
      });
    });

    test('take an icon and a name of the place for a button', () {
      final tree = Ui.page(
        'page',
        label: 'Page',
        rents: rent(
          navRight: {'action': 'fly', 'icon': 'bird', 'label': 'Fly'},
          toolbar: ['search', 'jump'],
        ),
      );
      final slots = ShellReader(gardenShell(tree: tree)).slots;
      expect((slots['navRight'] as Json)['icon'], 'bird');
      expect((slots['navRight'] as Json)['label'], 'Fly');

      // Nobody rents the search, and an unknown action has a default icon
      final toolbar = (slots['toolbar'] as List).cast<Json>();
      expect(toolbar.single['label'], 'jump');
      expect(toolbar.single['icon'], 'circleHelp');
      expect(slots['search'], isNull);
      expect(slots['help'], isNull);
    });

    test('show the help of what is touched', () {
      shell
        ..navigate('/beds')
        ..focus(at('/beds/water'));
      expect(slots()['help'], {
        'label': 'Water',
        'text': 'How much water',
        'path': '/beds/water',
      });
    });

    group('for a menu', () {
      Shell shellWith(Json rents) {
        final shell = gardenShell(
          tree: Ui.page('page', label: 'Page', rents: rents),
        );
        shell.actions.addAll({
          'sort': const ShellAction(
            icon: 'sort',
            label: 'Sort',
            children: ['byName', 'sort'],
          ),
          'byName': ShellAction(
            icon: 'text',
            label: 'By name',
            isActive: (_) => true,
          ),
        });
        return shell;
      }

      List<List<Object?>> idsOf(Shell shell, String slot) => [
        for (final group in ShellReader(shell).slots[slot] as List)
          [for (final entry in (group as List).cast<Json>()) entry['action']],
      ];

      test('describe the actions in their groups', () {
        final shell = shellWith(
          rent(
            menu: [
              ['sort', 'undo'],
              // Nobody rents the search, so this group is empty
              ['search'],
              ['clearBed'],
            ],
            menuGlobal: [
              ['openSettings'],
            ],
          ),
        );
        expect(idsOf(shell, UiSlot.menu), [
          ['sort', 'undo'],
          ['clearBed'],
        ]);
        expect(idsOf(shell, UiSlot.menuGlobal), [
          ['openSettings'],
        ]);
      });

      test('describe the actions of a second menu, but no third one', () {
        final shell = shellWith(
          rent(
            menu: [
              ['sort'],
            ],
          ),
        );
        final menu = ShellReader(shell).slots[UiSlot.menu] as List;
        final sort = (menu.single as List).single as Json;
        final children = (sort['children'] as List).cast<Json>();
        expect(children.first['label'], 'By name');
        expect(children.first['isActive'], isTrue);
        expect(children.last['action'], 'sort');
        expect(children.last, isNot(contains('children')));
      });

      test('are empty where nobody rents them', () {
        expect(slots()[UiSlot.menu], isEmpty);
        expect(slots()[UiSlot.menuGlobal], isEmpty);
      });
    });

    test('say how a search field behaves', () {
      final search = slots()['search'] as Json;
      expect(search, isNot(contains('isPinned')));
      expect(search, isNot(contains('count')));

      final tree = Ui.page(
        'page',
        label: 'Page',
        rents: rent(
          toolbar: ['search', 'undo'],
          search: 'all',
          searchIsPinned: true,
          searchCount: text('3 of 28', de: '3 von 28'),
        ),
      );
      final pinned = ShellReader(gardenShell(tree: tree)).slots;
      expect(
        pinned['search'],
        allOf(
          containsPair('isOpen', true),
          containsPair('takesFocus', false),
          containsPair('isPinned', true),
          containsPair('count', '3 of 28'),
        ),
      );

      // What is always open needs no button
      final toolbar = (pinned['toolbar'] as List).cast<Json>();
      expect(toolbar.single['action'], 'undo');
    });

    test('are empty when nobody rents them', () {
      final reader = ShellReader(gardenShell(tree: Ui.data('data')));
      expect(reader.slots['title'], '');
      expect(reader.slots['subtitle'], isNull);
    });

    test('origins say who rents them', () {
      expect(ShellReader(shell).origins['title'], '/ (rule)');
      expect(ShellReader(shell).origins['subtitle'], '/ (data)');
    });
  });

  test('workflow gives the steps and their status', () {
    expect(ShellReader(shell).workflow, isNull);
    shell
      ..navigate('/plan/setup')
      ..run('workflow.next');
    final workflow = ShellReader(shell).workflow!;
    expect(workflow['label'], 'Setup');
    final steps = (workflow['steps'] as List).cast<Json>();
    expect(steps.map((e) => e['status']), ['done', 'current', 'pending']);
    expect((slots()['subtitle'] as Json)['steps'], steps);
  });

  test('subtitle and steps say what can be opened', () {
    final shell = greenhouseShell(
      reports: {
        'hose': const StepReport(status: 'problem', blockedBy: 'No hose'),
      },
    )..navigate('/plan/setup?setupSteps=all');
    final subtitle = ShellReader(shell).slots['subtitle'] as Json;
    expect((subtitle['action'] as Json)['action'], StepsPage.action);
    expect(
      [
        for (final step in (subtitle['steps'] as List).cast<Json>())
          step['lockedBy'],
      ],
      [null, null, 'No hose', 'No hose'],
    );

    // Outside code can open the same ones
    final places = ShellReader(shell).screen['places'] as List;
    expect(
      ((places.first as Json)['leadsTo'] as List).cast<Json>().map(
        (e) => e['label'],
      ),
      ['Source', 'Hose'],
    );

    // A place may name an action of its own
    shell.tree.childByPath('/plan/setup').data[UiSlot.subtitle] = {
      UiKey.progress: true,
      UiKey.text: 'Mine',
      UiKey.action: 'openDoor',
    };
    final own = ShellReader(shell).slots['subtitle'] as Json;
    expect((own['action'] as Json)['label'], 'Door');
  });

  group('screen', () {
    test('describes places, controls and where they lead', () {
      shell.navigate('/beds?bed=herbs/basil&area=soil');
      final screen = ShellReader(shell, languages: ['de']).screen;
      final places = (screen['places'] as List).cast<Json>();
      expect(places.map((e) => e['path']), [
        '/beds/bed/herbs/basil',
        '/beds/area/soil',
        '/beds',
      ]);
      expect(places[0]['leadsTo'], [
        {'path': '/beds/bed/herbs', 'label': 'Herbs'},
        {'path': '/beds/bed/roses', 'label': 'Roses'},
      ]);
      expect(places[1]['leadsTo'], [
        {'path': '/beds/area/overview', 'label': 'Overview'},
      ]);
      expect((places[1]['elements'] as List).cast<Json>(), [
        {
          'path': '/beds/area/soil/kind',
          'label': 'Kind',
          'control': 'choice',
          'value': 'sand',
          'inheritedFrom': 'Herbs',
          'options': [
            {'value': 'sand', 'label': 'Sand'},
            {'value': 'clay', 'label': 'clay'},
          ],
        },
        {
          'path': '/beds/area/soil/clear',
          'label': 'Clear',
          'control': 'trigger',
          'action': 'clearBed',
          'place': '/beds/area/soil',
          'icon': 'trash',
          'isEnabled': true,
          'isDestructive': true,
        },
      ]);
      expect((places[2]['elements'] as List).cast<Json>().first, {
        'path': '/beds/water',
        'label': 'Wasser',
        'help': 'How much water',
        'control': 'number',
        'value': 30,
        'min': 0,
        'max': 100,
        'step': 5,
        'unit': 'l',
      });
    });

    test('says whether the search field is open and takes the focus', () {
      Json search() => slots()['search'] as Json;
      shell.navigate('/beds');
      expect(search()['isOpen'], isFalse);
      expect(search()['takesFocus'], isFalse);
      shell.run('search');
      expect(search()['isOpen'], isTrue);
      expect(search()['takesFocus'], isTrue);
    });

    test('contains a question, and what is active', () {
      shell
        ..navigate('/beds/area/soil')
        ..run('clearBed');
      expect(ShellReader(shell).prompt?['question'], 'Clear the bed?');
      shell
        ..escape()
        ..run('search');
      final toolbar = (slots()['toolbar'] as List).cast<Json>();
      expect(toolbar.last['isActive'], isTrue);
    });

    test('contains the help and the question of a step', () {
      shell.navigate('/plan/setup');
      final places = ShellReader(shell).screen['places'] as List;
      expect((places.single as Json)['question'], 'Which source?');
      expect((places.single as Json)['help'], 'Where the water comes from');
    });
  });

  test('elementsOf(place) gives the controls of a place', () {
    expect(ShellReader.elementsOf(at('/beds')).map((e) => e.key), [
      'water',
      'mulch',
      'name',
    ]);
  });
}
