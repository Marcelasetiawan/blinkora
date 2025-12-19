import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart'
    as permission_handler;

/// LocationService (Simple & Checkout-Oriented)
/// Digunakan untuk mengambil latitude & longitude alamat user
class LocationService {
  static final LocationService _instance = LocationService._internal();
  factory LocationService() => _instance;
  LocationService._internal();

  /// Request permission lokasi
  Future<bool> requestPermission() async {
    final permission = permission_handler.Permission.locationWhenInUse;

    final status = await permission.status;

    if (status == permission_handler.PermissionStatus.granted ||
        status == permission_handler.PermissionStatus.limited) {
      return true;
    }

    if (status ==
        permission_handler.PermissionStatus.permanentlyDenied) {
      return false;
    }

    final result = await permission.request();
    return result == permission_handler.PermissionStatus.granted ||
        result == permission_handler.PermissionStatus.limited;
  }

  /// Ambil lokasi saat ini (LOW accuracy → network based)
  /// Cocok untuk alamat checkout
  Future<Position> getCurrentPosition() async {
    final hasPermission = await requestPermission();

    if (!hasPermission) {
      throw Exception('Location permission denied');
    }

    final serviceEnabled =
        await Geolocator.isLocationServiceEnabled();

    if (!serviceEnabled) {
      throw Exception('Location service disabled');
    }

    return await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.low, // network based
        timeLimit: Duration(seconds: 10),
      ),
    );
  }

  /// Buka app settings (jika permission permanently denied)
  Future<void> openAppSettings() async {
    await permission_handler.openAppSettings();
  }
}
