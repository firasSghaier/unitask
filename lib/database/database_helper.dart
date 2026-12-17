
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import '../models/event.dart';
import '../models/task.dart';

class DatabaseHelper {
  // Singleton
  static final DatabaseHelper instance = DatabaseHelper._init();

  static Database? _database;

  // Notification pour actualiser les données
  static final ValueNotifier<int> _dataChangedNotifier =
      ValueNotifier<int>(0);

  static ValueNotifier<int> get dataChanged => _dataChangedNotifier;

  static void notifyDataChanged() {
    _dataChangedNotifier.value++;
  }

  DatabaseHelper._init();

  // Accès à la base de données
  Future<Database> get database async {
    if (_database != null) {
      return _database!;
    }

    _database = await _initDB('unitask.db');
    return _database!;
  }

  // Initialisation Android / Web
  Future<Database> _initDB(String filePath) async {
    if (kIsWeb) {
      databaseFactory = databaseFactoryFfiWeb;

      return await openDatabase(
        filePath,
        version: 2,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: _createDB,
        onUpgrade: _upgradeDB,
      );
    }

    final dbPath = await getDatabasesPath();
    final dbFullPath = join(dbPath, filePath);

    return await openDatabase(
      dbFullPath,
      version: 2,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
    );
  }

  // Création des tables
  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        email TEXT NOT NULL UNIQUE,
        password_hash TEXT NOT NULL,
        security_question TEXT,
        security_answer_hash TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE tasks (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        title TEXT NOT NULL,
        description TEXT,
        subject TEXT,
        due_date TEXT NOT NULL,
        priority TEXT NOT NULL,
        is_completed INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE events (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        title TEXT NOT NULL,
        type TEXT NOT NULL,
        event_date TEXT NOT NULL,
        location TEXT,
        notes TEXT,
        FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
      )
    ''');
  }

  // Mise à jour de la base de données
  Future<void> _upgradeDB(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS users (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL,
          email TEXT NOT NULL UNIQUE,
          password_hash TEXT NOT NULL,
          security_question TEXT,
          security_answer_hash TEXT
        )
      ''');

      final taskCols = await db.rawQuery(
        'PRAGMA table_info(tasks)',
      );

      final hasTaskUserId = taskCols.any(
        (col) => col['name'] == 'user_id',
      );

      if (!hasTaskUserId) {
        await db.execute(
          'ALTER TABLE tasks ADD COLUMN user_id INTEGER NOT NULL DEFAULT 1',
        );
      }

      final eventCols = await db.rawQuery(
        'PRAGMA table_info(events)',
      );

      final hasEventUserId = eventCols.any(
        (col) => col['name'] == 'user_id',
      );

