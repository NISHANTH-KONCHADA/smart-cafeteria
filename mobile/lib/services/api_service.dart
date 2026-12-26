/// API service for communicating with the Smart Cafeteria FastAPI backend.
///
/// Provides static methods for all client-server interactions including:
/// - **Authentication**: Login, registration (OTP), password reset, QR login
/// - **Menu**: Fetch menu items with optional time-based filtering
/// - **Slots**: Fetch available time slots with capacity info
/// - **Orders**: Create orders, process payments, cancel orders
/// - **Queue**: Monitor queue status and token management
/// - **Analytics**: ML-based crowd forecasting per slot
///
/// Uses HTTP REST calls via the `http` package and persists auth state
/// in [SharedPreferences]. Profile images are uploaded to Supabase Storage.
///
/// ## Configuration
/// Toggle [_useLocalBackend] to switch between production (Azure) and local dev.
///
/// ## Example
/// ```dart
/// // Login
/// final result = await ApiService.login('user@amrita.edu', 'password');
///
/// // Fetch menu
/// final menu = await ApiService.getMenu();
/// ```
library;

import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:supabase_flutter/supabase_flutter.dart';

/// Thrown when the backend rejects a request with HTTP 401 (expired/invalid JWT).
class SessionExpiredException implements Exception {
  const SessionExpiredException([this.message = 'Session expired. Please sign in again.']);
  final String message;

  @override
  String toString() => message;
}

/// Thrown when a visitor tries a write action (order, payment, profile edit) in Demo Mode.
class DemoModeException implements Exception {
  const DemoModeException([
    this.message = 'Sign in with a student account to place orders or save changes.',
  ]);
  final String message;

  @override
  String toString() => message;
}

