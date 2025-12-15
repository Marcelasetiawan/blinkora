import 'package:get/get.dart';
import 'dart:async'; // untuk Timer
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../../../data/models/product_model.dart';
import '../../../data/services/product_data_service.dart';
import '../../../routes/app_pages.dart';
import '../../location/views/location_view.dart';
import '../../location/bindings/location_binding.dart';
import '../../../data/services/local_storage_service.dart'; 
import '../../../data/models/cart_item_model.dart';
import '../../../data/services/notification_handler.dart';

class HomeController extends GetxController {
  final ProductDataService _productDataService = Get.find();
  final Connectivity _connectivity = Connectivity();
  final LocalStorageService _localStorageService = Get.find();
  final NotificationHandler _notificationHandler = Get.find();
  
  // State variables
  final isLoading = false.obs;
  final products = <Product>[].obs;
  final filteredProducts = <Product>[].obs;
  final categories = <String>[].obs;
  final selectedCategory = ''.obs;
  final searchQuery = ''.obs;
  final errorMessage = ''.obs;
  final isOnline = true.obs;
  final isOfflineMode = false.obs;
  
  final cartItems = <int, CartItem>{}.obs;
  // Cart variables
  final cartItemCount = 0.obs;
  final cartTotalPrice = 0.0.obs;

  Timer? _reminderTimer;
  @override
  void onInit() {
    _initConnectivity();
    fetchProducts();
    _loadCartData();
    _startReminderCheck(); // Load cart data saat inisialisasi
    super.onInit();
  }

   @override
  void onClose() {
    _reminderTimer?.cancel(); // Tambah ini
    super.onClose();
  }

  // Load cart data
  void _loadCartData() {
    final items = _localStorageService.getCartItems();

    cartItems.clear();
    for (final item in items) {
      cartItems[item.product.id] = item;
    }

    cartItemCount.value = items.fold(0, (sum, i) => sum + i.quantity);
    cartTotalPrice.value = items.fold(
      0.0,
      (sum, i) => sum + (i.product.price * i.quantity),
    );
  }

  // Add product to cart
 void addToCart(Product product) {
  _localStorageService.addToCart(product);
  _loadCartData();
  _scheduleReminder();
}

void removeFromCart(int productId) {
  _localStorageService.removeFromCart(productId);
  _loadCartData();

  if (cartItemCount.value == 0) {
      _notificationHandler.cancelCartReminder();
  }
}

void updateQuantity(int productId, int qty) {
  _localStorageService.updateQuantity(productId, qty);
  _loadCartData();
  if (qty > 0) {
    _scheduleReminder();
  }
}

  // Check if product is in cart
  bool isProductInCart(int productId) {
    return _localStorageService.isProductInCart(productId);
  }

  // Get quantity of product in cart
  int getProductQuantity(int productId) {
    return _localStorageService.getProductQuantity(productId);
  }

