import 'package:get/get.dart';
import 'package:flutter/material.dart';
import '../../../data/providers/auth_provider.dart';
import '../../../core/app_strings.dart';
import '../../../routes/app_pages.dart';

class AuthController extends GetxController {
  final AuthProvider _authProvider = Get.find();

  final isLoading = false.obs;
  final userRole = Rx<String?>(null); // ← UBAH MENJADI NULLABLE
  final isRoleLoaded = false.obs;

  @override
  void onInit() {
    super.onInit();
    _checkAuthState();
  }

  Future<void> _checkAuthState() async {
    isRoleLoaded.value = false;
    userRole.value = null; // ← RESET KE NULL AWAL
    
    // Tunggu sebentar untuk memastikan auth state ter-load
    await Future.delayed(const Duration(milliseconds: 300));
    
    final user = _authProvider.currentUser;
    
    if (user == null) {
      debugPrint('🔐 No user session found');
      isRoleLoaded.value = true;
      return;
    }

    try {
      debugPrint('🔐 Restoring role for user: ${user.id}');
      final role = await _authProvider.getUserRole(user.id);
      
      if (role == null) {
        debugPrint('⚠️ No role found - user might need to complete profile');
        userRole.value = null;
      } else {
        userRole.value = role;
        debugPrint('✅ User role restored: $role');
      }
      
      isRoleLoaded.value = true;
    } catch (e) {
      debugPrint('❌ Error restoring role: $e');
      userRole.value = null; // ← SET NULL JIKA ERROR
      isRoleLoaded.value = true;
    }
  }

  // Login
  Future<void> login(String email, String password) async {
    isLoading.value = true;
    try {
      // 1. Login
      final response = await _authProvider.login(email.trim(), password);

      // 2. Ambil ID user dari session
      final userId = response.user?.id;
      if (userId == null) {
        throw Exception("User ID not found after login");
      }

      // 3. Ambil role dari Supabase
      final role = await _authProvider.getUserRole(userId);
      
      // 4. Validasi role
      if (role == null) {
        throw Exception("User profile not found. Please contact administrator.");
      }

      // 5. Simpan role
      userRole.value = role;

      Get.snackbar(
        'Success!',
        AppStrings.loginSuccess,
        backgroundColor: Colors.green,
        colorText: Colors.white,
      );

      // 6. Redirect berdasarkan role
      if (role == 'admin') {
        Get.offAllNamed(Routes.ADMIN_DASHBOARD);
      } else {
        Get.offAllNamed(Routes.HOME);
      }
    } catch (e) {
      // RESET STATE JIKA LOGIN GAGAL
      userRole.value = null;
      
      Get.snackbar(
        'Error!',
        '${AppStrings.loginFailed}: ${e.toString()}',
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    } finally {
      isLoading.value = false;
    }
  }

  // Register
  Future<void> register(String email, String password) async {
    isLoading.value = true;
    try {
      await _authProvider.register(email.trim(), password);
      
      Get.snackbar(
        'Success!',
        AppStrings.registerSuccess,
        backgroundColor: Colors.green,
        colorText: Colors.white,
      );

      Get.closeAllSnackbars();
      
      // Redirect ke login setelah registrasi
      Get.offAllNamed(Routes.LOGIN);
    } catch (e) {
      Get.snackbar(
        'Error!',
        '${AppStrings.registerFailed} : ${e.toString()}',
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    } finally {
      isLoading.value = false;
    }
  }

  // Logout
  Future<void> logout() async {
    final confirm = await Get.dialog<bool>(
      AlertDialog(
        title: const Text(AppStrings.logout),
        content: const Text(AppStrings.logoutConfirm),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text(AppStrings.cancel),
          ),
          TextButton(
            onPressed: () => Get.back(result: true),
            child: const Text(AppStrings.logout),
          ),
        ],
      ),
    );

    if (confirm == true) {
      isLoading.value = true;
      try {
        await _authProvider.logout();
        
        // ← RESET STATE KE NULL SETELAH LOGOUT
        userRole.value = null;
        isRoleLoaded.value = true;
        
        Get.offAllNamed(Routes.LOGIN);
        
        // Tampilkan snackbar logout success
        Get.snackbar(
          'Success!',
          'Logged out successfully',
          backgroundColor: Colors.green,
          colorText: Colors.white,
        );
      } catch (e) {
        Get.snackbar(
          'Error!',
          'Logout failed: ${e.toString()}',
          backgroundColor: Colors.red,
          colorText: Colors.white,
        );
      } finally {
        isLoading.value = false;
      }
    }
  }

  // Helper methods untuk cek role
  bool get isAdmin => userRole.value == 'admin';
  bool get isUser => userRole.value == 'user';
  bool get hasRole => userRole.value != null;
  bool get isAuthenticated => _authProvider.currentUser != null && userRole.value != null;

  void goToRegister() {
    Get.toNamed(Routes.REGISTER);
  }

  void goToLogin() {
    Get.back();
  }

  String? validateEmail(String? value) {
    if (value == null || value.isEmpty) {
      return AppStrings.pleaseEnterEmail;
    }
    if (!value.contains('@')) {
      return AppStrings.pleaseEnterValidEmail;
    }
    return null;
  }

  String? validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return AppStrings.pleaseEnterPassword;
    }
    if (value.length < 6) {
      return AppStrings.passwordMinLength;
    }
    return null;
  }

  String? validateConfirmPassword(String? value, String password) {
    if (value == null || value.isEmpty) {
      return AppStrings.pleaseConfirmPassword;
    }
    if (value != password) {
      return AppStrings.passwordsDoNotMatch;
    }
    return null;
  }

  // Method untuk refresh auth state (jika diperlukan)
  Future<void> refreshAuthState() async {
    await _checkAuthState();
  }
}