import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class LocalDB {
  static Database? _db;

  static Future<void> initDB() async {
    if (kIsWeb) return;
    _db = await _initDB();
  }

  static Future<Database> _initDB() async {
    final path = join(await getDatabasesPath(), 'notes.db');
    return await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE notes (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT,
            content TEXT,
            synced INTEGER DEFAULT 0
          )
        ''');
      },
    );
  }

  static Future<void> insertNote(Map<String, dynamic> note) async {
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      final notes = prefs.getStringList('notes') ?? [];
      notes.add("${note['id'] ?? DateTime.now().millisecondsSinceEpoch}|${note['title']}|${note['content']}|${note['synced'] ?? 0}");
      await prefs.setStringList('notes', notes);
    } else {
      final db = _db ?? await _initDB();
      await db.insert('notes', note, conflictAlgorithm: ConflictAlgorithm.replace);
    }
  }

  static Future<List<Map<String, dynamic>>> getNotes() async {
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      final notes = prefs.getStringList('notes') ?? [];
      return notes.map((n) {
        final parts = n.split('|');
        return {
          'id': int.tryParse(parts[0]),
          'title': parts[1],
          'content': parts[2],
          'synced': int.tryParse(parts[3]) ?? 0,
        };
      }).toList();
    } else {
      final db = _db ?? await _initDB();
      return await db.query('notes');
    }
  }

  static Future<void> updateNote(int id, Map<String, dynamic> note) async {
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      final notes = prefs.getStringList('notes') ?? [];
      final updated = notes.map((n) {
        final parts = n.split('|');
        if (int.tryParse(parts[0]) == id) {
          return "$id|${note['title']}|${note['content']}|${note['synced'] ?? 0}";
        }
        return n;
      }).toList();
      await prefs.setStringList('notes', updated);
    } else {
      final db = _db ?? await _initDB();
      await db.update('notes', note, where: "id = ?", whereArgs: [id]);
    }
  }

  static Future<void> deleteNote(int id) async {
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      final notes = prefs.getStringList('notes') ?? [];
      notes.removeWhere((n) => int.tryParse(n.split('|')[0]) == id);
      await prefs.setStringList('notes', notes);
    } else {
      final db = _db ?? await _initDB();
      await db.delete('notes', where: "id = ?", whereArgs: [id]);
    }
  }

  static Future<List<Map<String, dynamic>>> getPendingNotes() async {
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      final notes = prefs.getStringList('notes') ?? [];
      return notes.map((n) {
        final parts = n.split('|');
        return {
          'id': int.tryParse(parts[0]),
          'title': parts[1],
          'content': parts[2],
          'synced': int.tryParse(parts[3]) ?? 0,
        };
      }).where((n) => n['synced'] == 0).toList();
    } else {
      final db = _db ?? await _initDB();
      return await db.query('notes', where: "synced = ?", whereArgs: [0]);
    }
  }

  static Future<void> markAsSynced(int id) async {
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      final notes = prefs.getStringList('notes') ?? [];
      final updated = notes.map((n) {
        final parts = n.split('|');
        if (int.tryParse(parts[0]) == id) {
          return "$id|${parts[1]}|${parts[2]}|1";
        }
        return n;
      }).toList();
      await prefs.setStringList('notes', updated);
    } else {
      final db = _db ?? await _initDB();
      await db.update('notes', {"synced": 1}, where: "id = ?", whereArgs: [id]);
    }
  }
}
