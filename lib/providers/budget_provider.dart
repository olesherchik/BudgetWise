import 'package:flutter/foundation.dart';
import 'dart:convert';
//import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/transaction_item.dart';


List<dynamic> _decodeTransactions(String text) {
  return jsonDecode(text) as List<dynamic>;
}

Map<String, dynamic> _decodeLimits(String text) {
  return jsonDecode(text) as Map<String, dynamic>;
}

String _encodeDataBackground(Object data) {
  return jsonEncode(data);
}


class BudgetProvider with ChangeNotifier {
  List<TransactionItem> _transactions = [];
  Map<String, double> _budgets = {}; 

  List<String> _categories = [
    'Food', 'Transport', 'Housing', 'Utilities', 'Shopping', 'Health', 'Entertainment', 'Salary'
  ];

  BudgetProvider() {
    _loadData(); 
  }

  List<TransactionItem> get transactions => _transactions;
  Map<String, double> get budgets => _budgets;
  List<String> get categories => _categories;
  Map<String, double> get categoryLimits => _budgets; 

  
  void _sortTransactions() {
    _transactions.sort((a, b) => b.date.compareTo(a.date));
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    
    
    final String? txString = prefs.getString('transactions');
    if (txString != null) {
      final decodedTx = await compute(_decodeTransactions, txString);
      _transactions = decodedTx.map((item) => TransactionItem.fromMap(item as Map<String, dynamic>)).toList();
      _sortTransactions(); 
    }
    
    
    final String? limitsString = prefs.getString('limits');
    if (limitsString != null) {
      final decodedLimits = await compute(_decodeLimits, limitsString);
      _budgets = decodedLimits.map((key, value) => MapEntry(key, (value as num).toDouble()));
    }
    
   
    final List<String>? savedCategories = prefs.getStringList('custom_categories');
    if (savedCategories != null && savedCategories.isNotEmpty) {
      _categories = savedCategories;
    }
    
    notifyListeners(); 
  }

  Future<void> _saveData() async {
    final prefs = await SharedPreferences.getInstance();
    
    
    final txMapList = _transactions.map((tx) => tx.toMap()).toList();
    final txJsonString = await compute(_encodeDataBackground, txMapList);
    await prefs.setString('transactions', txJsonString);

  
    final limitsJsonString = await compute(_encodeDataBackground, _budgets);
    await prefs.setString('limits', limitsJsonString);

    
    await prefs.setStringList('custom_categories', _categories); 
  }

  
  void addTransaction(TransactionItem tx) {
    _transactions.add(tx);
    _sortTransactions(); 
    _saveData(); 
    notifyListeners(); 
  }

  void updateTransaction(TransactionItem updatedTx) {
    final index = _transactions.indexWhere((tx) => tx.id == updatedTx.id);
    if (index != -1) {
      _transactions[index] = updatedTx;
      _sortTransactions();
      _saveData();
      notifyListeners();
    }
  }

  void deleteTransaction(String id) {
    _transactions.removeWhere((tx) => tx.id == id);
    _saveData();
    notifyListeners();
  }

  
  void addCategory(String newCategory) {
    if (!_categories.contains(newCategory) && newCategory.trim().isNotEmpty) {
      _categories.add(newCategory.trim());
      _saveData();
      notifyListeners();
    }
  }
  
  void deleteCategory(String categoryName) {
    _categories.remove(categoryName);
    _saveData();
    notifyListeners();
  }

  
  void addBudget(String budgetName, double limit) {
    _budgets[budgetName] = limit;
    _saveData(); 
    notifyListeners();
  }

  void updateBudget(String oldName, String newName, double newLimit) {
    if (oldName != newName) {
      _budgets.remove(oldName);
      _budgets[newName] = newLimit;
      for (var tx in _transactions) {
        if (tx.budgetName == oldName) {
          tx.budgetName = newName;
        }
      }
    } else {
      _budgets[oldName] = newLimit;
    }
    _saveData();
    notifyListeners();
  }

  void deleteBudget(String budgetName) {
    _budgets.remove(budgetName);
    for (var tx in _transactions) {
      if (tx.budgetName == budgetName) tx.budgetName = null;
    }
    _saveData(); 
    notifyListeners();
  }

 
  double getSpentForCategory(String category) {
    double spent = 0;
    for (var tx in _transactions) {
      if (tx.category == category && tx.type == 'expense') spent += tx.amount;
    }
    return spent;
  }

  double getSpentForBudget(String budgetName) {
    double spent = 0;
    for (var tx in _transactions) {
      if (tx.budgetName == budgetName && tx.type == 'expense') spent += tx.amount;
    }
    return spent;
  }
}