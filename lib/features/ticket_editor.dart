import 'package:material_ui/material_ui.dart';

import '../domain/ticket.dart';
import '../data/espn.dart';
import 'pick_editor.dart';

class TicketEditor extends StatefulWidget {
  final Ticket? ticket;
  final Espn feed;
  const TicketEditor(this.feed, {this.ticket, super.key});
  @override
  State<TicketEditor> createState() => _TicketEditorState();
}

class _TicketEditorState extends State<TicketEditor> {
  late final title = TextEditingController(text: widget.ticket?.title ?? '');
  late final entries = <Pick>[...?widget.ticket?.picks];
  @override
  void dispose() {
    title.dispose();
    super.dispose();
  }

  Future<void> add() async {
    final p = await Navigator.push<Pick>(
      context,
      MaterialPageRoute(builder: (_) => PickEditor(widget.feed)),
    );
    if (mounted && p != null) setState(() => entries.add(p));
  }

  void save() {
    final now = DateTime.now();
    Navigator.pop(
      context,
      Ticket(
        widget.ticket?.id ?? now.microsecondsSinceEpoch.toString(),
        title.text.trim().isEmpty
            ? 'NBA · ${MaterialLocalizations.of(context).formatShortDate(now)}'
            : title.text.trim(),
        entries,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.ticket == null ? 'New ticket' : 'Edit ticket'),
    ),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          TextField(
            controller: title,
            maxLength: 48,
            decoration: const InputDecoration(
              labelText: 'Ticket name (optional)',
              border: OutlineInputBorder(),
            ),
          ),
          for (final (i, p) in entries.indexed)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(p.name),
              subtitle: Text('${p.matchup} · ${p.label}'),
              trailing: IconButton(
                tooltip: 'Remove entry',
                icon: const Icon(Icons.remove_circle_outline),
                onPressed: () => setState(() => entries.removeAt(i)),
              ),
            ),
          OutlinedButton.icon(
            onPressed: add,
            icon: const Icon(Icons.add),
            label: const Text('Add NBA entry'),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: entries.isEmpty ? null : save,
            child: const Text('Save ticket'),
          ),
        ],
      ),
    ),
  );
}
