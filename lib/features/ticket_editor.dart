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
  late BetSource source = widget.ticket?.source ?? BetSource.unspecified;
  late final entries = <Pick>[...?widget.ticket?.picks];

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
        widget.ticket?.title ?? 'NBA',
        entries,
        source: source,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.ticket == null ? 'New bet' : 'Edit bet')),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          DropdownButtonFormField<BetSource>(
            initialValue: source,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Sportsbook',
              border: OutlineInputBorder(),
            ),
            items: [
              for (final option in BetSource.values)
                DropdownMenuItem(value: option, child: Text(option.label)),
            ],
            onChanged: (value) {
              if (value != null) setState(() => source = value);
            },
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
            child: const Text('Save bet'),
          ),
        ],
      ),
    ),
  );
}
