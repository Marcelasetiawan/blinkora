import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:provider/provider.dart';

import '../controllers/home_controller.dart';
import '../../../data/models/product_model.dart';
import '../../../data/services/theme_service.dart';
import '../../../data/providers/auth_provider.dart';
import '../../auth/views/login_view.dart';

class HomeView extends GetView<HomeController> {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _buildAppBar(context),
      body: Column(
        children: [
          Obx(() => _buildOfflineBanner()),
          _buildSearchBar(context),
          _buildCategoryFilter(context),
          Expanded(child: _buildProductList(context)),
        ],
      ),
    );
  }

  // -------------------------------------------------------------
  // APP BAR
  // -------------------------------------------------------------
  AppBar _buildAppBar(BuildContext context) {
    return AppBar(
      title: const Text(
        'Produk Anak',
        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
      ),
      backgroundColor: Theme.of(context).brightness == Brightness.dark
          ? Colors.pink[700]
          : Colors.pink[100],
      elevation: 0,
      actions: [
        _buildThemeToggle(),
        Obx(
          () => controller.isOnline.value
              ? const SizedBox()
              : const Icon(Icons.wifi_off, color: Colors.orange),
        ),
        IconButton(
          icon: const Icon(Icons.logout, color: Colors.white),
          tooltip: 'Logout',
          onPressed: () async {
            final auth = Get.find<AuthProvider>();
            await auth.logout();
            Get.offAll(() => const LoginView());
          },
          color: Colors.red, 
        ),
      ],
    );
  }

  // -------------------------------------------------------------
  // THEME SWITCHER
  // -------------------------------------------------------------
  Widget _buildThemeToggle() {
    return Consumer<ThemeService>(
      builder: (_, theme, __) {
        return IconButton(
          icon: Icon(theme.isDarkMode ? Icons.light_mode : Icons.dark_mode),
          onPressed: theme.toggleTheme,
        );
      },
    );
  }

  // -------------------------------------------------------------
  // OFFLINE BANNER
  // -------------------------------------------------------------
  Widget _buildOfflineBanner() {
    if (!controller.isOfflineMode.value) return const SizedBox();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: Colors.orange[100],
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.wifi_off, size: 16, color: Colors.orange[800]),
          const SizedBox(width: 8),
          Text(
            'Mode Offline - Menampilkan data tersimpan',
            style: TextStyle(
              fontSize: 12,
              color: Colors.orange[800],
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------
  // SEARCH BAR
  // -------------------------------------------------------------
  Widget _buildSearchBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: TextField(
        onChanged: controller.setSearchQuery,
        decoration: InputDecoration(
          hintText: 'Cari produk...',
          prefixIcon: const Icon(Icons.search),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          filled: true,
          fillColor: Theme.of(context).colorScheme.surfaceVariant,
        ),
      ),
    );
  }

  // -------------------------------------------------------------
  // CATEGORY FILTER
  // -------------------------------------------------------------
  Widget _buildCategoryFilter(BuildContext context) {
    return SizedBox(
      height: 55,
      child: Obx(() {
        if (controller.categories.isEmpty && controller.isOfflineMode.value) {
          return Center(
            child: Text(
              'Tidak ada kategori tersimpan',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          );
        }

        return ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          separatorBuilder: (_, __) => const SizedBox(width: 6),
          itemCount: controller.categories.length,
          itemBuilder: (_, index) {
            final category = controller.categories[index];
            final isSelected = controller.selectedCategory.value == category;

            return FilterChip(
              label: Text(category),
              selected: isSelected,
              onSelected: (_) => controller.setCategory(category),
              backgroundColor: Theme.of(context).colorScheme.surfaceVariant,
              selectedColor: Theme.of(context).colorScheme.primary,
              labelStyle: TextStyle(
                color: isSelected
                    ? Theme.of(context).colorScheme.onPrimary
                    : Theme.of(context).colorScheme.onSurface,
              ),
            );
          },
        );
      }),
    );
  }

  // -------------------------------------------------------------
  // PRODUCTS LIST CONTAINER
  // -------------------------------------------------------------
  Widget _buildProductList(BuildContext context) {
    return Obx(() {
      if (controller.isLoading.value) {
        return const Center(child: CircularProgressIndicator());
      }

      // Error Handling Section
      if (controller.errorMessage.isNotEmpty) {
        return _buildErrorState(context);
      }

      // Empty Filtered Result
      if (controller.filteredProducts.isEmpty) {
        return _buildEmptyState(context);
      }

      return RefreshIndicator(
        onRefresh: controller.isOnline.value
            ? controller.refreshProducts
            : () async {},
        child: GridView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: controller.filteredProducts.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 0.7,
          ),
          itemBuilder: (_, index) =>
              _buildProductCard(context, controller.filteredProducts[index]),
        ),
      );
    });
  }

  // -------------------------------------------------------------
  // ERROR STATE
  // -------------------------------------------------------------
  Widget _buildErrorState(BuildContext context) {
    final offline = controller.isOfflineMode.value;
    final icon = offline ? Icons.wifi_off : Icons.error_outline;
    final color = offline ? Colors.orange : Theme.of(context).colorScheme.error;

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 64, color: color),
          const SizedBox(height: 12),
          Text(
            controller.errorMessage.value,
            textAlign: TextAlign.center,
            style: TextStyle(color: color),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: controller.fetchProducts,
            child: Text(offline ? 'Refresh' : 'Coba Lagi'),
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------
  // EMPTY FILTER RESULT
  // -------------------------------------------------------------
  Widget _buildEmptyState(BuildContext context) {
    final offline = controller.isOfflineMode.value;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.search_off,
          size: 64,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
        const SizedBox(height: 16),
        Text(
          offline
              ? 'Tidak ada produk tersimpan offline'
              : 'Tidak ada produk ditemukan',
          style: TextStyle(
            fontSize: 16,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  // -------------------------------------------------------------
  // PRODUCT CARD
  // -------------------------------------------------------------
  Widget _buildProductCard(BuildContext context, Product product) {
    final color = _parseColor(product.color);

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Get.snackbar(
          product.name,
          'Harga: Rp ${product.price}',
          backgroundColor: Theme.of(context).colorScheme.surface,
          colorText: Theme.of(context).colorScheme.onSurface,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image
            Container(
              height: 120,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.3),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(12),
                ),
              ),
              child: Center(
                child: Icon(Icons.shopping_bag, color: color, size: 50),
              ),
            ),

            // INFO
            Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    product.category,
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Rp ${product.price}',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // -------------------------------------------------------------
  // COLOR PARSER
  // -------------------------------------------------------------
  Color _parseColor(String hexColor) {
    try {
      final hex = hexColor.replaceFirst('#', '');
      return Color(int.parse('0xFF$hex'));
    } catch (e) {
      return Colors.grey;
    }
  }
}
