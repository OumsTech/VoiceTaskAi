import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:device_calendar/device_calendar.dart';
import 'package:http_parser/http_parser.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  static const String baseUrl = 'http://192.168.0.106:8000';
  String? _token;

  String? get token => _token;

  // Initialize token from storage
  Future<bool> tryAutoLogin() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString('auth_token');
    return _token != null;
  }

  Future<void> logout() async {
    _token = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
    await prefs.remove('user_email');
  }

  Future<bool> login(String email, String password) async {
    final url = Uri.parse('$baseUrl/token');
    final response = await http.post(
      url,
      body: {'username': email, 'password': password},
      headers: {'Content-Type': 'application/x-www-form-urlencoded'},
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      _token = data['access_token'];
      // Save to storage
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('auth_token', _token!);
      await prefs.setString('user_email', email);
      return true;
    }
    return false;
  }

  Future<bool> guestLogin() async {
    final url = Uri.parse('$baseUrl/guest-login');
    final response = await http.post(url);

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      _token = data['access_token'];

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('auth_token', _token!);
      await prefs.setString('user_email', "Guest Mode");
      return true;
    }
    return false;
  }

  Future<List<dynamic>> fetchTasks() async {
    if (_token == null) return [];

    final url = Uri.parse('$baseUrl/tasks');
    final response = await http.get(
      url,
      headers: {'Authorization': 'Bearer $_token'},
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data;
    } else if (response.statusCode == 401) {
      // Token expired or invalid (server restart)
      await logout();
      return [];
    }
    return [];
  }

  Future<bool> uploadAudio(String filePath) async {
    if (_token == null) return false;

    final url = Uri.parse('$baseUrl/upload-audio');
    final request = http.MultipartRequest('POST', url)
      ..headers['Authorization'] = 'Bearer $_token'
      ..files.add(
        await http.MultipartFile.fromPath(
          'file',
          filePath,
          contentType: MediaType('audio', 'mp4'),
        ),
      );

    try {
      final streamResponse = await request.send();
      final response = await http.Response.fromStream(streamResponse);

      if (response.statusCode == 200) {
        return true;
      } else if (response.statusCode == 401) {
        await logout();
        return false;
      }
      return false;
    } catch (e) {
      print("Error uploading: $e");
      return false;
    }
  }

  Future<bool> updateTask(
    String taskId, {
    String? title,
    String? description,
    String? status,
    String? priority,
    String? category,
    String? dueDate,
  }) async {
    if (_token == null) return false;

    final url = Uri.parse('$baseUrl/tasks/$taskId');
    final Map<String, dynamic> body = {};
    if (title != null) body['title'] = title;
    if (description != null) body['description'] = description;
    if (status != null) body['status'] = status;
    if (priority != null) body['priority'] = priority;
    if (category != null) body['category'] = category;
    if (dueDate != null) body['due_date'] = dueDate;

    final response = await http.put(
      url,
      headers: {
        'Authorization': 'Bearer $_token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode(body),
    );

    if (response.statusCode == 401) {
      await logout();
      return false;
    }

    return response.statusCode == 200;
  }

  Future<bool> createManualTask(String title, String desc) async {
    if (_token == null) return false;
    final response = await http.post(
      Uri.parse('$baseUrl/tasks'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $_token',
      },
      body: jsonEncode({
        'title': title,
        'description': desc,
        'priority': 'medium',
        'category': 'Personal',
      }),
    );
    return response.statusCode == 200;
  }

  Future<bool> deleteTask(String taskId) async {
    if (_token == null) return false;

    final url = Uri.parse('$baseUrl/tasks/$taskId');
    final response = await http.delete(
      url,
      headers: {'Authorization': 'Bearer $_token'},
    );

    if (response.statusCode == 401) {
      await logout();
      return false;
    }

    return response.statusCode == 200;
  }

  // --- Routine Methods ---

  Future<List<dynamic>> fetchRoutines() async {
    if (_token == null) return [];
    final response = await http.get(
      Uri.parse('$baseUrl/routines'),
      headers: {'Authorization': 'Bearer $_token'},
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    return [];
  }

  Future<dynamic> createRoutine(String title, String time) async {
    if (_token == null) return null;
    print("Creating routine: $title at $time"); // DEBUG
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/routines'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_token',
        },
        body: jsonEncode({
          'title': title,
          'reminder_time': time,
          'steps': [],
          'user_id': 'temp',
          'id': 'temp',
        }),
      );
      print(
        "Create response: ${response.statusCode} ${response.body}",
      ); // DEBUG
      if (response.statusCode == 200) return jsonDecode(response.body);
    } catch (e) {
      print("ERROR Creating Routine: $e"); // DEBUG NETWORK ERROR
    }
    return null;
  }

  Future<bool> updateRoutineObj(Map<String, dynamic> routine) async {
    if (_token == null) return false;
    final response = await http.put(
      Uri.parse('$baseUrl/routines/${routine['id']}'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $_token',
      },
      body: jsonEncode(routine),
    );
    return response.statusCode == 200;
  }

  Future<bool> deleteRoutine(String id) async {
    if (_token == null) return false;
    final response = await http.delete(
      Uri.parse('$baseUrl/routines/$id'),
      headers: {'Authorization': 'Bearer $_token'},
    );
    return response.statusCode == 200;
  }

  // --- Habit Methods ---

  Future<List<dynamic>> fetchHabits() async {
    if (_token == null) return [];
    final response = await http.get(
      Uri.parse('$baseUrl/habits'),
      headers: {'Authorization': 'Bearer $_token'},
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    return [];
  }

  Future<dynamic> createHabit(String title) async {
    if (_token == null) return null;
    final response = await http.post(
      Uri.parse('$baseUrl/habits'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $_token',
      },
      body: jsonEncode({'title': title, 'color': 'blue', 'icon': 'star'}),
    );
    if (response.statusCode == 200) return jsonDecode(response.body);
    return null;
  }

  Future<bool> toggleHabit(String habitId, {String? date}) async {
    if (_token == null) return false;
    String urlStr = '$baseUrl/habits/$habitId/toggle';
    if (date != null) urlStr += '?date=$date';

    final response = await http.post(
      Uri.parse(urlStr),
      headers: {'Authorization': 'Bearer $_token'},
    );
    return response.statusCode == 200;
  }

  Future<bool> deleteHabit(String id) async {
    if (_token == null) return false;
    final response = await http.delete(
      Uri.parse('$baseUrl/habits/$id'),
      headers: {'Authorization': 'Bearer $_token'},
    );
    return response.statusCode == 200;
  }

  // --- Mood Tracker Methods ---

  Future<Map<String, dynamic>?> getTodayMood() async {
    if (_token == null) return null;
    final response = await http.get(
      Uri.parse('$baseUrl/moods/today'),
      headers: {'Authorization': 'Bearer $_token'},
    );
    if (response.statusCode == 200 &&
        response.body.isNotEmpty &&
        response.body != 'null') {
      return jsonDecode(response.body);
    }
    return null;
  }

  Future<List<dynamic>> fetchMoods() async {
    if (_token == null) return [];
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/moods'),
        headers: {'Authorization': 'Bearer $_token'},
      );
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
    } catch (e) {
      print("Error fetching moods: $e");
    }
    return [];
  }

  Future<void> setMood(String mood) async {
    if (_token == null) return;
    final today = DateTime.now().toIso8601String().split('T')[0];
    try {
      await http.post(
        Uri.parse('$baseUrl/moods'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_token',
        },
        body: jsonEncode({'date': today, 'mood': mood}),
      );
    } catch (e) {
      print("Error setting mood: $e");
    }
  }

  Future<String?> chat(String message) async {
    if (_token == null) return null;
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/chat'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_token',
        },
        body: jsonEncode({'message': message}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['response'];
      }
    } catch (e) {
      print("Chat Error: $e");
    }
    return null;
  }

  // --- Journal Methods ---

  Future<List<dynamic>> fetchJournalEntries() async {
    if (_token == null) return [];
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/journal/entries'),
        headers: {'Authorization': 'Bearer $_token'},
      );
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
    } catch (e) {
      print("Error fetching journal: $e");
    }
    return [];
  }

  Future<bool> createJournalEntry(String filePath) async {
    if (_token == null) return false;

    final url = Uri.parse('$baseUrl/journal/entry');
    final request = http.MultipartRequest('POST', url)
      ..headers['Authorization'] = 'Bearer $_token'
      ..files.add(
        await http.MultipartFile.fromPath(
          'file',
          filePath,
          contentType: MediaType('audio', 'mp4'),
        ),
      );

    try {
      final streamResponse = await request.send();
      final response = await http.Response.fromStream(streamResponse);
      return response.statusCode == 200;
    } catch (e) {
      print("Error uploading journal entry: $e");
      return false;
    }
  }

  // --- Gamification ---
  Future<Map<String, dynamic>?> fetchStats() async {
    if (_token == null) return null;
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/stats'),
        headers: {'Authorization': 'Bearer $_token'},
      );
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
    } catch (e) {
      print("Error fetching stats: $e");
    }
    return null;
  }

  // --- AI Coach ---

  // --- AI Coach ---
  Future<String?> fetchMorningBriefing(List<Event> events) async {
    if (_token == null) return null;
    try {
      final eventList = events
          .map(
            (e) => {
              'title': e.title,
              'start': e.start?.toString(),
              'end': e.end?.toString(),
              'allDay': e.allDay,
            },
          )
          .toList();

      final response = await http.post(
        Uri.parse('$baseUrl/coach/morning'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_token',
        },
        body: jsonEncode({'calendar_events': eventList}),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['briefing'];
      }
    } catch (e) {
      print("Error fetching briefing: $e");
    }
    return null;
  }

  Future<Map<String, dynamic>?> fetchSmartRescheduleProposals() async {
    if (_token == null) return null;
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/tasks/smart-reschedule'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_token',
        },
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      }
    } catch (e) {
      print("Error fetching reschedule proposals: $e");
    }
    return null;
  }
}
