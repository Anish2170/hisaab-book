import 'dart:async';
import '../../features/customers/domain/customer.dart';
import '../../features/customers/domain/customer_transaction.dart';
import '../../features/suppliers/domain/supplier.dart';
import '../../features/expenses/domain/expense.dart';
import '../../features/daily_report/domain/daily_report.dart';
import '../../features/products/domain/product.dart';
import '../../features/products/domain/product_category.dart';
import '../../features/products/domain/product_price_history.dart';
import '../../features/activity_log/domain/activity_log.dart';
import '../constants/enums.dart';

class DemoDataStore {
  static final DemoDataStore instance = DemoDataStore._();
  DemoDataStore._() {
    init();
  }

  final customers = <Customer>[];
  final customerTransactions = <String, List<CustomerTransaction>>{};
  
  final suppliers = <Supplier>[];
  final supplierTransactions = <String, List<SupplierTransaction>>{};
  
  final expenses = <Expense>[];
  final dailyReports = <String, DailyReport>{};

  final categories = <ProductCategory>[];
  final products = <Product>[];
  final priceHistories = <String, List<ProductPriceHistory>>{};
  final activityLogs = <ActivityLog>[];

  final customersController = StreamController<List<Customer>>.broadcast();
  final suppliersController = StreamController<List<Supplier>>.broadcast();
  final expensesController = StreamController<List<Expense>>.broadcast();
  final categoriesController = StreamController<List<ProductCategory>>.broadcast();
  final productsController = StreamController<List<Product>>.broadcast();
  final activityLogsController = StreamController<List<ActivityLog>>.broadcast();
  
  final customerControllers = <String, StreamController<Customer?>>{};
  final customerTxnControllers = <String, StreamController<List<CustomerTransaction>>>{};
  
  final supplierControllers = <String, StreamController<Supplier?>>{};
  final supplierTxnControllers = <String, StreamController<List<SupplierTransaction>>>{};

  final productControllers = <String, StreamController<Product?>>{};
  final priceHistoryControllers = <String, StreamController<List<ProductPriceHistory>>>{};

  final reportControllers = <String, StreamController<DailyReport?>>{};

