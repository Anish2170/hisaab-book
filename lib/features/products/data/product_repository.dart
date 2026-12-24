import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/constants/enums.dart';
import '../../../core/utils/demo_data.dart';
import '../../activity_log/data/activity_log_repository.dart';
import '../../auth/data/auth_repository.dart';
import '../domain/product.dart';
import '../domain/product_category.dart';
import '../domain/product_price_history.dart';

/// Provider for ProductRepository
final productRepositoryProvider = Provider<ProductRepository>((ref) {
  final authUserId = ref.watch(customAuthStateProvider);
  if (authUserId == 'demo_user_id') {
    return MockProductRepository(firestore: null, ref: ref);
  }
  return ProductRepository(
    firestore: FirebaseFirestore.instance,
    ref: ref,
  );
});

/// Stream of all active products
final productsStreamProvider = StreamProvider<List<Product>>((ref) {
  return ref.watch(productRepositoryProvider).watchProducts();
});

/// Stream of a single product
final productStreamProvider =
    StreamProvider.family<Product?, String>((ref, productId) {
  return ref.watch(productRepositoryProvider).watchProduct(productId);
});

/// Stream of price history for a single product
final productPriceHistoryStreamProvider =
    StreamProvider.family<List<ProductPriceHistory>, String>((ref, productId) {
  return ref.watch(productRepositoryProvider).watchPriceHistory(productId);
});

/// Stream of all categories
final productCategoriesStreamProvider =
    StreamProvider<List<ProductCategory>>((ref) {
  return ref.watch(productRepositoryProvider).watchCategories();
});

class ProductRepository {
  final FirebaseFirestore? firestore;
  final Ref ref;

  ProductRepository({
    required this.firestore,
    required this.ref,
  });

  /// Lazily resolved Firestore instance; only touched by real (Firebase)
  /// code paths so demo/offline mode never requires Firebase.
  FirebaseFirestore get db => firestore ?? FirebaseFirestore.instance;

  CollectionReference get _productsRef =>
      db.collection(AppConstants.productsCollection);

  CollectionReference get _categoriesRef =>
      db.collection(AppConstants.categoriesCollection);

  CollectionReference _priceHistoryRef(String productId) => _productsRef
      .doc(productId)
      .collection(AppConstants.priceHistorySubcollection);

