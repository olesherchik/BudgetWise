import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import '../providers/budget_provider.dart';
import '../providers/currency_provider.dart';
import '../models/transaction_item.dart';

class BudgetDetailsScreen extends StatefulWidget {
  final String initialBudgetName;
  
  const BudgetDetailsScreen({super.key, required this.initialBudgetName});

  @override
  State<BudgetDetailsScreen> createState() => _BudgetDetailsScreenState();
}

class _BudgetDetailsScreenState extends State<BudgetDetailsScreen> {
  late String budgetName;

  @override
  void initState() {
    super.initState();
    budgetName = widget.initialBudgetName;
  }

  //  budget edit window
  void _editBudgetDialog(BuildContext context, double currentLimitInMYR) {
    final provider = Provider.of<BudgetProvider>(context, listen: false);
    final curProvider = Provider.of<CurrencyProvider>(context, listen: false);
    
    final nameController = TextEditingController(text: budgetName);
    //currency limit from overflow
    double currentDisplayLimit = curProvider.convert(currentLimitInMYR);
    final amountController = TextEditingController(text: currentDisplayLimit.toStringAsFixed(2));

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(context).cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Edit Budget', style: TextStyle(fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: InputDecoration(labelText: 'Budget Name', border: OutlineInputBorder(borderRadius: BorderRadius.circular(15))),
            ),
            const SizedBox(height: 15),
            TextField(
              controller: amountController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Limit Amount (${curProvider.symbol})',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel', style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.blueAccent),
            onPressed: () {
              if (nameController.text.isNotEmpty && amountController.text.isNotEmpty) {
                  double enteredAmount = double.parse(amountController.text);
                  double amountInMYR = curProvider.convertToMYR(enteredAmount); // show in myr
                  String newName = nameController.text.trim();
                  
                  provider.updateBudget(budgetName, newName, amountInMYR);
                  setState(() => budgetName = newName); // new name 
                  Navigator.pop(ctx);
              }
            },
            child: const Text('Save', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // transaction edit
  void _editTransactionDialog(BuildContext context, TransactionItem tx) {
    final provider = Provider.of<BudgetProvider>(context, listen: false);
    final curProvider = Provider.of<CurrencyProvider>(context, listen: false);
    
    double displayAmount = curProvider.convert(tx.amount);
    final amountController = TextEditingController(text: displayAmount.toStringAsFixed(2));
    final noteController = TextEditingController(text: tx.note);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(context).cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Edit Transaction', style: TextStyle(fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: amountController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(labelText: 'Amount (${curProvider.symbol})', border: OutlineInputBorder(borderRadius: BorderRadius.circular(15))),
            ),
            const SizedBox(height: 15),
            TextField(
              controller: noteController,
              decoration: InputDecoration(labelText: 'Note', border: OutlineInputBorder(borderRadius: BorderRadius.circular(15))),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel', style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.blueAccent),
            onPressed: () {
              if (amountController.text.isNotEmpty) {
                double enteredAmount = double.parse(amountController.text);
                double amountInMYR = curProvider.convertToMYR(enteredAmount);
                
                // updated copy transaction
                final updatedTx = TransactionItem(
                  id: tx.id,
                  amount: amountInMYR,
                  category: tx.category,
                  budgetName: tx.budgetName,
                  type: tx.type,
                  date: tx.date,
                  note: noteController.text,
                );
                provider.updateTransaction(updatedTx);
                Navigator.pop(ctx);
              }
            },
            child: const Text('Save', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<BudgetProvider>(context);
    final currencyProvider = Provider.of<CurrencyProvider>(context);
    
    
   
  // if budget is deleted or edited
    if (!provider.budgets.containsKey(budgetName)) {
      return Scaffold(
        appBar: AppBar(elevation: 0, backgroundColor: Colors.transparent),
        body: const Center(
          child: Text('This budget was deleted or renamed.', style: TextStyle(color: Colors.grey)),
        ),
      );
    }

    double limitInMYR = provider.budgets[budgetName]!;
    double spentInMYR = provider.getSpentForBudget(budgetName);
    
    double limitDisplay = currencyProvider.convert(limitInMYR);
    double spentDisplay = currencyProvider.convert(spentInMYR);
    double percentage = limitDisplay > 0 ? (spentDisplay / limitDisplay) : 0;
    if (percentage > 1.0) percentage = 1.0; 
    
    Color progressColor = percentage >= 0.8 ? Colors.redAccent : (percentage >= 0.5 ? Colors.orangeAccent : Colors.greenAccent);

    // transaction from this budget only
    List<TransactionItem> budgetTransactions = provider.transactions.where((t) => t.budgetName == budgetName).toList();
    // sort new to old
    budgetTransactions.sort((a, b) => b.date.compareTo(a.date));

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : Colors.black;

    return Scaffold(
      appBar: AppBar(
        title: Text(budgetName, style: const TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.edit, color: Colors.blueAccent),
            onPressed: () => _editBudgetDialog(context, limitInMYR),
          )
        ],
      ),
      body: Column(
        children: [
          // header with budget statistic
          Container(
            padding: const EdgeInsets.all(20),
            margin: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(20)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Budget Progress', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.grey)),
                    Text('${currencyProvider.symbol} ${spentDisplay.toStringAsFixed(0)} / ${limitDisplay.toStringAsFixed(0)}', style: TextStyle(fontWeight: FontWeight.bold, color: textColor, fontSize: 16)),
                  ],
                ),
                const SizedBox(height: 16),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(value: percentage, minHeight: 12, backgroundColor: Colors.grey.withAlpha(50), valueColor: AlwaysStoppedAnimation<Color>(progressColor)),
                ),
                const SizedBox(height: 8),
                Text(
                  percentage >= 1.0 ? 'Limit exceeded!' : '${currencyProvider.symbol} ${(limitDisplay - spentDisplay).toStringAsFixed(2)} remaining',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: percentage >= 1.0 ? Colors.redAccent : progressColor),
                ),
              ],
            ),
          ),
          
          // transaction list
          Expanded(
            child: budgetTransactions.isEmpty
              ? const Center(child: Text('No transactions in this budget yet.', style: TextStyle(color: Colors.grey)))
              : ListView.builder(
                  itemCount: budgetTransactions.length,
                  itemBuilder: (context, index) {
                    final tx = budgetTransactions[index];
                    double txAmountDisplay = currencyProvider.convert(tx.amount);

                    return Slidable(
                      key: ValueKey(tx.id),
                      endActionPane: ActionPane(
                        motion: const DrawerMotion(),
                        extentRatio: 0.25,
                        children: [
                          SlidableAction(
                            onPressed: (context) => provider.deleteTransaction(tx.id),
                            backgroundColor: Colors.redAccent,
                            foregroundColor: Colors.white,
                            icon: Icons.delete,
                            label: 'Delete',
                          ),
                        ],
                      ),
                      child: ListTile(
                        onTap: () => _editTransactionDialog(context, tx), // edit
                        leading: CircleAvatar(
                          backgroundColor: Colors.blueAccent.withAlpha(50),
                          child: const Icon(Icons.receipt_long, color: Colors.blueAccent),
                        ),
                        title: Text(tx.category, style: TextStyle(color: textColor, fontWeight: FontWeight.bold)),
                        subtitle: Text('${DateFormat('dd MMM').format(tx.date)} • ${tx.note.isNotEmpty ? tx.note : 'No note'}', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                        trailing: Text('- ${currencyProvider.symbol} ${txAmountDisplay.toStringAsFixed(2)}', style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold, fontSize: 16)),
                      ),
                    );
                  },
                ),
          ),
        ],
      ),
    );
  }
}