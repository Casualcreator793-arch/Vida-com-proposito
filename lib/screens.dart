import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'store.dart';
import 'notify.dart';

final s = Store.i;
const prayerCats = ['Oração da manhã', 'Oração da tarde', 'Oração da noite', 'Oração pessoal'];
const taskCats = ['Igreja', 'Leitura', 'Estudo', 'Outros'];
const _wd = ['segunda-feira', 'terça-feira', 'quarta-feira', 'quinta-feira', 'sexta-feira', 'sábado', 'domingo'];
const _mo = ['janeiro', 'fevereiro', 'março', 'abril', 'maio', 'junho', 'julho', 'agosto', 'setembro', 'outubro', 'novembro', 'dezembro'];

bool _today(Item i) {
  final n = DateTime.now();
  return i.when.year == n.year && i.when.month == n.month && i.when.day == n.day;
}

Widget live(Widget Function() b) => ListenableBuilder(listenable: s, builder: (_, __) => b());

Widget head(BuildContext c, String t) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 16, 20, 6),
    child: Text(t, style: Theme.of(c).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)));

// ---------------- Navegação ----------------
class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int i = 0;
  void go(int n) => setState(() => i = n);

  void _add(BuildContext c) {
    if (i == 1) return openEditor(c, prayer: true);
    if (i == 3) return openEditor(c, prayer: false);
    showModalBottomSheet(
        context: c,
        builder: (_) => SafeArea(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
              ListTile(
                  leading: const Icon(Icons.self_improvement),
                  title: const Text('Novo lembrete de oração'),
                  onTap: () { Navigator.pop(c); openEditor(c, prayer: true); }),
              ListTile(
                  leading: const Icon(Icons.checklist),
                  title: const Text('Nova tarefa'),
                  onTap: () { Navigator.pop(c); openEditor(c, prayer: false); }),
            ])));
  }

  @override
  Widget build(BuildContext context) {
    final pages = [HomePage(go: go), const PrayerPage(), const BiblePage(), const TaskPage(), const SettingsPage()];
    return Scaffold(
      body: SafeArea(
          child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: KeyedSubtree(key: ValueKey(i), child: pages[i]))),
      floatingActionButton: [0, 1, 3].contains(i)
          ? FloatingActionButton(onPressed: () => _add(context), child: const Icon(Icons.add))
          : null,
      bottomNavigationBar: NavigationBar(selectedIndex: i, onDestinationSelected: go, destinations: const [
        NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Início'),
        NavigationDestination(icon: Icon(Icons.self_improvement), label: 'Oração'),
        NavigationDestination(icon: Icon(Icons.menu_book_outlined), selectedIcon: Icon(Icons.menu_book), label: 'Bíblia'),
        NavigationDestination(icon: Icon(Icons.checklist), label: 'Tarefas'),
        NavigationDestination(icon: Icon(Icons.settings_outlined), selectedIcon: Icon(Icons.settings), label: 'Ajustes'),
      ]),
    );
  }
}

// ---------------- Lista reutilizável ----------------
class ItemList extends StatelessWidget {
  final List<Item> items;
  final bool prayer;
  final String empty;
  const ItemList({super.key, required this.items, required this.prayer, required this.empty});

  @override
  Widget build(BuildContext c) {
    if (items.isEmpty) {
      return Padding(
          padding: const EdgeInsets.all(24),
          child: Center(child: Text(empty, textAlign: TextAlign.center, style: TextStyle(color: Theme.of(c).hintColor))));
    }
    return Column(
        children: items
            .map((it) => Dismissible(
                  key: ValueKey(it.id),
                  direction: DismissDirection.endToStart,
                  background: Container(
                      color: Colors.red.shade400,
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 24),
                      child: const Icon(Icons.delete, color: Colors.white)),
                  onDismissed: (_) => s.remove(prayer ? s.prayers : s.tasks, it),
                  child: Card(
                    margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    elevation: 1,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    child: ListTile(
                      leading: IconButton(
                          onPressed: () => s.toggle(it),
                          icon: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 200),
                              transitionBuilder: (w, a) => ScaleTransition(scale: a, child: w),
                              child: Icon(it.done ? Icons.check_circle : Icons.radio_button_unchecked,
                                  key: ValueKey(it.done), color: it.done ? Colors.green : null))),
                      title: Text(it.title,
                          style: TextStyle(decoration: it.done ? TextDecoration.lineThrough : null)),
                      subtitle: Text('${it.cat} · ${DateFormat('dd/MM HH:mm').format(it.when)}'
                          '${it.desc.isEmpty ? '' : '\n${it.desc}'}'),
                      onTap: () => openEditor(c, prayer: prayer, item: it),
                    ),
                  ),
                ))
            .toList());
  }
}

