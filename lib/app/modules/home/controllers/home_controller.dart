import 'package:get/get.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../../../data/models/product_model.dart';
import '../../../data/services/product_data_service.dart';
import '../../../routes/app_pages.dart';
import '../../location/views/location_view.dart';
import '../../location/bindings/location_binding.dart';

class HomeController extends GetxController {
  final ProductDataService _productDataService = Get.find();
  final Connectivity _connectivity = Connectivity();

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

  @override
  void onInit() {
    _initConnectivity();
    fetchProducts();
    super.onInit();
  }

  void goToLocation() {
    try {
      // Make sure this matches exactly with your Routes.LOCATION
      Get.toNamed(Routes.LOCATION);
    } catch (e) {
      print('Navigation error: $e');
      // Fallback to direct navigation
      Get.to(() => LocationView(), binding: LocationBinding());
    }
  }

  // Initialize connectivity listener
  void _initConnectivity() async {
    // Check initial connectivity status
    final connectivityResult = await _connectivity.checkConnectivity();
    isOnline.value = connectivityResult != ConnectivityResult.none;

    // Listen to connectivity changes
    _connectivity.onConnectivityChanged.listen((result) {
      isOnline.value = result != ConnectivityResult.none;
      if (isOnline.value && isOfflineMode.value) {
        // Jika kembali online dan sedang di offline mode, refresh data
        fetchProducts();
        isOfflineMode.value = false;
      }
    });
  }

  // Fetch products from service
  Future<void> fetchProducts() async {
    try {
      isLoading.value = true;
      errorMessage.value = '';
      isOfflineMode.value = false;

      if (isOnline.value) {
        // Online mode - fetch from API
        final fetchedProducts = await _productDataService.getProducts();
        final fetchedCategories = await _productDataService.getCategories();

        products.value = fetchedProducts;
        categories.value = fetchedCategories;
        filteredProducts.value = fetchedProducts;
      } else {
        // Offline mode - use cached data
        _useCachedData();
      }
    } catch (e) {
      errorMessage.value = 'Gagal memuat produk: $e';

      // Fallback to cached data if available
      if (_productDataService.hasCachedData()) {
        _useCachedData();
        errorMessage.value = 'Menggunakan data offline';
      }
    } finally {
      isLoading.value = false;
    }
  }

  // Use cached data for offline mode
  void _useCachedData() {
    final cachedProducts = _productDataService.getCachedProducts();
    final cachedCategories = _productDataService.getCachedCategories();

    products.value = cachedProducts;
    categories.value = cachedCategories;
    filteredProducts.value = cachedProducts;
    isOfflineMode.value = true;
  }

  // Set search query
  void setSearchQuery(String query) {
    searchQuery.value = query;
    _filterProducts();
  }

  // Set category filter
  void setCategory(String category) {
    selectedCategory.value = category;
    _filterProducts();
  }

  // Filter products based on search query and category
  void _filterProducts() {
    if (searchQuery.isEmpty && selectedCategory.isEmpty) {
      filteredProducts.value = products;
      return;
    }

    List<Product> result = products;

    // Filter by category
    if (selectedCategory.isNotEmpty) {
      result = result
          .where((p) => p.category == selectedCategory.value)
          .toList();
    }

    // Filter by search query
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

  // Refresh products
  Future<void> refreshProducts() async {
    await fetchProducts();
  }

  // Clear all filters
  void clearFilters() {
    selectedCategory.value = '';
    searchQuery.value = '';
    _filterProducts();
  }

  // Get product by ID
  Product? getProductById(String id) {
    return products.firstWhereOrNull((p) => p.id == id);
  }

  // Switch to offline mode manually
  void switchToOfflineMode() {
    if (_productDataService.hasCachedData()) {
      _useCachedData();
    }
  }
}
