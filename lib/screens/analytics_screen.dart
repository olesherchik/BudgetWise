import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart'; 
import 'package:intl/intl.dart'; 
import '../providers/budget_provider.dart';
import '../providers/currency_provider.dart';
import '../providers/gamification_provider.dart'; 
import '../providers/theme_provider.dart'; 
import '../models/transaction_item.dart'; 
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:google_generative_ai/google_generative_ai.dart'; 

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  bool _showExpenses = true; 
  DateTime? _startDate;
  DateTime? _endDate;
  
  // categories dropdown
  String _listMode = 'Categories'; 

  Future<String>? _guruAdviceFuture;
  String _lastDataHash = "";

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _startDate = DateTime(now.year, now.month, 1);
    _endDate = DateTime(now.year, now.month + 1, 0); 
  }

  Future<void> _pickDateRange() async {
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      initialDateRange: _startDate != null && _endDate != null
          ? DateTimeRange(start: _startDate!, end: _endDate!)
          : null,
      builder: (context, child) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return Theme(
          data: Theme.of(context).copyWith(
            appBarTheme: AppBarTheme(
              backgroundColor: isDark ? const Color(0xFF1C1C23) : Colors.blueAccent,
              iconTheme: const IconThemeData(color: Colors.white), 
              actionsIconTheme: const IconThemeData(color: Colors.white),
              titleTextStyle: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
            ),
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(
                foregroundColor: isDark ? Colors.blueAccent : Colors.white, 
                textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)
              ),
            ),
            colorScheme: isDark 
              ? const ColorScheme.dark(
                  primary: Colors.blueAccent, 
                  onPrimary: Colors.white,    
                  surface: Color(0xFF0D0D12), 
                  onSurface: Colors.white,    
                )
              : const ColorScheme.light(
                  primary: Colors.blueAccent,
                  onPrimary: Colors.white,
                  surface: Colors.white,
                  onSurface: Colors.black,
                ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _startDate = picked.start;
        _endDate = picked.end;
      });
    }
  }

  Future<void> _exportAnalytics(List<TransactionItem> filteredTransactions, String currency) async {
    final currencyProvider = Provider.of<CurrencyProvider>(context, listen: false);
    final messenger = ScaffoldMessenger.of(context);

    if (filteredTransactions.isEmpty) {
      messenger.showSnackBar(const SnackBar(content: Text('No data to export', style: TextStyle(color: Colors.white)), backgroundColor: Colors.redAccent));
      return;
    }

    try {
      String csvData = "Date,Type,Category,Amount ($currency),Note\n";
      for (var tx in filteredTransactions) {
        String dateStr = DateFormat('yyyy-MM-dd').format(tx.date); 
        double convertedAmount = currencyProvider.convert(tx.amount);
        String typeStr = tx.type == 'expense' ? 'Expense' : 'Income';
        String noteStr = '"${tx.note.replaceAll('\n', ' ').replaceAll('"', '""')}"';
        csvData += "$dateStr,$typeStr,${tx.category},${convertedAmount.toStringAsFixed(2)},$noteStr\n";
      }

      final directory = await getTemporaryDirectory();
      String fileName = 'budgetwise_report_${DateFormat('yyyyMMdd_HHmm').format(DateTime.now())}.csv';
      final path = '${directory.path}/$fileName';
      final file = File(path);
      await file.writeAsString(csvData);

      await SharePlus.instance.share(ShareParams(files: [XFile(path)], subject: 'BudgetWise Financial Report', text: 'My BudgetWise Report ($currency)'));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Failed to export: $e', style: const TextStyle(color: Colors.white)), backgroundColor: Colors.redAccent));
    }
  }

  Future<String> _fetchGuruAdvice(Map<String, double> expensesByCategory, double totalExpense, double totalIncome, String currency, bool isRoastMode) async {
    const apiKey = 'AIzaSyD3XHaTja0qblWdlWxUZl9ueWefHuMuv4s'; 
    final model = GenerativeModel(model: 'gemini-2.5-flash', apiKey: apiKey);
    
    String prompt;

    if (totalExpense == 0 && totalIncome == 0) {
      prompt = isRoastMode 
        ? 'You are a funny, ruthless financial Guru. The user has NO transactions logged for this period. Give EXACTLY 2 short sentences: 1. A funny roast about them being broke or lazy. 2. A sarcastic motivational quote. Max 40 words total. No markdown.'
        : 'You are a highly professional financial advisor. The user has NO transactions logged. Give EXACTLY 2 short sentences: 1. Note the lack of data. 2. A practical tip on tracking expenses. Max 40 words total. No jokes, no markdown.';
    } else {
      String categoriesText = expensesByCategory.entries.map((e) => "${e.key}: ${e.value.toStringAsFixed(0)}").join(", ");
      prompt = isRoastMode
        ? 'You are a witty, ruthless financial Guru. Data: Income: $totalIncome, Expense: $totalExpense ($currency). Categories: $categoriesText. Give EXACTLY 2 short sentences: 1. A mean punchy roast of their biggest expense. 2. ONE short, actionable tip. Max 40 words total. No markdown.'
        : 'You are a professional financial advisor. Data: Income: $totalIncome, Expense: $totalExpense ($currency). Categories: $categoriesText. Give EXACTLY 2 short sentences: 1. Analytical observation of spending. 2. ONE practical, actionable advice to optimize. Max 40 words total. No jokes, no markdown.';
    }

    try {
      final response = await model.generateContent([Content.text(prompt)]);
      return response.text?.trim() ?? "Advisor is unavailable.";
    } catch (e) {
      return "Connection error.";
    }
  }

  void _showAIGuruDialog(bool isRoastMode) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min, 
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: isRoastMode ? Colors.redAccent.withAlpha(40) : Colors.blueAccent.withAlpha(40), shape: BoxShape.circle),
                  child: Icon(isRoastMode ? Icons.local_fire_department : Icons.insights, color: isRoastMode ? Colors.redAccent : Colors.blueAccent, size: 28),
                ),
                const SizedBox(width: 15),
                Text(isRoastMode ? 'Roast Guru' : 'AI Financial Advisor', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 20),
            FutureBuilder<String>(
              future: _guruAdviceFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                } else if (snapshot.hasError || !snapshot.hasData) {
                  return const Text("Analysis failed.", style: TextStyle(color: Colors.redAccent));
                } else {
                  return Text(snapshot.data!, style: const TextStyle(fontSize: 16, height: 1.5, fontWeight: FontWeight.w500));
                }
              },
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text('Understood', style: TextStyle(color: isRoastMode ? Colors.redAccent : Colors.blueAccent, fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            )
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final budgetProvider = Provider.of<BudgetProvider>(context);
    final currencyProvider = Provider.of<CurrencyProvider>(context);
    final gamiProvider = Provider.of<GamificationProvider>(context); 
    final themeProvider = Provider.of<ThemeProvider>(context); // read settings
    
    final String currency = currencyProvider.symbol;
    final bool isRoastMode = gamiProvider.activeRoastMode;
    final String chartType = themeProvider.chartType; // chart tupe

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = Theme.of(context).cardColor;
    final textColor = isDark ? Colors.white : Colors.black;

    final filteredTransactions = budgetProvider.transactions.where((tx) {
      if (_startDate != null && tx.date.isBefore(_startDate!)) return false;
      if (_endDate != null && tx.date.isAfter(_endDate!.add(const Duration(days: 1, milliseconds: -1)))) return false;
      return true;
    }).toList();

    double totalIncome = 0;
    double totalExpense = 0;
    Map<String, double> expenseCategories = {};
    Map<String, double> incomeCategories = {};

    for (var tx in filteredTransactions) {
      double convertedAmount = currencyProvider.convert(tx.amount);
      if (tx.type == 'income') {
        totalIncome += convertedAmount;
        incomeCategories[tx.category] = (incomeCategories[tx.category] ?? 0) + convertedAmount;
      } else {
        totalExpense += convertedAmount;
        expenseCategories[tx.category] = (expenseCategories[tx.category] ?? 0) + convertedAmount;
      }
    }

    final activeCategories = _showExpenses ? expenseCategories : incomeCategories;
    final activeTotal = _showExpenses ? totalExpense : totalIncome;

    int daysInRange = 1;
    if (_startDate != null && _endDate != null) {
      daysInRange = _endDate!.difference(_startDate!).inDays + 1; 
    }
    double dailyAverage = daysInRange > 0 ? (activeTotal / daysInRange) : activeTotal;

    String currentDataHash = "${_startDate}_${_endDate}_${_showExpenses}_${activeTotal}_$isRoastMode";
    if (_lastDataHash != currentDataHash) {
      _lastDataHash = currentDataHash;
      _guruAdviceFuture = _fetchGuruAdvice(expenseCategories, totalExpense, totalIncome, currency, isRoastMode);
    }

    final List<Color> chartColors = [
      Colors.blueAccent, Colors.redAccent, Colors.greenAccent,
      Colors.orangeAccent, Colors.purpleAccent, Colors.cyanAccent,
      Colors.yellowAccent, Colors.pinkAccent
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Analytics', style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.download_rounded, color: Colors.blueAccent),
            onPressed: () => _exportAnalytics(filteredTransactions, currency),
            tooltip: 'Export to CSV',
          )
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAIGuruDialog(isRoastMode), 
        backgroundColor: isRoastMode ? Colors.redAccent : Colors.blueAccent, 
        icon: Icon(isRoastMode ? Icons.local_fire_department : Icons.insights, color: Colors.white),
        label: Text(isRoastMode ? 'Ask Roast Guru' : 'Ask AI Advisor', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),


      body: ListView(
        padding: const EdgeInsets.only(left: 16.0, right: 16.0, top: 16.0, bottom: 80.0), 
        children: [
          // choose date and expence
          InkWell(
            onTap: _pickDateRange,
            borderRadius: BorderRadius.circular(15),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(15), border: Border.all(color: Colors.blueAccent.withAlpha(50))),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.calendar_month, color: Colors.blueAccent),
                      const SizedBox(width: 10),
                      Text(
                        _startDate != null && _endDate != null
                            ? '${DateFormat('dd MMM yyyy').format(_startDate!)}  -  ${DateFormat('dd MMM yyyy').format(_endDate!)}'
                            : 'All Time',
                        style: TextStyle(fontWeight: FontWeight.bold, color: textColor, fontSize: 14),
                      ),
                    ],
                  ),
                  const Icon(Icons.edit_calendar, color: Colors.grey, size: 20),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