// ---------------- Editor (criar/editar) ----------------
void openEditor(BuildContext c, {required bool prayer, Item? item}) => showModalBottomSheet(
    context: c, isScrollControlled: true, showDragHandle: true, builder: (_) => Editor(prayer: prayer, item: item));

class Editor extends StatefulWidget {
  final bool prayer;
  final Item? item;
  const Editor({super.key, required this.prayer, this.item});
  @override
  State<Editor> createState() => _EditorState();
}

class _EditorState extends State<Editor> {
  late final t = TextEditingController(text: widget.item?.title);
  late final d = TextEditingController(text: widget.item?.desc);
  late String cat = widget.item?.cat ?? (widget.prayer ? prayerCats : taskCats).first;
  late DateTime when = widget.item?.when ?? DateTime.now().add(const Duration(hours: 1));
  bool err = false;

  Future<void> _date() async {
    final r = await showDatePicker(context: context, initialDate: when, firstDate: DateTime(2020), lastDate: DateTime(2100));
    if (r != null) setState(() => when = DateTime(r.year, r.month, r.day, when.hour, when.minute));
  }

  Future<void> _time() async {
    final r = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(when));
    if (r != null) setState(() => when = DateTime(when.year, when.month, when.day, r.hour, r.minute));
  }

  Future<void> _save() async {
    if (t.text.trim().isEmpty) return setState(() => err = true);
    if (s.notif) await Notify.ask();
    s.upsert(
        widget.prayer ? s.prayers : s.tasks,
        Item(
            id: widget.item?.id ?? DateTime.now().millisecondsSinceEpoch % 2147483647,
            title: t.text.trim(), desc: d.text.trim(), cat: cat, when: when,
            done: widget.item?.done ?? false));
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final cats = widget.prayer ? prayerCats : taskCats;
    return Padding(
        padding: EdgeInsets.fromLTRB(16, 0, 16, MediaQuery.of(context).viewInsets.bottom + 16),
        child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
              controller: t,
              decoration: InputDecoration(
                  labelText: 'Título', border: const OutlineInputBorder(), errorText: err ? 'Digite um título' : null)),
          const SizedBox(height: 12),
          if (!widget.prayer) ...[
            TextField(controller: d, decoration: const InputDecoration(labelText: 'Descrição (opcional)', border: OutlineInputBorder())),
            const SizedBox(height: 12),
          ],
          DropdownButtonFormField<String>(
              value: cat,
              decoration: const InputDecoration(labelText: 'Categoria', border: OutlineInputBorder()),
              items: cats.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
              onChanged: (v) => setState(() => cat = v!)),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: OutlinedButton.icon(icon: const Icon(Icons.calendar_today), label: Text(DateFormat('dd/MM/yyyy').format(when)), onPressed: _date)),
            const SizedBox(width: 8),
            Expanded(child: OutlinedButton.icon(icon: const Icon(Icons.schedule), label: Text(DateFormat('HH:mm').format(when)), onPressed: _time)),
          ]),
          const SizedBox(height: 16),
          SizedBox(width: double.infinity, child: FilledButton(onPressed: _save, child: const Text('Guardar'))),
        ])));
  }
}

// ---------------- Início ----------------
class HomePage extends StatelessWidget {
  final void Function(int) go;
  const HomePage({super.key, required this.go});