  void init() {
    if (customers.isNotEmpty) return;

    // Ramesh Kumar
    customers.add(Customer(
      id: 'c1',
      name: 'Ramesh Kumar',
      mobile: '9876543210',
      totalCredit: 5000,
      totalPaid: 3500,
      outstandingBalance: 1500,
      creditLimit: 10000,
      riskStatus: RiskStatus.safe,
      createdBy: 'demo_user_id',
      createdAt: DateTime.now().subtract(const Duration(days: 10)),
      updatedAt: DateTime.now(),
    ));

    customerTransactions['c1'] = [
      CustomerTransaction(
        id: 't2',
        type: TransactionType.payment,
        amount: 3500,
        date: DateTime.now().subtract(const Duration(days: 2)),
        paymentMethod: PaymentMethod.cash,
        notes: 'Partial payment',
        createdBy: 'demo_user_id',
        createdAt: DateTime.now(),
      ),
      CustomerTransaction(
        id: 't1',
        type: TransactionType.credit,
        amount: 5000,
        date: DateTime.now().subtract(const Duration(days: 5)),
        itemName: 'Grocery items',
        createdBy: 'demo_user_id',
        createdAt: DateTime.now(),
      ),
    ];

    // Suresh Singh
    customers.add(Customer(
      id: 'c2',
      name: 'Suresh Singh',
      mobile: '9123456789',
      totalCredit: 8000,
      totalPaid: 2000,
      outstandingBalance: 6000,
      creditLimit: 5000,
      riskStatus: RiskStatus.high,
      createdBy: 'demo_user_id',
      createdAt: DateTime.now().subtract(const Duration(days: 20)),
      updatedAt: DateTime.now(),
    ));

    customerTransactions['c2'] = [
      CustomerTransaction(
        id: 't3',
        type: TransactionType.credit,
        amount: 8000,
        date: DateTime.now().subtract(const Duration(days: 15)),
        itemName: 'Kirana store items',
        createdBy: 'demo_user_id',
        createdAt: DateTime.now(),
      ),
      CustomerTransaction(
        id: 't4',
        type: TransactionType.payment,
        amount: 2000,
        date: DateTime.now().subtract(const Duration(days: 12)),
        paymentMethod: PaymentMethod.upi,
        createdBy: 'demo_user_id',
        createdAt: DateTime.now(),
      ),
    ];

    // Supplier: Wholesale Store
    suppliers.add(Supplier(
      id: 's1',
      name: 'Ramu Wholesale Kirana',
      contactNumber: '9999888877',
      totalPayable: 15000,
      totalPaid: 10000,
      outstandingAmount: 5000,
      createdBy: 'demo_user_id',
      createdAt: DateTime.now().subtract(const Duration(days: 30)),
      updatedAt: DateTime.now(),
    ));

    supplierTransactions['s1'] = [
      SupplierTransaction(
        id: 'st2',
        type: SupplierTransactionType.payment,
        amount: 10000,
        date: DateTime.now().subtract(const Duration(days: 5)),
        paymentMethod: PaymentMethod.bankTransfer,
        createdBy: 'demo_user_id',
        createdAt: DateTime.now(),
      ),
      SupplierTransaction(
        id: 'st1',
        type: SupplierTransactionType.purchase,
        amount: 15000,
        date: DateTime.now().subtract(const Duration(days: 15)),
        description: 'Bulk Kirana Stock',
        createdBy: 'demo_user_id',
        createdAt: DateTime.now(),
      ),
    ];

    // Expenses
    expenses.add(Expense(
      id: 'e1',
      amount: 450,
      category: ExpenseCategory.shopExpense,
      date: DateTime.now().subtract(const Duration(days: 1)),
      notes: 'Tea & snacks for staff',
      createdBy: 'demo_user_id',
      createdAt: DateTime.now(),
    ));
    expenses.add(Expense(
      id: 'e2',
      amount: 1200,
      category: ExpenseCategory.shopExpense,
      date: DateTime.now().subtract(const Duration(days: 4)),
      notes: 'Electricity bill',
      createdBy: 'demo_user_id',
      createdAt: DateTime.now(),
    ));

    // Custom Categories
    categories.add(ProductCategory(
      id: 'cat_biscuits',
      name: 'Biscuits',
      createdAt: DateTime(2026, 8, 1),
      updatedAt: DateTime(2026, 8, 1),
      createdBy: 'demo_user_id',
    ));
    categories.add(ProductCategory(
      id: 'cat_oil',
      name: 'Oil',
      createdAt: DateTime(2026, 8, 1),
      updatedAt: DateTime(2026, 8, 1),
      createdBy: 'demo_user_id',
    ));
    categories.add(ProductCategory(
      id: 'cat_flour',
      name: 'Flour',
      createdAt: DateTime(2026, 8, 1),
      updatedAt: DateTime(2026, 8, 1),
      createdBy: 'demo_user_id',
    ));
    categories.add(ProductCategory(
      id: 'cat_spices',
      name: 'Spices',
      createdAt: DateTime(2026, 8, 1),
      updatedAt: DateTime(2026, 8, 1),
      createdBy: 'demo_user_id',
    ));

    // Product 1: Parle-G
    final parleG = Product(
      id: 'p_parleg',
      name: 'Parle-G',
      category: 'Biscuits',
      costPrice: 8.0,
      sellingPrice: 10.0,
      minSellingPrice: 9.0,
      notes: 'Standard 100g pack',
      createdAt: DateTime(2026, 8, 2, 10, 30),
      updatedAt: DateTime(2026, 11, 5, 11, 20),
      createdBy: 'demo_user_id',
      createdByName: 'Owner',
      lastUpdatedBy: 'demo_user_id',
      lastUpdatedByName: 'Papa',
    );
    products.add(parleG);

    priceHistories['p_parleg'] = [
      ProductPriceHistory(
        id: 'ph_p1_3',
        productId: 'p_parleg',
        oldSellingPrice: 9.0,
        newSellingPrice: 10.0,
        oldCostPrice: 8.0,
        newCostPrice: 8.0,
        oldMinSellingPrice: 8.5,
        newMinSellingPrice: 9.0,
        changedByUserId: 'user_papa',
        changedByName: 'Papa',
        timestamp: DateTime(2026, 11, 5, 11, 20),
        note: 'Supplier price adjusted',
      ),
      ProductPriceHistory(
        id: 'ph_p1_2',
        productId: 'p_parleg',
        oldSellingPrice: 8.0,
        newSellingPrice: 9.0,
        oldCostPrice: 7.0,
        newCostPrice: 8.0,
        oldMinSellingPrice: 8.0,
        newMinSellingPrice: 8.5,
        changedByUserId: 'user_owner',
        changedByName: 'Owner',
        timestamp: DateTime(2026, 9, 18, 16, 15),
        note: 'Wholesale cost increased',
      ),
      ProductPriceHistory(
        id: 'ph_p1_1',
        productId: 'p_parleg',
        oldSellingPrice: null,
        newSellingPrice: 8.0,
        oldCostPrice: 7.0,
        newCostPrice: 7.0,
        oldMinSellingPrice: 7.5,
        newMinSellingPrice: 8.0,
        changedByUserId: 'user_owner',
        changedByName: 'Owner',
        timestamp: DateTime(2026, 8, 2, 10, 30),
        note: 'Initial product price',
      ),
    ];

    // Product 2: Fortune Oil
    final fortuneOil = Product(
      id: 'p_fortune_oil',
      name: 'Fortune Oil',
      category: 'Oil',
      costPrice: 135.0,
      sellingPrice: 150.0,
      minSellingPrice: 145.0,
      notes: '1 Litre Pouch',
      createdAt: DateTime(2026, 8, 10, 11, 0),
      updatedAt: DateTime(2026, 10, 20, 14, 30),
      createdBy: 'demo_user_id',
      createdByName: 'Owner',
      lastUpdatedBy: 'demo_user_id',
      lastUpdatedByName: 'Owner',
    );
    products.add(fortuneOil);

    priceHistories['p_fortune_oil'] = [
      ProductPriceHistory(
        id: 'ph_p2_2',
        productId: 'p_fortune_oil',
        oldSellingPrice: 140.0,
        newSellingPrice: 150.0,
        oldCostPrice: 125.0,
        newCostPrice: 135.0,
        oldMinSellingPrice: 135.0,
        newMinSellingPrice: 145.0,
        changedByUserId: 'demo_user_id',
        changedByName: 'Owner',
        timestamp: DateTime(2026, 10, 20, 14, 30),
        note: 'Market rate revision',
      ),
      ProductPriceHistory(
        id: 'ph_p2_1',
        productId: 'p_fortune_oil',
        oldSellingPrice: null,
        newSellingPrice: 140.0,
        oldCostPrice: 125.0,
        newCostPrice: 125.0,
        oldMinSellingPrice: 130.0,
        newMinSellingPrice: 135.0,
        changedByUserId: 'demo_user_id',
        changedByName: 'Owner',
        timestamp: DateTime(2026, 8, 10, 11, 0),
        note: 'Initial price',
      ),
    ];

    // Product 3: Aashirvaad Atta
    final atta = Product(
      id: 'p_atta',
      name: 'Aashirvaad Atta',
      category: 'Flour',
      costPrice: 250.0,
      sellingPrice: 280.0,
      minSellingPrice: 270.0,
      notes: '5kg pack',
      createdAt: DateTime(2026, 7, 1, 9, 0),
      updatedAt: DateTime(2026, 10, 15, 15, 0),
      createdBy: 'demo_user_id',
      createdByName: 'Owner',
      lastUpdatedBy: 'demo_user_id',
      lastUpdatedByName: 'Papa',
    );
    products.add(atta);

    priceHistories['p_atta'] = [
      ProductPriceHistory(
        id: 'ph_p3_2',
        productId: 'p_atta',
        oldSellingPrice: 260.0,
        newSellingPrice: 280.0,
        oldCostPrice: 235.0,
        newCostPrice: 250.0,
        oldMinSellingPrice: 250.0,
        newMinSellingPrice: 270.0,
        changedByUserId: 'user_papa',
        changedByName: 'Papa',
        timestamp: DateTime(2026, 10, 15, 15, 0),
        note: 'Wheat rate increased',
      ),
      ProductPriceHistory(
        id: 'ph_p3_1',
        productId: 'p_atta',
        oldSellingPrice: null,
        newSellingPrice: 260.0,
        oldCostPrice: 235.0,
        newCostPrice: 235.0,
        oldMinSellingPrice: 245.0,
        newMinSellingPrice: 250.0,
        changedByUserId: 'demo_user_id',
        changedByName: 'Owner',
        timestamp: DateTime(2026, 7, 1, 9, 0),
        note: 'Initial product price',
      ),
    ];

    // Seed initial activity logs for demo
    activityLogs.add(ActivityLog(
      id: 'log_p1',
      userId: 'user_papa',
      userName: 'Papa',
      action: ActivityAction.updatedProductPrice,
      targetType: 'product',
      targetId: 'p_parleg',
      targetName: 'Parle-G',
      details: '₹9 → ₹10',
      amount: 10.0,
      timestamp: DateTime(2026, 11, 5, 11, 20),
    ));
    activityLogs.add(ActivityLog(
      id: 'log_p2',
      userId: 'demo_user_id',
      userName: 'Demo Shop Owner',
      action: ActivityAction.addedProduct,
      targetType: 'product',
      targetId: 'p_fortune_oil',
      targetName: 'Fortune Oil',
      details: 'Selling Price: ₹150',
      amount: 150.0,
      timestamp: DateTime(2026, 10, 20, 14, 30),
    ));
  }

