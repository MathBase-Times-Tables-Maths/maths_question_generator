// The worksheet page: reads the settings from the address, shows the form
// and the worksheet, and keeps the address in step so it is always a
// shareable link (spec §18, D69, D70). All logic is in lib/; this file only
// touches the page.
import 'dart:js_interop';

import 'package:maths_question_generator/maths_question_generator.dart';
import 'package:maths_question_generator_demo/settings.dart';
import 'package:maths_question_generator_demo/worksheet.dart';
import 'package:web/web.dart' as web;

const MathsStrings strings = EnglishMathsStrings();

late DemoSettings current;

void main() {
  final search = web.window.location.search;
  final read = DemoSettings.fromQuery(
    parseQuery(search.startsWith('?') ? search.substring(1) : search),
    newSeed: newSeed,
  );
  current = read.settings;
  buildTopicBoxes();
  showSettings(current);
  if (read.corrected) updateAddress();
  render();

  byId<web.HTMLSpanElement>('version').textContent = 'version $packageVersion';
  byId<web.HTMLFormElement>('settings')
    ..addEventListener('change', ((web.Event _) => onFormChange()).toJS)
    ..addEventListener('submit', ((web.Event e) => e.preventDefault()).toJS);
  onClick('new', () {
    current = current.copyWith(seed: newSeed());
    updateAddress();
    render();
  });
  onClick('print', () => web.window.print());
  onClick('copy', copyLink);
}

/// A new random seed, chosen by the library.
int newSeed() => MathsGenerator().seed;

T byId<T extends web.Element>(String id) =>
    web.document.getElementById(id)! as T;

void onClick(String id, void Function() action) =>
    byId<web.HTMLButtonElement>(id)
        .addEventListener('click', ((web.Event _) => action()).toJS);

web.HTMLElement element(String tag, {String? className, String? text}) {
  final e = web.document.createElement(tag) as web.HTMLElement;
  if (className != null) e.className = className;
  if (text != null) e.textContent = text;
  return e;
}

void buildTopicBoxes() {
  final box = byId<web.HTMLFieldSetElement>('topics');
  for (final topic in Topic.values) {
    final input = web.document.createElement('input') as web.HTMLInputElement
      ..type = 'checkbox'
      ..name = 'topic'
      ..value = topic.id;
    box.append(
      element('label')
        ..append(input)
        ..append(
          web.document.createTextNode(' ${strings.topicName(topic.id)}'),
        ),
    );
  }
}

List<web.HTMLInputElement> inputs(String selector) {
  final list = web.document.querySelectorAll(selector);
  return [
    for (var i = 0; i < list.length; i++) list.item(i)! as web.HTMLInputElement,
  ];
}

void showSettings(DemoSettings s) {
  for (final box in inputs('input[name="topic"]')) {
    box.checked = s.topics.any((t) => t.id == box.value);
  }
  for (final radio in inputs('input[name="difficulty"]')) {
    radio.checked = radio.value == s.difficulty.name;
  }
  byId<web.HTMLInputElement>('count').value = '${s.count}';
  byId<web.HTMLInputElement>('choices-on').checked = s.choices != null;
  byId<web.HTMLSelectElement>('choices')
    ..value = '${s.choices ?? 4}'
    ..disabled = s.choices == null;
  byId<web.HTMLInputElement>('negatives').checked = s.negatives;
  byId<web.HTMLInputElement>('steps').checked = s.steps;
}

/// Reads the form into settings; any value out of range is corrected, as
/// for a link, so the page never shows an error.
void onFormChange() {
  final query = <String, String>{
    't': [
      for (final box in inputs('input[name="topic"]'))
        if (box.checked) box.value,
    ].join(','),
    'd':
        inputs('input[name="difficulty"]')
            .where((r) => r.checked)
            .firstOrNull
            ?.value ??
        current.difficulty.name,
    'n': countFromInput(byId<web.HTMLInputElement>('count').value),
    if (byId<web.HTMLInputElement>('choices-on').checked)
      'c': byId<web.HTMLSelectElement>('choices').value,
    if (byId<web.HTMLInputElement>('negatives').checked) 'neg': '1',
    if (byId<web.HTMLInputElement>('steps').checked) 'steps': '1',
    's': '${current.seed}',
  };
  // Keep the last topic if every box was cleared.
  if (query['t']!.isEmpty) {
    query['t'] = [for (final t in current.topics) t.id].join(',');
  }
  current = DemoSettings.fromQuery(query, newSeed: newSeed).settings;
  showSettings(current);
  updateAddress();
  render();
}

void updateAddress() {
  // Values are topic ids and digits, so the commas can stay readable.
  final query = Uri(queryParameters: current.toQuery()).query
      .replaceAll('%2C', ',');
  web.window.history.replaceState(null, '', '?$query');
}

Future<void> copyLink() async {
  final status = byId<web.HTMLSpanElement>('status');
  try {
    await web.window.navigator.clipboard
        .writeText(web.window.location.href)
        .toDart;
    status.textContent = 'Link copied.';
  } on Object {
    status.textContent = 'Copy the address from the address bar.';
  }
}

void render() {
  final sheet = buildWorksheet(current, strings: strings);
  final article = byId<web.HTMLElement>('sheet')..textContent = '';

  article
    ..append(element('h1', text: sheet.title))
    ..append(
      element('p', className: 'name-date')
        ..append(element('span', text: sheet.nameLabel))
        ..append(element('span', text: sheet.dateLabel)),
    );

  final questions = element('ol', className: 'questions');
  for (final item in sheet.items) {
    final li = element('li')
      ..append(element('p', className: 'prompt', text: item.prompt));
    if (item.choices.isEmpty) {
      li.append(element('span', className: 'answer-line'));
    } else {
      final choices = element('ul', className: 'choices');
      for (final c in item.choices) {
        choices.append(
          element('li')
            ..append(element('b', text: c.label))
            ..append(web.document.createTextNode(c.text)),
        );
      }
      li.append(choices);
    }
    questions.append(li);
  }
  article.append(questions);

  final key = element('section', className: 'answer-key')
    ..append(element('h2', text: sheet.answerKeyHeading));
  final answers = element('ol', className: 'key');
  for (final item in sheet.items) {
    final li = element('li', text: item.answer);
    if (current.steps) {
      final steps = element('ul', className: 'steps');
      for (final step in item.steps) {
        steps.append(element('li', text: step));
      }
      li.append(steps);
    }
    answers.append(li);
  }
  article.append(key..append(answers));
}
