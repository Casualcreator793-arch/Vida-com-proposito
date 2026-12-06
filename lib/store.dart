import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'notify.dart';

const books = <(String, int)>[
  ('Gênesis', 50), ('Êxodo', 40), ('Levítico', 27), ('Números', 36), ('Deuteronômio', 34),
  ('Josué', 24), ('Juízes', 21), ('Rute', 4), ('1 Samuel', 31), ('2 Samuel', 24),
  ('1 Reis', 22), ('2 Reis', 25), ('1 Crônicas', 29), ('2 Crônicas', 36), ('Esdras', 10),
  ('Neemias', 13), ('Ester', 10), ('Jó', 42), ('Salmos', 150), ('Provérbios', 31),
  ('Eclesiastes', 12), ('Cantares', 8), ('Isaías', 66), ('Jeremias', 52), ('Lamentações', 5),
  ('Ezequiel', 48), ('Daniel', 12), ('Oseias', 14), ('Joel', 3), ('Amós', 9),
  ('Obadias', 1), ('Jonas', 4), ('Miqueias', 7), ('Naum', 3), ('Habacuque', 3),
  ('Sofonias', 3), ('Ageu', 2), ('Zacarias', 14), ('Malaquias', 4),
  ('Mateus', 28), ('Marcos', 16), ('Lucas', 24), ('João', 21), ('Atos', 28),
  ('Romanos', 16), ('1 Coríntios', 16), ('2 Coríntios', 13), ('Gálatas', 6), ('Efésios', 6),
  ('Filipenses', 4), ('Colossenses', 4), ('1 Tessalonicenses', 5), ('2 Tessalonicenses', 3),
  ('1 Timóteo', 6), ('2 Timóteo', 4), ('Tito', 3), ('Filemom', 1), ('Hebreus', 13),
  ('Tiago', 5), ('1 Pedro', 5), ('2 Pedro', 3), ('1 João', 5), ('2 João', 1),
  ('3 João', 1), ('Judas', 1), ('Apocalipse', 22),
];

class Item {
  int id;
  String title, desc, cat;
  DateTime when;
  bool done;
  Item({required this.id, required this.title, this.desc = '', required this.cat, required this.when, this.done = false});
  Map toJson() => {'id': id, 't': title, 'd': desc, 'c': cat, 'w': when.millisecondsSinceEpoch, 'x': done};
  factory Item.fromJson(Map m) => Item(
      id: m['id'], title: m['t'], desc: m['d'], cat: m['c'],
      when: DateTime.fromMillisecondsSinceEpoch(m['w']), done: m['x']);
}

typedef PrayerReminder = Item;
typedef DailyTask = Item;

class Store extends ChangeNotifier {
  static final i = Store();
  late Box box;
  List<Item> prayers = [], tasks = [];
  Map<int, Set<int>> read = {}; // BibleReadingProgress: livro -> capítulos lidos
  Map<String, int> log = {};
  int goal = 1, current = 0;
  bool dark = false, notif = true;

  Future<void> load() async {
    box = await Hive.openBox('vcp');
    List<Item> dec(String k) =>
        (jsonDecode(box.get(k, defaultValue: '[]')) as List).map((e) => Item.fromJson(e)).toList();
    prayers = dec('prayers');
    tasks = dec('tasks');
    read = (jsonDecode(box.get('read', defaultValue: '{}')) as Map)
        .map((k, v) => MapEntry(int.parse(k), Set<int>.from(v)));
    log = Map<String, int>.from(jsonDecode(box.get('log', defaultValue: '{}')));
    goal = box.get('goal', defaultValue: 1);
    current = box.get('current', defaultValue: 0);
    dark = box.get('dark', defaultValue: false);
    notif = box.get('notif', defaultValue: true);
  }

  void _save() {
    box.put('prayers', jsonEncode(prayers.map((e) => e.toJson()).toList()));
    box.put('tasks', jsonEncode(tasks.map((e) => e.toJson()).toList()));
    box.put('read', jsonEncode(read.map((k, v) => MapEntry('$k', v.toList()))));
    box.put('log', jsonEncode(log));
    box.put('goal', goal);
    box.put('current', current);
    box.put('dark', dark);
    box.put('notif', notif);
    notifyListeners();
  }

  void upsert(List<Item> l, Item it) {
    final n = l.indexWhere((e) => e.id == it.id);
    n < 0 ? l.add(it) : l[n] = it;
    l.sort((a, b) => a.when.compareTo(b.when));
    Notify.sync(it, notif);
    _save();
  }

  void remove(List<Item> l, Item it) {
    l.remove(it);
    Notify.cancel(it.id);
    _save();
  }

  void toggle(Item it) {
    it.done = !it.done;
    Notify.sync(it, notif);
    _save();
  }

  void setNotif(bool v) {
    notif = v;
    for (final it in [...prayers, ...tasks]) {
      Notify.sync(it, v);
    }
    _save();
  }

  void setDark(bool v) { dark = v; _save(); }
  void setGoal(int g) { goal = g.clamp(1, 20).toInt(); _save(); }
  void setBook(int b) { current = b; _save(); }

  static String _key(DateTime d) => '${d.year}-${d.month}-${d.day}';
  int get todayRead => log[_key(DateTime.now())] ?? 0;
  int doneIn(int b) => (read[b] ?? {}).length;

  int nextCh(int b) {
    final s = read[b] ?? {};
    for (var c = 1; c <= books[b].$2; c++) {
      if (!s.contains(c)) return c;
    }
    return books[b].$2;
  }

  void toggleChapter(int b, int c) {
    final s = read.putIfAbsent(b, () => {});
    final k = _key(DateTime.now());
    if (s.remove(c)) {
      log[k] = ((log[k] ?? 1) - 1).clamp(0, 999).toInt();
    } else {
      s.add(c);
      log[k] = (log[k] ?? 0) + 1;
      current = b;
    }
    _save();
  }
}
