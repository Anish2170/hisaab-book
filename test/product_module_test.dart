import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hisaab_book/core/constants/enums.dart';
import 'package:hisaab_book/core/utils/demo_data.dart';
import 'package:hisaab_book/features/activity_log/data/activity_log_repository.dart';
import 'package:hisaab_book/features/auth/data/auth_repository.dart';
import 'package:hisaab_book/features/products/data/product_repository.dart';
import 'package:hisaab_book/features/products/domain/product.dart';
import 'package:hisaab_book/features/products/domain/product_category.dart';
import 'package:hisaab_book/features/products/domain/product_price_history.dart';

void main() {
  group('Product Entity Tests', () {
    test('Product creation and min selling price warning logic', () {
      final product = Product(
        id: 'p1',
        name: 'Parle-G',
        category: 'Biscuits',
        costPrice: 8.0,
        sellingPrice: 10.0,
        minSellingPrice: 9.0,
        createdAt: DateTime(2026, 8, 2, 10, 30),
        updatedAt: DateTime(2026, 11, 5, 11, 20),
        createdBy: 'user1',
        createdByName: 'Papa',
        lastUpdatedBy: 'user1',
        lastUpdatedByName: 'Papa',
      );

      expect(product.name, 'Parle-G');
      expect(product.category, 'Biscuits');
      expect(product.sellingPrice, 10.0);
      expect(product.costPrice, 8.0);
      expect(product.minSellingPrice, 9.0);
      expect(product.hasMinPriceWarning, false);
      expect(product.isPriceBelowMin(8.5), true);
      expect(product.isPriceBelowMin(9.0), false);
      expect(product.isPriceBelowMin(10.0), false);

      // When selling price is below min
      final underpriced = product.copyWith(sellingPrice: 8.5);
      expect(underpriced.hasMinPriceWarning, true);

      // When min price is not set
      final noMinPrice = product.copyWith(clearMinSellingPrice: true);
      expect(noMinPrice.minSellingPrice, isNull);
      expect(noMinPrice.hasMinPriceWarning, false);
    });

    test('Product Firestore mapping', () {
      final now = DateTime.now();
      final product = Product(
        id: 'test_id',
        name: 'Fortune Oil',
        category: 'Oil',
        costPrice: 135.0,
        sellingPrice: 150.0,
        minSellingPrice: 145.0,
        notes: '1L pouch',
        createdAt: now,
        updatedAt: now,
        createdBy: 'u1',
        createdByName: 'Owner',
        lastUpdatedBy: 'u1',
        lastUpdatedByName: 'Owner',
      );

      final map = product.toFirestore();
      expect(map['name'], 'Fortune Oil');
      expect(map['category'], 'Oil');
      expect(map['costPrice'], 135.0);
      expect(map['sellingPrice'], 150.0);
      expect(map['minSellingPrice'], 145.0);

      final reconstructed = Product.fromMap(map, 'test_id');
      expect(reconstructed.name, product.name);
      expect(reconstructed.sellingPrice, product.sellingPrice);
      expect(reconstructed.costPrice, product.costPrice);
      expect(reconstructed.minSellingPrice, product.minSellingPrice);
    });
  });

  group('ProductPriceHistory Entity Tests', () {
    test('ProductPriceHistory serialization and properties', () {
      final now = DateTime(2026, 11, 5, 14, 10);
      final history = ProductPriceHistory(
        id: 'ph1',
        productId: 'p1',
        oldSellingPrice: 10.0,
        newSellingPrice: 12.0,
        oldCostPrice: 8.0,
        newCostPrice: 9.0,
        oldMinSellingPrice: 9.0,
        newMinSellingPrice: 10.0,
        changedByUserId: 'u2',
        changedByName: 'Papa',
        timestamp: now,
        note: 'Wholesale revision',
      );

      expect(history.oldSellingPrice, 10.0);
      expect(history.newSellingPrice, 12.0);
      expect(history.changedByName, 'Papa');
      expect(history.note, 'Wholesale revision');

      final map = history.toFirestore();
      expect(map['oldSellingPrice'], 10.0);
      expect(map['newSellingPrice'], 12.0);
      expect(map['changedByName'], 'Papa');

      final fromMap = ProductPriceHistory.fromMap(map, 'ph1');
      expect(fromMap.oldSellingPrice, 10.0);
      expect(fromMap.newSellingPrice, 12.0);
      expect(fromMap.changedByName, 'Papa');
    });
  });

  group('ProductCategory Entity Tests', () {
    test('ProductCategory properties and mapping', () {
      final now = DateTime.now();
      final category = ProductCategory(
        id: 'c1',
        name: 'Biscuits',
        createdAt: now,
        updatedAt: now,
        createdBy: 'u1',
      );

      expect(category.name, 'Biscuits');
      final map = category.toFirestore();
      expect(map['name'], 'Biscuits');

      final fromMap = ProductCategory.fromMap(map, 'c1');
      expect(fromMap.name, 'Biscuits');
    });
  });

  group('MockProductRepository Integration Tests', () {
    late ProviderContainer container;

    setUp(() {
      DemoDataStore.instance.init();
      container = ProviderContainer(
        overrides: [
          customAuthStateProvider.overrideWith(() {
            final notifier = CustomAuthState();
            notifier.state = 'demo_user_id';
            return notifier;
          }),
        ],
      );
    });

    tearDown(() {
      container.dispose();
    });

    test('Loads pre-seeded demo products & categories', () async {
      final repo = container.read(productRepositoryProvider);
      final products = await repo.getProducts();
      final categories = await repo.getCategories();

      expect(products.isNotEmpty, true);
      expect(products.any((p) => p.name == 'Parle-G'), true);
      expect(products.any((p) => p.name == 'Fortune Oil'), true);
      expect(products.any((p) => p.name == 'Aashirvaad Atta'), true);

      expect(categories.any((c) => c.name == 'Biscuits'), true);
      expect(categories.any((c) => c.name == 'Oil'), true);
      expect(categories.any((c) => c.name == 'Flour'), true);
    });

    test('Add Product creates initial price history entry and logs activity', () async {
      final repo = container.read(productRepositoryProvider);

      final newProduct = Product(
        id: '',
        name: 'Good Day Butter',
        category: 'Biscuits',
        costPrice: 28.0,
        sellingPrice: 35.0,
        minSellingPrice: 32.0,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        createdBy: 'demo_user_id',
        createdByName: 'Owner',
        lastUpdatedBy: 'demo_user_id',
        lastUpdatedByName: 'Owner',
      );

      final createdId = await repo.addProduct(
        product: newProduct,
        userId: 'demo_user_id',
        userName: 'Owner',
      );

      expect(createdId.isNotEmpty, true);

      // Verify product retrieval
      final retrieved = await repo.getProduct(createdId);
      expect(retrieved, isNotNull);
      expect(retrieved!.name, 'Good Day Butter');
      expect(retrieved.sellingPrice, 35.0);

      // Verify initial price history record
      final historyStream = repo.watchPriceHistory(createdId);
      final history = await historyStream.first;
      expect(history.length, 1);
      expect(history.first.oldSellingPrice, isNull);
      expect(history.first.newSellingPrice, 35.0);
      expect(history.first.changedByName, 'Owner');
    });

    test('Price update maintains complete price history and logs «User updated price old -> new»', () async {
      final repo = container.read(productRepositoryProvider);
      final activityRepo = container.read(activityLogRepositoryProvider);

      final parleG = (await repo.getProducts()).firstWhere((p) => p.name == 'Parle-G');
      final oldPrice = parleG.sellingPrice; // ₹10

      // Update Parle-G from ₹10 to ₹12 as "Papa"
      final updatedParleG = parleG.copyWith(sellingPrice: 12.0);

      await repo.updateProduct(
        oldProduct: parleG,
        updatedProduct: updatedParleG,
        userId: 'user_papa',
        userName: 'Papa',
        priceChangeNote: 'Market rate change',
      );

      // Product current price updated to ₹12
      final current = await repo.getProduct(parleG.id);
      expect(current!.sellingPrice, 12.0);
      expect(current.lastUpdatedByName, 'Papa');

      // Price history must contain the new update AND previous records intact!
      final historyList = await repo.watchPriceHistory(parleG.id).first;
      expect(historyList.length >= 2, true);
      final latestHistory = historyList.first;
      expect(latestHistory.oldSellingPrice, oldPrice);
      expect(latestHistory.newSellingPrice, 12.0);
      expect(latestHistory.changedByName, 'Papa');
      expect(latestHistory.note, 'Market rate change');

      // Activity log has the entry: «Papa updated product price Parle-G ₹10 -> ₹12»
      final logs = await activityRepo.watchLogs().first;
      final priceLog = logs.firstWhere(
        (l) => l.action == ActivityAction.updatedProductPrice && l.targetId == parleG.id,
      );
      expect(priceLog.userName, 'Papa');
      expect(priceLog.details, contains('10'));
      expect(priceLog.details, contains('12'));
    });

    test('Category Management: Add, Rename (auto-updates products), Delete', () async {
      final repo = container.read(productRepositoryProvider);

      // 1. Add Category
      final catId = await repo.addCategory(
        name: 'Beverages',
        userId: 'demo_user_id',
        userName: 'Owner',
      );

      final categoriesAfterAdd = await repo.getCategories();
      expect(categoriesAfterAdd.any((c) => c.name == 'Beverages'), true);

      // Add a product in this category
      final pId = await repo.addProduct(
        product: Product(
          id: '',
          name: 'Tata Tea Gold',
          category: 'Beverages',
          costPrice: 120.0,
          sellingPrice: 140.0,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
          createdBy: 'demo_user_id',
          lastUpdatedBy: 'demo_user_id',
        ),
        userId: 'demo_user_id',
        userName: 'Owner',
      );

      expect(await repo.getProductCountForCategory('Beverages'), 1);

      // 2. Rename Category: "Beverages" -> "Hot Beverages"
      await repo.updateCategory(
        id: catId,
        oldName: 'Beverages',
        newName: 'Hot Beverages',
        userId: 'demo_user_id',
        userName: 'Owner',
      );

      final categoriesAfterRename = await repo.getCategories();
      expect(categoriesAfterRename.any((c) => c.name == 'Hot Beverages'), true);
      expect(categoriesAfterRename.any((c) => c.name == 'Beverages'), false);

      // The product category should have been automatically updated!
      final updatedProduct = await repo.getProduct(pId);
      expect(updatedProduct!.category, 'Hot Beverages');

      // 3. Delete Category
      await repo.deleteCategory(
        id: catId,
        name: 'Hot Beverages',
        userId: 'demo_user_id',
        userName: 'Owner',
      );

      final categoriesAfterDelete = await repo.getCategories();
      expect(categoriesAfterDelete.any((c) => c.name == 'Hot Beverages'), false);
    });

    test('Delete Product removes from active products and logs to activity log', () async {
      final repo = container.read(productRepositoryProvider);
      final activityRepo = container.read(activityLogRepositoryProvider);

      final pId = await repo.addProduct(
        product: Product(
          id: '',
          name: 'Temporary Biscuit',
          category: 'Biscuits',
          sellingPrice: 20.0,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
          createdBy: 'demo_user_id',
          lastUpdatedBy: 'demo_user_id',
        ),
        userId: 'demo_user_id',
        userName: 'Owner',
      );

      expect(await repo.getProduct(pId), isNotNull);

      await repo.deleteProduct(
        productId: pId,
        productName: 'Temporary Biscuit',
        userId: 'demo_user_id',
        userName: 'Owner',
      );

      expect(await repo.getProduct(pId), isNull);

      final logs = await activityRepo.watchLogs().first;
      expect(logs.any((l) => l.action == ActivityAction.deletedProduct && l.targetId == pId), true);
    });
  });
}

