import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../pages/settings_page.dart';
import '../providers/notes_providers.dart';
import '../widgets/note_tile.dart';

class NotesPage extends ConsumerWidget {
  const NotesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notesAsync = ref.watch(notesProvider);
    final query = ref.watch(searchQueryProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Offline Notes'),
        actions: [
          IconButton(
            icon: const Icon(Icons.sync),
            onPressed: () async {
              ref.invalidate(syncNotesProvider);
              try {
                final count = await ref.read(syncNotesProvider.future);
                ref.invalidate(notesProvider);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('$count catatan berhasil disinkronkan'),
                    ),
                  );
                }
              } on Exception catch (error) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Gagal menyinkronkan catatan: $error'),
                    ),
                  );
                }
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SettingsPage()),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Cari judul catatan',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: (value) =>
                  ref.read(searchQueryProvider.notifier).setQuery(value),
            ),
          ),
          Expanded(
            child: notesAsync.when(
              data: (notes) {
                final visibleNotes = ref.read(searchNotesProvider)(
                  notes,
                  query,
                );
                if (visibleNotes.isEmpty) {
                  return Center(
                    child: Text(
                      query.trim().isEmpty
                          ? 'Belum ada catatan.'
                          : 'Tidak ada catatan yang cocok.',
                    ),
                  );
                }
                return ListView.builder(
                  itemCount: visibleNotes.length,
                  itemBuilder: (context, index) {
                    final note = visibleNotes[index];
                    return NoteTile(
                      note: note,
                      onTap: note.id == null
                          ? null
                          : () => context.push('/note/${note.id}'),
                    );
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stackTrace) =>
                  Center(child: Text('Error: $error')),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final result = await ref
              .read(addNoteProvider)
              .call(
                title: 'Catatan Baru ${DateTime.now().second}',
                body: 'Ini isi catatan offline',
              );
          if (result.failure case final failure?) {
            if (context.mounted) {
              ScaffoldMessenger.of(context)
                  .showSnackBar(SnackBar(content: Text(failure.message)));
            }
            return;
          }
          ref.read(searchQueryProvider.notifier).setQuery('');
          ref.invalidate(notesProvider);
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}
