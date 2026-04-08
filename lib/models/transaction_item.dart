class TransactionItem {
  String id;
  double amount;
  String category;
  String? budgetName; 
  String type;
  DateTime date;
  String note;

  TransactionItem({
    required this.id, 
    required this.amount, 
    required this.category,
    this.budgetName, // constructor
    required this.type, 
    required this.date, 
    this.note = '',
  });

  // json from mem to cart
  factory TransactionItem.fromMap(Map<String, dynamic> data) {
    return TransactionItem(
      id: data['id'] ?? '',
      amount: (data['amount'] ?? 0.0).toDouble(),
      category: data['category'] ?? '',
      budgetName: data['budgetName'], // read budget
      type: data['type'] ?? 'expense',
      // data parse from mem
      date: data['date'] != null ? DateTime.parse(data['date']) : DateTime.now(),
      note: data['note'] ?? '',
    );
  }

  // transaction to json to save 
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'amount': amount,
      'category': category,
      'budgetName': budgetName, // save budget 
      'type': type,
      'date': date.toIso8601String(), // data to text
      'note': note,
    };
  }
}