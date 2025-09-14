import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import "/SQLite/local_db.dart";

class ApiService {
  static const String baseUrl = "http://localhost:4000/api"; 

  static Future<bool> register(String username, String password) async {
    final response = await http.post(
      Uri.parse('$baseUrl/auth/register'),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({"username": username, "password": password}),
    );

    return response.statusCode == 200;
  }

  static Future<bool> login(String username, String password) async {
    final response = await http.post(
      Uri.parse('$baseUrl/auth/login'),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({"username": username, "password": password}),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final token = data["token"];

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString("token", token);

      return true;
    }
    return false;
  }
  Future<void> logout() async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.remove("token"); 
  }
  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString("token");
  }
  Future<bool> hasToken() async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getString("token") != null;
  }

  Future<List<dynamic>> getNotes() async {
    final token = await getToken();

    try {
      final response = await http.get(
        Uri.parse("$baseUrl/notes"),
        headers: {"Authorization": "Bearer $token"},
      );

      if (response.statusCode == 200) {
        final notes = jsonDecode(response.body);

        for (var note in notes) {
          await LocalDB.insertNote({
            "id": note["id"],
            "title": note["title"],
            "content": note["content"],
            "synced": 1,
          });
        }

        return notes;
      } else {
        throw Exception("Error del servidor");
      }
    } catch (e) {

      return await LocalDB.getNotes();
    }
  }

  Future<bool> createNote(String title, String content) async {
    final token = await getToken();
    final connectivity = await Connectivity().checkConnectivity();
    final isOnline = connectivity != ConnectivityResult.none;

    if (isOnline && token != null) {
      final response = await http.post(
        Uri.parse("$baseUrl/notes"),
        headers: {
          "Authorization": "Bearer $token",
          "Content-Type": "application/json",
        },
        body: jsonEncode({"title": title, "content": content}),
      );

      if (response.statusCode == 200) {
        final note = jsonDecode(response.body);
        await LocalDB.insertNote({
          "id": note["id"],
          "title": note["title"],
          "content": note["content"],
          "synced": 1,
        });
        return true;
      }
      return false;
    } else {

      await LocalDB.insertNote({
        "title": title,
        "content": content,
        "synced": 0,
      });
      return true;
    }
  }

  Future<bool> updateNote(int id, String title, String content) async {
    final token = await getToken();
    final connectivity = await Connectivity().checkConnectivity();
    final isOnline = connectivity != ConnectivityResult.none;

    if (isOnline && token != null) {
      final response = await http.put(
        Uri.parse("$baseUrl/notes/$id"),
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $token",
        },
        body: jsonEncode({"title": title, "content": content}),
      );
      if (response.statusCode == 200) {
        await LocalDB.updateNote(id, {
          "id": id,
          "title": title,
          "content": content,
          "synced": 1,
        });
        return true;
      }
      return false;
    } else {

      await LocalDB.updateNote(id, {
        "id": id,
        "title": title,
        "content": content,
        "synced": 0,
      });
      return true;
    }
  }

  Future<bool> deleteNote(int id) async {
    final token = await getToken();
    final connectivity = await Connectivity().checkConnectivity();
    final isOnline = connectivity != ConnectivityResult.none;

    if (isOnline && token != null) {
      final response = await http.delete(
        Uri.parse("$baseUrl/notes/$id"),
        headers: {"Authorization": "Bearer $token"},
      );
      if (response.statusCode == 200) {
        await LocalDB.deleteNote(id);
        return true;
      }
      return false;
    } else {

      await LocalDB.deleteNote(id);
      return true;
    }
  }

  Future<void> syncPendingNotes() async {
    final token = await getToken();
    final connectivity = await Connectivity().checkConnectivity();

    if (connectivity == ConnectivityResult.none || token == null) return;

    final pendingNotes = await LocalDB.getPendingNotes();

    for (var note in pendingNotes) {
      final response = await http.post(
        Uri.parse("$baseUrl/notes"),
        headers: {
          "Authorization": "Bearer $token",
          "Content-Type": "application/json",
        },
        body: jsonEncode({
          "title": note["title"],
          "content": note["content"],
        }),
      );

      if (response.statusCode == 200) {
        await LocalDB.markAsSynced(note["id"]);
      }
    }
  }
}