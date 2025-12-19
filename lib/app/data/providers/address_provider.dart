import 'package:get/get.dart';
import '../services/supabase_service.dart';
import '../../data/models/address_model.dart';

class AddressProvider extends GetxController {
  final SupabaseService _supabase = Get.find<SupabaseService>();

  // ================= STATE =================
  var address = Rxn<Address>(); // alamat terpilih
  var addresses = <Address>[].obs; // semua alamat user
  var isLoading = false.obs;

  // ================= FETCH SELECTED ADDRESS =================
  Future<void> fetchAddress() async {
    final user = _supabase.currentUser;
    if (user == null) return;

    try {
      isLoading.value = true;
      final data = await _supabase
          .from('addresses')
          .select()
          .eq('user_id', user.id)
          .maybeSingle();

      if (data != null) {
        address.value = Address.fromJson(data);
      } else {
        address.value = null;
      }
    } catch (e) {
      print('Failed to fetch address: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<Address?> getAddressById(int addressId) async {
    try {
      final data = await _supabase
          .from('addresses')
          .select()
          .eq('id', addressId)
          .maybeSingle();

      if (data != null) {
        return Address.fromJson(data);
      }
      return null;
    } catch (e) {
      print('Failed to fetch address by ID: $e');
      return null;
    }
  }

  Future<void> saveAddress(Address newAddress) async {
    final user = _supabase.currentUser;
    if (user == null) return;

    try {
      isLoading.value = true;

      await _supabase.from('addresses').upsert({
        'user_id': user.id,
        ...newAddress.toJsonForUpsert(),
      });

      await fetchAddress(); // refresh after save
    } catch (e) {
      print('Failed to save address: $e');
    } finally {
      isLoading.value = false;
    }
  }

  // ================= FETCH ALL ADDRESSES =================
  Future<void> getAllAddresses() async {
    final user = _supabase.currentUser;
    if (user == null) return;

    try {
      isLoading.value = true;
      final data = await _supabase
          .from('addresses')
          .select()
          .eq('user_id', user.id);

      addresses.value = data
          .map<Address>((json) => Address.fromJson(json))
          .toList();
    } catch (e) {
      print('Failed to fetch addresses: $e');
    } finally {
      isLoading.value = false;
    }
  }

  // ================= SELECT ADDRESS =================
  void selectAddress(Address selected) {
    address.value = selected;
  }

  // ================= ADD / UPDATE ADDRESS =================
  Future<void> addOrUpdateAddress(Address newAddress) async {
    final user = _supabase.currentUser;
    if (user == null) return;

    try {
      isLoading.value = true;
      await _supabase.from('addresses').upsert({
        'user_id': user.id,
        ...newAddress.toJsonForUpsert(),
      });

      await getAllAddresses(); // refresh list
      selectAddress(newAddress); // set selected
    } catch (e) {
      print('Failed to add/update address: $e');
    } finally {
      isLoading.value = false;
    }
  }

  // ================= DELETE ADDRESS =================
  Future<void> deleteAddress(Address delAddress) async {
    final user = _supabase.currentUser;
    if (user == null) return;

    try {
      isLoading.value = true;
      await _supabase
          .from('addresses')
          .delete()
          .eq('id', delAddress.id)
          .eq('user_id', user.id);

      await getAllAddresses();

      // jika alamat yang dihapus adalah alamat terpilih
      if (address.value?.id == delAddress.id) {
        address.value = addresses.isNotEmpty ? addresses.first : null;
      }
    } catch (e) {
      print('Failed to delete address: $e');
    } finally {
      isLoading.value = false;
    }
  }
}