  void notifyCategories() {
    categoriesController.add(List.from(categories));
  }

  void notifyProducts() {
    productsController.add(List.from(products.where((p) => !p.isDeleted)));
    for (final p in products) {
      if (productControllers.containsKey(p.id)) {
        productControllers[p.id]!.add(p.isDeleted ? null : p);
      }
    }
  }

  void notifyPriceHistory(String productId) {
    if (priceHistoryControllers.containsKey(productId)) {
      priceHistoryControllers[productId]!.add(List.from(priceHistories[productId] ?? []));
    }
  }

  void notifyActivityLogs() {
    activityLogsController.add(List.from(activityLogs));
  }

  void notifyCustomers() {
    customersController.add(List.from(customers));
    for (final c in customers) {
      if (customerControllers.containsKey(c.id)) {
        customerControllers[c.id]!.add(c);
      }
    }
  }

  void notifySuppliers() {
    suppliersController.add(List.from(suppliers));
    for (final s in suppliers) {
      if (supplierControllers.containsKey(s.id)) {
        supplierControllers[s.id]!.add(s);
      }
    }
  }

  void notifyExpenses() {
    expensesController.add(List.from(expenses));
  }

  void notifyCustomerTxns(String customerId) {
    if (customerTxnControllers.containsKey(customerId)) {
      customerTxnControllers[customerId]!.add(List.from(customerTransactions[customerId] ?? []));
    }
  }

  void notifySupplierTxns(String supplierId) {
    if (supplierTxnControllers.containsKey(supplierId)) {
      supplierTxnControllers[supplierId]!.add(List.from(supplierTransactions[supplierId] ?? []));
    }
  }
}
