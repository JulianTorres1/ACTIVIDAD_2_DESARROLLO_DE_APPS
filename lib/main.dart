import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  static const Color _udcYellow = Color(0xFFF5C400);
  static const Color _udcBlue = Color(0xFF003B70);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Agenda UDC',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: _udcBlue,
          brightness: Brightness.light,
        ).copyWith(secondary: _udcYellow),
        scaffoldBackgroundColor: const Color(0xFFFFFAE8),
        appBarTheme: const AppBarTheme(
          backgroundColor: _udcYellow,
          foregroundColor: _udcBlue,
          elevation: 0,
        ),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: _udcYellow,
          foregroundColor: _udcBlue,
        ),
        useMaterial3: true,
      ),
      home: const TaskHomePage(),
    );
  }
}

class TaskItem {
  TaskItem({
    required this.title,
    required this.subject,
    required this.dueDate,
    required this.priority,
    this.isDone = false,
  });

  final String title;
  final String subject;
  final DateTime dueDate;
  final String priority;
  bool isDone;

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'subject': subject,
      'dueDate': dueDate.toIso8601String(),
      'priority': priority,
      'isDone': isDone,
    };
  }

  factory TaskItem.fromJson(Map<String, dynamic> json) {
    return TaskItem(
      title: json['title'] as String,
      subject: json['subject'] as String,
      dueDate: DateTime.parse(json['dueDate'] as String),
      priority: json['priority'] as String,
      isDone: json['isDone'] as bool? ?? false,
    );
  }
}

enum TaskFilter { all, pending, done }

class TaskHomePage extends StatefulWidget {
  const TaskHomePage({super.key});

  @override
  State<TaskHomePage> createState() => _TaskHomePageState();
}

