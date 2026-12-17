import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../database/database_helper.dart';
import '../models/event.dart';
import '../providers/app_provider.dart';
import '../utils/language_manager.dart';
import '../utils/session_manager.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  final LanguageManager _lang = LanguageManager.instance;
  final TextEditingController _searchController = TextEditingController();

  bool _isLoading = true;
  String _searchQuery = '';
  List<Event> _events = [];

  late final VoidCallback _searchListener;

  List<Event> get _filteredEvents {
    final query = _searchQuery.trim().toLowerCase();
    if (query.isEmpty) return _events;

    return _events.where((event) {
      final titleMatch = event.title.toLowerCase().contains(query);
      final typeMatch = event.type.toLowerCase().contains(query);
      final dateMatch = event.date.toLowerCase().contains(query);
      final locationMatch = (event.location ?? '').toLowerCase().contains(query);
      final notesMatch = (event.notes ?? '').toLowerCase().contains(query);
      return titleMatch ||
          typeMatch ||
          dateMatch ||
          locationMatch ||
          notesMatch;
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    _searchListener = () {
      if (!mounted) return;
      if (_searchQuery != _searchController.text) {
        setState(() => _searchQuery = _searchController.text);
      }
    };
    _searchController.addListener(_searchListener);
    _loadEvents();
    DatabaseHelper.dataChanged.addListener(_loadEvents);
  }

  @override
  void dispose() {
    _searchController.removeListener(_searchListener);
    _searchController.dispose();
    DatabaseHelper.dataChanged.removeListener(_loadEvents);
    super.dispose();
  }

  Future<void> _loadEvents() async {
    final userId = SessionManager.instance.currentUserId;
    if (userId == null) {
      if (mounted) {
        setState(() {
          _events = [];
          _isLoading = false;
        });
      }
      return;
    }

    if (mounted) {
      setState(() => _isLoading = true);
    }

    try {
      final events = await DatabaseHelper.instance.getEventsForUser(userId);
      if (!mounted) return;
      setState(() {
        _events = events;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  Future<void> _deleteEvent(Event event) async {
    final userId = SessionManager.instance.currentUserId;
    final eventId = event.id;
    if (userId == null || eventId == null) return;

    await DatabaseHelper.instance.deleteEvent(eventId, userId);
    if (!mounted) return;
    await _loadEvents();
    if (!mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    messenger?.hideCurrentSnackBar();
    messenger?.showSnackBar(
      SnackBar(content: Text(_lang.tr('event_deleted'))),
    );
  }

  Future<void> _openAddEventDialog() async {
    if (!mounted) return;
    final userId = SessionManager.instance.currentUserId;
    if (userId == null) {
      final messenger = ScaffoldMessenger.maybeOf(context);
      messenger?.showSnackBar(
        const SnackBar(content: Text('Session expirée : reconnecte-toi.')),
      );
      return;
    }

    final pickerLocale = context.read<AppProvider>().locale;
    final titleController = TextEditingController();
    final typeController = TextEditingController(text: 'Cours');
    final locationController = TextEditingController();
    final notesController = TextEditingController();
    DateTime selectedDate = DateTime.now();
    bool isSaving = false;
    String? formError;

    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final formattedDate =
                selectedDate.toIso8601String().split('T').first;

            return AlertDialog(
              title: Text(_lang.tr('new_event')),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: titleController,
                      decoration: InputDecoration(labelText: _lang.tr('title')),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: typeController,
                      decoration: const InputDecoration(
                        labelText: 'Type (Cours, Examen...)',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: locationController,
                      decoration: const InputDecoration(labelText: 'Lieu'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: notesController,
                      decoration: const InputDecoration(labelText: 'Notes'),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(formattedDate),
                        TextButton(
                          onPressed: isSaving
                              ? null
                              : () async {
                                  final picked = await showDatePicker(
                                    context: context,
                                    locale: pickerLocale,
                                    initialDate: selectedDate,
                                    firstDate: DateTime(2020),
                                    lastDate: DateTime(2035),
                                  );
                                  if (picked != null && context.mounted) {
                                    setDialogState(() => selectedDate = picked);
                                  }
                                },
                          child: Text(_lang.tr('edit')),
                        ),
                      ],
                    ),
                    if (formError != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        formError!,
                        style: TextStyle(
                          color: Colors.red.shade700,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSaving
                      ? null
                      : () => Navigator.of(dialogContext).pop(),
                  child: Text(_lang.tr('cancel')),
                ),
                FilledButton(
                  onPressed: isSaving
                      ? null
                      : () async {
                          final title = titleController.text.trim();
                          if (title.isEmpty) {
                            setDialogState(() {
                              formError = 'Veuillez saisir un titre.';
                            });
                            return;
                          }

                          setDialogState(() {
                            isSaving = true;
                            formError = null;
                          });

                          try {
                            final newEvent = Event(
                              title: title,
                              type: typeController.text.trim().isEmpty
                                  ? 'Événement'
                                  : typeController.text.trim(),
                              date: selectedDate
                                  .toIso8601String()
                                  .split('T')
                                  .first,
                              location: locationController.text.trim().isEmpty
                                  ? null
                                  : locationController.text.trim(),
                              notes: notesController.text.trim().isEmpty
                                  ? null
                                  : notesController.text.trim(),
                              userId: userId,
                            );

                            await DatabaseHelper.instance
                                .insertEvent(newEvent, userId);

                            if (!dialogContext.mounted) return;
                            Navigator.of(dialogContext).pop();

                            if (mounted) {
                              if (_searchQuery.isNotEmpty) {
                                _searchController.clear();
                              }
                              await _loadEvents();
                            }
                          } catch (e) {
                            if (context.mounted) {
                              setDialogState(() {
                                isSaving = false;
                                formError = 'Erreur d\'ajout : $e';
                              });
                            }
                          }
                        },
                  child: isSaving
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(_lang.tr('add')),
                ),
              ],
            );
          },
        );
      },
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      titleController.dispose();
      typeController.dispose();
      locationController.dispose();
      notesController.dispose();
    });
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: TextField(
        controller: _searchController,
        decoration: InputDecoration(
          hintText: 'Rechercher un événement, type, lieu, date...',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: _searchQuery.isEmpty
              ? null
              : IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _searchController.clear();
                    FocusScope.of(context).unfocus();
                  },
                ),
          filled: true,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    context.watch<AppProvider>();
    final visibleEvents = _filteredEvents;

    return Scaffold(
      floatingActionButton: FloatingActionButton(
        heroTag: 'fab_calendar',
        onPressed: _openAddEventDialog,
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          _buildSearchBar(),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : visibleEvents.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            _searchQuery.trim().isNotEmpty
                                ? 'Aucun événement trouvé pour "$_searchQuery".'
                                : _lang.tr('no_events_yet'),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _loadEvents,
                        child: ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
                          itemCount: visibleEvents.length,
                          itemBuilder: (context, index) {
                            final event = visibleEvents[index];
                            return Card(
                              child: ListTile(
                                leading: const Icon(Icons.calendar_today),
                                title: Text(event.title),
                                subtitle: Text(
                                  [
                                    event.date,
                                    event.type,
                                    if (event.location != null &&
                                        event.location!.isNotEmpty)
                                      event.location!,
                                  ].join(' • '),
                                ),
                                trailing: IconButton(
                                  icon: const Icon(Icons.delete_outline),
                                  onPressed: () => _deleteEvent(event),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}
