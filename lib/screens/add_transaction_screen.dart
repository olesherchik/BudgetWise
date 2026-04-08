import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart'; 
import 'package:image_picker/image_picker.dart'; 
import 'package:google_generative_ai/google_generative_ai.dart'; 
import '../providers/budget_provider.dart';
import '../models/transaction_item.dart';
import '../providers/currency_provider.dart';
import '../providers/gamification_provider.dart';

class AddTransactionScreen extends StatefulWidget {
  const AddTransactionScreen({super.key});

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  final _categoryController = TextEditingController(); 
  
  String _transactionType = 'expense'; 
  DateTime _selectedDate = DateTime.now();
  String? _selectedBudget; 

  final ImagePicker _picker = ImagePicker();
  bool _isAnalyzing = false;
  bool _isEditingCategories = false;

  final List<String> _incomeCategories = ['Salary', 'Allowance', 'Freelance', 'Investments', 'Gifts', 'Refunds'];

  // save old text
  String _lastAmount = '';
  String _lastCategory = '';

  @override
  void initState() {
    super.initState();
    _amountController.addListener(_updateUI);
    _categoryController.addListener(_updateUI);
  }

  void _updateUI() {
    // screen unpdate when text changes
    if (_amountController.text != _lastAmount || _categoryController.text != _lastCategory) {
      _lastAmount = _amountController.text;
      _lastCategory = _categoryController.text;
      setState(() {}); 
    }
  }

  @override
  void dispose() {
    _amountController.removeListener(_updateUI);
    _categoryController.removeListener(_updateUI);
    _amountController.dispose();
    _noteController.dispose();
    _categoryController.dispose();
    super.dispose();
  }

  String _getConvertedText(CurrencyProvider curProvider, BudgetProvider budProvider) {
    if (_amountController.text.isEmpty) return '';
    double inputAmount = double.tryParse(_amountController.text) ?? 0.0;
    if (inputAmount == 0.0) return '';
    if (curProvider.symbol == 'RM') return '';

    double inMYR = curProvider.convertToMYR(inputAmount);
    return '≈ ${inMYR.toStringAsFixed(2)} RM';
  }