// eto ya vstavil 
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  _showExpenses ? 'Total Expenses' : 'Total Income', 
                  '$currency ${activeTotal.toStringAsFixed(2)}', 
                  _showExpenses ? Icons.arrow_upward : Icons.arrow_downward, 
                  _showExpenses ? Colors.redAccent : Colors.greenAccent, 
                  cardColor, textColor
                ),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: _buildStatCard(
                  'Daily Average', 
                  '$currency ${dailyAverage.toStringAsFixed(2)}', 
                  Icons.show_chart, 
                  Colors.orangeAccent, 
                  cardColor, textColor
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
// do suda 
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ChoiceChip(
                label: const Text('Expenses', style: TextStyle(fontWeight: FontWeight.bold)),
                selected: _showExpenses,
                selectedColor: Colors.redAccent.withAlpha(100),
                onSelected: (bool selected) => setState(() => _showExpenses = true),
              ),
              const SizedBox(width: 20),
              ChoiceChip(
                label: const Text('Income', style: TextStyle(fontWeight: FontWeight.bold)),
                selected: !_showExpenses,
                selectedColor: Colors.green.withAlpha(100),
                onSelected: (bool selected) => setState(() => _showExpenses = false),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // graph + legend
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(20)),
            child: activeCategories.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: 40),
                  child: Center(child: Text(_showExpenses ? 'No expenses.' : 'No income.', style: const TextStyle(color: Colors.grey, fontSize: 16))),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Chart Overview', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: textColor)),
                    const SizedBox(height: 30),
                    Row(
                      children: [
                        //  graph 
                        Expanded(
                          flex: 5,
                          child: SizedBox(
                            height: 180,
                            child: chartType == 'Bar'
                                ? _buildBarChart(activeCategories, chartColors)
                                : _buildPieChart(activeCategories, chartColors, activeTotal),
                          ),
                        ),
                        const SizedBox(width: 20),
                        // numbers
                        Expanded(
                          flex: 4,
                          child: _buildChartLegend(activeCategories, chartColors, activeTotal, textColor),
                        ),
                      ],
                    ),
                  ],
                ),
          ),
          
          const SizedBox(height: 20),

          // dropdown details
          if (activeCategories.isNotEmpty) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Details', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textColor)),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
                  decoration: BoxDecoration(
                    color: Colors.blueAccent.withAlpha(20),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.blueAccent.withAlpha(50))
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _listMode,
                      dropdownColor: cardColor,
                      icon: const Icon(Icons.arrow_drop_down, color: Colors.blueAccent),
                      style: const TextStyle(color: Colors.blueAccent, fontWeight: FontWeight.bold, fontSize: 14),
                      items: ['Categories', 'General', 'Budgets']
                          .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) setState(() => _listMode = val);
                      },
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            
        
            if (_listMode == 'Categories')
              _buildCategoryDetailsList(activeCategories, chartColors, textColor, cardColor, currency, activeTotal)
            else if (_listMode == 'General')
              _buildTransactionsList(filteredTransactions, currency, textColor, cardColor, currencyProvider)
            else if (_listMode == 'Budgets')
              _buildBudgetsList(budgetProvider, currencyProvider, cardColor, textColor)
          ]
        ],
      ),
    );
  }

  // charts

  Widget _buildPieChart(Map<String, double> categoryTotals, List<Color> colors, double total) {
    int colorIndex = 0;
    final sections = categoryTotals.entries.map((entry) {
      final color = colors[colorIndex % colors.length];
      colorIndex++;
      return PieChartSectionData(
        color: color,
        value: entry.value,
        showTitle: false, 
        radius: 40, 
      );
    }).toList();

    return PieChart(
      PieChartData(sectionsSpace: 4, centerSpaceRadius: 40, sections: sections),
      swapAnimationDuration: const Duration(milliseconds: 500), 
    );
  }

  Widget _buildBarChart(Map<String, double> categoryTotals, List<Color> colors) {
    int colorIndex = 0;
    final barGroups = categoryTotals.entries.map((entry) {
      final color = colors[colorIndex % colors.length];
      int currentIndex = colorIndex;
      colorIndex++;
      return BarChartGroupData(
        x: currentIndex,
        barRods: [
          BarChartRodData(
            toY: entry.value,
            color: color,
            width: 20,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
          )
        ],
      );
    }).toList();

    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        barTouchData: BarTouchData(enabled: false),
        titlesData: const FlTitlesData(show: false), 
        borderData: FlBorderData(show: false),
        gridData: const FlGridData(show: false),
        barGroups: barGroups,
      ),
      swapAnimationDuration: const Duration(milliseconds: 500),
    );
  }

  Widget _buildChartLegend(Map<String, double> categoryTotals, List<Color> colors, double total, Color textColor) {
    int colorIndex = 0;
    var sortedEntries = categoryTotals.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      // top categories
      children: sortedEntries.take(6).map((entry) {
        final color = colors[colorIndex % colors.length];
        colorIndex++;
        final percentage = total > 0 ? (entry.value / total) * 100 : 0.0;
        
        return Padding(
          padding: const EdgeInsets.only(bottom: 8.0),
          child: Row(
            children: [
              Container(width: 14, height: 14, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${percentage.toStringAsFixed(1)}% - ${entry.key}',
                  style: TextStyle(color: textColor, fontSize: 13, fontWeight: FontWeight.bold),
                  overflow: TextOverflow.ellipsis, // long word protection
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildCategoryDetailsList(Map<String, double> categoryTotals, List<Color> colors, Color textColor, Color cardColor, String currency, double total) {
    int colorIndex = 0;
    var sortedEntries = categoryTotals.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(20)),
      child: Column(
        children: sortedEntries.map((entry) {
          final color = colors[colorIndex % colors.length];
          colorIndex++;
          final percentage = total > 0 ? (entry.value / total) : 0.0;

          return Padding(
            padding: const EdgeInsets.only(bottom: 20.0),
            child: Row(
              children: [
                Container(
                  width: 48, height: 48,
                  decoration: BoxDecoration(color: color.withAlpha(40), borderRadius: BorderRadius.circular(14)),
                  child: Center(child: Text(entry.key.substring(0, 1).toUpperCase(), style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 20))),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(entry.key, style: TextStyle(color: textColor, fontSize: 16, fontWeight: FontWeight.bold)),
                          Text('$currency ${entry.value.toStringAsFixed(2)}', style: TextStyle(color: textColor, fontSize: 16, fontWeight: FontWeight.bold)),
                        ],
                      ),
                      const SizedBox(height: 10),
                      LinearProgressIndicator(
                        value: percentage, backgroundColor: color.withAlpha(30), color: color, minHeight: 8, borderRadius: BorderRadius.circular(10),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildTransactionsList(List<TransactionItem> filteredTransactions, String currency, Color textColor, Color cardColor, CurrencyProvider currencyProvider) {
    //  transaction date sorting
    var sortedTx = List<TransactionItem>.from(filteredTransactions)..sort((a, b) => b.date.compareTo(a.date));
    
    return Container(
      decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(20)),
      child: Column(
        children: sortedTx.map((tx) {
          double convertedAmount = currencyProvider.convert(tx.amount);
          bool isExpense = tx.type == 'expense';
          return ListTile(
            leading: CircleAvatar(
              backgroundColor: isExpense ? Colors.redAccent.withAlpha(30) : Colors.greenAccent.withAlpha(30),
              child: Icon(isExpense ? Icons.arrow_downward : Icons.arrow_upward, color: isExpense ? Colors.redAccent : Colors.greenAccent, size: 20),
            ),
            title: Text(tx.category, style: TextStyle(color: textColor, fontWeight: FontWeight.bold)),
            subtitle: Text(DateFormat('dd MMM yyyy').format(tx.date), style: const TextStyle(color: Colors.grey, fontSize: 12)),
            trailing: Text(
              '${isExpense ? '-' : '+'}$currency ${convertedAmount.toStringAsFixed(2)}',
              style: TextStyle(color: isExpense ? Colors.redAccent : Colors.greenAccent, fontWeight: FontWeight.bold, fontSize: 16),
            ),
          );
        }).toList(),
      ),
    );
  }

 Widget _buildBudgetsList(BudgetProvider provider, CurrencyProvider currencyProvider, Color cardColor, Color textColor) {
    final budgets = provider.budgets;
    
    // if no budgets there 
    if (budgets.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(40),
        decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(20)),
        alignment: Alignment.center,
        child: Column(
          children: [
            Icon(Icons.account_balance_wallet, size: 60, color: Colors.grey.withAlpha(100)),
            const SizedBox(height: 16),
            const Text('No budgets created yet.', style: TextStyle(color: Colors.grey, fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text('Go to the Budget tab to set limits!', style: TextStyle(color: Colors.grey, fontSize: 12)),
          ],
        ),
      );
    }

    // budget list
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(20)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Active Budgets', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textColor)),
          const SizedBox(height: 24),
          ...budgets.keys.map((budgetName) {
            double limitInMYR = budgets[budgetName]!;
            double spentInMYR = provider.getSpentForBudget(budgetName);

            double limitDisplay = currencyProvider.convert(limitInMYR);
            double spentDisplay = currencyProvider.convert(spentInMYR);

            double percentage = limitDisplay > 0 ? (spentDisplay / limitDisplay) : 0;
            if (percentage > 1.0) percentage = 1.0; 

            Color progressColor = Colors.greenAccent;
            if (percentage >= 0.8) progressColor = Colors.redAccent; 
            else if (percentage >= 0.5) progressColor = Colors.orangeAccent; 

            // logic icons
            IconData catIcon = Icons.label_important;
            String nameLower = budgetName.toLowerCase();
            if (nameLower.contains('food') || nameLower.contains('burger')) catIcon = Icons.fastfood;
            else if (nameLower.contains('transport') || nameLower.contains('car') || nameLower.contains('trip')) catIcon = Icons.directions_car;
            else if (nameLower.contains('shop') || nameLower.contains('cloth') || nameLower.contains('tech') || nameLower.contains('phone')) catIcon = Icons.shopping_bag;
            else if (nameLower.contains('bill') || nameLower.contains('rent')) catIcon = Icons.receipt;
            else if (nameLower.contains('entertain') || nameLower.contains('movie') || nameLower.contains('party')) catIcon = Icons.movie;

            return Padding(
              padding: const EdgeInsets.only(bottom: 24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(catIcon, color: Theme.of(context).primaryColor),
                          const SizedBox(width: 10),
                          Text(budgetName, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: textColor)),
                        ],
                      ),
                      Text(
                        '${currencyProvider.symbol} ${spentDisplay.toStringAsFixed(0)} / ${limitDisplay.toStringAsFixed(0)}',
                        style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.grey, fontSize: 14),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: percentage,
                      minHeight: 10,
                      backgroundColor: Colors.grey.withAlpha(40),
                      valueColor: AlwaysStoppedAnimation<Color>(progressColor),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    percentage >= 1.0 
                        ? 'Limit exceeded!' 
                        : '${currencyProvider.symbol} ${(limitDisplay - spentDisplay).toStringAsFixed(2)} remaining',
                    style: TextStyle(
                      fontSize: 12, 
                      fontWeight: FontWeight.bold,
                      color: percentage >= 1.0 ? Colors.redAccent : Colors.grey
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
  
  
  Widget _buildStatCard(String title, String amount, IconData icon, Color iconColor, Color cardColor, Color textColor) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(20)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: iconColor, size: 28),
          const SizedBox(height: 12),
          Text(title, style: const TextStyle(color: Colors.grey, fontSize: 12)),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(amount, style: TextStyle(color: textColor, fontSize: 20, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}