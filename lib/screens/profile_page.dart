import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:emsi_connect/screens/student_details_page.dart';

// Bonus B : StatefulWidget car le nom peut être modifié.
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final String _program = 'Informatique';
  final _nameController = TextEditingController();
  bool _savingName = false;
  String get _name =>
      FirebaseAuth.instance.currentUser?.displayName ?? 'Étudiant EMSI';

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  // Bonus B : AlertDialog avec TextField pour modifier le nom.
  Future<void> _editName() async {
    _nameController.text = _name;

    final newName = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Modifier le nom'),
        content: TextField(
          controller: _nameController,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Nom complet'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context), // retourne null
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () =>
                Navigator.pop(context, _nameController.text.trim()),
            child: const Text('Valider'),
          ),
        ],
      ),
    );

    if (!mounted || newName == null || newName.isEmpty) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    setState(() => _savingName = true);
    try {
      await user.updateDisplayName(newName);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impossible de modifier le nom.')),
      );
    } finally {
      if (mounted) setState(() => _savingName = false);
    }
  }

  Widget _infoRow(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Icon(icon),
          const SizedBox(width: 12),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    return Scaffold(
      appBar: AppBar(title: const Text('Mon profil')),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 150,
                child: Stack(
                  children: [
                    Container(
                      height: 110,
                      decoration: BoxDecoration(
                        color: Colors.green.shade100,
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    const Align(
                      alignment: Alignment.bottomCenter,
                      child: CircleAvatar(
                        radius: 45,
                        backgroundImage: AssetImage('assets/images/profil.jpg'),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              const Text(
                'Informations personnelles',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 16),
              _infoRow(Icons.person, 'Nom : $_name'),
              const SizedBox(height: 12),
              _infoRow(Icons.school, 'Filière : $_program'),
              const SizedBox(height: 12),
              _infoRow(Icons.layers, 'Niveau : S5'),
              const SizedBox(height: 12),
              _infoRow(Icons.email, 'Email : ${user?.email ?? '—'}'),
              _infoRow(Icons.badge_outlined, 'UID : ${user?.uid ?? '—'}'),
              const SizedBox(height: 12),
              _infoRow(Icons.calendar_month, 'Année universitaire : 2026–2027'),

              const SizedBox(height: 24),

              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _savingName ? null : _editName,
                      child: const Text(
                        'Modifier le profil',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      // Partie IV : on transmet les valeurs de ProfilePage.
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => StudentDetailsPage(
                              studentName: _name,
                              program: _program,
                            ),
                          ),
                        );
                      },
                      child: const Text('Voir les détails'),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // Bonus B
              OutlinedButton.icon(
                onPressed: _savingName ? null : _editName,
                icon: const Icon(Icons.edit),
                label: const Text('Modifier le nom'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