  void _showAddCategoryDialog() {
    final catController = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(context).cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(_transactionType == 'expense' ? 'Add Expense Category' : 'Add Income Category', style: const TextStyle(fontWeight: FontWeight.bold)),
        content: TextField(
          controller: catController,
          decoration: InputDecoration(
            hintText: _transactionType == 'expense' ? 'e.g. Coffee, Subscriptions' : 'e.g. Side Hustle, Bonus',
            filled: true,
            fillColor: Theme.of(context).scaffoldBackgroundColor,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel', style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.blueAccent),
            onPressed: () {
              if (catController.text.isNotEmpty) {
                if (_transactionType == 'expense') {
                  Provider.of<BudgetProvider>(context, listen: false).addCategory(catController.text.trim());
                } else {
                  setState(() {
                    if (!_incomeCategories.contains(catController.text.trim())) {
                      _incomeCategories.add(catController.text.trim());
                    }
                  });
                }
                setState(() => _categoryController.text = catController.text.trim());
                Navigator.pop(ctx);
              }
            },
            child: const Text('Add', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _showDeleteCategoryDialog(String categoryName) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(context).cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Delete Category?', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
        content: Text('Are you sure you want to delete "$categoryName"?\n\nPast transactions will keep this name, but it will be removed from your quick list.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel', style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () {
              if (_transactionType == 'expense') {
                Provider.of<BudgetProvider>(context, listen: false).deleteCategory(categoryName);
              } else {
                setState(() => _incomeCategories.remove(categoryName));
              }
              
              if (_categoryController.text == categoryName) {
                setState(() => _categoryController.clear());
              }
              Navigator.pop(ctx);
            },
            child: const Text('Delete', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _showPickerOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (BuildContext context) {
        return SafeArea(
          child: Wrap(
            children: <Widget>[
              ListTile(
                leading: const Icon(Icons.photo_camera, color: Colors.blueAccent),
                title: const Text('Take Photo (Camera)'),
                onTap: () {
                  Navigator.of(context).pop();
                  _processImage(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library, color: Colors.purpleAccent),
                title: const Text('Choose from Gallery'),
                onTap: () {
                  Navigator.of(context).pop();
                  _processImage(ImageSource.gallery);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _processImage(ImageSource source) async {
    final XFile? image = await _picker.pickImage(source: source);
    if (image == null) return;

    setState(() { _isAnalyzing = true; });

    try {
      const apiKey = 'AIzaSyD3XHaTja0qblWdlWxUZl9ueWefHuMuv4s'; 
      final model = GenerativeModel(model: 'gemini-2.5-flash', apiKey: apiKey);
      final bytes = await image.readAsBytes();
      final imagePart = DataPart('image/jpeg', bytes);

      final prompt = TextPart('''
        Analyze this receipt carefully. 
        1. Find the final TOTAL amount paid.
        2. Guess the category (e.g., Food, Transport, Shopping, Bills).
        3. Extract a breakdown: subtotal, taxes, fees, and the date/time.
        
        You MUST return ONLY a JSON object exactly in this format:
        {
          "amount": 12.50,
          "category": "Food",
          "breakdown": "Subtotal: RM 10.00\\nTax: RM 2.50\\nDate: 16 Mar 2026, 14:30"
        }
      ''');

      final response = await model.generateContent([
        Content.multi([prompt, imagePart])
      ]);

      String rawResponse = response.text ?? '{}';
      rawResponse = rawResponse.replaceAll(RegExp(r'```json|```'), '').trim();
      final Map<String, dynamic> data = jsonDecode(rawResponse);

      setState(() {
        _transactionType = 'expense';
        _isEditingCategories = false;

        if (data.containsKey('amount')) {
          _amountController.text = data['amount'].toString();
        }
        if (data.containsKey('category')) {
          _categoryController.text = data['category'];
        }
        if (data.containsKey('breakdown')) {
          _noteController.text = data['breakdown']; 
        } else {
          _noteController.text = 'AI Scanned';
        }
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Receipt analyzed perfectly!', style: TextStyle(color: Colors.white)), backgroundColor: Colors.green),
      );

    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e', style: const TextStyle(color: Colors.white)), backgroundColor: Colors.redAccent, duration: const Duration(seconds: 5)),
      );
    } finally {
      setState(() { _isAnalyzing = false; });
    }
  }

  Future<void> _pickDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() { _selectedDate = picked; });
    }
  }

  void _saveTransaction() {
    if (_amountController.text.isEmpty || _categoryController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter amount and category', style: TextStyle(color: Colors.white)), backgroundColor: Colors.redAccent)
      );
      return;
    }

    double enteredAmount = double.parse(_amountController.text);
    double savedAmountInMYR = Provider.of<CurrencyProvider>(context, listen: false).convertToMYR(enteredAmount);

    final newTx = TransactionItem(
      id: DateTime.now().millisecondsSinceEpoch.toString(), 
      amount: savedAmountInMYR, 
      category: _categoryController.text.trim(),
      budgetName: _transactionType == 'expense' ? _selectedBudget : null, 
      type: _transactionType,
      date: _selectedDate,
      note: _noteController.text,
    );

    Provider.of<BudgetProvider>(context, listen: false).addTransaction(newTx);
    
    Provider.of<GamificationProvider>(context, listen: false).recordAction(
      isAiScan: _noteController.text == 'AI Scanned', 
      isIncome: _transactionType == 'income',
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : Colors.black;
    final cardColor = Theme.of(context).cardColor;

    final budgetProvider = Provider.of<BudgetProvider>(context);
    final currencyProvider = Provider.of<CurrencyProvider>(context);
    
    //type list
    final List<String> activeCategories = _transactionType == 'expense' 
        ? List<String>.from(budgetProvider.categories)
        : _incomeCategories;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Transaction', style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        elevation: 0,
      ),
      body: SingleChildScrollView( 
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            InkWell(
              onTap: _isAnalyzing ? null : _showPickerOptions,
              borderRadius: BorderRadius.circular(20),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [Colors.purpleAccent.withAlpha(200), Colors.blueAccent.withAlpha(200)]),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  children: [
                    if (_isAnalyzing)
                      const CircularProgressIndicator(color: Colors.white)
                    else ...[
                      const Icon(Icons.document_scanner, size: 40, color: Colors.white),
                      const SizedBox(height: 8),
                      const Text('Scan Receipt with AI', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      const Text('Auto-fill amount, category & taxes', style: TextStyle(color: Colors.white70, fontSize: 12)),
                    ]
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ChoiceChip(
                  label: const Text('Expense'),
                  selected: _transactionType == 'expense',
                  selectedColor: Colors.redAccent.withAlpha(100),
                  onSelected: (bool selected) {
                    if (selected && _transactionType != 'expense') {
                      setState(() {
                        _transactionType = 'expense';
                        _categoryController.clear();
                        _isEditingCategories = false;
                      });
                    }
                  },
                ),
                const SizedBox(width: 20),
                ChoiceChip(
                  label: const Text('Income'),
                  selected: _transactionType == 'income',
                  selectedColor: Colors.green.withAlpha(100),
                  onSelected: (bool selected) {
                    if (selected && _transactionType != 'income') {
                      setState(() {
                        _transactionType = 'income';
                        _categoryController.clear();
                        _selectedBudget = null; 
                        _isEditingCategories = false;
                      });
                    }
                  },
                ),
              ],
            ),
            const SizedBox(height: 20),

            if (budgetProvider.budgets.isNotEmpty && _transactionType == 'expense') ...[
              DropdownButtonFormField<String>(
                initialValue: _selectedBudget,
                decoration: InputDecoration(
                  labelText: 'Deduct from Budget (Optional)',
                  prefixIcon: const Icon(Icons.account_balance_wallet, color: Colors.blueAccent),
                  filled: true,
                  fillColor: cardColor,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
                ),
                items: [
                  const DropdownMenuItem<String>(value: null, child: Text('No Budget (General Expense)')),
                  // type to string
                  ...budgetProvider.budgets.keys.map((b) => DropdownMenuItem<String>(value: b.toString(), child: Text(b.toString())))
                ],
                onChanged: (val) => setState(() => _selectedBudget = val),
              ),
              const SizedBox(height: 15),
            ],

            TextField(
              controller: _amountController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: textColor),
              decoration: InputDecoration(
                prefixIcon: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12.0),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () {
                      showModalBottomSheet(
                        context: context,
                        backgroundColor: Theme.of(context).cardColor,
                        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
                        builder: (ctx) => SafeArea(
                          child: Wrap(
                            children: Provider.of<CurrencyProvider>(context, listen: false).availableCurrencies.map((cur) {
                              final provider = Provider.of<CurrencyProvider>(context, listen: false);
                              return ListTile(
                                leading: Text(cur, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.blueAccent)),
                                title: Text(provider.currencyNames[cur]!, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                                trailing: provider.symbol == cur ? const Icon(Icons.check_circle, color: Colors.blueAccent) : null,
                                onTap: () {
                                  provider.setCurrency(cur);
                                  Navigator.pop(ctx);
                                },
                              );
                            }).toList(),
                          ),
                        ),
                      );
                    },
                   
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '${Provider.of<CurrencyProvider>(context).symbol} ▾', 
                          style: TextStyle(color: _transactionType == 'expense' ? Colors.redAccent : Colors.green, fontSize: 20, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ),
                suffixText: _getConvertedText(currencyProvider, budgetProvider),
                suffixStyle: TextStyle(fontSize: 16, color: Colors.grey.withAlpha(150), fontStyle: FontStyle.italic, fontWeight: FontWeight.bold),
                filled: true,
                fillColor: cardColor,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 15),

            TextField(
              controller: _categoryController,
              style: TextStyle(color: textColor, fontSize: 16),
              decoration: InputDecoration(
                labelText: 'Category',
                hintText: 'Type custom or select below',
                prefixIcon: const Icon(Icons.category, color: Colors.blueAccent),
                filled: true,
                fillColor: cardColor,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 12),

            Align(
              alignment: Alignment.centerLeft,
              child: Wrap(
                spacing: 8.0,
                runSpacing: 8.0,
                children: [
                  ...activeCategories.map((cat) {
                    final isSelected = _categoryController.text == cat;
                    
                    if (_isEditingCategories) {
                      return InputChip(
                        label: Text(cat, style: TextStyle(color: textColor)),
                        backgroundColor: cardColor,
                        deleteIconColor: Colors.redAccent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                          side: BorderSide(color: Colors.redAccent.withAlpha(50)),
                        ),
                        onDeleted: () => _showDeleteCategoryDialog(cat),
                      );
                    } 
                    else {
                      return GestureDetector(
                        onLongPress: () {
                          setState(() => _isEditingCategories = true);
                        },
                        child: ChoiceChip(
                          label: Text(cat, style: TextStyle(color: isSelected ? Colors.white : textColor)),
                          selected: isSelected,
                          selectedColor: _transactionType == 'expense' ? Colors.blueAccent : Colors.green,
                          backgroundColor: cardColor,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                            side: BorderSide(color: isSelected ? Colors.transparent : Colors.grey.withAlpha(50)),
                          ),
                          onSelected: (selected) {
                            setState(() => _categoryController.text = cat); 
                          },
                        ),
                      );
                    }
                  }),
                  
                  if (_isEditingCategories)
                    ActionChip(
                      label: const Text('Done', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                      backgroundColor: cardColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                        side: const BorderSide(color: Colors.green),
                      ),
                      onPressed: () => setState(() => _isEditingCategories = false), 
                    )
                  else
                    ActionChip(
                      label: Text('+ New', style: TextStyle(color: _transactionType == 'expense' ? Colors.blueAccent : Colors.green, fontWeight: FontWeight.bold)),
                      backgroundColor: cardColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                        side: BorderSide(color: _transactionType == 'expense' ? Colors.blueAccent : Colors.green),
                      ),
                      onPressed: _showAddCategoryDialog,
                    ),
                ],
              ),
            ),
            const SizedBox(height: 15),

            TextField(
              controller: _noteController,
              maxLines: null, 
              style: TextStyle(color: textColor),
              decoration: InputDecoration(
                hintText: 'Notes / Receipt Breakdown',
                prefixIcon: const Icon(Icons.notes, color: Colors.blueAccent),
                filled: true,
                fillColor: cardColor,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 15),

            InkWell(
              onTap: _pickDate,
              child: InputDecorator(
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.calendar_today, color: Colors.blueAccent),
                  filled: true,
                  fillColor: cardColor,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
                ),
                child: Text(
                  DateFormat('MMM dd, yyyy').format(_selectedDate), 
                  style: TextStyle(fontSize: 16, color: textColor),
                ),
              ),
            ),
            const SizedBox(height: 30),

            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _transactionType == 'expense' ? Colors.blueAccent : Colors.green,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                ),
                onPressed: _saveTransaction,
                child: const Text('SAVE', style: TextStyle(fontSize: 18, color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}