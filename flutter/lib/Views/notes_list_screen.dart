import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'create_note_screen.dart';
import 'edit_note_screen.dart';
import '/SQLite/local_db.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

class NotesListScreen extends StatefulWidget {
  const NotesListScreen({super.key});

  @override
  State<NotesListScreen> createState() => _NotesListScreenState();
}

class _NotesListScreenState extends State<NotesListScreen> {
  final ApiService apiService = ApiService();
  List<dynamic> notes = [];
  bool isLoading = true;
  bool isOffline = false;

  @override
  void initState() {
    super.initState();
    _loadNotes();
    _listenConnectivity();
  }

  void _listenConnectivity() {
    Connectivity().onConnectivityChanged.listen((result) async {
      if (result != ConnectivityResult.none) {
        setState(() => isOffline = false);
        await apiService.syncPendingNotes();
        _loadNotes();
      } else {
        setState(() => isOffline = true);
      }
    });
  }

  Future<void> _loadNotes() async {
    try {
      if (isOffline) {
        final localNotes = await LocalDB.getNotes();
        setState(() {
          notes = localNotes;
          isLoading = false;
        });
      } else {
        final data = await apiService.getNotes();
        setState(() {
          notes = data;
          isLoading = false;
        });
        for (var note in data) {
          await LocalDB.insertNote({
            "id": note["id"],
            "title": note["title"],
            "content": note["content"],
            "synced": 1
          });
        }
      }
    } catch (e) {
      setState(() => isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error cargando notas: $e")),
        );
      }
    }
  }

  Future<void> _logout() async {
    await apiService.logout();
    if (mounted) {
      Navigator.pushReplacementNamed(context, "/login");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Mis Notas"),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: _logout,
          )
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : notes.isEmpty
              ? const Center(child: Text("No tienes notas todavía 📭"))
              : ListView.builder(
                  itemCount: notes.length,
                  itemBuilder: (context, index) {
                    final note = notes[index];
                    return Card(
                      margin: const EdgeInsets.symmetric(
                          vertical: 6, horizontal: 12),
                      child: ListTile(
                        title: Text(note["title"]),
                        subtitle: Text(note["content"]),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit, color: Colors.blue),
                              onPressed: () async {
                                final updated = await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => EditNoteScreen(
                                      noteId: note["id"],
                                      currentTitle: note["title"],
                                      currentContent: note["content"],
                                    ),
                                  ),
                                );
                                if (updated == true) _loadNotes();
                              },
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red),
                              onPressed: () async {
                                final confirm = await showDialog<bool>(
                                  context: context,
                                  builder: (_) => AlertDialog(
                                    title: const Text("Eliminar nota"),
                                    content: const Text(
                                        "¿Seguro que deseas eliminar esta nota?"),
                                    actions: [
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.pop(context, false),
                                        child: const Text("Cancelar"),
                                      ),
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.pop(context, true),
                                        child: const Text("Eliminar"),
                                      ),
                                    ],
                                  ),
                                );

                                if (confirm == true) {
                                  final success = await apiService
                                      .deleteNote(note["id"]);
                                  if (success) {
                                    _loadNotes();
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                          content:
                                              Text("Nota eliminada ✅")),
                                    );
                                  } else {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                          content:
                                              Text("Error al eliminar ❌")),
                                    );
                                  }
                                }
                              },
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final created = await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const CreateNoteScreen()),
          );
          if (created == true) {
            _loadNotes();
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text("Nota creada con éxito ✅")),
              );
            }
          }
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}
