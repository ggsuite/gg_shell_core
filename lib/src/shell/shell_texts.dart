// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:gg_json/gg_json.dart';

import '../ui_tree/ui_text.dart';

// #############################################################################
/// The texts of the shell itself: what it answers to commands, what its
/// buttons are called, and what its widgets say that no place of the UI tree
/// says.
///
/// They are kept here and not in the widgets, so that the outside reads the
/// same words the user sees. [ShellTexts] adds other languages.
enum ShellText {
  // ######################
  // Answers to commands
  // ######################

  /// A link or path leads nowhere
  noSuchPlace({
    'en': 'There is no such place.',
    'de': 'Diesen Ort gibt es nicht.',
    'fr': 'Cet endroit n’existe pas.',
  }),

  /// An id names no action. `{id}` is that id.
  noSuchAction({
    'en': 'There is no action "{id}".',
    'de': 'Die Aktion „{id}“ gibt es nicht.',
    'fr': 'L’action « {id} » n’existe pas.',
  }),

  /// A path names no element. `{path}` is that path.
  noSuchElement({
    'en': 'There is no element "{path}".',
    'de': 'Das Element „{path}“ gibt es nicht.',
    'fr': 'L’élément « {path} » n’existe pas.',
  }),

  /// No place that is shown has a button for the action
  notOffered({
    'en': 'This is not offered here.',
    'de': 'Das wird hier nicht angeboten.',
    'fr': 'Ce n’est pas proposé ici.',
  }),

  /// An action that destroys something has asked first
  waitsForAnswer({
    'en': 'Waits for an answer to the question that is shown.',
    'de': 'Wartet auf die Antwort auf die angezeigte Frage.',
    'fr': 'Attend la réponse à la question affichée.',
  }),

  /// The outside is limited, see `ShellAccess`
  notAllowedFromOutside({
    'en': 'Control from outside is not allowed to do this.',
    'de': 'Die Steuerung von außen darf das nicht.',
    'fr': 'Le contrôle de l’extérieur n’y est pas autorisé.',
  }),

  /// Nothing is chosen a value could be set for
  nothingChosen({
    'en': 'Nothing is chosen the value could belong to.',
    'de': 'Es ist nichts gewählt, zu dem der Wert gehören könnte.',
    'fr': 'Rien n’est choisi à quoi la valeur pourrait appartenir.',
  }),

  /// A control does not take a value
  valueNotAllowed({
    'en': 'This value is not allowed here.',
    'de': 'Dieser Wert ist hier nicht erlaubt.',
    'fr': 'Cette valeur n’est pas autorisée ici.',
  }),

  /// A value of another kind is stored, e.g. a number instead of a text
  valueOfOtherKind({
    'en': 'The stored value is of another kind. Reset it first.',
    'de': 'Der gespeicherte Wert ist von anderer Art. Setze ihn zuerst zurück.',
    'fr':
        'La valeur enregistrée est d’un autre type. '
        'Réinitialisez-la d’abord.',
  }),

  // ######################
  // Said by the widgets
  // ######################

  /// The search button, and the hint of a search field whose tenant gives
  /// none
  search({'en': 'Search', 'de': 'Suchen', 'fr': 'Chercher'}),

  /// The button of a search field that stays open: it only clears the text
  clearSearch({
    'en': 'Clear the text',
    'de': 'Suchbegriff löschen',
    'fr': 'Effacer le texte',
  }),

  /// The button that opens the menu of a place
  menu({'en': 'Menu', 'de': 'Menü', 'fr': 'Menu'}),

  /// Nothing matches what is searched for
  nothingFound({
    'en': 'Nothing found',
    'de': 'Nichts gefunden',
    'fr': 'Aucun résultat',
  }),

  /// A value is set at the node itself. A tap brings the inherited one back.
  ownValue({
    'en': 'Own value · inherit again',
    'de': 'Eigener Wert · wieder erben',
    'fr': 'Valeur propre · hériter à nouveau',
  }),

  /// A value comes from a node above. `{name}` is the name of that node.
  inheritedFrom({
    'en': 'Inherited from {name}',
    'de': 'Geerbt von {name}',
    'fr': 'Hérité de {name}',
  }),

  /// A screen reader says that the user is at a step
  stepCurrent({
    'en': 'current step',
    'de': 'aktueller Schritt',
    'fr': 'étape en cours',
  }),

  /// A screen reader says that a step is finished
  stepDone({'en': 'done', 'de': 'erledigt', 'fr': 'terminée'}),

  /// A screen reader says that something is wrong with a step
  stepProblem({'en': 'incomplete', 'de': 'unvollständig', 'fr': 'incomplète'}),

  /// A screen reader says that the user has not been at a step
  stepPending({
    'en': 'not visited yet',
    'de': 'noch nicht besucht',
    'fr': 'pas encore visitée',
  }),

