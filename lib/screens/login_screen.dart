import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../database/database_helper.dart';
import '../providers/app_provider.dart';
import '../utils/session_manager.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();

  bool _isRegisterMode = false;
  bool _isLoading = false;
  bool _obscurePassword = true;

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _securityQuestionController = TextEditingController();
  final _securityAnswerController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _securityQuestionController.dispose();
    _securityAnswerController.dispose();
    super.dispose();
  }

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade700 : Colors.green.shade700,
      ),
    );
  }

  void _saveSessionFromMap(Map<String, dynamic> userMap) {
    final rawId = userMap['id'];
    final id = rawId is int ? rawId : int.tryParse(rawId.toString()) ?? 0;
    final name = (userMap['name'] ?? '').toString();
    final email = (userMap['email'] ?? '').toString();

    SessionManager.instance.setUser(
      id: id,
      name: name,
      email: email,
    );

    if (mounted) {
      context.read<AppProvider>().notifyDataUpdated();
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final email = _emailController.text.trim();
      final password = _passwordController.text;

      if (_isRegisterMode) {
        final createdUser = await DatabaseHelper.instance.registerUser(
          name: _nameController.text.trim(),
          email: email,
          password: password,
          securityQuestion: _securityQuestionController.text.trim(),
          securityAnswer: _securityAnswerController.text.trim(),
        );

        if (createdUser == null) {
          _showMessage('Cet email est déjà utilisé.', isError: true);
          return;
        }

        _saveSessionFromMap(createdUser);
        _showMessage('Compte créé avec succès !');
      } else {
        final user = await DatabaseHelper.instance.loginUser(
          email: email,
          password: password,
        );

        if (user == null) {
          _showMessage('Email ou mot de passe incorrect.', isError: true);
          return;
        }

        _saveSessionFromMap(user);
      }

      if (!mounted) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        Navigator.of(context).pushReplacementNamed('/home');
      });
    } catch (e) {
      _showMessage('Erreur : $e', isError: true);
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _openForgotPasswordDialog() async {
    final resetEmailController = TextEditingController(
      text: _emailController.text.trim(),
    );
    final answerController = TextEditingController();
    final newPasswordController = TextEditingController();
    String? loadedQuestion;
    bool checkedEmail = false;
    String? dialogError;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            Future<void> fetchQuestion() async {
              final email = resetEmailController.text.trim();
              if (email.isEmpty || !email.contains('@')) {
                setDialogState(() {
                  dialogError = 'Saisis une adresse email valide.';
                });
                return;
              }
              final q = await DatabaseHelper.instance.getSecurityQuestion(email);
              if (!context.mounted) return;
              setDialogState(() {
                checkedEmail = true;
                loadedQuestion = q;
                dialogError = null;
              });
            }

            Future<void> confirmReset() async {
              final email = resetEmailController.text.trim();
              final newPass = newPasswordController.text;
              if (newPass.length < 4) {
                setDialogState(() {
                  dialogError =
                      'Le nouveau mot de passe doit contenir au moins 4 caractères.';
                });
                return;
              }

              final ok = await DatabaseHelper.instance.resetPassword(
                email: email,
                newPassword: newPass,
                securityAnswer: answerController.text.trim(),
              );

              if (!context.mounted) return;
              if (!ok) {
                setDialogState(() {
                  dialogError =
                      'Impossible de réinitialiser (email introuvable ou réponse incorrecte).';
                });
                return;
              }

              if (dialogContext.mounted) {
                Navigator.of(dialogContext).pop();
              }
              _showMessage('Mot de passe mis à jour. Tu peux te connecter.');
            }

            return AlertDialog(
              title: const Text('Réinitialiser le mot de passe'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: resetEmailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Email du compte',
                        prefixIcon: Icon(Icons.email_outlined),
                      ),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton(
                      onPressed: fetchQuestion,
                      child: const Text('Vérifier la question de sécurité'),
                    ),
                    if (checkedEmail) ...[
                      const SizedBox(height: 12),
                      Text(
                        loadedQuestion != null && loadedQuestion!.isNotEmpty
                            ? 'Question : $loadedQuestion'
                            : 'Aucune question de sécurité définie pour ce compte.',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      if (loadedQuestion != null &&
                          loadedQuestion!.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        TextField(
                          controller: answerController,
                          decoration: const InputDecoration(
                            labelText: 'Réponse secrète',
                            prefixIcon: Icon(Icons.lock_open_outlined),
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      TextField(
                        controller: newPasswordController,
                        obscureText: true,
                        decoration: const InputDecoration(
                            labelText: 'Nouveau mot de passe',
                            prefixIcon: Icon(Icons.key_outlined)),
                      ),
                    ],
                    if (dialogError != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        dialogError!,
                        style: TextStyle(color: Colors.red.shade700, fontSize: 13),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('Annuler'),
                ),
                if (checkedEmail)
                  FilledButton(
                    onPressed: confirmReset,
                    child: const Text('Valider'),
                  ),
              ],
            );
          },
        );
      },
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      resetEmailController.dispose();
      answerController.dispose();
      newPasswordController.dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Icon(
                        Icons.check_circle_outline,
                        size: 48,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'UniTask',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _isRegisterMode
                            ? 'Créer un espace étudiant privé'
                            : 'Connecte-toi à ton espace',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 24),
                      if (_isRegisterMode) ...[
                        TextFormField(
                          controller: _nameController,
                          decoration: const InputDecoration(
                            labelText: 'Nom complet',
                            prefixIcon: Icon(Icons.person_outline),
                            border: OutlineInputBorder(),
                          ),
                          validator: (value) {
                            if (!_isRegisterMode) return null;
                            if (value == null || value.trim().isEmpty) {
                              return 'Entre ton nom';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 14),
                      ],
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                          labelText: 'Email',
                          prefixIcon: Icon(Icons.email_outlined),
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          if (value == null || !value.contains('@')) {
                            return 'Entre un email valide';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        decoration: InputDecoration(
                          labelText: 'Mot de passe',
                          prefixIcon: const Icon(Icons.lock_outline),
                          border: const OutlineInputBorder(),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_off
                                  : Icons.visibility,
                            ),
                            onPressed: () {
                              setState(() => _obscurePassword = !_obscurePassword);
                            },
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.length < 4) {
                            return 'Au moins 4 caractères';
                          }
                          return null;
                        },
                      ),
                      if (_isRegisterMode) ...[
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _securityQuestionController,
                          decoration: const InputDecoration(
                            labelText: 'Question de sécurité (optionnel)',
                            prefixIcon: Icon(Icons.help_outline),
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _securityAnswerController,
                          decoration: const InputDecoration(
                            labelText: 'Réponse secrète (optionnel)',
                            prefixIcon: Icon(Icons.shield_outlined),
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ],
                      if (!_isRegisterMode) ...[
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: _openForgotPasswordDialog,
                            child: const Text('Mot de passe oublié ?'),
                          ),
                        ),
                      ] else ...[
                        const SizedBox(height: 16),
                      ],
                      FilledButton(
                        onPressed: _isLoading ? null : _submit,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: _isLoading
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : Text(
                                  _isRegisterMode ? "S'inscrire" : 'Se connecter',
                                ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextButton(
                        onPressed: () {
                          setState(() {
                            _isRegisterMode = !_isRegisterMode;
                          });
                        },
                        child: Text(
                          _isRegisterMode
                              ? 'Déjà un compte ? Se connecter'
                              : 'Pas encore de compte ? Créer un compte',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