  // â”€â”€â”€ Products â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  /// Real-time stream of non-deleted products.
  /// No Firestore-side where/orderBy — combination of equality + orderBy
  /// on a different field needs a composite index. Data is small, so
  /// filtering + sorting client-side keeps this index-free.
  Stream<List<Product>> watchProducts() {
    return _productsRef.snapshots().map((snapshot) {
      final products = snapshot.docs
          .map((doc) => Product.fromFirestore(doc))
          .where((p) => !p.isDeleted)
          .toList();
      products.sort((a, b) =>
          a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      return products;
    });
  }

  /// Real-time stream of a single product
  Stream<Product?> watchProduct(String productId) {
    return _productsRef.doc(productId).snapshots().map((doc) {
      if (!doc.exists) return null;
      final product = Product.fromFirestore(doc);
      return product.isDeleted ? null : product;
    });
  }

  /// One-time fetch of all active products (client-side filter + sort,
  /// see watchProducts comment on why no composite index is used).
  Future<List<Product>> getProducts() async {
    final snapshot = await _productsRef.get();
    final products = snapshot.docs
        .map((doc) => Product.fromFirestore(doc))
        .where((p) => !p.isDeleted)
        .toList();
    products.sort(
        (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return products;
  }

  /// One-time fetch of a product
  Future<Product?> getProduct(String productId) async {
    final doc = await _productsRef.doc(productId).get();
    if (!doc.exists) return null;
    final product = Product.fromFirestore(doc);
    return product.isDeleted ? null : product;
  }

  /// Add a new product
  Future<String> addProduct({
    required Product product,
    required String userId,
    required String userName,
  }) async {
    final batch = db.batch();
    final newProductRef = _productsRef.doc();

    final toSave = product.copyWith(
      id: newProductRef.id,
      createdBy: userId,
      createdByName: userName,
      lastUpdatedBy: userId,
      lastUpdatedByName: userName,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    batch.set(newProductRef, toSave.toFirestore());

    // Record initial price history entry
    final historyRef = _priceHistoryRef(newProductRef.id).doc();
    final initialHistory = ProductPriceHistory(
      id: historyRef.id,
      productId: newProductRef.id,
      oldSellingPrice: null,
      newSellingPrice: toSave.sellingPrice,
      oldCostPrice: null,
      newCostPrice: toSave.costPrice,
      oldMinSellingPrice: null,
      newMinSellingPrice: toSave.minSellingPrice,
      changedByUserId: userId,
      changedByName: userName,
      timestamp: DateTime.now(),
      note: 'Initial price',
    );
    batch.set(historyRef, initialHistory.toFirestore());

    await batch.commit();

    // Log to Activity Log
    await ref.read(activityLogRepositoryProvider).log(
          userId: userId,
          userName: userName,
          action: ActivityAction.addedProduct,
          targetType: 'product',
          targetId: newProductRef.id,
          targetName: toSave.name,
          details: 'Selling Price: â‚¹${_formatPrice(toSave.sellingPrice)}, Category: ${toSave.category}',
          amount: toSave.sellingPrice,
        );

    return newProductRef.id;
  }

  /// Update an existing product
  Future<void> updateProduct({
    required Product oldProduct,
    required Product updatedProduct,
    required String userId,
    required String userName,
    String? priceChangeNote,
  }) async {
    final batch = db.batch();
    final now = DateTime.now();

    final productRef = _productsRef.doc(updatedProduct.id);

    final isPriceChanged = oldProduct.sellingPrice != updatedProduct.sellingPrice ||
        oldProduct.costPrice != updatedProduct.costPrice ||
        oldProduct.minSellingPrice != updatedProduct.minSellingPrice;

    final updated = updatedProduct.copyWith(
      lastUpdatedBy: userId,
      lastUpdatedByName: userName,
      updatedAt: now,
    );

    batch.update(productRef, updated.toFirestore());

    if (isPriceChanged) {
      final historyRef = _priceHistoryRef(updatedProduct.id).doc();
      final historyEntry = ProductPriceHistory(
        id: historyRef.id,
        productId: updatedProduct.id,
        oldSellingPrice: oldProduct.sellingPrice,
        newSellingPrice: updatedProduct.sellingPrice,
        oldCostPrice: oldProduct.costPrice,
        newCostPrice: updatedProduct.costPrice,
        oldMinSellingPrice: oldProduct.minSellingPrice,
        newMinSellingPrice: updatedProduct.minSellingPrice,
        changedByUserId: userId,
        changedByName: userName,
        timestamp: now,
        note: priceChangeNote,
      );
      batch.set(historyRef, historyEntry.toFirestore());
    }

    await batch.commit();

    // Log to Activity Log
    if (isPriceChanged) {
      await ref.read(activityLogRepositoryProvider).log(
            userId: userId,
            userName: userName,
            action: ActivityAction.updatedProductPrice,
            targetType: 'product',
            targetId: updated.id,
            targetName: updated.name,
            details: 'â‚¹${_formatPrice(oldProduct.sellingPrice)} â†’ â‚¹${_formatPrice(updated.sellingPrice)}',
            amount: updated.sellingPrice,
          );
    } else {
      await ref.read(activityLogRepositoryProvider).log(
            userId: userId,
            userName: userName,
            action: ActivityAction.editedProduct,
            targetType: 'product',
            targetId: updated.id,
            targetName: updated.name,
            details: 'Updated details for ${updated.name}',
          );
    }
  }

  /// Delete a product (moves to recycle bin)
  Future<void> deleteProduct({
    required String productId,
    required String productName,
    required String userId,
    required String userName,
  }) async {
    final doc = await _productsRef.doc(productId).get();
    if (!doc.exists) return;

    final now = DateTime.now();

    // Save to recycle bin
    await db.collection(AppConstants.deletedRecordsCollection).add({
      'originalCollection': AppConstants.productsCollection,
      'originalId': productId,
      'data': doc.data(),
      'deletedBy': userName,
      'deletedAt': Timestamp.fromDate(now),
      'expiresAt': Timestamp.fromDate(
        now.add(const Duration(days: AppConstants.recycleBinDays)),
      ),
    });

    // Mark as deleted or delete document
    await _productsRef.doc(productId).update({
      'isDeleted': true,
      'updatedAt': Timestamp.fromDate(now),
      'lastUpdatedBy': userId,
      'lastUpdatedByName': userName,
    });

    // Log to Activity Log
    await ref.read(activityLogRepositoryProvider).log(
          userId: userId,
          userName: userName,
          action: ActivityAction.deletedProduct,
          targetType: 'product',
          targetId: productId,
          targetName: productName,
          details: 'Deleted product $productName',
        );
  }

  // â”€â”€â”€ Price History â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  /// Real-time stream of price history for a product
  Stream<List<ProductPriceHistory>> watchPriceHistory(String productId) {
    return _priceHistoryRef(productId)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => ProductPriceHistory.fromFirestore(doc))
            .toList());
  }

  // â”€â”€â”€ Categories â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  /// Real-time stream of categories
  Stream<List<ProductCategory>> watchCategories() {
    return _categoriesRef
        .orderBy('name')
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => ProductCategory.fromFirestore(doc))
            .toList());
  }

