import 'package:get/get.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../../data/providers/address_provider.dart';
import '../../../data/models/address_model.dart';

class AddressLocationController extends GetxController {
  final AddressProvider addressProvider = Get.find<AddressProvider>();

  // STATE
  final RxBool isLoading = false.obs;
  final RxString errorMessage = ''.obs;

  // MAP
  final MapController mapController = MapController();
  final Rx<LatLng?> selectedLocation = Rx<LatLng?>(null);
  final Rx<LatLng> mapCenter = const LatLng(-6.2088, 106.8456).obs;
  final RxDouble zoom = 16.0.obs;

  // =============================
  @override
  void onInit() {
    super.onInit();
    _getCurrentLocation();
  }

  // =============================
  // LOCATION
  // =============================
  Future<void> _getCurrentLocation() async {
    try {
      isLoading.value = true;

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever) {
        errorMessage.value = 'Permission lokasi ditolak';
        print(errorMessage.value);
        return;
      }

      final position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.medium);
      final latLng = LatLng(position.latitude, position.longitude);

      mapCenter.value = latLng;
      selectedLocation.value = latLng;
      mapController.move(latLng, zoom.value);
    } catch (e) {
      errorMessage.value = e.toString();
      print(errorMessage.value);
    } finally {
      isLoading.value = false;
    }
  }

  // =============================
  // MAP INTERACTION
  // =============================
  void onMapTap(LatLng point) {
    selectedLocation.value = point;
  }

  // =============================
  // SAVE ADDRESS
  // =============================
  Future<void> saveAddress(Address address) async {
    if (selectedLocation.value == null) return;
    isLoading.value = true;

    try {
      await addressProvider.saveAddress(address);
    } catch (e) {
      errorMessage.value = e.toString();
    } finally {
      isLoading.value = false;
    }
  }

  double? get latitude => selectedLocation.value?.latitude;
  double? get longitude => selectedLocation.value?.longitude;
}
