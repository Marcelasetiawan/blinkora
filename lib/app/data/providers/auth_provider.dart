import 'package:get/get.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/supabase_service.dart';

class AuthProvider extends GetxService {
  final SupabaseService _supabaseService = Get.find();

  // Get current user
  User? get currentUser => _supabaseService.currentUser;

  // Get auth state changes stream
  Stream<AuthState> get authStateChanges => _supabaseService.authStateChanges;

  // Login
  Future<AuthResponse> login(String email, String password) async {
    try {
      final response = await _supabaseService.client.auth.signInWithPassword(
        email: email,
        password: password,
      );
      debugPrint('Login successful');
      return response;
    } catch (e) {
      debugPrint('Login error: $e');
      rethrow;
    }
  }

  Future<String?> getUserRole(String userId) async {
    try {
      final response = await _supabaseService.client
          .from('profiles')
          .select('role')
          .eq('id', userId)
          .maybeSingle()
          .timeout(const Duration(seconds: 10));

      if (response == null || response["role"] == null) {
        debugPrint("⚠️ No profile or role found for user: $userId");
        return null;
      }

      final role = response["role"].toString();
      debugPrint('✅ Role found: $role for user: $userId');
      return role;
    } catch (e) {
      debugPrint('❌ Error getting user role: $e');
      return null;
    }
  }

  Future<AuthResponse> register(String email, String password) async {
    try {
      final response = await _supabaseService.client.auth.signUp(
        email: email,
        password: password,
        data: {
          'role': 'user', // dikirim ke trigger Supabase
        },
      );

      if (response.user != null) {
        await _createOrUpdateUserProfile(response.user!);
      }

      debugPrint('Registration successful');
      return response;
    } catch (e) {
      debugPrint('Registration error: $e');
      rethrow;
    }
  }

  Future<void> _createOrUpdateUserProfile(User user) async {
    try {
      // Gunakan UPSERT: insert jika belum ada, update jika sudah ada
      await _supabaseService.client
          .from('profiles')
          .upsert({
            'id': user.id,
            'email': user.email,
            'role': 'user',
            // created_at tidak perlu karena trigger sudah membuat
          })
          .timeout(const Duration(seconds: 10));

      debugPrint('✅ User profile upserted (insert/update) with role: user');
    } catch (e) {
      debugPrint('❌ Error upserting user profile: $e');
    }
  }

  // Logout
  Future<void> logout() async {
    try {
      await _supabaseService.client.auth.signOut();
      debugPrint('User logged out');
    } catch (e) {
      debugPrint('Logout error: $e');
      rethrow;
    }
  }

  // Check if user is authenticated
  bool get isAuthenticated => currentUser != null;

  // Method untuk check jika user memiliki session yang valid
  Future<bool> hasValidSession() async {
    try {
      final session = _supabaseService.client.auth.currentSession;
      if (session == null) return false;

      // Validasi session dengan mencoba akses data user
      final user = currentUser;
      if (user == null) return false;

      // Coba ambil role untuk memvalidasi session masih valid
      final role = await getUserRole(user.id);
      return role != null; // Session valid jika role berhasil diambil
    } catch (e) {
      debugPrint('Session validation error: $e');
      return false;
    }
  }
}