/// Centralized API service for all backend HTTP communication.
///
/// All methods are static — no instantiation needed. Auth tokens are
/// automatically injected into request headers via [_headers].
class ApiService {
  /// Production backend URL (Koyeb, behind api.nkbuilds.live).
  /// Override at build/run time: --dart-define=API_URL=http://<host>:8000
  static const String _productionUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: 'https://api.nkbuilds.live',
  );

  /// Local development backend URL (hotspot/tethering IP).
  static const String _localUrl = 'http://172.20.10.3:8000';

  /// Set to `true` (via --dart-define=USE_LOCAL_BACKEND=true) to use the
  /// local backend for development testing.
  static const bool _useLocalBackend = bool.fromEnvironment('USE_LOCAL_BACKEND');

  /// Returns the active backend base URL based on [_useLocalBackend] flag.
  ///
  /// On web platform, always returns production URL regardless of flag.
  static String get baseUrl {
    if (_useLocalBackend && !kIsWeb) {
      return _localUrl;
    }
    return _productionUrl;
  }

  /// WebSocket URL derived from [baseUrl] (https → wss, http → ws).
  /// Override at build/run time: --dart-define=WS_URL=ws://<host>:8000/ws/queue
  static String get wsUrl {
    const override = String.fromEnvironment('WS_URL');
    if (override.isNotEmpty) return override;
    if (_useLocalBackend) {
      return kIsWeb
          ? 'ws://127.0.0.1:8000/ws/queue'
          : 'ws://172.20.10.3:8000/ws/queue';
    }
    final uri = Uri.parse(baseUrl);
    return uri
        .replace(scheme: uri.scheme == 'https' ? 'wss' : 'ws', path: '/ws/queue')
        .toString();
  }
  
  /// Cached JWT authentication token for the current session.
  static String? _authToken;

  /// Whether the app is currently running in read-only visitor Demo Mode.
  static bool _isDemoMode = false;
  static bool get isDemoMode => _isDemoMode;

  /// Cached student ID for local reference.
  static int? _studentId;

  /// Starts a local read-only demo session so visitors can preview the app
  /// with real live menu/slots/occupancy and safe sample orders.
  static Future<void> enterDemoMode() async {
    _authToken = null;
    _isDemoMode = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await prefs.setBool('is_demo_mode', true);
    await prefs.setString('student_name', 'Alex Demo');
    await prefs.setString('register_no', 'cb.sc.u4cse00000');
    await prefs.setString('email', 'demo@smartcafeteria.app');
    await prefs.setString('user_role', 'student');
    await prefs.setString('student_course', 'B.Tech CSE');
    await prefs.setString('student_batch', '2023 - 2027');
    await prefs.setString('student_phone', '+91 98765 43210');
    await prefs.setString('profile_image', '');
  }

  static List<Map<String, dynamic>> _demoOrders() {
    final now = DateTime.now();
    String fmtDate(DateTime d) =>
        '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

    final today = fmtDate(now);
    final yesterday = fmtDate(now.subtract(const Duration(days: 1)));

    return [
      {
        'id': 9001,
        'status': 'PAID',
        'total_amount': 110.0,
        'number_of_people': 1,
        'created_at': now.subtract(const Duration(minutes: 18)).toIso8601String(),
        'slot': {
          'id': 1,
          'date': today,
          'start_time': '12:30:00',
          'end_time': '23:59:00',
          'capacity': 60,
        },
        'order_items': [
          {'id': 1, 'menu_item_name': 'Masala Dosa', 'quantity': 1, 'price_at_order': 60.0},
          {'id': 2, 'menu_item_name': 'Filter Coffee', 'quantity': 2, 'price_at_order': 25.0},
        ],
      },
      {
        'id': 8942,
        'status': 'COMPLETED',
        'total_amount': 140.0,
        'number_of_people': 2,
        'created_at': now.subtract(const Duration(days: 1, hours: 2)).toIso8601String(),
        'slot': {
          'id': 2,
          'date': yesterday,
          'start_time': '13:00:00',
          'end_time': '13:30:00',
          'capacity': 60,
        },
        'order_items': [
          {'id': 3, 'menu_item_name': 'Veg Biryani', 'quantity': 1, 'price_at_order': 100.0},
          {'id': 4, 'menu_item_name': 'Samosa', 'quantity': 2, 'price_at_order': 20.0},
        ],
      },
    ];
  }

  // ─── AUTHENTICATION ─────────────────────────────────────────

  /// Authenticate a student with email and password.
  ///
  /// On success, stores the JWT token and user details in [SharedPreferences].
  ///
  /// Returns a map with:
  /// - `success` (bool): Whether login succeeded.
  /// - `message` (String): Error message if login failed.
  static Future<Map<String, dynamic>> login(String email, String password) async {
    print("LOGIN ATTEMPT: $email to $baseUrl/auth/login");
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': email,
          'password': password
        }),
      ).timeout(const Duration(seconds: 10));

      print("LOGIN RESPONSE: ${response.statusCode} - ${response.body}");

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        _authToken = data['access_token'];
        _isDemoMode = false;
        
        // Persist token for session restoration
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove('is_demo_mode');
        if (_authToken != null) {
          await prefs.setString('auth_token', _authToken!);
        }
        
        // Save user details for profile display
        await prefs.setString('email', email);
        if (data['register_no'] != null) await prefs.setString('register_no', data['register_no']);
        if (data['student_name'] != null) await prefs.setString('student_name', data['student_name']);
        if (data['profile_image'] != null) {
          await prefs.setString('profile_image', data['profile_image']);
        }
        
        return {'success': true};
      } else {
        try {
          final error = jsonDecode(response.body);
          print("LOGIN ERROR JSON: $error");
          return {'success': false, 'message': error['detail'] ?? 'Login failed'};
        } catch (_) {
          print("LOGIN ERROR RAW: ${response.body}");
          return {'success': false, 'message': 'Server Error: ${response.statusCode}'};
        }
      }
    } catch (e) {
      print("LOGIN EXCEPTION: $e");
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  /// Update the logged-in student's profile.
  ///
  /// Sends a PUT request to `/auth/profile` with the updated fields.
  /// Supports profile_image, name, phone, course, batch.
  /// Persists ALL returned fields into [SharedPreferences] for immediate sync.
  ///
  /// Throws [Exception] if the update fails.
  static Future<Map<String, dynamic>> updateProfile({
    String? profileImage,
    String? name,
    String? phone,
    String? course,
    String? batch,
  }) async {
    if (_isDemoMode) {
      throw const DemoModeException('Sign in with a student account to edit your profile.');
    }
    final body = <String, dynamic>{};
    if (profileImage != null) body['profile_image'] = profileImage;
    if (name != null) body['name'] = name;
    if (phone != null) body['phone'] = phone;
    if (course != null) body['course'] = course;
    if (batch != null) body['batch'] = batch;

    final response = await http.put(
      Uri.parse('$baseUrl/auth/profile'),
      headers: _headers,
      body: jsonEncode(body),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final prefs = await SharedPreferences.getInstance();

      // Sync ALL returned fields to local storage for immediate app-wide consistency
      if (data['name'] != null) await prefs.setString('student_name', data['name']);
      if (data['profile_image'] != null) await prefs.setString('profile_image', data['profile_image']);
      if (data['phone'] != null) await prefs.setString('student_phone', data['phone']);
      if (data['course'] != null) await prefs.setString('student_course', data['course']);
      if (data['batch'] != null) await prefs.setString('student_batch', data['batch']);
      if (data['register_no'] != null) await prefs.setString('register_no', data['register_no']);

      return {'success': true, 'data': data};
    }
    throw Exception('Failed to update profile: ${response.body}');
  }

  /// Fetch the logged-in student's full profile from the database.
  ///
  /// Calls `GET /auth/me` and returns student details including
  /// name, email, phone, course, batch, profile_image.
  ///
  /// Throws [Exception] if the request fails.
  static Future<Map<String, dynamic>> getProfile() async {
    if (_isDemoMode) {
      return {
        'id': 0,
        'name': 'Alex Demo',
        'email': 'demo@smartcafeteria.app',
        'register_no': 'cb.sc.u4cse00000',
        'profile_image': '',
        'phone': '+91 98765 43210',
        'course': 'B.Tech CSE',
        'batch': '2023 - 2027',
        'role': 'student',
      };
    }
    final response = await http.get(
      Uri.parse('$baseUrl/auth/me'),
      headers: _headers,
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    if (response.statusCode == 401) {
      throw const SessionExpiredException();
    }
    throw Exception('Failed to load profile: ${response.body}');
  }

  /// Submit a contact/support query.
  ///
  /// Sends the [queryText] to `POST /auth/contact`.
  ///
  /// Throws [Exception] if the request fails.
  static Future<void> submitContactQuery(String queryText) async {
    if (_isDemoMode) {
      throw const DemoModeException('Sign in with a student account to submit a query.');
    }
    final response = await http.post(
      Uri.parse('$baseUrl/auth/contact'),
      headers: _headers,
      body: jsonEncode({'query_text': queryText}),
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to submit query: ${response.body}');
    }
  }

  /// Send an OTP to the given email address.
  ///
  /// [purpose] should be either `"registration"` or `"reset_password"`.
  ///
  /// Returns a map with `success` (bool) and optional `message` (String).
  static Future<Map<String, dynamic>> sendOtp(String email, String purpose) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/send-otp'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'purpose': purpose}),
      );

      if (response.statusCode == 200) {
        return {'success': true};
      } else {
        final error = jsonDecode(response.body);
        return {'success': false, 'message': error['detail'] ?? 'Failed to send OTP'};
      }
    } catch (e) {
      return {'success': false, 'message': 'Connection error'};
    }
  }

  /// Verify an OTP code for a given email address.
  ///
  /// Returns a map with `success` (bool) and optional `message` (String).
  static Future<Map<String, dynamic>> verifyOtp(String email, String otp) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/verify-otp'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'otp': otp}),
      );

      if (response.statusCode == 200) {
        return {'success': true};
      } else {
        final error = jsonDecode(response.body);
        return {'success': false, 'message': error['detail'] ?? 'Invalid OTP'};
      }
    } catch (e) {
      return {'success': false, 'message': 'Connection error'};
    }
  }

  /// Authenticate or register a student using an Amrita ID card QR code.
  ///
  /// If the student exists, logs them in directly. If not, triggers
  /// registration flow by sending an OTP.
  ///
  /// Throws [Exception] if the QR format is invalid.
  static Future<Map<String, dynamic>> qrLogin(String qrCode) async {
    final response = await http.post(
      Uri.parse('$baseUrl/auth/qr-login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'qr_code': qrCode}),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      _authToken = data['access_token'];
      
      // Persist token and details
      final prefs = await SharedPreferences.getInstance();
      if (_authToken != null) {
        await prefs.setString('auth_token', _authToken!);
      }
      if (data['student_name'] != null) await prefs.setString('student_name', data['student_name']);
      if (data['register_no'] != null) await prefs.setString('register_no', data['register_no']);
      if (data['email'] != null) await prefs.setString('email', data['email']);

      return data;
    } else {
      throw Exception(jsonDecode(response.body)['detail'] ?? 'QR Login failed');
    }
  }

  /// Complete the student registration process.
  ///
  /// Requires a verified OTP, student name, and matching passwords.
  ///
  /// Returns a map with `success` (bool) and optional `message` (String).
  static Future<Map<String, dynamic>> completeRegister(
      String email, String otp, String name, String password, String confirmPassword) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/register/complete'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': email,
          'otp': otp,
          'name': name,
          'password': password,
          'confirm_password': confirmPassword
        }),
      );

      if (response.statusCode == 200) {
        return {'success': true};
      } else {
        final error = jsonDecode(response.body);
        return {'success': false, 'message': error['detail'] ?? 'Registration failed'};
      }
    } catch (e) {
      return {'success': false, 'message': 'Connection error'};
    }
  }

  /// Complete the password reset process with OTP verification.
  ///
  /// Requires a verified OTP and matching new passwords.
  ///
  /// Returns a map with `success` (bool) and optional `message` (String).
  static Future<Map<String, dynamic>> resetPasswordComplete(
      String email, String otp, String newPassword, String confirmPassword) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/reset-password/complete'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': email,
          'otp': otp,
          'new_password': newPassword,
          'confirm_password': confirmPassword
        }),
      );

      if (response.statusCode == 200) {
        return {'success': true};
      } else {
        final error = jsonDecode(response.body);
        return {'success': false, 'message': error['detail'] ?? 'Reset failed'};
      }
    } catch (e) {
      return {'success': false, 'message': 'Connection error'};
    }
  }

  /// Log out the current student by clearing the auth token and all stored data.
  static Future<void> logout() async {
    _authToken = null;
    _isDemoMode = false;
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }

  /// Upload a profile image to Supabase Storage and return the public URL.
  ///
  /// Handles both web (blob/bytes) and mobile (File) uploads.
  /// Images are stored in the `profile-images` bucket with a timestamp-based filename.
  ///
  /// Throws [Exception] if the upload fails.
  static Future<String> uploadProfileImage(dynamic imageFile) async {
    final supabase = Supabase.instance.client;
    final String fileName = 'profile_${DateTime.now().millisecondsSinceEpoch}.jpg';
    final String filePath = 'public/$fileName';

    try {
      if (kIsWeb) {
        // Handle web upload (blob/bytes)
        final bytes = await imageFile.readAsBytes();
        await supabase.storage.from('profile-images').uploadBinary(
          filePath,
          bytes,
          fileOptions: const FileOptions(contentType: 'image/jpeg'),
        );
      } else {
        // Handle mobile upload
        await supabase.storage.from('profile-images').upload(
          filePath,
          imageFile as File,
          fileOptions: const FileOptions(contentType: 'image/jpeg'),
        );
      }

      // Get public URL for the uploaded image
      final String publicUrl = supabase.storage.from('profile-images').getPublicUrl(filePath);
      return publicUrl;
    } catch (e) {
      throw Exception('Upload failed: $e');
    }
  }

  /// Load the persisted auth token from [SharedPreferences].
  ///
  /// Called on app startup to restore the previous session.
  static Future<void> loadToken() async {
    final prefs = await SharedPreferences.getInstance();
    _isDemoMode = prefs.getBool('is_demo_mode') ?? false;
    _authToken = prefs.getString('auth_token');
  }

  /// Checks whether the stored JWT exists, is not expired locally, and is
  /// still accepted by `/auth/me`. Clears local session if expired or 401.
  /// Returns `true` on transient network errors so offline users stay signed in.
  static Future<bool> validateSession() async {
    await loadToken();
    if (_isDemoMode) return true;
    final token = _authToken;
    if (token == null || token.isEmpty) return false;

    // Fast local JWT exp check (no network call needed for expired tokens).
    try {
      final parts = token.split('.');
      if (parts.length == 3) {
        final normalized = base64Url.normalize(parts[1]);
        final payload = jsonDecode(utf8.decode(base64Url.decode(normalized)));
        final exp = payload is Map ? payload['exp'] : null;
        if (exp is num) {
          final expiresAt =
              DateTime.fromMillisecondsSinceEpoch(exp.toInt() * 1000, isUtc: true);
          if (DateTime.now().toUtc().isAfter(expiresAt)) {
            await logout();
            return false;
          }
        }
      }
    } catch (_) {
      // Malformed token — clear and force re-login.
      await logout();
      return false;
    }

    // Confirm with backend; keep session on network/5xx errors.
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/auth/me'), headers: _headers)
          .timeout(const Duration(seconds: 6));
      if (response.statusCode == 401) {
        await logout();
        return false;
      }
    } catch (_) {}

    return true;
  }

  /// HTTP headers with JSON content type and Bearer auth token.
  static Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    'Authorization': 'Bearer $_authToken',
  };

  // ─── SLOTS ──────────────────────────────────────────────────

  /// Fetch available time slots for a specific date.
  ///
  /// [date] must be in `YYYY-MM-DD` format.
  /// Returns a list of slot objects with remaining capacity info.
  ///
  /// Throws [Exception] if the request fails.
  static Future<List<dynamic>> getAvailableSlots(String date) async {
    final response = await http.get(
      Uri.parse('$baseUrl/slots/available?target_date=$date'),
      headers: _headers,
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    throw Exception('Failed to load slots');
  }

  // ─── MENU ───────────────────────────────────────────────────

  /// Fetch the full menu without time-based filtering.
  ///
  /// Used for browse/view mode where all items should be visible
  /// regardless of the current meal period.
  static Future<List<dynamic>> getMenu() async {
    final response = await http.get(
      Uri.parse('$baseUrl/menu'),
      headers: _headers,
    );
    if (response.statusCode == 200) return jsonDecode(response.body);
    throw Exception('Failed to load menu');
  }

  /// Fetch menu items filtered by the selected slot's start time.
  ///
  /// This ensures students only see items appropriate for their booked slot
  /// (e.g., breakfast items for a 7:30 AM slot, lunch items for 12:00 PM).
  ///
  /// [slotStartTime] should be in `HH:MM:SS` or `HH:MM` format.
  static Future<List<dynamic>> getMenuForSlot({String? slotStartTime}) async {
    String url = '$baseUrl/menu?available_only=true';
    if (slotStartTime != null && slotStartTime.isNotEmpty) {
      // Truncate to HH:MM for the backend filter
      final hhmm = slotStartTime.length >= 5 ? slotStartTime.substring(0, 5) : slotStartTime;
      url += '&slot_time=$hhmm';
    }
    final response = await http.get(Uri.parse(url), headers: _headers);
    if (response.statusCode == 200) return jsonDecode(response.body);
    throw Exception('Failed to load menu');
  }

  // ─── ORDERS ─────────────────────────────────────────────────

  /// Create a new order for the authenticated student.
  ///
  /// [slotId] is the reserved time slot.
  /// [items] is a list of `{"menu_item_id": int, "quantity": int}` maps.
  /// [numberOfPeople] defaults to 1 (max 6).
  ///
  /// Returns the created order with token details.
  /// Throws [Exception] if creation fails.
  static Future<Map<String, dynamic>> createOrder(int slotId, List<Map<String, dynamic>> items, {int numberOfPeople = 1}) async {
    if (_isDemoMode) {
      throw const DemoModeException(
        'You are exploring in Demo Mode. Sign in with a student account to place a real order and pay.',
      );
    }
    final body = {
      "slot_id": slotId,
      "items": items,
      "number_of_people": numberOfPeople
    };

    final response = await http.post(
      Uri.parse('$baseUrl/orders'),
      headers: _headers,
      body: jsonEncode(body),
    );

    if (response.statusCode == 201) {
      return jsonDecode(response.body);
    }
    if (response.statusCode == 401) {
      throw const SessionExpiredException();
    }
    throw Exception('Failed to create order: ${response.body}');
  }

  /// Cancel an existing order by its ID.
  ///
  /// Only orders with PENDING status can be cancelled.
  /// Throws [Exception] if cancellation fails.
  static Future<void> cancelOrder(int orderId) async {
    if (_isDemoMode) {
      throw const DemoModeException();
    }
    final response = await http.delete(
      Uri.parse('$baseUrl/orders/$orderId/cancel'),
      headers: _headers,
    );

    if (response.statusCode == 401) {
      throw const SessionExpiredException();
    }
    if (response.statusCode != 200) {
      throw Exception('Failed to cancel order');
    }
  }

  /// Create a Razorpay order for checkout.
  ///
  /// Returns `{id, amount, currency, key}` — pass `id` as `order_id` in the
  /// Razorpay checkout options so the payment can be signature-verified.
  static Future<Map<String, dynamic>> createPaymentOrder(int orderId) async {
    final response = await http.post(
      Uri.parse('$baseUrl/orders/$orderId/razorpay-order'),
      headers: _headers,
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    if (response.statusCode == 401) {
      throw const SessionExpiredException();
    }
    throw Exception('Failed to create payment order: ${response.body}');
  }

  /// Submit payment confirmation for an order.
  ///
  /// [paymentId], [razorpayOrderId] and [signature] all come from the
  /// Razorpay checkout success response; the backend verifies the signature.
  static Future<Map<String, dynamic>> payOrder(
      int orderId, String paymentId, String razorpayOrderId, String signature) async {
    final response = await http.post(
      Uri.parse('$baseUrl/orders/$orderId/pay'),
      headers: _headers,
      body: jsonEncode({
        'payment_id': paymentId,
        'razorpay_order_id': razorpayOrderId,
        'signature': signature,
      }),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    if (response.statusCode == 401) {
      throw const SessionExpiredException();
    }
    throw Exception('Payment failed: ${response.body}');
  }

  // ─── QUEUE ──────────────────────────────────────────────────

  /// Fetch the current queue status including active tokens and wait times.
  ///
  /// Returns a map with `total_in_queue`, `estimated_wait_minutes`,
  /// and `tokens_in_queue` list.
  static Future<Map<String, dynamic>> getQueueStatus() async {
    final response = await http.get(
      Uri.parse('$baseUrl/queue/status'),
      headers: _headers,
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    throw Exception('Failed to load queue status');
  }

  // ─── TOKENS ─────────────────────────────────────────────────

  /// Fetch the token associated with a specific order.
  ///
  /// Returns token details including token_number, status, and queue position.
  /// Throws [Exception] if no token is found for the order.
  static Future<Map<String, dynamic>> getTokenByOrder(int orderId) async {
    if (_isDemoMode) {
      final orders = _demoOrders();
      final order = orders.firstWhere(
        (o) => o['id'] == orderId,
        orElse: () => orders.first,
      );
      final isDone = order['status'] == 'COMPLETED';
      return {
        'id': orderId,
        'token_number': isDone ? 'TKN-DM8942' : 'TKN-DEMO42',
        'order_id': order['id'],
        'status': isDone ? 'SERVED' : 'ARRIVED',
        'estimated_wait_minutes': isDone ? 0 : 6,
        'position_in_queue': isDone ? 0 : 3,
        'order': order,
      };
    }
    final response = await http.get(
      Uri.parse('$baseUrl/tokens/order/$orderId'),
      headers: _headers,
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    throw Exception('Token not found');
  }

  /// Mark a token as arrived at the counter.
  ///
  /// Called when the student reaches the cafeteria to pick up their order.
  static Future<void> markArrived(int tokenId) async {
    await http.post(
      Uri.parse('$baseUrl/tokens/$tokenId/arrive'),
      headers: _headers,
    );
  }

  // ─── MY ORDERS ──────────────────────────────────────────────

  /// Fetch all orders placed by the authenticated student.
  ///
  /// Returns a list of order objects with items and status.
  /// Returns an empty list on failure (graceful degradation).
  static Future<List<dynamic>> getMyOrders() async {
    if (_isDemoMode) {
      return _demoOrders();
    }
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/orders/my'),
        headers: _headers,
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return [];
    } catch (e) {
      print("Failed to fetch my orders: $e");
      return [];
    }
  }

  /// Retrieve the student's display name from local storage.
  ///
  /// Returns "Student" as default if no name is stored.
  static Future<String> getStudentName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('student_name') ?? "Student";
  }

  // ─── ML CROWD FORECAST ─────────────────────────────────────

  /// Fetch ML-predicted crowd density per slot for a specific date.
  ///
  /// [date] must be in `YYYY-MM-DD` format.
  /// Returns a map of slot data with predicted crowd levels.
  /// Returns an empty map on failure (graceful degradation with 6s timeout).
  static Future<Map<String, dynamic>> getSlotCrowd(String date) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/analytics/slot-crowd?target_date=$date'),
        headers: _headers,
      ).timeout(const Duration(seconds: 6));
      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
    } catch (_) {}
    return {};
  }

  // ─── ADMIN: CONTACT QUERIES ─────────────────────────────────

  /// [Admin] Fetch all contact/support queries submitted by students.
  ///
  /// Returns a list sorted newest first. Each item has:
  /// id, name, email, phone, query_text, is_read, created_at.
  static Future<List<dynamic>> getAdminContactQueries() async {
    final response = await http.get(
      Uri.parse('$baseUrl/auth/admin/contact-queries'),
      headers: _headers,
    );
    if (response.statusCode == 200) return jsonDecode(response.body);
    throw Exception('Failed to load queries: ${response.body}');
  }

  /// [Admin] Mark a contact query as read by its [queryId].
  ///
  /// The query is NOT deleted — it stays visible but marked as read.
  static Future<void> markQueryAsRead(int queryId) async {
    final response = await http.patch(
      Uri.parse('$baseUrl/auth/admin/contact-queries/$queryId/read'),
      headers: _headers,
    );
    if (response.statusCode != 200) {
      throw Exception('Failed to mark as read: ${response.body}');
    }
  }
}