  /// A screen reader says that a step cannot be opened yet
  stepLocked({'en': 'locked', 'de': 'gesperrt', 'fr': 'verrouillée'}),

  /// Says where the user is in a workflow. `{step}` and `{count}` are numbers.
  stepOf({
    'en': 'Step {step} of {count}',
    'de': 'Schritt {step} von {count}',
    'fr': 'Étape {step} sur {count}',
  }),

  /// Says how much of a workflow is finished. `{done}` and `{count}` are
  /// numbers.
  stepsDone({
    'en': '{done} of {count} done',
    'de': '{done} von {count} erledigt',
    'fr': '{done} sur {count} terminées',
  }),

  // ######################
  // Names of the actions, and why they are not possible
  // ######################

  /// Goes to the page above
  back({'en': 'Back', 'de': 'Zurück', 'fr': 'Retour'}),

  /// Closes a region
  close({'en': 'Close', 'de': 'Schließen', 'fr': 'Fermer'}),

  /// Goes to the step before
  stepBack({
    'en': 'One step back',
    'de': 'Ein Schritt zurück',
    'fr': 'Reculer',
  }),

  /// Goes to the next step
  stepOn({'en': 'One step on', 'de': 'Ein Schritt weiter', 'fr': 'Avancer'}),

  /// Opens the page with all steps of a workflow
  allSteps({
    'en': 'All steps',
    'de': 'Alle Schritte',
    'fr': 'Toutes les étapes',
  }),

  /// Explains [allSteps]
  allStepsHelp({
    'en': 'Tap a step to go there. Everything you have entered stays.',
    'de':
        'Tippe auf einen Schritt, um dorthin zu gehen. Alles bleibt erhalten.',
    'fr': 'Touchez une étape pour y aller. Tout ce qui est saisi reste.',
  }),

  /// Leaves a workflow at its first step
  leaveWorkflow({
    'en': 'Leave the workflow',
    'de': 'Workflow verlassen',
    'fr': 'Quitter',
  }),

  /// Leaves a dialog or child workflow and takes everything back
  cancel({'en': 'Cancel', 'de': 'Abbrechen', 'fr': 'Annuler'}),

  /// Explains [cancel]
  cancelHelp({
    'en': 'Leaves without keeping any change made here.',
    'de': 'Verlässt den Dialog, ohne die Änderungen zu behalten.',
    'fr': 'Quitte sans garder les modifications.',
  }),

  /// Finishes a dialog or workflow
  ok({'en': 'OK', 'de': 'OK', 'fr': 'OK'}),

  /// Takes the last change back
  undo({'en': 'Undo', 'de': 'Rückgängig', 'fr': 'Annuler la modification'}),

  /// Says why [undo] is not possible
  nothingToUndo({
    'en': 'There is nothing to undo here.',
    'de': 'Hier gibt es nichts rückgängig zu machen.',
    'fr': 'Rien à annuler ici.',
  }),

  /// Makes a change again
  redo({'en': 'Redo', 'de': 'Wiederholen', 'fr': 'Rétablir'}),

  /// Says why [redo] is not possible
  nothingToRedo({
    'en': 'There is nothing to redo here.',
    'de': 'Hier gibt es nichts zu wiederholen.',
    'fr': 'Rien à rétablir ici.',
  }),

  /// Answers a question with yes
  yes({'en': 'Yes', 'de': 'Ja', 'fr': 'Oui'}),

  /// Answers a question with no
  no({'en': 'No', 'de': 'Nein', 'fr': 'Non'});

  const ShellText(this.shipped);

  /// The text in the languages the shell ships
  final Json shipped;
}

// #############################################################################
/// The texts of a shell in all languages of its host.
///
/// Each shell has its own, so that several shells in one process do not
/// share them.
class ShellTexts {
  /// Constructor
  /// - [translations] What the host adds, by the code of the language. It can
  ///   replace what the shell ships as well.
  const ShellTexts([this.translations = const {}]);

  /// What the host adds
  final Map<String, Map<ShellText, String>> translations;

  // ...........................................................................
  /// Returns a text in all languages there are
  Json operator [](ShellText id) => {
    ...id.shipped,
    for (final MapEntry(:key, :value) in translations.entries) key: ?value[id],
  };

  // ...........................................................................
  /// Returns a text with its placeholders filled, in all languages
  Json filled(ShellText id, Map<String, String> values) => {
    for (final MapEntry(:key, :value) in this[id].entries)
      key: fillText(value as String, (name) => values[name]),
  };

  // ...........................................................................
  /// Returns the texts one of the [languages] lacks, e.g. `zh: search`. The
  /// next language of the user is shown for them.
  List<String> missing(Iterable<String> languages) => [
    for (final language in languages)
      for (final id in ShellText.values)
        if (!this[id].containsKey(language)) '$language: ${id.name}',
  ];
}
