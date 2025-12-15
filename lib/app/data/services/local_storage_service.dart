import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:path_provider/path_provider.dart';

import '../models/notification_log_model.dart';
import '../models/cart_item_model.dart';
import '../models/product_model.dart';

class LocalStorageService extends GetxService {
  static const String notificationBoxName = 'notification_log_box';
  static const String cartBoxName = 'cart_box';

  late final Box<NotificationLogModel> _notificationBox;
  late final Box<CartItem> _cartBox;

  Box<NotificationLogModel> get notificationBox => _notificationBox;
  Box<CartItem> get cartBox => _cartBox;

  Future<LocalStorageService> init() async {
    if (kIsWeb) {
      await Hive.initFlutter();
    } else {
      final appDir = await getApplicationDocumentsDirectory();
      await Hive.initFlutter(appDir.path);
    }

    // Register adapters
    if (!Hive.isAdapterRegistered(NotificationLogModelAdapter().typeId)) {
      Hive.registerAdapter(NotificationLogModelAdapter());
    }
    
    if (!Hive.isAdapterRegistered(CartItemAdapter().typeId)) {
      Hive.registerAdapter(CartItemAdapter());
    }
    
    if (!Hive.isAdapterRegistered(ProductAdapter().typeId)) {
      Hive.registerAdapter(ProductAdapter());
    }

    _notificationBox = await Hive.openBox<NotificationLogModel>(notificationBoxName);
    _cartBox = await Hive.openBox<CartItem>(cartBoxName);

    return this;
  }
  
  // Cart methods
  List<CartItem> getCartItems() {
    return _cartBox.values.toList();
  }
  
  void addToCart(Product product) {
    final existingIndex = _findCartItemIndex(product.id);
    
    if (existingIndex != -1) {
      final existingItem = _cartBox.getAt(existingIndex)!;
      existingItem.quantity++;
      _cartBox.putAt(existingIndex, existingItem);
    } else {
      _cartBox.add(CartItem(product: product));
    }
  }
  
  void removeFromCart(int productId) {
    final index = _findCartItemIndex(productId);
    if (index != -1) {
      _cartBox.deleteAt(index);
    }
  }
  
  bool isProductInCart(int productId) {
    return _findCartItemIndex(productId) != -1;
  }
  
  int getProductQuantity(int productId) {
    final index = _findCartItemIndex(productId);
    if (index != -1) {
      return _cartBox.getAt(index)!.quantity;
    }
    return 0;
  }
  
  void updateQuantity(int productId, int newQuantity) {
    final index = _findCartItemIndex(productId);
    if (index != -1) {
      if (newQuantity <= 0) {
        removeFromCart(productId);
      } else {
        final item = _cartBox.getAt(index)!;
        item.quantity = newQuantity;
        _cartBox.putAt(index, item);
      }
    }
  }
  
  void clearCart() {
    _cartBox.clear();
  }
  
  double getCartTotalPrice() {
    return _cartBox.values.fold(0.0, 
      (sum, item) => sum + (item.product.price * item.quantity)
    );
  }
  
  int getCartItemCount() {
    return _cartBox.length;
  }
  
  int _findCartItemIndex(int productId) {
    for (int i = 0; i < _cartBox.length; i++) {
      if (_cartBox.getAt(i)?.product.id == productId) {
        return i;
      }
    }
    return -1;
  }
  
  // Cleanup
  Future<void> close() async {
    await _notificationBox.close();
    await _cartBox.close();
  }
}