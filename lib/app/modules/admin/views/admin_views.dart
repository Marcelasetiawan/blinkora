import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/admin_controller.dart';
import '../../../data/models/product_model.dart';
import '../../../data/providers/auth_provider.dart';
import '../../auth/views/login_view.dart';

class AdminProductView extends GetView<AdminProductController> {
  const AdminProductView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Products'),
        backgroundColor: Colors.pink[100],
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              controller.fetchProducts();
            },
          ),
          IconButton(
            icon: const Icon(
              Icons.logout,
              color: Color.fromARGB(255, 201, 19, 170),
            ),
            tooltip: 'Logout',
            onPressed: () {
              Get.defaultDialog(
                title: "Konfirmasi Logout",
                middleText: "Apakah Anda yakin ingin keluar?",
                textConfirm: "Ya",
                textCancel: "Tidak",
                confirmTextColor: Colors.white,
                onConfirm: () async {
                  final auth = Get.find<AuthProvider>();
                  await auth.logout();
                  Get.offAll(() => const LoginView());
                },
                onCancel: () {}, // optional
              );
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // Header with total
            Obx(() => _buildHeader(context)),
            const SizedBox(height: 12),

            // Products List
            Expanded(child: _buildProductList()),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openProductForm(context, isEditing: false),
        backgroundColor: Colors.pink[400],
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final total = controller.products.length;
    return Row(
      children: [
        Expanded(
          child: Text(
            'Total Products: $total',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ),
        // quick search icon placeholder (optional)
        IconButton(
          onPressed: () {
            // future: open search / filter
          },
          icon: const Icon(Icons.search),
        ),
      ],
    );
  }

  Widget _buildProductList() {
    return Obx(() {
      if (controller.isLoading.value) {
        return const Center(child: CircularProgressIndicator());
      }

      if (controller.products.isEmpty) {
        return const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.inventory_2, size: 64, color: Colors.grey),
              SizedBox(height: 16),
              Text(
                'No products found',
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
            ],
          ),
        );
      }

      return ListView.separated(
        itemCount: controller.products.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final product = controller.products[index];
          return _buildProductItem(product);
        },
      );
    });
  }

  Widget _buildProductItem(Product product) {
    
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        leading: Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: _parseColor(product.color).withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(Icons.shopping_bag, color: _parseColor(product.color)),
        ),
        title: Text(
          product.name,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(product.category),
            const SizedBox(height: 4),
            Text('Rp ${product.price}'),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.edit, color: Colors.blue),
              onPressed: () {
                controller.editProduct(product);
                _openProductForm(Get.context!, isEditing: true);
              },
            ),
            IconButton(
              icon: const Icon(Icons.delete, color: Colors.red),
              onPressed: () =>
                  controller.deleteProduct(product.id, product.name),
            ),
          ],
        ),
      ),
    );
  }

  // Opens bottom sheet for add OR edit
  void _openProductForm(BuildContext context, {required bool isEditing}) {
    // If adding new product -> clear controllers & selectedProduct
    if (!isEditing) {
      controller.selectedProduct.value = null;
      controller.nameController.clear();
      controller.categoryController.clear();
      controller.priceController.clear();
      controller.colorController.clear();
      controller.descriptionController.clear();
      controller.imagePathController.clear();
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
      ),
      builder: (_) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildSheetHeader(isEditing),
                  const SizedBox(height: 12),
                  _buildFormFields(),
                  const SizedBox(height: 16),
                  _buildSheetButtons(isEditing),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSheetHeader(bool isEditing) {
    return Row(
      children: [
        Expanded(
          child: Text(
            isEditing ? 'Edit Product' : 'Add New Product',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ),
        IconButton(onPressed: () => Get.back(), icon: const Icon(Icons.close)),
      ],
    );
  }

  Widget _buildFormFields() {
    return Column(
      children: [
        TextFormField(
          controller: controller.nameController,
          decoration: const InputDecoration(
            labelText: 'Product Name',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: controller.categoryController,
          decoration: const InputDecoration(
            labelText: 'Category',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: controller.priceController,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Price',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: controller.colorController,
          decoration: const InputDecoration(
            labelText: 'Color (Hex)',
            hintText: '#FF6B8B',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: controller.descriptionController,
          maxLines: 2,
          decoration: const InputDecoration(
            labelText: 'Description',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: controller.imagePathController,
          decoration: const InputDecoration(
            labelText: 'Image Path',
            hintText: 'assets/products/image.jpg',
            border: OutlineInputBorder(),
          ),
        ),
      ],
    );
  }

  Widget _buildSheetButtons(bool isEditing) {
    return Obx(() {
      final loading = controller.isLoading.value;
      return Row(
        children: [
          Expanded(
            child: ElevatedButton(
              onPressed: loading
                  ? null
                  : () {
                      if (isEditing) {
                        final prod = controller.selectedProduct.value;
                        if (prod == null) {
                          Get.snackbar(
                            'Error',
                            'No product selected to update',
                            backgroundColor: Colors.red,
                            colorText: Colors.white,
                          );
                          return;
                        }
                        controller.updateProduct(prod);
                      } else {
                        controller.createProduct();
                      }
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.pink[400],
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: loading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      isEditing ? 'Update Product' : 'Add Product',
                      style: const TextStyle(color: Colors.white),
                    ),
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton(
            onPressed: () {
              // clear selection and close
              controller.selectedProduct.value = null;
              controller.nameController.clear();
              controller.categoryController.clear();
              controller.priceController.clear();
              controller.colorController.clear();
              controller.descriptionController.clear();
              controller.imagePathController.clear();
              Get.back();
            },
            child: const Text('Cancel'),
          ),
        ],
      );
    });
  }

  Color _parseColor(String hexColor) {
    try {
      var hex = hexColor.trim();
      if (hex.startsWith('#')) hex = hex.replaceFirst('#', '');
      if (hex.length == 6) hex = 'FF$hex';
      return Color(int.parse('0x$hex'));
    } catch (e) {
      return Colors.grey;
    }
  }
}
