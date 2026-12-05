import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class TasksPage extends StatefulWidget {
  const TasksPage({super.key});

  @override
  State<TasksPage> createState() => _TasksPageState();
}

class _TasksPageState extends State<TasksPage> {
  final _supabase = Supabase.instance.client;
  late final String _userId;
  late final Stream<List<Map<String, dynamic>>> _tasks;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _userId = _supabase.auth.currentUser!.id;
    _tasks = _supabase
        .from('tasks')
        .stream(primaryKey: ['id'])
        .eq('user_id', _userId)
        .order('created_at', ascending: false);
  }

  Future<void> _save(Future<void> Function() operation) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await operation();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Opération impossible. $error')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _addTask() async {
    final task = await showDialog<Map<String, String>>(
      context: context,
      builder: (dialogContext) {
        final formKey = GlobalKey<FormState>();
        var title = '';
        var description = '';

        return AlertDialog(
          title: const Text('Nouvelle tâche'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    decoration: const InputDecoration(labelText: 'Titre'),
                    validator: (value) =>
                        (value ?? '').trim().isEmpty ? 'Entre un titre' : null,
                    onSaved: (value) => title = value!.trim(),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    decoration: const InputDecoration(labelText: 'Description'),
                    onSaved: (value) => description = (value ?? '').trim(),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () {
                if (!formKey.currentState!.validate()) return;
                formKey.currentState!.save();
                Navigator.of(dialogContext).pop({
                  'title': title,
                  'description': description,
                });
              },
              child: const Text('Ajouter'),
            ),
          ],
        );
      },
    );

    if (!mounted || task == null) return;
    await _save(() async {
      await _supabase.from('tasks').insert({
        ...task,
        'user_id': _userId,
        'completed': false,
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mes tâches')),
      floatingActionButton: FloatingActionButton(
        onPressed: _saving ? null : _addTask,
        child: const Icon(Icons.add),
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: _tasks,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text('Erreur de chargement. ${snapshot.error}'),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final tasks = snapshot.data!;
          if (tasks.isEmpty) {
            return const Center(child: Text('Aucune tâche'));
          }
          return ListView.builder(
            itemCount: tasks.length,
            itemBuilder: (context, index) {
              final task = tasks[index];
              final id = task['id'];
              final description = task['description'] as String?;
              return ListTile(
                leading: Checkbox(
                  value: task['completed'] == true,
                  onChanged: _saving
                      ? null
                      : (checked) => _save(() async {
                            await _supabase
                                .from('tasks')
                                .update({'completed': checked == true})
                                .eq('id', id);
                          }),
                ),
                title: Text(task['title'] as String),
                subtitle: description == null || description.isEmpty
                    ? null
                    : Text(description),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline),
                  tooltip: 'Supprimer',
                  onPressed: _saving
                      ? null
                      : () => _save(() async {
                            await _supabase
                                .from('tasks')
                                .delete()
                                .eq('id', id);
                          }),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
