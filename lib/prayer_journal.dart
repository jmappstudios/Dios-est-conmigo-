import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class JournalEntry {
  const JournalEntry({required this.id, required this.date, required this.title, required this.text});

  final String id, title, text;
  final DateTime date;

  factory JournalEntry.fromJson(Map<String, dynamic> json) => JournalEntry(
    id: json['id'] as String,
    date: DateTime.parse(json['date'] as String),
    title: json['title'] as String,
    text: json['text'] as String,
  );

  Map<String, dynamic> toJson() => {
    'id': id, 'date': date.toIso8601String(), 'title': title, 'text': text,
  };
}

class JournalStore {
  static const key = 'privatePrayerJournal';

  static List<JournalEntry> read(SharedPreferences prefs) =>
      (prefs.getStringList(key) ?? []).map((raw) =>
        JournalEntry.fromJson(jsonDecode(raw) as Map<String, dynamic>)).toList();

  static Future<bool> write(SharedPreferences prefs, List<JournalEntry> entries) =>
      prefs.setStringList(key, entries.map((entry) => jsonEncode(entry.toJson())).toList());
}

class PrayerJournal extends StatefulWidget {
  const PrayerJournal({super.key, required this.prefs, required this.fontSize});

  final SharedPreferences prefs;
  final double fontSize;

  @override
  State<PrayerJournal> createState() => _PrayerJournalState();
}

class _PrayerJournalState extends State<PrayerJournal> {
  List<JournalEntry> entries = [];
  bool readError = false;
  bool saving = false;

  @override
  void initState() {
    super.initState();
    try {
      entries = JournalStore.read(widget.prefs);
    } catch (_) {
      readError = true; // Do not overwrite an unreadable journal.
    }
  }

  Future<void> persist(List<JournalEntry> next) async {
    if (saving || readError) return;
    setState(() => saving = true);
    var saved = false;
    try {
      saved = await JournalStore.write(widget.prefs, next);
    } catch (_) {
      // Keep the previous visible entries in case of failure.
    }
    if (!mounted) return;
    setState(() {
      if (saved) entries = next;
      saving = false;
    });
    if (!saved) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo guardar el diario. Inténtalo de nuevo.')),
      );
    }
  }

  Future<void> edit([JournalEntry? entry]) async {
    if (saving || readError) return;
    final result = await showDialog<(String, String)>(
      context: context,
      builder: (context) => _JournalEditor(entry: entry),
    );
    if (!mounted || result == null) return;
    final now = DateTime.now();
    final edited = JournalEntry(id: entry?.id ?? now.microsecondsSinceEpoch.toString(),
      date: entry?.date ?? now, title: result.$1, text: result.$2);
    await persist([if (entry == null) edited,
      for (final item in entries) if (item.id == edited.id) edited else item]);
  }

  Future<void> remove(JournalEntry entry) async {
    final confirm = await showDialog<bool>(context: context, builder: (context) =>
      AlertDialog(title: const Text('¿Eliminar esta oración?'),
        content: const Text('Esta acción no se puede deshacer.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Eliminar')),
        ]));
    if (mounted && confirm == true) {
      await persist(entries.where((item) => item.id != entry.id).toList());
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Text('Anota tus oraciones, agradecimientos y reflexiones. Se guardan en este dispositivo; no se publican ni se envían a un servidor de la app.'),
      const SizedBox(height: 12),
      FilledButton.icon(onPressed: saving || readError ? null : () => edit(),
        icon: const Icon(Icons.edit_note), label: const Text('Nueva oración')),
      const SizedBox(height: 12),
      if (readError)
        const Text('No se pudo abrir el diario. No se sobrescribirán tus notas.')
      else if (entries.isEmpty)
        const Card(child: Padding(padding: EdgeInsets.all(20),
          child: Text('Tu diario está vacío. Escribe cuando lo desees.')))
      else
        for (final entry in entries)
          Card(child: Padding(padding: const EdgeInsets.all(18),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(entry.title.isEmpty ? 'Mi oración' : entry.title,
                  style: Theme.of(context).textTheme.titleLarge),
                Text(MaterialLocalizations.of(context).formatFullDate(entry.date),
                  style: Theme.of(context).textTheme.labelMedium),
                const SizedBox(height: 10),
                Text(entry.text, style: TextStyle(fontSize: widget.fontSize, height: 1.5)),
                Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                  IconButton(tooltip: 'Editar oración', onPressed: saving ? null : () => edit(entry),
                    icon: const Icon(Icons.edit_outlined)),
                  IconButton(tooltip: 'Eliminar oración', onPressed: saving ? null : () => remove(entry),
                    icon: const Icon(Icons.delete_outline)),
                ]),
              ]),
          )),
      const Padding(padding: EdgeInsets.all(8),
        child: Text('Las notas no están cifradas aparte. Android puede incluirlas en sus copias de seguridad.')),
    ],
  );
}

class _JournalEditor extends StatefulWidget {
  const _JournalEditor({this.entry});
  final JournalEntry? entry;

  @override
  State<_JournalEditor> createState() => _JournalEditorState();
}

class _JournalEditorState extends State<_JournalEditor> {
  late final title = TextEditingController(text: widget.entry?.title ?? '');
  late final note = TextEditingController(text: widget.entry?.text ?? '');

  @override
  void dispose() {
    title.dispose();
    note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.entry == null ? 'Nueva oración' : 'Editar oración'),
    scrollable: true,
    content: Column(mainAxisSize: MainAxisSize.min, children: [
      TextField(controller: title, maxLength: 80,
        decoration: const InputDecoration(labelText: 'Título (opcional)')),
      TextField(controller: note, maxLength: 2000, minLines: 4, maxLines: 8,
        onChanged: (_) => setState(() {}),
        decoration: const InputDecoration(labelText: 'Mi oración o reflexión',
          alignLabelWithHint: true, border: OutlineInputBorder())),
    ]),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
      FilledButton(onPressed: note.text.trim().isEmpty ? null : () =>
        Navigator.pop(context, (title.text.trim(), note.text.trim())), child: const Text('Guardar')),
    ],
  );
}
