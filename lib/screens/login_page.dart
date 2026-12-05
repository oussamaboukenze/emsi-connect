import 'package:flutter/material.dart';
import 'package:emsi_connect/screens/home_page.dart';


class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  // Permet de déclencher la validation du formulaire.
  final _formKey = GlobalKey<FormState>();

  // Permettent de récupérer le texte des champs.
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  // Le mot de passe est masqué au départ.
  bool _showPassword = false;

  void _verifyForm() {
    // Validation locale uniquement (pas une vraie authentification).
    if (_formKey.currentState!.validate()) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const HomePage()),
      );
    }
  }

  @override
  void dispose() {
    // Libère les ressources lorsque la page est supprimée.
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Connexion')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 24),

                    Icon(
                      Icons.school_outlined,
                      size: 64,
                      color: colors.primary,
                    ),

                    const SizedBox(height: 16),

                    Text(
                      'Bienvenue sur EMSI Connect',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(color: colors.primary),
                    ),

                    const SizedBox(height: 8),

                    const Text(
                      'Saisissez votre email et votre mot de passe.',
                      textAlign: TextAlign.center,
                    ),

                    const SizedBox(height: 32),

                    // Champ email.
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autocorrect: false,
                      decoration: const InputDecoration(
                        labelText: 'Adresse email',
                        hintText: 'exemple@emsi.ma',
                        prefixIcon: Icon(Icons.email_outlined),
                      ),
                      validator: (value) {
                        final email = (value ?? '').trim();

                        if (email.isEmpty) {
                          return 'Email obligatoire';
                        }

                        if (!RegExp(r'^[^\s@]+@[^\s@.]+(?:\.[^\s@.]+)+$')
                            .hasMatch(email)) {
                          return 'Email invalide';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 16),

                    // Champ mot de passe.
                    TextFormField(
                      controller: _passwordController,
                      obscureText: !_showPassword,
                      autocorrect: false,
                      enableSuggestions: false,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _verifyForm(),
                      decoration: InputDecoration(
                        labelText: 'Mot de passe',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          tooltip: _showPassword
                              ? 'Masquer le mot de passe'
                              : 'Afficher le mot de passe',
                          icon: Icon(
                            _showPassword
                                ? Icons.visibility_off
                                : Icons.visibility,
                          ),
                          onPressed: () {
                            setState(() {
                              _showPassword = !_showPassword;
                            });
                          },
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Mot de passe obligatoire';
                        }

                        if (value.length < 8) {
                          return 'Au moins 8 caractères';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 24),

                    ElevatedButton(
                      onPressed: _verifyForm,
                      child: const Text('Vérifier la saisie'),
                    ),

                    const SizedBox(height: 16),

                    const Text(
                      'Validation locale : aucune connexion à un serveur.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