      if (!hasEventUserId) {
        await db.execute(
          'ALTER TABLE events ADD COLUMN user_id INTEGER NOT NULL DEFAULT 1',
        );
      }
    }
  }

  // Hachage SHA-256
  String _hashValue(String input) {
    final bytes = utf8.encode(input.trim());
    return sha256.convert(bytes).toString();
  }

  // ==========================================
  // AUTHENTIFICATION ET GESTION DES UTILISATEURS
  // ==========================================

  // Inscription
  Future<Map<String, Object?>?> registerUser({
    required String name,
    required String email,
    required String password,
    String? securityQuestion,
    String? securityAnswer,
  }) async {
    final db = await database;

    final normalizedEmail = email.trim().toLowerCase();

    final existing = await db.query(
      'users',
      where: 'email = ?',
      whereArgs: [normalizedEmail],
      limit: 1,
    );

    if (existing.isNotEmpty) {
      return null;
    }

    final cleanQuestion = (securityQuestion ?? '').trim();
    final cleanAnswer = (securityAnswer ?? '').trim().toLowerCase();

    final userId = await db.insert('users', {
      'name': name.trim(),
      'email': normalizedEmail,
      'password_hash': _hashValue(password),
      'security_question':
          cleanQuestion.isEmpty ? null : cleanQuestion,
      'security_answer_hash':
          cleanAnswer.isEmpty ? null : _hashValue(cleanAnswer),
    });

    final rows = await db.query(
      'users',
      where: 'id = ?',
      whereArgs: [userId],
      limit: 1,
    );

    return rows.isNotEmpty ? rows.first : null;
  }

  // Connexion
  Future<Map<String, Object?>?> loginUser({
    required String email,
    required String password,
  }) async {
    final db = await database;

    final normalizedEmail = email.trim().toLowerCase();
    final passwordHash = _hashValue(password);

    final rows = await db.query(
      'users',
      where: 'email = ? AND password_hash = ?',
      whereArgs: [normalizedEmail, passwordHash],
      limit: 1,
    );

    return rows.isNotEmpty ? rows.first : null;
  }

  // Récupérer la question de sécurité
  Future<String?> getSecurityQuestion(String email) async {
    final db = await database;

    final normalizedEmail = email.trim().toLowerCase();

    final rows = await db.query(
      'users',
      columns: ['security_question'],
      where: 'email = ?',
      whereArgs: [normalizedEmail],
      limit: 1,
    );

    if (rows.isEmpty) {
      return null;
    }

    return rows.first['security_question'] as String?;
  }

  // Réinitialiser le mot de passe
  Future<bool> resetPassword({
    required String email,
    required String newPassword,
    String? securityAnswer,
  }) async {
    final db = await database;

    final normalizedEmail = email.trim().toLowerCase();

    final rows = await db.query(
      'users',
      where: 'email = ?',
      whereArgs: [normalizedEmail],
      limit: 1,
    );

    if (rows.isEmpty) {
      return false;
    }

    final user = rows.first;

    final savedAnswerHash =
        user['security_answer_hash'] as String?;

    if (savedAnswerHash != null && savedAnswerHash.isNotEmpty) {
      final providedAnswer =
          (securityAnswer ?? '').trim().toLowerCase();

      if (providedAnswer.isEmpty ||
          _hashValue(providedAnswer) != savedAnswerHash) {
        return false;
      }
    }

    final updated = await db.update(
      'users',
      {
        'password_hash': _hashValue(newPassword),
      },
      where: 'id = ?',
      whereArgs: [user['id']],
    );

    return updated > 0;
  }

  // ==========================================
  // GESTION DES TÂCHES
  // ==========================================

  // Ajouter une tâche
  Future<int> insertTask(Task task, int userId) async {
    final db = await database;

    final map = task.toMap();

    map.remove('id');
    map['user_id'] = userId;

    final result = await db.insert('tasks', map);

    notifyDataChanged();

    return result;
  }

  // Récupérer les tâches d'un utilisateur
  Future<List<Task>> getTasksForUser(int userId) async {
    final db = await database;

    final result = await db.query(
      'tasks',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'due_date ASC',
    );

    return result.map((map) => Task.fromMap(map)).toList();
  }

  // Modifier une tâche
  Future<int> updateTask(Task task, int userId) async {
    final db = await database;

    final map = task.toMap();
    map.remove('id');
    map['user_id'] = userId;

    final result = await db.update(
      'tasks',
      map,
      where: 'id = ? AND user_id = ?',
      whereArgs: [task.id, userId],
    );

    notifyDataChanged();

    return result;
  }

  // Supprimer une tâche
  Future<int> deleteTask(int id, int userId) async {
    final db = await database;

    final result = await db.delete(
      'tasks',
      where: 'id = ? AND user_id = ?',
      whereArgs: [id, userId],
    );

    notifyDataChanged();

    return result;
  }

  // ==========================================
  // GESTION DES ÉVÉNEMENTS
  // ==========================================

  // Ajouter un événement
  Future<int> insertEvent(Event event, int userId) async {
    final db = await database;

    final map = event.toMap();

    map.remove('id');
    map['user_id'] = userId;

    final result = await db.insert('events', map);

    notifyDataChanged();

    return result;
  }

  // Récupérer les événements d'un utilisateur
  Future<List<Event>> getEventsForUser(int userId) async {
    final db = await database;

    final result = await db.query(
      'events',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'event_date ASC',
    );

    return result.map((map) => Event.fromMap(map)).toList();
  }

  // Supprimer un événement
  Future<int> deleteEvent(int id, int userId) async {
    final db = await database;

    final result = await db.delete(
      'events',
      where: 'id = ? AND user_id = ?',
      whereArgs: [id, userId],
    );

    notifyDataChanged();

    return result;
  }
}