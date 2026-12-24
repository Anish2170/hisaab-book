/// Enums used throughout the HisaabBook application
library;

/// User roles in the app
enum UserRole {
  owner,
  familyMember;

  String get displayName {
    switch (this) {
      case UserRole.owner:
        return 'Owner';
      case UserRole.familyMember:
        return 'Family Member';
    }
  }

  String get displayNameHi {
    switch (this) {
      case UserRole.owner:
        return 'मालिक';
      case UserRole.familyMember:
        return 'परिवार का सदस्य';
    }
  }
}

/// Transaction types for customers
enum TransactionType {
  credit,
  payment;
}

/// Transaction types for suppliers
enum SupplierTransactionType {
  purchase,
  payment;
}

/// Payment methods
enum PaymentMethod {
  cash,
  upi,
  bankTransfer,
  other;

  String get displayName {
    switch (this) {
      case PaymentMethod.cash:
        return 'Cash';
      case PaymentMethod.upi:
        return 'UPI';
      case PaymentMethod.bankTransfer:
        return 'Bank Transfer';
      case PaymentMethod.other:
        return 'Other';
    }
  }

  String get displayNameHi {
    switch (this) {
      case PaymentMethod.cash:
        return 'नकद';
      case PaymentMethod.upi:
        return 'UPI';
      case PaymentMethod.bankTransfer:
        return 'बैंक ट्रांसफर';
      case PaymentMethod.other:
        return 'अन्य';
    }
  }

  String get icon {
    switch (this) {
      case PaymentMethod.cash:
        return '💵';
      case PaymentMethod.upi:
        return '📱';
      case PaymentMethod.bankTransfer:
        return '🏦';
      case PaymentMethod.other:
        return '💳';
    }
  }
}

/// Risk status for customers
enum RiskStatus {
  safe,
  medium,
  high;

  String get emoji {
    switch (this) {
      case RiskStatus.safe:
        return '🟢';
      case RiskStatus.medium:
        return '🟡';
      case RiskStatus.high:
        return '🔴';
    }
  }

  String get displayName {
    switch (this) {
      case RiskStatus.safe:
        return 'Safe';
      case RiskStatus.medium:
        return 'Medium Risk';
      case RiskStatus.high:
        return 'High Risk';
    }
  }

  String get displayNameHi {
    switch (this) {
      case RiskStatus.safe:
        return 'सुरक्षित';
      case RiskStatus.medium:
        return 'मध्यम जोखिम';
      case RiskStatus.high:
        return 'उच्च जोखिम';
    }
  }
}

/// Expense categories
enum ExpenseCategory {
  personal,
  shopExpense,
  emergency,
  miscellaneous;

  String get displayName {
    switch (this) {
      case ExpenseCategory.personal:
        return 'Personal';
      case ExpenseCategory.shopExpense:
        return 'Shop Expense';
      case ExpenseCategory.emergency:
        return 'Emergency';
      case ExpenseCategory.miscellaneous:
        return 'Miscellaneous';
    }
  }

  String get displayNameHi {
    switch (this) {
      case ExpenseCategory.personal:
        return 'व्यक्तिगत';
      case ExpenseCategory.shopExpense:
        return 'दुकान खर्चा';
      case ExpenseCategory.emergency:
        return 'आपातकालीन';
      case ExpenseCategory.miscellaneous:
        return 'विविध';
    }
  }

  String get icon {
    switch (this) {
      case ExpenseCategory.personal:
        return '👤';
      case ExpenseCategory.shopExpense:
        return '🏪';
      case ExpenseCategory.emergency:
        return '🚨';
      case ExpenseCategory.miscellaneous:
        return '📦';
    }
  }
}

/// Reminder frequency types
enum ReminderType {
  daily,
  weekly,
  custom;
}

/// Report filter period
enum ReportPeriod {
  today,
  thisWeek,
  thisMonth,
  lastMonth,
  custom;
}

/// Activity log action types
enum ActivityAction {
  addedCredit,
  recordedPayment,
  addedCustomer,
  editedCustomer,
  deletedCustomer,
  addedSupplier,
  editedSupplier,
  deletedSupplier,
  addedPurchase,
  recordedSupplierPayment,
  addedExpense,
  editedExpense,
  deletedExpense,
  editedTransaction,
  deletedTransaction,
  restoredRecord,
  addedDailyReport,
  editedDailyReport,
  addedProduct,
  editedProduct,
  deletedProduct,
  updatedProductPrice,
  addedCategory,
  editedCategory,
  deletedCategory;

  String get displayName {
    switch (this) {
      case ActivityAction.addedCredit:
        return 'added credit';
      case ActivityAction.recordedPayment:
        return 'recorded payment';
      case ActivityAction.addedCustomer:
        return 'added customer';
      case ActivityAction.editedCustomer:
        return 'edited customer';
      case ActivityAction.deletedCustomer:
        return 'deleted customer';
      case ActivityAction.addedSupplier:
        return 'added supplier';
      case ActivityAction.editedSupplier:
        return 'edited supplier';
      case ActivityAction.deletedSupplier:
        return 'deleted supplier';
      case ActivityAction.addedPurchase:
        return 'added purchase';
      case ActivityAction.recordedSupplierPayment:
        return 'recorded supplier payment';
      case ActivityAction.addedExpense:
        return 'added expense';
      case ActivityAction.editedExpense:
        return 'edited expense';
      case ActivityAction.deletedExpense:
        return 'deleted expense';
      case ActivityAction.editedTransaction:
        return 'edited transaction';
      case ActivityAction.deletedTransaction:
        return 'deleted transaction';
      case ActivityAction.restoredRecord:
        return 'restored record';
      case ActivityAction.addedDailyReport:
        return 'added daily report';
      case ActivityAction.editedDailyReport:
        return 'edited daily report';
      case ActivityAction.addedProduct:
        return 'added product';
      case ActivityAction.editedProduct:
        return 'edited product';
      case ActivityAction.deletedProduct:
        return 'deleted product';
      case ActivityAction.updatedProductPrice:
        return 'updated product price';
      case ActivityAction.addedCategory:
        return 'added category';
      case ActivityAction.editedCategory:
        return 'edited category';
      case ActivityAction.deletedCategory:
        return 'deleted category';
    }
  }
}

/// Sort options for lists
enum SortOption {
  newest,
  oldest,
  highestAmount,
  lowestAmount,
  nameAsc,
  nameDesc;
}