class _TaskHomePageState extends State<TaskHomePage> {
  static const _storageKey = 'university_tasks';
  final List<TaskItem> _tasks = [];
  TaskFilter _currentFilter = TaskFilter.all;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadTasks();
  }

  Future<void> _loadTasks() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = prefs.getString(_storageKey);
    if (encoded != null) {
      final List<dynamic> decoded = jsonDecode(encoded) as List<dynamic>;
      _tasks
        ..clear()
        ..addAll(
          decoded
              .map((item) => TaskItem.fromJson(item as Map<String, dynamic>))
              .toList(),
        );
    }
    setState(() {
      _isLoading = false;
    });
  }

  Future<void> _saveTasks() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(_tasks.map((task) => task.toJson()).toList());
    await prefs.setString(_storageKey, encoded);
  }

  List<TaskItem> get _filteredTasks {
    switch (_currentFilter) {
      case TaskFilter.pending:
        return _tasks.where((task) => !task.isDone).toList();
      case TaskFilter.done:
        return _tasks.where((task) => task.isDone).toList();
      case TaskFilter.all:
        return _tasks;
    }
  }

  int get _doneCount => _tasks.where((task) => task.isDone).length;

  Future<void> _showTaskForm() async {
    final formKey = GlobalKey<FormState>();
    final titleController = TextEditingController();
    final subjectController = TextEditingController();
    DateTime selectedDate = DateTime.now().add(const Duration(days: 1));
    String selectedPriority = 'Media';

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
              ),
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Nuevo pendiente',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: titleController,
                      decoration: const InputDecoration(
                        labelText: 'Actividad',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Ingresa una actividad';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: subjectController,
                      decoration: const InputDecoration(
                        labelText: 'Materia',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Ingresa la materia';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final pickedDate = await showDatePicker(
                                context: context,
                                firstDate: DateTime.now().subtract(
                                  const Duration(days: 1),
                                ),
                                lastDate: DateTime(2030),
                                initialDate: selectedDate,
                              );
                              if (pickedDate != null) {
                                setModalState(() {
                                  selectedDate = pickedDate;
                                });
                              }
                            },
                            icon: const Icon(Icons.calendar_month),
                            label: Text(
                              'Entrega: ${selectedDate.day}/${selectedDate.month}/${selectedDate.year}',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: selectedPriority,
                      items: const [
                        DropdownMenuItem(value: 'Alta', child: Text('Alta')),
                        DropdownMenuItem(value: 'Media', child: Text('Media')),
                        DropdownMenuItem(value: 'Baja', child: Text('Baja')),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setModalState(() {
                            selectedPriority = value;
                          });
                        }
                      },
                      decoration: const InputDecoration(
                        labelText: 'Prioridad',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () async {
                        if (formKey.currentState?.validate() ?? false) {
                          setState(() {
                            _tasks.add(
                              TaskItem(
                                title: titleController.text.trim(),
                                subject: subjectController.text.trim(),
                                dueDate: selectedDate,
                                priority: selectedPriority,
                              ),
                            );
                          });
                          await _saveTasks();
                          if (!context.mounted) return;
                          Navigator.of(context).pop();
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Pendiente agregado correctamente'),
                            ),
                          );
                        }
                      },
                      child: const Text('Guardar pendiente'),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _confirmDeleteTask(int index) async {
    final bool? shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Eliminar pendiente'),
          content: const Text('Esta accion no se puede deshacer.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Eliminar'),
            ),
          ],
        );
      },
    );

    if (shouldDelete == true) {
      setState(() {
        _tasks.removeAt(index);
      });
      await _saveTasks();
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Pendiente eliminado')));
    }
  }

  Future<void> _clearAllTasks() async {
    if (_tasks.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No hay pendientes para limpiar')),
      );
      return;
    }

    final bool? shouldClear = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Limpiar lista'),
          content: const Text('Se eliminaran todos los pendientes.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Aceptar'),
            ),
          ],
        );
      },
    );

    if (shouldClear == true) {
      setState(_tasks.clear);
      await _saveTasks();
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Lista limpiada')));
    }
  }

  Future<void> _toggleTask(int index, bool value) async {
    setState(() {
      _tasks[index].isDone = value;
    });
    await _saveTasks();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Image.asset('assets/Escudo_Unicartagena.png', height: 28),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                'Agenda de Pendientes UDC',
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          PopupMenuButton<TaskFilter>(
            initialValue: _currentFilter,
            onSelected: (filter) {
              setState(() {
                _currentFilter = filter;
              });
            },
            itemBuilder: (context) => const [
              PopupMenuItem(value: TaskFilter.all, child: Text('Ver todos')),
              PopupMenuItem(
                value: TaskFilter.pending,
                child: Text('Solo pendientes'),
              ),
              PopupMenuItem(value: TaskFilter.done, child: Text('Completados')),
            ],
          ),
        ],
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            Container(
              height: 190,
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
              color: colorScheme.primary,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Image.asset(
                    'assets/Logo_Oficial_Unicartagena.png',
                    height: 46,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Mi plan academico',
                    style: Theme.of(
                      context,
                    ).textTheme.headlineSmall?.copyWith(color: Colors.white),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Total: ${_tasks.length} pendientes',
                    style: const TextStyle(color: Colors.white),
                  ),
                  Text(
                    'Completados: $_doneCount',
                    style: const TextStyle(color: Colors.white),
                  ),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.delete_sweep_outlined),
              title: const Text('Limpiar toda la lista'),
              onTap: () {
                Navigator.pop(context);
                _clearAllTasks();
              },
            ),
            const Divider(),
            const ListTile(
              leading: Icon(Icons.info_outline),
              title: Text('ACTIVIDAD #2 - Desarrollo de Apps'),
              subtitle: Text('Facultad de Ingenieria - U. de Cartagena'),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 4, 16, 2),
              child: Text(
                'Cipa T.N:',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 1),
              child: Text('Nicolas Julian Torres Torres'),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 1),
              child: Text('Nilson Emmanuelle De la Rosa Cardales'),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 1),
              child: Text('Thalma Pardo julio'),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 8, 16, 1),
              child: Text(
                'Tutor: HEYBERTT MORENO DIAZ',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 1, 16, 1),
              child: Text('Ingenieria de Software - 6to Semestre'),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 1, 16, 12),
              child: Text('10/04/2026'),
            ),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _filteredTasks.isEmpty
          ? const Center(child: Text('No hay actividades para mostrar.'))
          : ListView.builder(
              itemCount: _filteredTasks.length,
              itemBuilder: (context, visibleIndex) {
                final task = _filteredTasks[visibleIndex];
                final originalIndex = _tasks.indexOf(task);

                return Card(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  color: Colors.white,
                  child: ListTile(
                    leading: Checkbox(
                      value: task.isDone,
                      onChanged: (value) {
                        _toggleTask(originalIndex, value ?? false);
                      },
                    ),
                    title: Text(
                      task.title,
                      style: TextStyle(
                        decoration: task.isDone
                            ? TextDecoration.lineThrough
                            : TextDecoration.none,
                      ),
                    ),
                    subtitle: Text(
                      '${task.subject} | ${task.priority} | ${task.dueDate.day}/${task.dueDate.month}/${task.dueDate.year}',
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => _confirmDeleteTask(originalIndex),
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showTaskForm,
        icon: const Icon(Icons.add_task),
        label: const Text('Agregar'),
      ),
    );
  }
}
