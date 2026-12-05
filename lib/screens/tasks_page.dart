import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class TasksPage extends StatefulWidget {
  const TasksPage({super.key, required this.uid});

  final String uid;

  @override
  State<TasksPage> createState() => _TasksPageState();
}

class _TasksPageState extends State<TasksPage> {
  late final _tasks = FirebaseFirestore.instance.collection('tasks');
  late final _taskUpdates = _tasks
      .where('userId', isEqualTo: widget.uid)
      .snapshots();

  Future<void> _save(Future<void> Function() operation) async {
    try {
      await operation();
    } on FirebaseException catch (error) {
      if (!mounted) return;
      final message = error.code == 'permission-denied'
          ? 'Vous n’avez pas accès à cette tâche.'
          : 'Impossible d’enregistrer la modification. Réessayez.';
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _edit([
    QueryDocumentSnapshot<Map<String, dynamic>>? task,
  ]) async {
    final data = task?.data();
    final details = await showDialog<({String title, String description})>(
      context: context,
      builder: (_) => _TaskDialog(
        title: data?['title'] as String? ?? '',
        description: data?['description'] as String? ?? '',
        editing: task != null,
      ),
    );
    if (!mounted || details == null) return;

    final fields = {'title': details.title, 'description': details.description};
    await _save(() async {
      if (task != null) {
        await task.reference.update(fields);
      } else {
        await _tasks.add({
          ...fields,
          'completed': false,
          'userId': widget.uid,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
    });
  }

  Future<void> _delete(DocumentReference<Map<String, dynamic>> task) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer la tâche'),
        content: const Text('Voulez-vous vraiment supprimer cette tâche ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (mounted && confirmed == true) await _save(task.delete);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mes tâches')),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Ajouter une tâche',
        onPressed: _edit,
        child: const Icon(Icons.add),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _taskUpdates,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('Impossible de charger les tâches.'),
            );
          }
          final tasks = snapshot.data?.docs;
          if (tasks == null) {
            return const Center(child: CircularProgressIndicator());
          }
          if (tasks.isEmpty) {
            return const Center(child: Text('Aucune tâche pour le moment.'));
          }
          return ListView.builder(
            padding: const EdgeInsets.only(bottom: 88),
            itemCount: tasks.length,
            itemBuilder: (context, index) {
              final task = tasks[index];
              final data = task.data();
              final description = data['description'] as String? ?? '';
              return ListTile(
                key: ValueKey(task.id),
                leading: Checkbox(
                  semanticLabel: 'Tâche terminée',
                  value: data['completed'] == true,
                  onChanged: (value) {
                    if (value == null) return;
                    _save(() => task.reference.update({'completed': value}));
                  },
                ),
                title: Text(data['title'] as String? ?? ''),
                subtitle: description.isEmpty ? null : Text(description),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Modifier la tâche',
                      onPressed: () => _edit(task),
                      icon: const Icon(Icons.edit_outlined),
                    ),
                    IconButton(
                      tooltip: 'Supprimer la tâche',
                      onPressed: () => _delete(task.reference),
                      icon: const Icon(Icons.delete_outline),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _TaskDialog extends StatefulWidget {
  const _TaskDialog({
    required this.title,
    required this.description,
    required this.editing,
  });

  final String title;
  final String description;
  final bool editing;

  @override
  State<_TaskDialog> createState() => _TaskDialogState();
}

class _TaskDialogState extends State<_TaskDialog> {
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.title);
  late final _description = TextEditingController(text: widget.description);

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: Text(widget.editing ? 'Modifier la tâche' : 'Ajouter une tâche'),
      content: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              autofocus: true,
              controller: _title,
              decoration: const InputDecoration(labelText: 'Titre'),
              validator: (value) =>
                  (value ?? '').trim().isEmpty ? 'Titre obligatoire' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _description,
              decoration: const InputDecoration(labelText: 'Description'),
              maxLines: 3,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annuler'),
        ),
        FilledButton(
          onPressed: () {
            if (!_form.currentState!.validate()) return;
            Navigator.pop(context, (
              title: _title.text.trim(),
              description: _description.text.trim(),
            ));
          },
          child: const Text('Enregistrer'),
        ),
      ],
    );
  }
}
