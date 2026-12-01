/// Distinguishes expense, income, and account-to-account transfer entries.
enum TransactionType {
  expense,
  income,
  transfer;

  String get label => switch (this) {
        TransactionType.expense => '支出',
        TransactionType.income => '收入',
        TransactionType.transfer => '转账',
      };
}
