import 'package:material_ui/material_ui.dart';

class PlayerSearch extends StatelessWidget {
  final Map<String, String> names;
  final String? selected;
  final ValueChanged<String> choose;
  const PlayerSearch(this.names, this.selected, this.choose, {super.key});

  Future<void> open(BuildContext context) async {
    final id = await showDialog<String>(
      context: context,
      builder: (_) => _Roster(names),
    );
    if (context.mounted && id != null) choose(id);
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: InkWell(
      onTap: () => open(context),
      child: InputDecorator(
        decoration: const InputDecoration(
          labelText: 'Player',
          suffixIcon: Icon(Icons.search),
          border: OutlineInputBorder(),
        ),
        child: Text(names[selected] ?? 'Choose player'),
      ),
    ),
  );
}

class _Roster extends StatefulWidget {
  final Map<String, String> names;
  const _Roster(this.names);
  @override
  State<_Roster> createState() => _RosterState();
}

class _RosterState extends State<_Roster> {
  String query = '';
  String normalize(String text) => text
      .toLowerCase()
      .replaceAll(RegExp('[ćčç]'), 'c')
      .replaceAll(RegExp('[šś]'), 's')
      .replaceAll(RegExp('[žź]'), 'z')
      .replaceAll(RegExp('[éèë]'), 'e')
      .replaceAll(RegExp('[áàä]'), 'a')
      .replaceAll(RegExp('[óòö]'), 'o')
      .replaceAll(RegExp('[^a-z0-9]'), '');
  @override
  Widget build(BuildContext context) {
    final results = widget.names.entries
        .where((e) => normalize(e.value).contains(query))
        .toList();
    return Dialog(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              autofocus: true,
              decoration: const InputDecoration(
                hintText: 'Search player or team',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (s) => setState(() => query = normalize(s)),
            ),
          ),
          if (results.isEmpty)
            const Padding(
              padding: EdgeInsets.all(20),
              child: Text('No matching players'),
            )
          else
            Flexible(
              child: ListView.builder(
                key: ValueKey(query),
                shrinkWrap: true,
                itemCount: results.length,
                itemBuilder: (context, i) => ListTile(
                  title: Text(results[i].value),
                  onTap: () => Navigator.pop(context, results[i].key),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
