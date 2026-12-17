import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../database/database_helper.dart';
import '../providers/app_provider.dart';
import '../utils/language_manager.dart';
import '../utils/session_manager.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final LanguageManager _lang = LanguageManager.instance;
  bool _isLoggingOut = false;

  String _userName = 'Étudiant UniTask';
  String _userEmail = '';
  int? _userId;
  int _tasksCount = 0;
  int _eventsCount = 0;

  @override
  void initState() {
    super.initState();
    _loadProfileData();
    DatabaseHelper.dataChanged.addListener(_loadProfileData);
  }

  @override
  void dispose() {
    DatabaseHelper.dataChanged.removeListener(_loadProfileData);
    super.dispose();
  }

  Future<void> _loadProfileData() async {
    final session = SessionManager.instance;
    final userId = session.currentUserId;

    String resolvedName = 'Étudiant UniTask';
    String resolvedEmail = '';

    final nameVal = session.currentUserName;
    final emailVal = session.currentUserEmail;

    if (nameVal != null && nameVal.trim().isNotEmpty) {
      resolvedName = nameVal.trim();
    }
    if (emailVal != null && emailVal.trim().isNotEmpty) {
      resolvedEmail = emailVal.trim();
    }

    int tasksLen = 0;
    int eventsLen = 0;

    if (userId != null) {
      try {
        final tasks = await DatabaseHelper.instance.getTasksForUser(userId);
        final events = await DatabaseHelper.instance.getEventsForUser(userId);
        tasksLen = tasks.length;
        eventsLen = events.length;
      } catch (_) {}
    }

    if (!mounted) return;
    setState(() {
      _userId = userId;
      _userName = resolvedName;
      _userEmail = resolvedEmail;
      _tasksCount = tasksLen;
      _eventsCount = eventsLen;
    });
  }

  String _getInitials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'U';
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
        .toUpperCase();
  }

  Future<void> _changeLanguage(String code) async {
    final appProvider = context.read<AppProvider>();
    try {
      await appProvider.setLanguage(code);
    } catch (_) {
      _lang.languageNotifier.value = code;
      appProvider.notifyDataUpdated();
    }

    if (!mounted) return;
    setState(() {});
  }

  void _logout() {
    if (_isLoggingOut) return;
    setState(() => _isLoggingOut = true);

    SessionManager.instance.clear();
    context.read<AppProvider>().notifyDataUpdated();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
    });
  }

  Widget _buildBlueAvatar(ColorScheme colorScheme) {
    final initials = _getInitials(_userName);

    return Stack(
      alignment: Alignment.bottomRight,
      children: [
        Container(
          width: 96,
          height: 96,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF1D4ED8),
                Color(0xFF3B82F6),
                Color(0xFF60A5FA),
              ],
            ),
            border: Border.all(
              color: Colors.white,
              width: 3,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF2563EB).withValues(alpha: 0.32),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Center(
            child: Text(
              initials,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 32,
                fontWeight: FontWeight.bold,
                letterSpacing: 1,
              ),
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: colorScheme.primary,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2),
          ),
          child: const Icon(
            Icons.verified_user,
            size: 16,
            color: Colors.white,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppProvider>();
    final colorScheme = Theme.of(context).colorScheme;
    final currentCode = appState.languageCode;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            children: [
              Card(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: BorderSide(color: colorScheme.outlineVariant),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      _buildBlueAvatar(colorScheme),
                      const SizedBox(height: 16),
                      Text(
                        _userName,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                        textAlign: TextAlign.center,
                      ),
                      if (_userEmail.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          _userEmail,
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                      const SizedBox(height: 8),
                      Chip(
                        avatar: const Icon(Icons.person, size: 16),
                        label: Text('ID Utilisateur : ${_userId ?? "-"}'),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: _MiniStatBox(
                              label: _lang.tr('tasks'),
                              value: '$_tasksCount',
                              icon: Icons.check_circle_outline,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _MiniStatBox(
                              label: _lang.tr('calendar'),
                              value: '$_eventsCount',
                              icon: Icons.event_available,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Card(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: BorderSide(color: colorScheme.outlineVariant),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.language, color: colorScheme.primary),
                          const SizedBox(width: 10),
                          Text(
                            'Langue / Lingua / اللغة',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          ChoiceChip(
                            label: const Text('Français'),
                            selected: currentCode == 'fr',
                            onSelected: (_) => _changeLanguage('fr'),
                          ),
                          ChoiceChip(
                            label: const Text('Italiano'),
                            selected: currentCode == 'it',
                            onSelected: (_) => _changeLanguage('it'),
                          ),
                          ChoiceChip(
                            label: const Text('العربية'),
                            selected: currentCode == 'ar',
                            onSelected: (_) => _changeLanguage('ar'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _isLoggingOut ? null : _logout,
                  icon: _isLoggingOut
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.logout),
                  label: Text(_lang.tr('logout')),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniStatBox extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _MiniStatBox({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, color: colorScheme.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                Text(
                  label,
                  style: Theme.of(context).textTheme.bodySmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
