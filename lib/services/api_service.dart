import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user.dart';
import '../models/opportunity.dart';
import '../models/application.dart';
import '../models/payment.dart';
import '../models/order.dart';
import '../models/course.dart';
import '../models/notification.dart';
import '../models/paid_formation.dart';
import '../constants/config.dart';

class ApiService extends ChangeNotifier {
  static const String _baseUrl = AppConfig.apiBaseUrl;

  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  String? _token;
  User? _currentUser;

  void notifyDataChanged() => notifyListeners();

  String _humanError(Object e) {
    if (e is SocketException) {
      return 'Connexion impossible. Vérifiez votre Internet ou l\'adresse du serveur.';
    }
    if (e is TimeoutException) {
      return 'Le serveur met trop de temps à répondre. Réessayez.';
    }
    if (e is FormatException) {
      return 'Réponse du serveur invalide.';
    }
    final msg = e.toString();
    if (msg.contains('Failed host lookup')) {
      return 'Serveur introuvable. Vérifiez la connexion ou la configuration API.';
    }
    if (msg.contains('401') || msg.contains('403') || msg.toLowerCase().contains('unauthorized')) {
      return 'Session expirée. Veuillez vous reconnecter.';
    }
    return msg.replaceFirst('Exception: ', '');
  }

  User? get currentUser => _currentUser;
  String? get token => _token;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString('auth_token');
    final userJson = prefs.getString('current_user');
    if (userJson != null) {
      _currentUser = User.fromMap(jsonDecode(userJson) as Map<String, dynamic>);
    }
  }

  Map<String, String> get _headers {
    final headers = {'Content-Type': 'application/json'};
    if (_token != null) {
      headers['Authorization'] = 'Bearer $_token';
    }
    return headers;
  }

  Future<void> _saveAuth(String token, User user) async {
    _token = token;
    _currentUser = user;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auth_token', token);
    await prefs.setString('current_user', jsonEncode(user.toMap()));
  }

  Future<void> logout() async {
    _token = null;
    _currentUser = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
    await prefs.remove('current_user');
  }

  // Auth
  Future<Map<String, dynamic>> login(String email, String password) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/auth/login'),
        headers: _headers,
        body: jsonEncode({'email': email, 'password': password}),
      ).timeout(const Duration(seconds: 15));

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode == 200) {
        final userData = data['user'] as Map<String, dynamic>;
        final user = User(
          id: userData['id'] as String,
          name: userData['name'] as String? ?? '',
          email: userData['email'] as String? ?? '',
          isAdmin: userData['isAdmin'] as bool? ?? false,
          phone: userData['phone'] as String?,
          location: userData['location'] as String?,
          avatarUrl: userData['avatarUrl'] as String?,
        );
        await _saveAuth(data['token'] as String, user);
        return {'success': true, 'user': user};
      }
      if (response.statusCode == 401) {
        throw Exception('Email ou mot de passe incorrect.');
      }
      throw Exception((data['error'] as String?) ?? 'Connexion impossible.');
    } catch (e) {
      final msg = e.toString().replaceFirst('Exception: ', '');
      // Si on a déjà un message métier clair, le garder.
      if (e is Exception && (msg.contains('incorrect') || msg.contains('existe déjà') || msg.contains('Connexion impossible') || msg.contains('Inscription impossible'))) {
        rethrow;
      }
      throw Exception(_humanError(e));
    }
  }

  Future<Map<String, dynamic>> signup(String name, String email, String password, {String? phone, String? location}) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/auth/signup'),
        headers: _headers,
        body: jsonEncode({'name': name, 'email': email, 'password': password, 'phone': phone, 'location': location}),
      ).timeout(const Duration(seconds: 15));

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode == 201) {
        final userData = data['user'] as Map<String, dynamic>;
        final user = User(
          id: userData['id'] as String,
          name: userData['name'] as String? ?? '',
          email: userData['email'] as String? ?? '',
          isAdmin: userData['isAdmin'] as bool? ?? false,
          phone: userData['phone'] as String?,
          location: userData['location'] as String?,
        );
        await _saveAuth(data['token'] as String, user);
        return {'success': true, 'user': user};
      }
      if (response.statusCode == 409) {
        throw Exception('Un compte existe déjà avec cet email.');
      }
      throw Exception((data['error'] as String?) ?? 'Inscription impossible.');
    } catch (e) {
      final msg = e.toString().replaceFirst('Exception: ', '');
      // Si on a déjà un message métier clair, le garder.
      if (e is Exception && (msg.contains('incorrect') || msg.contains('existe déjà') || msg.contains('Connexion impossible') || msg.contains('Inscription impossible'))) {
        rethrow;
      }
      throw Exception(_humanError(e));
    }
  }

  Future<void> updateProfile({String? name, String? email, String? phone, String? location, String? avatarUrl}) async {
    final response = await http.put(
      Uri.parse('$_baseUrl/auth/profile'),
      headers: _headers,
      body: jsonEncode({'name': name, 'email': email, 'phone': phone, 'location': location, 'avatarUrl': avatarUrl}),
    );

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode == 200) {
      final userData = data['user'] as Map<String, dynamic>?;
      if (userData == null) throw Exception('Invalid response');
      _currentUser = User(
        id: userData['id'] as String,
        name: userData['name'] as String? ?? '',
        email: userData['email'] as String? ?? '',
        isAdmin: (userData['isAdmin'] as bool?) ?? false,
        phone: userData['phone'] as String?,
        location: userData['location'] as String?,
        avatarUrl: userData['avatarUrl'] as String?,
      );
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('current_user', jsonEncode(_currentUser!.toMap()));
    } else {
      throw Exception((data['error'] as String?) ?? 'Update failed');
    }
  }

  Future<void> refreshCurrentUser() async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/auth/me'),
        headers: _headers,
      ).timeout(const Duration(seconds: 15));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        _currentUser = User(
          id: data['id'] as String,
          name: data['name'] as String? ?? '',
          email: data['email'] as String? ?? '',
          isAdmin: (data['isAdmin'] as bool?) ?? false,
          phone: data['phone'] as String?,
          location: data['location'] as String?,
          avatarUrl: data['avatarUrl'] as String?,
        );
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('current_user', jsonEncode(_currentUser!.toMap()));
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        await logout();
        throw Exception('Session expirée. Veuillez vous reconnecter.');
      } else {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        throw Exception((data['error'] as String?) ?? 'Impossible de charger le profil.');
      }
    } catch (e) {
      if (e is Exception && e.toString().contains('Session expirée')) rethrow;
      throw Exception(_humanError(e));
    }
  }

  // Opportunities
  Future<List<Opportunity>> getOpportunities({String? type, String? search}) async {
    final params = <String, String>{};
    if (type != null) params['type'] = type;
    if (search != null) params['search'] = search;

    final uri = Uri.parse('$_baseUrl/opportunities').replace(queryParameters: params);
    final response = await http.get(uri, headers: _headers);

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as List<dynamic>;
      return data.map((e) => Opportunity.fromMap(Map<String, dynamic>.from(e as Map))).toList();
    }
    throw Exception('Failed to load opportunities');
  }

  Future<String> createOpportunity(Opportunity opp) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/opportunities'),
      headers: _headers,
      body: jsonEncode({
        'title': opp.title,
        'description': opp.description,
        'location': opp.location,
        'organization': opp.organization,
        'type': opp.type.name,
        'price': opp.price,
        'quantity': opp.quantity,
        'materialMode': opp.materialMode,
        'requirements': opp.requirements,
        'skills': opp.skills,
        'icon': opp.icon,
        'latitude': opp.latitude,
        'longitude': opp.longitude,
        'imageUrl': opp.imageUrl,
        'imageUrls': opp.imageUrls,
        'videoUrl': opp.videoUrl,
        'pdfUrl': opp.pdfUrl,
        'pptUrl': opp.pptUrl,
        'googleFormUrl': opp.googleFormUrl,
        'phoneNumber': opp.phoneNumber,
        'whatsappNumber': opp.whatsappNumber,
        'status': opp.status,
      }),
    );

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode == 201) {
      notifyDataChanged();
      return data['id'] as String;
    }
    throw Exception((data['error'] as String?) ?? 'Create failed');
  }

  Future<void> updateOpportunity(String id, Map<String, dynamic> data) async {
    final response = await http.put(
      Uri.parse('$_baseUrl/opportunities/$id'),
      headers: _headers,
      body: jsonEncode(data),
    );

    if (response.statusCode != 200) {
      final err = jsonDecode(response.body);
      throw Exception(err['error'] ?? 'Update failed');
    }
    notifyDataChanged();
  }

  Future<void> deleteOpportunity(String id) async {
    final response = await http.delete(
      Uri.parse('$_baseUrl/opportunities/$id'),
      headers: _headers,
    );

    if (response.statusCode != 200) {
      final err = jsonDecode(response.body);
      throw Exception(err['error'] ?? 'Delete failed');
    }
    notifyDataChanged();
  }

  // Applications
  Future<void> applyToTraining(User user, Opportunity opp) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/applications'),
      headers: _headers,
      body: jsonEncode({
        'opportunityId': opp.id,
        'opportunityTitle': opp.title,
        'userName': user.name,
        'userEmail': user.email,
      }),
    );

    if (response.statusCode != 201) {
      final err = jsonDecode(response.body);
      throw Exception(err['error'] ?? 'Application failed');
    }
    notifyDataChanged();
  }

  Future<List<Application>> getUserApplications() async {
    final response = await http.get(
      Uri.parse('$_baseUrl/applications/my'),
      headers: _headers,
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as List<dynamic>;
      return data.map((e) => Application.fromMap(Map<String, dynamic>.from(e as Map))).toList();
    }
    throw Exception('Failed to load applications');
  }

  Future<List<Application>> getAllApplications() async {
    final response = await http.get(
      Uri.parse('$_baseUrl/applications'),
      headers: _headers,
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as List<dynamic>;
      return data.map((e) => Application.fromMap(Map<String, dynamic>.from(e as Map))).toList();
    }
    throw Exception('Failed to load applications');
  }

  Future<void> updateApplicationStatus(String id, ApplicationStatus status) async {
    final response = await http.put(
      Uri.parse('$_baseUrl/applications/$id/status'),
      headers: _headers,
      body: jsonEncode({'status': status.name}),
    );

    if (response.statusCode != 200) {
      final err = jsonDecode(response.body);
      throw Exception(err['error'] ?? 'Update failed');
    }
  }

  // Bookmarks
  Future<bool> isBookmarked(String opportunityId) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/bookmarks/check/$opportunityId'),
      headers: _headers,
    );

    if (response.statusCode == 200) {
      return (jsonDecode(response.body) as Map<String, dynamic>)['bookmarked'] as bool? ?? false;
    }
    return false;
  }

  Future<void> toggleBookmark(String opportunityId) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/bookmarks/$opportunityId'),
      headers: _headers,
    );

    if (response.statusCode != 200) {
      final err = jsonDecode(response.body);
      throw Exception(err['error'] ?? 'Bookmark failed');
    }
  }

  Future<List<Opportunity>> getBookmarks() async {
    final response = await http.get(
      Uri.parse('$_baseUrl/bookmarks'),
      headers: _headers,
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as List<dynamic>;
      return data.map((e) => Opportunity.fromMap(Map<String, dynamic>.from(e as Map))).toList();
    }
    throw Exception('Failed to load bookmarks');
  }

  // Payments
  Future<bool> isDemoPayment() async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/payments/config'),
        headers: _headers,
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return data['demo'] as bool? ?? true;
      }
    } catch (_) {
      // Fall back to demo mode when the backend is unreachable.
    }
    return true;
  }

  Future<Payment> initiatePayment(
    Opportunity opportunity, {
    required PaymentMethod method,
    required String mode,
    String? phone,
    int quantity = 1,
    int? durationDays,
  }) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/payments'),
      headers: _headers,
      body: jsonEncode({
        'opportunityId': opportunity.id,
        'method': method.apiValue,
        'mode': mode,
        'phone': phone,
        'quantity': quantity,
        'durationDays': durationDays,
      }),
    );

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode == 201) {
      notifyDataChanged();
      return Payment.fromMap(Map<String, dynamic>.from(data['payment'] as Map));
    }
    throw Exception((data['error'] as String?) ?? 'Payment failed');
  }

  Future<List<Payment>> getMyPayments() async {
    final response = await http.get(
      Uri.parse('$_baseUrl/payments/my'),
      headers: _headers,
    );
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as List<dynamic>;
      return data.map((e) => Payment.fromMap(Map<String, dynamic>.from(e as Map))).toList();
    }
    throw Exception('Failed to load payments');
  }

  Future<List<Payment>> getAllPayments() async {
    final response = await http.get(
      Uri.parse('$_baseUrl/payments'),
      headers: _headers,
    );
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as List<dynamic>;
      return data.map((e) => Payment.fromMap(Map<String, dynamic>.from(e as Map))).toList();
    }
    throw Exception('Failed to load payments');
  }

  // Orders (commandes panier marché & matériel)
  Future<Order> createOrder(List<Map<String, dynamic>> items) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/orders'),
      headers: _headers,
      body: jsonEncode({'items': items}),
    );
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode == 201) {
      return Order.fromMap(Map<String, dynamic>.from(data['order'] as Map));
    }
    throw Exception((data['error'] as String?) ?? 'Failed to create order');
  }

  Future<Order> payOrder(
    String orderId, {
    required PaymentMethod method,
    String? phone,
  }) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/orders/$orderId/pay'),
      headers: _headers,
      body: jsonEncode({'method': method.apiValue, 'phone': phone}),
    );
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode == 200) {
      notifyDataChanged();
      return Order.fromMap(Map<String, dynamic>.from(data['order'] as Map));
    }
    throw Exception((data['error'] as String?) ?? 'Order payment failed');
  }

  Future<Order> confirmOrder(String orderId) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/orders/$orderId/confirm'),
      headers: _headers,
    );
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode == 200) {
      notifyDataChanged();
      return Order.fromMap(Map<String, dynamic>.from(data['order'] as Map));
    }
    throw Exception((data['error'] as String?) ?? 'Order confirmation failed');
  }

  Future<List<Order>> getMyOrders() async {
    final response = await http.get(
      Uri.parse('$_baseUrl/orders/my'),
      headers: _headers,
    );
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as List<dynamic>;
      return data.map((e) => Order.fromMap(Map<String, dynamic>.from(e as Map))).toList();
    }
    throw Exception('Failed to load orders');
  }

  Future<void> updateOpportunityStatus(String id, String status) async {
    final response = await http.patch(
      Uri.parse('$_baseUrl/opportunities/$id/status'),
      headers: _headers,
      body: jsonEncode({'status': status}),
    );
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode != 200) {
      throw Exception((data['error'] as String?) ?? 'Failed to update status');
    }
    notifyDataChanged();
  }

  // Courses / Formations
  Future<List<Course>> getCourses() async {
    final response = await http.get(
      Uri.parse('$_baseUrl/courses'),
      headers: _headers,
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as List<dynamic>;
      return data.map((e) => Course.fromMap(Map<String, dynamic>.from(e as Map))).toList();
    }
    throw Exception('Failed to load courses');
  }

  Future<Course> getCourse(String id) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/courses/$id'),
      headers: _headers,
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      return Course.fromMap(Map<String, dynamic>.from(data));
    }
    throw Exception('Failed to load course');
  }

  Future<CourseDetail> getCourseDetail(String id) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/courses/$id'),
      headers: _headers,
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final course = Course.fromMap(Map<String, dynamic>.from(data));
      final lessonsRaw = data['lessons'] as List?;
      final lessons = (lessonsRaw ?? []).map((l) => Lesson.fromMap(Map<String, dynamic>.from(l as Map))).toList();
      return CourseDetail(
        course: course,
        lessons: lessons,
        enrollmentId: data['enrollmentId'] as String?,
      );
    }
    throw Exception('Failed to load course');
  }

  Future<Course> createCourse({
    required String title,
    String? description,
    String? category,
    String? icon,
  }) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/courses'),
      headers: _headers,
      body: jsonEncode({
        'title': title,
        'description': description,
        'category': category,
        'icon': icon,
      }),
    );

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode == 201) {
      notifyDataChanged();
      return Course.fromMap(Map<String, dynamic>.from(data));
    }
    throw Exception((data['error'] as String?) ?? 'Create failed');
  }

  Future<void> updateCourse(
    String id, {
    required String title,
    String? description,
    String? category,
    String? icon,
  }) async {
    final response = await http.put(
      Uri.parse('$_baseUrl/courses/$id'),
      headers: _headers,
      body: jsonEncode({
        'title': title,
        'description': description,
        'category': category,
        'icon': icon,
      }),
    );

    if (response.statusCode != 200) {
      final err = jsonDecode(response.body) as Map<String, dynamic>;
      throw Exception(err['error'] ?? 'Update failed');
    }
  }

  Future<void> deleteCourse(String id) async {
    final response = await http.delete(
      Uri.parse('$_baseUrl/courses/$id'),
      headers: _headers,
    );

    if (response.statusCode != 200) {
      final err = jsonDecode(response.body) as Map<String, dynamic>;
      throw Exception(err['error'] ?? 'Delete failed');
    }
  }

  Future<void> createLesson({
    required String courseId,
    required String title,
    required String content,
    int orderIndex = 0,
  }) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/courses/$courseId/lessons'),
      headers: _headers,
      body: jsonEncode({
        'title': title,
        'content': content,
        'orderIndex': orderIndex,
      }),
    );

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode == 201) {
      return;
    }
    throw Exception((data['error'] as String?) ?? 'Create failed');
  }

  Future<void> updateLesson(
    String lessonId, {
    required String title,
    required String content,
    int orderIndex = 0,
  }) async {
    final response = await http.put(
      Uri.parse('$_baseUrl/courses/lessons/$lessonId'),
      headers: _headers,
      body: jsonEncode({
        'title': title,
        'content': content,
        'orderIndex': orderIndex,
      }),
    );

    if (response.statusCode != 200) {
      final err = jsonDecode(response.body) as Map<String, dynamic>;
      throw Exception(err['error'] ?? 'Update failed');
    }
  }

  Future<void> deleteLesson(String lessonId) async {
    final response = await http.delete(
      Uri.parse('$_baseUrl/courses/lessons/$lessonId'),
      headers: _headers,
    );

    if (response.statusCode != 200) {
      final err = jsonDecode(response.body) as Map<String, dynamic>;
      throw Exception(err['error'] ?? 'Delete failed');
    }
  }

  Future<void> createQuiz({
    required String lessonId,
    required String question,
    required List<String> options,
    required int correctIndex,
    int orderIndex = 0,
  }) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/courses/lessons/$lessonId/quizzes'),
      headers: _headers,
      body: jsonEncode({
        'question': question,
        'options': options,
        'correctIndex': correctIndex,
        'orderIndex': orderIndex,
      }),
    );

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode == 201) {
      return;
    }
    throw Exception((data['error'] as String?) ?? 'Create failed');
  }

  Future<void> deleteQuiz(String quizId) async {
    final response = await http.delete(
      Uri.parse('$_baseUrl/courses/quizzes/$quizId'),
      headers: _headers,
    );

    if (response.statusCode != 200) {
      final err = jsonDecode(response.body) as Map<String, dynamic>;
      throw Exception(err['error'] ?? 'Delete failed');
    }
  }

  Future<Enrollment> enrollCourse(String courseId) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/enrollments'),
      headers: _headers,
      body: jsonEncode({'courseId': courseId}),
    );

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode == 201 || response.statusCode == 200) {
      return Enrollment.fromMap(Map<String, dynamic>.from(data));
    }
    throw Exception((data['error'] as String?) ?? 'Enrollment failed');
  }

  Future<List<Enrollment>> getMyEnrollments() async {
    final response = await http.get(
      Uri.parse('$_baseUrl/enrollments/my'),
      headers: _headers,
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as List<dynamic>;
      return data.map((e) => Enrollment.fromMap(Map<String, dynamic>.from(e as Map))).toList();
    }
    throw Exception('Failed to load enrollments');
  }

  Future<Enrollment> getEnrollment(String id) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/enrollments/$id'),
      headers: _headers,
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      return Enrollment.fromMap(Map<String, dynamic>.from(data));
    }
    throw Exception('Failed to load enrollment');
  }

  Future<CompleteLessonResult> completeLesson({
    required String enrollmentId,
    required String lessonId,
    required List<int> answers,
  }) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/enrollments/$enrollmentId/lessons/$lessonId/complete'),
      headers: _headers,
      body: jsonEncode({'answers': answers}),
    );

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode == 200) {
      return CompleteLessonResult.fromMap(Map<String, dynamic>.from(data));
    }
    throw Exception((data['error'] as String?) ?? 'Quiz failed');
  }

  Future<List<Certificate>> getMyCertificates() async {
    final response = await http.get(
      Uri.parse('$_baseUrl/certificates/my'),
      headers: _headers,
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as List<dynamic>;
      return data.map((e) => Certificate.fromMap(Map<String, dynamic>.from(e as Map))).toList();
    }
    throw Exception('Failed to load certificates');
  }

  /// Télécharge le certificat au format PDF.
  Future<Uint8List> downloadCertificate(String certificateId) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/certificates/$certificateId/pdf'),
      headers: _headers,
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to download certificate');
    }
    return response.bodyBytes;
  }

  // Notifications
  Future<List<AppNotification>> getNotifications() async {
    final response = await http.get(
      Uri.parse('$_baseUrl/notifications'),
      headers: _headers,
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as List<dynamic>;
      return data.map((e) => AppNotification.fromMap(Map<String, dynamic>.from(e as Map))).toList();
    }
    throw Exception('Failed to load notifications');
  }

  Future<int> getUnreadNotificationCount() async {
    final response = await http.get(
      Uri.parse('$_baseUrl/notifications/unread-count'),
      headers: _headers,
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      return (data['count'] as num?)?.toInt() ?? 0;
    }
    return 0;
  }

  Future<void> markNotificationRead(String id) async {
    final response = await http.put(
      Uri.parse('$_baseUrl/notifications/$id/read'),
      headers: _headers,
    );

    if (response.statusCode != 200) {
      final err = jsonDecode(response.body) as Map<String, dynamic>;
      throw Exception(err['error'] ?? 'Update failed');
    }
  }

  Future<void> markAllNotificationsRead() async {
    final response = await http.put(
      Uri.parse('$_baseUrl/notifications/read-all'),
      headers: _headers,
    );

    if (response.statusCode != 200) {
      final err = jsonDecode(response.body) as Map<String, dynamic>;
      throw Exception(err['error'] ?? 'Update failed');
    }
  }

  // Stats
  Future<Map<String, dynamic>> getStats() async {
    final opportunities = await getOpportunities();
    final stats = <String, int>{
      'emploi': 0,
      'formation': 0,
      'materiel': 0,
      'marche': 0,
    };
    for (final opp in opportunities) {
      stats[opp.type.name] = (stats[opp.type.name] ?? 0) + 1;
    }
    return stats;
  }

  static int getStatValue(Map<String, dynamic> stats, String key, [int defaultValue = 0]) {
    return (stats[key] as int?) ?? defaultValue;
  }
  /// Resolves a backend-relative path (e.g. /uploads/x.jpg) to an absolute URL.
  /// Also rewrites old absolute URLs pointing to this backend (uploads/api)
  /// so links still work when the server IP changes.
  String absoluteUrl(String pathOrUrl) {
    if (pathOrUrl.isEmpty) return pathOrUrl;
    final origin = _baseUrl.replaceFirst(RegExp(r'/api$'), '');
    if (pathOrUrl.startsWith('http://') || pathOrUrl.startsWith('https://')) {
      final uri = Uri.tryParse(pathOrUrl);
      if (uri != null) {
        final p = uri.path;
        if (p.startsWith('/uploads/') || p.startsWith('/api/')) {
          return '$origin$p${uri.hasQuery ? '?${uri.query}' : ''}';
        }
      }
      return pathOrUrl;
    }
    if (pathOrUrl.startsWith('/')) return '$origin$pathOrUrl';
    return '$origin/$pathOrUrl';
  }

  /// Uploads a file and returns its URL path (relative, e.g. /uploads/x.jpg).
  /// Use [absoluteUrl] for display.
  Future<String> uploadFile(Uint8List bytes, String filename) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('$_baseUrl/uploads'),
    );
    if (_token != null) {
      request.headers['Authorization'] = 'Bearer $_token';
    }
    request.files.add(
      http.MultipartFile.fromBytes('file', bytes, filename: filename),
    );
    final streamed = await request.send();
    final response = await http.Response.fromStream(streamed);
    if (response.statusCode == 201) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      return (data['url']?.toString() ?? '');
    }
    throw Exception('Upload échoué: ${response.statusCode} ${response.body}');
  }

  /// Uploads a paid PDF/video to the private folder. The returned URL must be
  /// stored as-is; the backend signs it when the user has purchased access.
  Future<String> uploadPrivateFile(Uint8List bytes, String filename) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('$_baseUrl/uploads/private'),
    );
    if (_token != null) {
      request.headers['Authorization'] = 'Bearer $_token';
    }
    request.files.add(
      http.MultipartFile.fromBytes('file', bytes, filename: filename),
    );
    final streamed = await request.send();
    final response = await http.Response.fromStream(streamed);
    if (response.statusCode == 201) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      return data['url']?.toString() ?? '';
    }
    throw Exception('Upload échoué: ${response.statusCode} ${response.body}');
  }

  // Premium formations (PDF / video)
  Future<List<PaidFormation>> getPaidFormations() async {
    final response = await http.get(
      Uri.parse('$_baseUrl/formations'),
      headers: _headers,
    );
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as List<dynamic>;
      return data
          .map((e) => PaidFormation.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList();
    }
    throw Exception('Failed to load premium formations');
  }

  Future<PaidFormation> getPaidFormationDetail(String id) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/formations/$id'),
      headers: _headers,
    );
    if (response.statusCode == 200) {
      return PaidFormation.fromMap(
        Map<String, dynamic>.from(jsonDecode(response.body) as Map),
      );
    }
    final err = jsonDecode(response.body) as Map<String, dynamic>;
    throw Exception(err['error'] ?? 'Failed to load formation');
  }

  Future<FormationPurchase> purchaseFormation(
    PaidFormation formation, {
    required String accessType,
    required PaymentMethod method,
    String? phone,
  }) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/formations/${formation.id}/purchase'),
      headers: _headers,
      body: jsonEncode({
        'accessType': accessType,
        'method': method.apiValue,
        'phone': phone,
      }),
    );
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode == 201) {
      notifyDataChanged();
      return FormationPurchase.fromMap(
        Map<String, dynamic>.from(data['purchase'] as Map),
      );
    }
    throw Exception(data['error'] ?? 'Payment failed');
  }

  Future<List<FormationPurchase>> getMyFormationPurchases() async {
    final response = await http.get(
      Uri.parse('$_baseUrl/formations/my/purchases'),
      headers: _headers,
    );
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as List<dynamic>;
      return data
          .map((e) => FormationPurchase.fromMap(
                Map<String, dynamic>.from(e as Map),
              ))
          .toList();
    }
    throw Exception('Failed to load formation purchases');
  }

  Future<PaidFormation> createPaidFormation(Map<String, dynamic> data) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/formations'),
      headers: _headers,
      body: jsonEncode(data),
    );
    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode == 201) {
      notifyDataChanged();
      return PaidFormation.fromMap(
        Map<String, dynamic>.from(decoded['formation'] as Map),
      );
    }
    throw Exception(decoded['error'] ?? 'Create failed');
  }

  Future<PaidFormation> updatePaidFormation(
    String id,
    Map<String, dynamic> data,
  ) async {
    final response = await http.put(
      Uri.parse('$_baseUrl/formations/$id'),
      headers: _headers,
      body: jsonEncode(data),
    );
    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode == 200) {
      notifyDataChanged();
      return PaidFormation.fromMap(
        Map<String, dynamic>.from(decoded['formation'] as Map),
      );
    }
    throw Exception(decoded['error'] ?? 'Update failed');
  }

  Future<void> deletePaidFormation(String id) async {
    final response = await http.delete(
      Uri.parse('$_baseUrl/formations/$id'),
      headers: _headers,
    );
    if (response.statusCode != 200) {
      final err = jsonDecode(response.body) as Map<String, dynamic>;
      throw Exception(err['error'] ?? 'Delete failed');
    }
    notifyDataChanged();
  }

  Future<FormationVideo> addFormationVideo(
    String formationId,
    Map<String, dynamic> data,
  ) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/formations/$formationId/videos'),
      headers: _headers,
      body: jsonEncode(data),
    );
    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode == 201) {
      notifyDataChanged();
      return FormationVideo.fromMap(
        Map<String, dynamic>.from(decoded['video'] as Map),
      );
    }
    throw Exception(decoded['error'] ?? 'Create failed');
  }

  Future<void> updateFormationVideo(
    String formationId,
    String videoId,
    Map<String, dynamic> data,
  ) async {
    final response = await http.put(
      Uri.parse('$_baseUrl/formations/$formationId/videos/$videoId'),
      headers: _headers,
      body: jsonEncode(data),
    );
    if (response.statusCode != 200) {
      final err = jsonDecode(response.body) as Map<String, dynamic>;
      throw Exception(err['error'] ?? 'Update failed');
    }
    notifyDataChanged();
  }

  Future<void> deleteFormationVideo(
    String formationId,
    String videoId,
  ) async {
    final response = await http.delete(
      Uri.parse('$_baseUrl/formations/$formationId/videos/$videoId'),
      headers: _headers,
    );
    if (response.statusCode != 200) {
      final err = jsonDecode(response.body) as Map<String, dynamic>;
      throw Exception(err['error'] ?? 'Delete failed');
    }
    notifyDataChanged();
  }

  // ---- Formation premium: chapitres / leçons / quiz ----
  Future<Map<String, dynamic>> getFormationStructure(String formationId) async {
    final res = await http.get(
      Uri.parse('$_baseUrl/formations/$formationId/structure'),
      headers: _headers,
    );
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode == 200) return Map<String, dynamic>.from(data);
    throw Exception((data['error'] as String?) ?? 'Failed to load structure');
  }

  Future<Map<String, dynamic>> createFormationChapter(String formationId, {required String title, int orderIndex = 0}) async {
    final res = await http.post(
      Uri.parse('$_baseUrl/formations/$formationId/chapters'),
      headers: _headers,
      body: jsonEncode({'title': title, 'orderIndex': orderIndex}),
    );
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode == 201) return Map<String, dynamic>.from(data);
    throw Exception((data['error'] as String?) ?? 'Failed');
  }

  Future<void> deleteFormationChapter(String formationId, String chapterId) async {
    final res = await http.delete(
      Uri.parse('$_baseUrl/formations/$formationId/chapters/$chapterId'),
      headers: _headers,
    );
    if (res.statusCode != 200) throw Exception('Failed');
  }

  Future<Map<String, dynamic>> createFormationLesson(String formationId, String chapterId, {required String title, String? description, int orderIndex = 0}) async {
    final res = await http.post(
      Uri.parse('$_baseUrl/formations/$formationId/chapters/$chapterId/lessons'),
      headers: _headers,
      body: jsonEncode({'title': title, 'description': description, 'orderIndex': orderIndex}),
    );
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode == 201) return Map<String, dynamic>.from(data);
    throw Exception((data['error'] as String?) ?? 'Failed');
  }

  Future<void> deleteFormationLesson(String formationId, String lessonId) async {
    final res = await http.delete(
      Uri.parse('$_baseUrl/formations/$formationId/lessons/$lessonId'),
      headers: _headers,
    );
    if (res.statusCode != 200) throw Exception('Failed');
  }

  Future<Map<String, dynamic>> createFormationQuestion(String formationId, String lessonId, {required String question, required List<String> options, required int correctIndex, String? explanation, int orderIndex = 0}) async {
    final res = await http.post(
      Uri.parse('$_baseUrl/formations/$formationId/lessons/$lessonId/questions'),
      headers: _headers,
      body: jsonEncode({'question': question, 'options': options, 'correctIndex': correctIndex, 'explanation': explanation, 'orderIndex': orderIndex}),
    );
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode == 201) return Map<String, dynamic>.from(data);
    throw Exception((data['error'] as String?) ?? 'Failed');
  }

  Future<void> deleteFormationQuestion(String formationId, String questionId) async {
    final res = await http.delete(
      Uri.parse('$_baseUrl/formations/$formationId/questions/$questionId'),
      headers: _headers,
    );
    if (res.statusCode != 200) throw Exception('Failed');
  }

  Future<Map<String, dynamic>> submitFormationLessonQuiz(String formationId, String lessonId, Map<String, dynamic> answers) async {
    final res = await http.post(
      Uri.parse('$_baseUrl/formations/$formationId/lessons/$lessonId/submit'),
      headers: _headers,
      body: jsonEncode({'answers': answers}),
    );
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode == 200) return Map<String, dynamic>.from(data);
    throw Exception((data['error'] as String?) ?? 'Quiz failed');
  }

  Future<Uint8List> downloadFormationCertificate(String formationId) async {
    final res = await http.get(
      Uri.parse('$_baseUrl/formations/$formationId/certificate/pdf'),
      headers: _headers,
    );
    if (res.statusCode != 200) throw Exception('Failed to download certificate');
    return res.bodyBytes;
  }

  Future<Map<String, dynamic>> aiChat(List<Map<String, String>> messages) async {
    final res = await http.post(
      Uri.parse('$_baseUrl/ai/chat'),
      headers: _headers,
      body: jsonEncode({'messages': messages}),
    );
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return jsonDecode(res.body) as Map<String, dynamic>;
    }
    throw Exception('AI chat failed: ${res.statusCode} ${res.body}');
  }

  Future<Map<String, dynamic>> aiAnalyzeImage(String base64, {String mimeType = 'image/jpeg'}) async {
    final res = await http.post(
      Uri.parse('$_baseUrl/ai/analyze-image'),
      headers: _headers,
      body: jsonEncode({'image': base64, 'mimeType': mimeType}),
    );
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return jsonDecode(res.body) as Map<String, dynamic>;
    }
    throw Exception('AI analyze failed: ${res.statusCode} ${res.body}');
  }

  /// Historique persisté des conversations IA (serveur).
  Future<List<Map<String, dynamic>>> getAiHistory() async {
    final res = await http.get(
      Uri.parse('$_baseUrl/ai/history'),
      headers: _headers,
    );
    if (res.statusCode >= 200 && res.statusCode < 300) {
      final data = jsonDecode(res.body) as List<dynamic>;
      return data.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    }
    throw Exception('AI history failed: ${res.statusCode} ${res.body}');
  }

  Future<void> clearAiHistory() async {
    final res = await http.delete(
      Uri.parse('$_baseUrl/ai/history'),
      headers: _headers,
    );
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('AI history clear failed: ${res.statusCode}');
    }
  }

}