  /// One-time fetch of categories
  Future<List<ProductCategory>> getCategories() async {
    final snapshot = await _categoriesRef.orderBy('name').get();
    return snapshot.docs
        .map((doc) => ProductCategory.fromFirestore(doc))
        .toList();
  }

  /// Add a category
  Future<String> addCategory({
    required String name,
    required String userId,
    required String userName,
  }) async {
    final trimmed = name.trim();
    final doc = await _categoriesRef.add({
      'name': trimmed,
      'createdAt': Timestamp.now(),
      'updatedAt': Timestamp.now(),
      'createdBy': userId,
    });

    await ref.read(activityLogRepositoryProvider).log(
          userId: userId,
          userName: userName,
          action: ActivityAction.addedCategory,
          targetType: 'category',
          targetId: doc.id,
          targetName: trimmed,
          details: 'Created category $trimmed',
        );

    return doc.id;
  }

  /// Rename a category and update all associated products
  Future<void> updateCategory({
    required String id,
    required String oldName,
    required String newName,
    required String userId,
    required String userName,
  }) async {
    final trimmed = newName.trim();
    final batch = db.batch();

    batch.update(_categoriesRef.doc(id), {
      'name': trimmed,
      'updatedAt': Timestamp.now(),
    });

    // Update products that use oldName
    final matchingProducts = await _productsRef
        .where('category', isEqualTo: oldName)
        .where('isDeleted', isEqualTo: false)
        .get();

    for (final doc in matchingProducts.docs) {
      batch.update(doc.reference, {
        'category': trimmed,
        'updatedAt': Timestamp.now(),
      });
    }

    await batch.commit();

    await ref.read(activityLogRepositoryProvider).log(
          userId: userId,
          userName: userName,
          action: ActivityAction.editedCategory,
          targetType: 'category',
          targetId: id,
          targetName: trimmed,
          details: '$oldName â†’ $trimmed',
        );
  }

  /// Delete a category
  Future<void> deleteCategory({
    required String id,
    required String name,
    required String userId,
    required String userName,
  }) async {
    await _categoriesRef.doc(id).delete();

    await ref.read(activityLogRepositoryProvider).log(
          userId: userId,
          userName: userName,
          action: ActivityAction.deletedCategory,
          targetType: 'category',
          targetId: id,
          targetName: name,
          details: 'Deleted category $name',
        );
  }

  /// Check how many products are currently using a category
  Future<int> getProductCountForCategory(String categoryName) async {
    final snapshot = await _productsRef
        .where('category', isEqualTo: categoryName)
        .where('isDeleted', isEqualTo: false)
        .get();
    return snapshot.docs.length;
  }

  String _formatPrice(double price) {
    if (price == price.truncateToDouble()) {
      return price.toInt().toString();
    }
    return price.toStringAsFixed(2);
  }
}

// â”€â”€â”€ Mock Product Repository for Demo Mode â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

class MockProductRepository extends ProductRepository {
  final DemoDataStore _store = DemoDataStore.instance;

  MockProductRepository({
    required super.firestore,
    required super.ref,
  });

