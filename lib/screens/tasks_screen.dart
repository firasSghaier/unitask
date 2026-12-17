import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../database/database_helper.dart';
import '../models/task.dart';
import '../providers/app_provider.dart';
import '../utils/language_manager.dart';
import '../utils/session_manager.dart';

class TasksScreen extends StatefulWidget {
  final int userId;

  const TasksScreen({
    super.key,
    required this.userId,
  });

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  final LanguageManager _lang = LanguageManager.instance;
  final TextEditingController _searchController = TextEditingController();

  bool _isLoading = true;
  String _searchQuery = '';
  List<Task> _tasks = [];

  int? get _activeUserId =>
      SessionManager.instance.currentUserId ?? widget.userId;

  List<Task> get _filteredTasks {
    final query = _searchQuery.trim().toLowerCase();
    if (query.isEmpty) return _tasks;

    return _tasks.where((task) {
      final titleMatch = task.title.toLowerCase().contains(query);
      final subjectMatch = (task.subject ?? '').toLowerCase().contains(query);
      final descMatch = (task.description ?? '').toLowerCase().contains(query);
      final dateMatch = task.dueDate.toLowerCase().contains(query);
      final priorityMatch = task.priority.toLowerCase().contains(query);
      return titleMatch ||
          subjectMatch ||
          descMatch ||
          dateMatch ||
          priorityMatch;
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    _loadTasks();
    DatabaseHelper.dataChanged.addListener(_loadTasks);
  }

  @override
  void dispose() {
    _searchController.dispose();
    DatabaseHelper.dataChanged.removeListener(_loadTasks);
    super.dispose();
  }

  Future<void> _loadTasks() async {
    final userId = _activeUserId;
    if (userId == null) {
      if (mounted) {
        setState(() {
          _tasks = [];
          _isLoading = false;
        });
      }
      return;
    }

    if (mounted) {
      setState(() => _isLoading = true);
    }

    try {
      final tasks = await DatabaseHelper.instance.getTasksForUser(userId);
      if (!mounted) return;
      setState(() {
        _tasks = tasks;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  Future<void> _toggleTaskCompleted(Task task) async {
    final userId = _activeUserId;
    if (userId == null) return;

    final updated = task.copyWith(isCompleted: !task.isCompleted);
    await DatabaseHelper.instance.updateTask(updated, userId);
  }

  Future<void> _deleteTask(Task task) async {
    final userId = _activeUserId;
    final taskId = task.id;
    if (userId == null || taskId == null) return;

    await DatabaseHelper.instance.deleteTask(taskId, userId);
    if (!mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    messenger?.hideCurrentSnackBar();
    messenger?.showSnackBar(
      SnackBar(content: Text(_lang.tr('task_deleted'))),
    );
  }

  Future<void> _openAddTaskDialog() async {
    final userId = _activeUserId;
    if (userId == null) return;

    final pickerLocale = context.read<AppProvider>().locale;
    final titleController = TextEditingController();
    final subjectController = TextEditingController();
    final descriptionController = TextEditingController();
    String selectedPriority = 'Medium';
    DateTime selectedDate = DateTime.now();

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final formattedDate =
                selectedDate.toIso8601String().split('T').first;

            return AlertDialog(
              title: Text(_lang.tr('new_task')),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: titleController,
                      decoration:
                          InputDecoration(labelText: _lang.tr('title')),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: subjectController,
                      decoration:
                          InputDecoration(labelText: _lang.tr('subject')),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: descriptionController,
                      decoration:
                          InputDecoration(labelText: _lang.tr('description')),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: selectedPriority,
                      decoration:
                          InputDecoration(labelText: _lang.tr('priority')),
                      items: const [
                        DropdownMenuItem(value: 'Low', child: Text('Low')),
                        DropdownMenuItem(
                          value: 'Medium',
                          child: Text('Medium'),
                        ),
                        DropdownMenuItem(value: 'High', child: Text('High')),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() => selectedPriority = value);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(formattedDate),
                        TextButton(
                          onPressed: () async {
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
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: Text(_lang.tr('cancel')),
                ),
                FilledButton(
                  onPressed: () async {
                    final title = titleController.text.trim();
                    if (title.isEmpty) return;

                    final newTask = Task(
                      title: title,
                      subject: subjectController.text.trim().isEmpty
                          ? null
                          : subjectController.text.trim(),
                      description: descriptionController.text.trim().isEmpty
                          ? null
                          : descriptionController.text.trim(),
                      dueDate:
                          selectedDate.toIso8601String().split('T').first,
                      priority: selectedPriority,
                      isCompleted: false,
                      userId: userId,
                    );

                    await DatabaseHelper.instance.insertTask(newTask, userId);
                    if (dialogContext.mounted) {
                      Navigator.of(dialogContext).pop();
                    }
                  },
                  child: Text(_lang.tr('add')),
                ),
              ],
            );
          },
        );
      },
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      titleController.dispose();
      subjectController.dispose();
      descriptionController.dispose();
    });
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: TextField(
        controller: _searchController,
        onChanged: (value) {
          if (!mounted) return;
          setState(() => _searchQuery = value);
        },
        decoration: InputDecoration(
          hintText: 'Rechercher une tâche, matière, date...',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: _searchQuery.isEmpty
              ? null
              : IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _searchController.clear();
                    setState(() => _searchQuery = '');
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
    final visibleTasks = _filteredTasks;

    return Scaffold(
      floatingActionButton: FloatingActionButton(
        heroTag: 'fab_tasks',
        onPressed: _openAddTaskDialog,
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          _buildSearchBar(),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : visibleTasks.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            _searchQuery.trim().isNotEmpty
                                ? 'Aucun résultat pour "$_searchQuery".'
                                : _lang.tr('no_tasks_yet'),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _loadTasks,
                        child: ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
                          itemCount: visibleTasks.length,
                          itemBuilder: (context, index) {
                            final task = visibleTasks[index];
                            return Card(
                              child: ListTile(
                                leading: Checkbox(
                                  value: task.isCompleted,
                                  onChanged: (_) => _toggleTaskCompleted(task),
                                ),
                                title: Text(
                                  task.title,
                                  style: TextStyle(
                                    decoration: task.isCompleted
                                        ? TextDecoration.lineThrough
                                        : TextDecoration.none,
                                  ),
                                ),
                                subtitle: Text(
                                  [
                                    task.dueDate,
                                    if (task.subject != null &&
                                        task.subject!.isNotEmpty)
                                      task.subject!,
                                    task.priority,
                                  ].join(' • '),
                                ),
                                trailing: IconButton(
                                  icon: const Icon(Icons.delete_outline),
                                  onPressed: () => _deleteTask(task),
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
