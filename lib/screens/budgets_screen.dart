import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_slidable/flutter_slidable.dart'; 
import '../providers/budget_provider.dart';
import '../providers/currency_provider.dart';
import 'budget_details_screen.dart'; 

class BudgetsScreen extends StatefulWidget {
  const BudgetsScreen({super.key});

  @override
  State<BudgetsScreen> createState() => _BudgetsScreenState();
}

class _BudgetsScreenState extends State<BudgetsScreen> {
  
  void _showAddBudgetDialog(BuildContext context) {
    final provider = Provider.of<BudgetProvider>(context, listen: false);
    final nameController = TextEditingController();   
    final amountController = TextEditingController(); 

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(context).cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Add New Budget', style: TextStyle(fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: InputDecoration(
                labelText: 'Budget Name',
                hintText: 'e.g. Salary, Savings...', 
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
              ),
            ),
            const SizedBox(height: 15),
            TextField(
              controller: amountController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Limit Amount',
                prefixIcon: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12.0),
                  child: Consumer<CurrencyProvider>(
                    builder: (context, currencyProvider, child) {
                      return InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () {
                          showModalBottomSheet(
                            context: context,
                            backgroundColor: Theme.of(context).cardColor,
                            builder: (ctx) => SafeArea(
                              child: Wrap(
                                children: currencyProvider.availableCurrencies.map((cur) {
                                  return ListTile(
                                    leading: Text(cur, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.blueAccent)),
                                    title: Text(currencyProvider.currencyNames[cur]!, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                                    onTap: () {
                                      currencyProvider.setCurrency(cur);
                                      Navigator.pop(ctx);
                                    },
                                  );
                                }).toList(),
                              ),
                            ),
                          );
                        },
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '${currencyProvider.symbol} ▾', 
                              style: const TextStyle(color: Colors.blueAccent, fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      );
                    }
                  ),
                ),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.blueAccent),
            onPressed: () {
              if (nameController.text.isNotEmpty && amountController.text.isNotEmpty) {
                  double enteredAmount = double.parse(amountController.text);
                  final curProvider = Provider.of<CurrencyProvider>(context, listen: false);
                  double amountInMYR = curProvider.convertToMYR(enteredAmount);
                  
                  provider.addBudget(nameController.text.trim(), amountInMYR);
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
    final budgets = provider.budgets; 
    final currencyProvider = Provider.of<CurrencyProvider>(context);

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : Colors.black;
    final cardColor = Theme.of(context).cardColor;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Budgets & Limits', style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        elevation: 0,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddBudgetDialog(context),
        icon: const Icon(Icons.add),
        label: const Text('Add New Budget'),
        backgroundColor: Colors.blueAccent,
        foregroundColor: Colors.white,
      ),
      body: budgets.isEmpty 
          ? const Center(
              child: Text(
                'No budgets yet.\nTap the button below to add one.', 
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey, fontSize: 16),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.only(left: 16.0, right: 16.0, top: 16.0, bottom: 80.0),
              itemCount: budgets.keys.length,
              itemBuilder: (context, index) {
                String budgetName = budgets.keys.elementAt(index);
                
                double limitInMYR = budgets[budgetName]!;
                double spentInMYR = provider.getSpentForBudget(budgetName);
            
                double limitDisplay = currencyProvider.convert(limitInMYR);
                double spentDisplay = currencyProvider.convert(spentInMYR);

                double percentage = limitDisplay > 0 ? (spentDisplay / limitDisplay) : 0;
                if (percentage > 1.0) percentage = 1.0; 

                Color progressColor = Colors.greenAccent;
                if (percentage >= 0.8) progressColor = Colors.redAccent; 
                else if (percentage >= 0.5) progressColor = Colors.orangeAccent; 

                IconData catIcon = Icons.label_important;
                String nameLower = budgetName.toLowerCase();
                if (nameLower.contains('food') || nameLower.contains('burger')) catIcon = Icons.fastfood;
                else if (nameLower.contains('transport') || nameLower.contains('car') || nameLower.contains('trip')) catIcon = Icons.directions_car;
                else if (nameLower.contains('shop') || nameLower.contains('cloth') || nameLower.contains('tech') || nameLower.contains('phone')) catIcon = Icons.shopping_bag;
                else if (nameLower.contains('bill') || nameLower.contains('rent')) catIcon = Icons.receipt;
                else if (nameLower.contains('entertain') || nameLower.contains('movie') || nameLower.contains('party')) catIcon = Icons.movie;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Slidable(
                    key: ValueKey(budgetName),
                    endActionPane: ActionPane(
                      motion: const DrawerMotion(), 
                      extentRatio: 0.3, 
                      children: [
                        SlidableAction(
                          onPressed: (context) {
                            showDialog(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                backgroundColor: cardColor,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                                title: const Text('Delete Budget?'),
                                content: Text('Are you sure you want to delete your budget "$budgetName"?', style: TextStyle(color: textColor)),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(ctx), 
                                    child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
                                  ),
                                  ElevatedButton(
                                    style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
                                    onPressed: () {
                                      provider.deleteBudget(budgetName); 
                                      Navigator.pop(ctx);
                                    },
                                    child: const Text('Delete', style: TextStyle(color: Colors.white)),
                                  ),
                                ],
                              ),
                            );
                          },
                          backgroundColor: Colors.redAccent,
                          foregroundColor: Colors.white,
                          icon: Icons.delete,
                          label: 'Delete',
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ],
                    ),
                    
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () {
                        // details screen
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => BudgetDetailsScreen(initialBudgetName: budgetName),
                          ),
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: cardColor,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(color: Colors.black.withAlpha(10), blurRadius: 10, offset: const Offset(0, 5))
                          ]
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Icon(catIcon, color: Colors.blueAccent),
                                    const SizedBox(width: 10),
                                    Text(budgetName, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textColor)),
                                  ],
                                ),
                                Text(
                                  '${currencyProvider.symbol} ${spentDisplay.toStringAsFixed(0)} / ${currencyProvider.symbol} ${limitDisplay.toStringAsFixed(0)}',
                                  style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.grey),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: LinearProgressIndicator(
                                value: percentage,
                                minHeight: 12,
                                backgroundColor: Colors.grey.withAlpha(50),
                                valueColor: AlwaysStoppedAnimation<Color>(progressColor),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              percentage >= 1.0 
                                  ? 'Limit exceeded!' 
                                  : '${currencyProvider.symbol} ${(limitDisplay - spentDisplay).toStringAsFixed(2)} remaining',
                              style: TextStyle(
                                fontSize: 12, 
                                color: percentage >= 1.0 ? Colors.redAccent : Colors.grey
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}