  @override
  Stream<List<Product>> watchProducts() {
    Timer.run(() => _store.notifyProducts());
    return _store.productsController.stream;
  }

  @override
  Stream<Product?> watchProduct(String productId) {
    final controller = _store.productControllers.putIfAbsent(
      productId,
      () => StreamController<Product?>.broadcast(),
    );
    Timer.run(() {
      try {
        final p = _store.products.firstWhere(
          (item) => item.id == productId && !item.isDeleted,
        );
        controller.add(p);
      } catch (_) {
        controller.add(null);
      }
    });
    return controller.stream;
  }

  @override
  Future<List<Product>> getProducts() async {
    return _store.products.where((p) => !p.isDeleted).toList();
  }

  @override
  Future<Product?> getProduct(String productId) async {
    try {
      return _store.products.firstWhere(
        (p) => p.id == productId && !p.isDeleted,
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Future<String> addProduct({
    required Product product,
    required String userId,
    required String userName,
  }) async {
    final now = DateTime.now();
    final newId = 'prod_${now.millisecondsSinceEpoch}';

    final createdProduct = product.copyWith(
      id: newId,
      createdBy: userId,
      createdByName: userName,
      lastUpdatedBy: userId,
      lastUpdatedByName: userName,
      createdAt: now,
      updatedAt: now,
    );

    _store.products.insert(0, createdProduct);

    final initialHistory = ProductPriceHistory(
      id: 'ph_${now.millisecondsSinceEpoch}',
      productId: newId,
      oldSellingPrice: null,
      newSellingPrice: createdProduct.sellingPrice,
      oldCostPrice: null,
      newCostPrice: createdProduct.costPrice,
      oldMinSellingPrice: null,
      newMinSellingPrice: createdProduct.minSellingPrice,
      changedByUserId: userId,
      changedByName: userName,
      timestamp: now,
      note: 'Initial price',
    );

    _store.priceHistories[newId] = [initialHistory];
    _store.notifyProducts();
    _store.notifyPriceHistory(newId);

    await ref.read(activityLogRepositoryProvider).log(
          userId: userId,
          userName: userName,
          action: ActivityAction.addedProduct,
          targetType: 'product',
          targetId: newId,
          targetName: createdProduct.name,
          details: 'Selling Price: â‚¹${_formatPrice(createdProduct.sellingPrice)}, Category: ${createdProduct.category}',
          amount: createdProduct.sellingPrice,
        );

    return newId;
  }

  @override
  Future<void> updateProduct({
    required Product oldProduct,
    required Product updatedProduct,
    required String userId,
    required String userName,
    String? priceChangeNote,
  }) async {
    final now = DateTime.now();
    final idx = _store.products.indexWhere((p) => p.id == updatedProduct.id);
    if (idx == -1) return;

    final isPriceChanged = oldProduct.sellingPrice != updatedProduct.sellingPrice ||
        oldProduct.costPrice != updatedProduct.costPrice ||
        oldProduct.minSellingPrice != updatedProduct.minSellingPrice;

    final saved = updatedProduct.copyWith(
      lastUpdatedBy: userId,
      lastUpdatedByName: userName,
      updatedAt: now,
    );

    _store.products[idx] = saved;

    if (isPriceChanged) {
      final historyList = _store.priceHistories[saved.id] ?? [];
      final newHistory = ProductPriceHistory(
        id: 'ph_${now.millisecondsSinceEpoch}',
        productId: saved.id,
        oldSellingPrice: oldProduct.sellingPrice,
        newSellingPrice: saved.sellingPrice,
        oldCostPrice: oldProduct.costPrice,
        newCostPrice: saved.costPrice,
        oldMinSellingPrice: oldProduct.minSellingPrice,
        newMinSellingPrice: saved.minSellingPrice,
        changedByUserId: userId,
        changedByName: userName,
        timestamp: now,
        note: priceChangeNote,
      );
      historyList.insert(0, newHistory);
      _store.priceHistories[saved.id] = historyList;
      _store.notifyPriceHistory(saved.id);
    }

    _store.notifyProducts();

    if (isPriceChanged) {
      await ref.read(activityLogRepositoryProvider).log(
            userId: userId,
            userName: userName,
            action: ActivityAction.updatedProductPrice,
            targetType: 'product',
            targetId: saved.id,
            targetName: saved.name,
            details: 'â‚¹${_formatPrice(oldProduct.sellingPrice)} â†’ â‚¹${_formatPrice(saved.sellingPrice)}',
            amount: saved.sellingPrice,
          );
    } else {
      await ref.read(activityLogRepositoryProvider).log(
            userId: userId,
            userName: userName,
            action: ActivityAction.editedProduct,
            targetType: 'product',
            targetId: saved.id,
            targetName: saved.name,
            details: 'Updated details for ${saved.name}',
          );
    }
  }

  @override
  Future<void> deleteProduct({
    required String productId,
    required String productName,
    required String userId,
    required String userName,
  }) async {
    final idx = _store.products.indexWhere((p) => p.id == productId);
    if (idx != -1) {
      _store.products.removeAt(idx);
      _store.notifyProducts();
    }

    await ref.read(activityLogRepositoryProvider).log(
          userId: userId,
          userName: userName,
          action: ActivityAction.deletedProduct,
          targetType: 'product',
          targetId: productId,
          targetName: productName,
          details: 'Deleted product $productName',
        );
  }

  @override
  Stream<List<ProductPriceHistory>> watchPriceHistory(String productId) {
    final controller = _store.priceHistoryControllers.putIfAbsent(
      productId,
      () => StreamController<List<ProductPriceHistory>>.broadcast(),
    );
    Timer.run(() => _store.notifyPriceHistory(productId));
    return controller.stream;
  }

  @override
  Stream<List<ProductCategory>> watchCategories() {
    Timer.run(() => _store.notifyCategories());
    return _store.categoriesController.stream;
  }

  @override
  Future<List<ProductCategory>> getCategories() async {
    return _store.categories;
  }

  @override
  Future<String> addCategory({
    required String name,
    required String userId,
    required String userName,
  }) async {
    final now = DateTime.now();
    final newId = 'cat_${now.millisecondsSinceEpoch}';
    final trimmed = name.trim();
    final cat = ProductCategory(
      id: newId,
      name: trimmed,
      createdAt: now,
      updatedAt: now,
      createdBy: userId,
    );
    _store.categories.add(cat);
    _store.notifyCategories();

    await ref.read(activityLogRepositoryProvider).log(
          userId: userId,
          userName: userName,
          action: ActivityAction.addedCategory,
          targetType: 'category',
          targetId: newId,
          targetName: trimmed,
          details: 'Created category $trimmed',
        );

    return newId;
  }

  @override
  Future<void> updateCategory({
    required String id,
    required String oldName,
    required String newName,
    required String userId,
    required String userName,
  }) async {
    final trimmed = newName.trim();
    final idx = _store.categories.indexWhere((c) => c.id == id);
    if (idx != -1) {
      _store.categories[idx] = _store.categories[idx].copyWith(
        name: trimmed,
        updatedAt: DateTime.now(),
      );
      _store.notifyCategories();
    }

    // Update products
    for (int i = 0; i < _store.products.length; i++) {
      if (_store.products[i].category == oldName) {
        _store.products[i] = _store.products[i].copyWith(
          category: trimmed,
          updatedAt: DateTime.now(),
        );
      }
    }
    _store.notifyProducts();

    await ref.read(activityLogRepositoryProvider).log(
          userId: userId,
          userName: userName,
          action: ActivityAction.editedCategory,
          targetType: 'category',
          targetId: id,
          targetName: trimmed,
          details: '$oldName â†’ $trimmed',
        );
  }

  @override
  Future<void> deleteCategory({
    required String id,
    required String name,
    required String userId,
    required String userName,
  }) async {
    _store.categories.removeWhere((c) => c.id == id);
    _store.notifyCategories();

    await ref.read(activityLogRepositoryProvider).log(
          userId: userId,
          userName: userName,
          action: ActivityAction.deletedCategory,
          targetType: 'category',
          targetId: id,
          targetName: name,
          details: 'Deleted category $name',
        );
  }

  @override
  Future<int> getProductCountForCategory(String categoryName) async {
    return _store.products
        .where((p) => p.category == categoryName && !p.isDeleted)
        .length;
  }
}