  // Show checkout dialog
 void showCheckoutDialog() {
  final items = _localStorageService.getCartItems();

  Get.dialog(
    Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: 400,
          maxHeight: 600,
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              const Icon(
                Icons.shopping_cart_checkout,
                size: 64,
                color: Colors.orange,
              ),
              const SizedBox(height: 16),

              const Text(
                "Fitur checkout belum tersedia.\nKami sedang mengembangkannya!",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16),
              ),

              const SizedBox(height: 16),

              // LIST ITEM → WAJIB Flexible
              if (items.isNotEmpty)
                Flexible(
                  child: ListView.builder(
                    itemCount: items.length,
                    itemBuilder: (_, index) {
                      final item = items[index];
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Colors.pink[100],
                          child: Text('${item.quantity}'),
                        ),
                        title: Text(
                          item.product.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text('Rp ${item.product.price}'),
                        trailing: Text(
                          'Rp ${(item.product.price * item.quantity).toStringAsFixed(0)}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      );
                    },
                  ),
                ),

              const SizedBox(height: 16),

              // SUMMARY
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "Total (${cartItemCount.value} item):",
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      "Rp ${cartTotalPrice.value.toStringAsFixed(0)}",
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.green,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // BUTTON
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: Get.back,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.pink[100],
                    foregroundColor: Colors.black,
                  ),
                  child: const Text("Tutup"),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
    barrierDismissible: true,
  );
}

  void clearCart() {
    _localStorageService.clearCart();
    _loadCartData();
    _notificationHandler.cancelCartReminder();
  }


  // Rest of your existing methods remain the same...
  void goToLocation() {
    try {
      Get.toNamed(Routes.LOCATION);
    } catch (e) {
      print('Navigation error: $e');
      Get.to(() => LocationView(), binding: LocationBinding());
    }
  }

  void _initConnectivity() async {
    final connectivityResult = await _connectivity.checkConnectivity();
    isOnline.value = connectivityResult != ConnectivityResult.none;

    _connectivity.onConnectivityChanged.listen((result) {
      isOnline.value = result != ConnectivityResult.none;
      if (isOnline.value && isOfflineMode.value) {
        fetchProducts();
        isOfflineMode.value = false;
      }
    });
  }

  Future<void> fetchProducts() async {
    try {
      isLoading.value = true;
      errorMessage.value = '';
      isOfflineMode.value = false;

      if (isOnline.value) {
        final fetchedProducts = await _productDataService.getProducts();
        final fetchedCategories = await _productDataService.getCategories();

        products.value = fetchedProducts;
        categories.value = fetchedCategories;
        filteredProducts.value = fetchedProducts;
      } else {
        _useCachedData();
      }
    } catch (e) {
      errorMessage.value = 'Gagal memuat produk: $e';

      if (_productDataService.hasCachedData()) {
        _useCachedData();
        errorMessage.value = 'Menggunakan data offline';
      }
    } finally {
      isLoading.value = false;
    }
  }

  void _useCachedData() {
    final cachedProducts = _productDataService.getCachedProducts();
    final cachedCategories = _productDataService.getCachedCategories();

    products.value = cachedProducts;
    categories.value = cachedCategories;
    filteredProducts.value = cachedProducts;
    isOfflineMode.value = true;
  }

  void setSearchQuery(String query) {
    searchQuery.value = query;
    _filterProducts();
  }

  void setCategory(String category) {
    selectedCategory.value = category;
    _filterProducts();
  }

  void _filterProducts() {
    if (searchQuery.isEmpty && selectedCategory.isEmpty) {
      filteredProducts.value = products;
      return;
    }

    List<Product> result = products;

    if (selectedCategory.isNotEmpty) {
      result = result
          .where((p) => p.category == selectedCategory.value)
          .toList();
    }

    if (searchQuery.isNotEmpty) {
      result = result
          .where(
            (p) =>
                p.name.toLowerCase().contains(
                  searchQuery.value.toLowerCase(),
                ) ||
                p.category.toLowerCase().contains(
                  searchQuery.value.toLowerCase(),
                ) ||
                p.description.toLowerCase().contains(
                  searchQuery.value.toLowerCase(),
                ),
          )
          .toList();
    }

    filteredProducts.value = result;
  }

  Future<void> refreshProducts() async {
    await fetchProducts();
  }

  void clearFilters() {
    selectedCategory.value = '';
    searchQuery.value = '';
    _filterProducts();
  }

  Product? getProductById(int id) {
    return products.firstWhereOrNull((p) => p.id == id);
  }

  void switchToOfflineMode() {
    if (_productDataService.hasCachedData()) {
      _useCachedData();
    }
  }

void _startReminderCheck() {
  print('DEBUG: Start reminder check timer');
  
  // Pastikan timer sebelumnya dibatalkan
  _reminderTimer?.cancel();
  
  _checkCartForReminder();
  
  _reminderTimer = Timer.periodic(Duration(seconds: 5), (timer) {
    print('DEBUG: Timer triggered, checking cart...');
    _checkCartForReminder();
  });
}
  
Future<void> _checkCartForReminder() async {
  if (cartItemCount.value == 0) {
    print('DEBUG: Keranjang kosong, skip reminder');
    return;
  }
  
  final prefs = await SharedPreferences.getInstance();
  final lastUpdateStr = prefs.getString('cart_last_update');
  
  print('DEBUG: lastUpdateStr = $lastUpdateStr');
  print('DEBUG: cartItemCount = ${cartItemCount.value}');
  
  if (lastUpdateStr != null) {
    final lastUpdate = DateTime.parse(lastUpdateStr);
    final difference = DateTime.now().difference(lastUpdate);
    
    print('DEBUG: difference = ${difference.inMinutes} menit');
    
    // Cek setelah 2 menit untuk testing (nanti bisa diubah ke 10)
    if (difference.inSeconds >= 5) { // Untuk testing, pakai 2 menit
      print('DEBUG: Kirim notifikasi...');
      await _notificationHandler.showCartReminderNotification(
        itemCount: cartItemCount.value,
      );
      
      await _notificationHandler.scheduleCartReminder(
        itemCount: cartItemCount.value,
        delay: Duration(seconds: 10), // Untuk testing
      );
    }
  } else {
    print('DEBUG: Belum ada timestamp, simpan sekarang');
    await prefs.setString('cart_last_update', DateTime.now().toIso8601String());
  }
}

Future<void> _scheduleReminder() async {
  if (cartItemCount.value == 0) {
    print('DEBUG: Batalkan semua reminder');
    _notificationHandler.cancelCartReminder();
    return;
  }
  
  print('DEBUG: Schedule reminder untuk ${cartItemCount.value} barang');
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString('cart_last_update', DateTime.now().toIso8601String());
  
  await _notificationHandler.scheduleCartReminder(
    itemCount: cartItemCount.value,
    delay: Duration(seconds: 10), // Untuk testing
  );
}

}