  @override
  Widget build(BuildContext c) => live(() {
        final n = DateTime.now();
        final hi = n.hour < 12 ? 'Bom dia' : n.hour < 18 ? 'Boa tarde' : 'Boa noite';
        final p = s.prayers.where(_today).toList(), t = s.tasks.where(_today).toList();
        final all = [...p, ...t], done = all.where((e) => e.done).length;
        final th = Theme.of(c);
        final b = books[s.current];
        return ListView(padding: const EdgeInsets.only(bottom: 90), children: [
          Container(
              margin: const EdgeInsets.all(12),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(color: th.colorScheme.primaryContainer, borderRadius: BorderRadius.circular(20)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('$hi!', style: th.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
                Text('${_wd[n.weekday - 1]}, ${n.day} de ${_mo[n.month - 1]} de ${n.year}'),
                const SizedBox(height: 14),
                TweenAnimationBuilder<double>(
                    tween: Tween(end: all.isEmpty ? 0 : done / all.length),
                    duration: const Duration(milliseconds: 500),
                    builder: (_, v, __) => LinearProgressIndicator(value: v, minHeight: 8, borderRadius: BorderRadius.circular(8))),
                const SizedBox(height: 6),
                Text('$done de ${all.length} atividades de hoje concluídas'),
              ])),
          Card(
              margin: const EdgeInsets.symmetric(horizontal: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              child: ListTile(
                  leading: const Icon(Icons.menu_book),
                  title: Text('Leitura: ${b.$1} ${s.nextCh(s.current)}'),
                  subtitle: Text('Hoje: ${s.todayRead}/${s.goal} capítulos'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => go(2))),
          head(c, 'Orações de hoje'),
          ItemList(items: p, prayer: true, empty: 'Sem orações para hoje.'),
          head(c, 'Tarefas de hoje'),
          ItemList(items: t, prayer: false, empty: 'Sem tarefas para hoje.'),
        ]);
      });
}

// ---------------- Oração / Tarefas ----------------
class PrayerPage extends StatelessWidget {
  const PrayerPage({super.key});
  @override
  Widget build(BuildContext c) => live(() => ListView(padding: const EdgeInsets.only(bottom: 90), children: [
        head(c, 'Lembretes de oração'),
        ItemList(items: s.prayers, prayer: true, empty: 'Nenhum lembrete.\nToque em + para criar.'),
      ]));
}

class TaskPage extends StatelessWidget {
  const TaskPage({super.key});
  @override
  Widget build(BuildContext c) => live(() => ListView(padding: const EdgeInsets.only(bottom: 90), children: [
        head(c, 'Tarefas diárias'),
        ItemList(items: s.tasks, prayer: false, empty: 'Nenhuma tarefa.\nToque em + para criar.'),
      ]));
}

// ---------------- Bíblia ----------------
class BiblePage extends StatelessWidget {
  const BiblePage({super.key});

  void _pick(BuildContext c) => showModalBottomSheet(
      context: c,
      isScrollControlled: true,
      builder: (_) => SizedBox(
          height: MediaQuery.of(c).size.height * 0.7,
          child: ListView.builder(
              itemCount: books.length,
              itemBuilder: (_, i) => ListTile(
                  title: Text(books[i].$1),
                  subtitle: Text(i < 39 ? 'Antigo Testamento' : 'Novo Testamento'),
                  trailing: Text('${s.doneIn(i)}/${books[i].$2}'),
                  selected: i == s.current,
                  onTap: () { s.setBook(i); Navigator.pop(c); }))));

  @override
  Widget build(BuildContext c) => live(() {
        final b = s.current, bk = books[b], th = Theme.of(c);
        final done = s.doneIn(b), next = s.nextCh(b);
        return ListView(padding: const EdgeInsets.all(16), children: [
          Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              child: ListTile(
                  title: Text(bk.$1, style: th.textTheme.titleLarge),
                  subtitle: Text('$done de ${bk.$2} capítulos lidos'),
                  trailing: const Icon(Icons.expand_more),
                  onTap: () => _pick(c))),
          const SizedBox(height: 8),
          TweenAnimationBuilder<double>(
              tween: Tween(end: done / bk.$2),
              duration: const Duration(milliseconds: 500),
              builder: (_, v, __) => LinearProgressIndicator(value: v, minHeight: 8, borderRadius: BorderRadius.circular(8))),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: Text('Meta diária: ${s.goal} cap. (hoje ${s.todayRead}/${s.goal})')),
            IconButton(onPressed: () => s.setGoal(s.goal - 1), icon: const Icon(Icons.remove_circle_outline)),
            IconButton(onPressed: () => s.setGoal(s.goal + 1), icon: const Icon(Icons.add_circle_outline)),
          ]),
          if (done < bk.$2)
            FilledButton.icon(
                icon: const Icon(Icons.play_arrow),
                label: Text('Continuar: marcar capítulo $next como lido'),
                onPressed: () => s.toggleChapter(b, next))
          else
            const Center(child: Text('Livro concluído! 🎉')),
          const SizedBox(height: 16),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (var ch = 1; ch <= bk.$2; ch++)
              GestureDetector(
                  onTap: () => s.toggleChapter(b, ch),
                  child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 48,
                      height: 48,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: (s.read[b] ?? {}).contains(ch) ? th.colorScheme.primary : th.colorScheme.surfaceContainerHighest,
                          border: ch == next && done < bk.$2 ? Border.all(color: th.colorScheme.primary, width: 2) : null),
                      child: Text('$ch',
                          style: TextStyle(color: (s.read[b] ?? {}).contains(ch) ? th.colorScheme.onPrimary : null)))),
          ]),
        ]);
      });
}

// ---------------- Ajustes ----------------
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});
  @override
  Widget build(BuildContext c) => live(() => ListView(children: [
        head(c, 'Ajustes'),
        SwitchListTile(title: const Text('Tema escuro'), value: s.dark, onChanged: s.setDark),
        SwitchListTile(
            title: const Text('Notificações'),
            subtitle: const Text('Lembretes de orações e tarefas'),
            value: s.notif,
            onChanged: (v) async {
              if (v) await Notify.ask();
              s.setNotif(v);
            }),
        const ListTile(
            leading: Icon(Icons.info_outline),
            title: Text('Vida com Propósito 1.0'),
            subtitle: Text('Funciona offline. Os dados ficam guardados no seu aparelho.')),
      ]));
}
