// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:gg_shell_core/gg_shell_core.dart';
import 'package:test/test.dart';

void main() {
  group('Ui', () {
    test('creates plain data with what differs from the default', () {
      expect(Ui.page('a', label: 'A').data, {'kind': 'page', 'label': 'A'});
      expect(
        Ui.app(
          'a',
          label: 'A',
          help: 'Help',
          tile: tile(icon: 'leaf', color: '5eead4', summary: 'Green'),
          texts: {'x': 'X'},
          showsBehind: true,
        ).data,
        {
          'kind': 'app',
          'label': 'A',
          'help': 'Help',
          'tile': {'icon': 'leaf', 'color': '5eead4', 'summary': 'Green'},
          'texts': {'x': 'X'},
          'showsBehind': true,
        },
      );
    });

    test('a sheet is a region that says how it lies over its place', () {
      final page = Ui.page('p', label: 'P');
      final sheet = Ui.sheet(
        'a',
        label: 'A',
        keepsHistory: false,
        rents: rent(title: 'T'),
        children: [page],
      );
      expect(sheet.data, {
        'kind': 'region',
        'label': 'A',
        'presentation': 'sheet',
        'keepsHistory': false,
        'title': 'T',
      });
      expect(sheet.children, [page]);
      expect(
        Ui.sheet('a', label: 'A', children: const []).data,
        isNot(contains('keepsHistory')),
      );
    });

    test('pages, workflows and steps take a view, tiles and texts', () {
      final look = tile(icon: 'leaf');
      expect(
        Ui.page('a', label: 'A', view: 'v', tile: look, texts: {'x': 'X'}).data,
        {
          'kind': 'page',
          'label': 'A',
          'view': 'v',
          'tile': look,
          'texts': {'x': 'X'},
        },
      );
      expect(
        Ui.workflow('a', label: 'A', tile: look, steps: const []).data,
        containsPair('tile', look),
      );
      expect(
        Ui.step(
          'a',
          label: 'A',
          help: 'H',
          view: 'v',
          status: 's',
          texts: {'x': 'X'},
        ).data,
        {
          'kind': 'step',
          'label': 'A',
          'help': 'H',
          'view': 'v',
          'status': 's',
          'texts': {'x': 'X'},
        },
      );
      expect(
        Ui.dialog('a', label: 'A', view: 'v').data,
        containsPair('view', 'v'),
      );
      expect(
        Ui.item('a', label: 'A', tile: look).data,
        containsPair('tile', look),
      );
    });

    test('showsBehind is possible for every place that is opened', () {
      for (final place in [
        Ui.page('a', label: 'A', showsBehind: true),
        Ui.step('a', label: 'A', help: 'A', showsBehind: true),
        Ui.dialog('a', label: 'A', showsBehind: true),
      ]) {
        expect(UiNode(place).showsBehind, isTrue);
      }
    });

    test('workflows, dialogs and regions tell how they behave', () {
      expect(
        Ui.workflow(
          'a',
          label: 'A',
          isChild: true,
          fromTop: true,
          steps: const [],
        ).data,
        containsPair('transition', 'slideDown'),
      );
      for (final place in [
        Ui.workflow(
          'a',
          label: 'A',
          isChild: true,
          inPlace: true,
          steps: const [],
        ),
        Ui.dialog('a', label: 'A', inPlace: true),
      ]) {
        expect(place.data, containsPair('transition', 'inPlace'));
      }
      expect(
        () => Ui.dialog('a', label: 'A', fromTop: true, inPlace: true),
        throwsA(isA<AssertionError>()),
      );
      expect(
        Ui.dialog(
          'a',
          label: 'A',
          undo: true,
          fromTop: true,
          values: {'x': 1},
          onStart: 'start',
          onConfirm: 'confirm',
        ).data,
        {
          'kind': 'dialog',
          'label': 'A',
          'undo': true,
          'transition': 'slideDown',
          'onStart': 'start',
          'onConfirm': 'confirm',
          'values': {'x': 1},
        },
      );
      final region = Ui.region('a', label: 'A', keepsHistory: false);
      expect(region.data['keepsHistory'], isFalse);
    });

    test('places keep their values, conditions and rents', () {
      expect(
        Ui.app(
          'a',
          label: 'A',
          view: 'v',
          rents: rent(icon: 'leaf'),
        ).data,
        {'kind': 'app', 'label': 'A', 'view': 'v', 'icon': 'leaf'},
      );
      final page = Ui.page(
        'a',
        label: 'A',
        undo: true,
        values: {'x': 1},
        elementsFrom: const ['>taps'],
      );
      expect(page.data, {
        'kind': 'page',
        'label': 'A',
        'undo': true,
        'values': {'x': 1},
        'elementsFrom': ['>taps'],
      });
      expect(
        Ui.workflow(
          'a',
          label: 'A',
          isChild: true,
          onStart: 'start',
          onConfirm: 'confirm',
          steps: const [],
        ).data,
        allOf(
          containsPair('onStart', 'start'),
          containsPair('onConfirm', 'confirm'),
        ),
      );
      final step = Ui.step(
        'a',
        label: 'A',
        help: 'H',
        question: 'Why?',
        onlyIf: ('source', 'tap'),
      );
      expect(step.data['question'], 'Why?');
      expect(step.data['onlyIf'], {'path': 'source', 'value': 'tap'});
      final overlay = Ui.region('a', label: 'A', isOverlay: true);
      expect(UiNode(overlay).isOverlay, isTrue);
      expect(Ui.data('a', values: {'x': 1}).data['values'], {'x': 1});
    });

    test('controls name their value and its limits', () {
      expect(Ui.toggle('a', label: 'A', value: '#a').data, {
        'kind': 'element',
        'label': 'A',
        'control': 'toggle',
        'value': '#a',
        'initial': false,
      });
      expect(
        Ui.number(
          'a',
          label: 'A',
          value: '#a',
          min: 0,
          max: 9,
          step: 3,
          unit: 'l',
        ).data,
        allOf(
          containsPair('min', 0),
          containsPair('max', 9),
          containsPair('step', 3),
          containsPair('unit', 'l'),
        ),
      );
      final field = Ui.textField('a', label: 'A', value: '#a', initial: 'x');
      expect(field.data, containsPair('initial', 'x'));
      final own = Ui.control('a', kind: 'color', label: 'A', value: '#a');
      expect(own.data['control'], 'color');
      final trigger = Ui.trigger('a', label: 'A', action: 'go');
      expect(trigger.data['control'], 'trigger');
      expect(trigger.data['action'], 'go');
    });

    test('choice takes options or the nodes of a list', () {
      final choice = Ui.choice(
        'a',
        label: 'A',
        value: '#a',
        options: UiOption.range(1, 2),
        style: UiChoiceStyle.grid,
      );
      expect(choice.data['options'], [
        {'value': 1},
        {'value': 2},
      ]);
      expect(choice.data['style'], 'grid');
      final from = Ui.choice('a', label: 'A', value: '#a', optionsFrom: '>x');
      expect(from.data.containsKey('options'), isFalse);
    });
  });

  test('rent(...) turns ids into data', () {
    expect(
      rent(
        navLeft: false,
        navRight: 'next',
        icon: 'leaf',
        search: false,
        crumb: false,
      ),
      {
        'navLeft': false,
        'navRight': {'action': 'next'},
        'icon': 'leaf',
        'search': false,
        'crumb': false,
      },
    );
    expect(
      rent(
        title: 'T',
        subtitle: 'S',
        toolbar: ['undo'],
        toolbarGlobal: ['search'],
      ),
      {
        'title': 'T',
        'subtitle': 'S',
        'toolbar': ['undo'],
        'toolbarGlobal': ['search'],
      },
    );
    expect(rent(search: 'all', searchHint: 'Find'), {
      'search': {'tenant': 'all', 'hint': 'Find'},
    });
    expect(rent(search: 'all', searchIsOpen: true), {
      'search': {'tenant': 'all', 'isOpen': true},
    });
    expect(rent(search: 'all', searchIsPinned: true, searchCount: '3 / 28'), {
      'search': {'tenant': 'all', 'isPinned': true, 'count': '3 / 28'},
    });
    expect(
      rent(
        menu: [
          ['dig', 'sow'],
          ['burn'],
        ],
        menuGlobal: const [],
      ),
      {
        'menu': [
          ['dig', 'sow'],
          ['burn'],
        ],
        'menuGlobal': <List<String>>[],
      },
    );
  });
}
