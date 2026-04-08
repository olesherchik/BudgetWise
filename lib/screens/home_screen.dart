import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:marquee/marquee.dart'; 
import 'package:shared_preferences/shared_preferences.dart'; 
import '../models/transaction_item.dart'; 
import '../providers/budget_provider.dart';
import '../providers/currency_provider.dart';
import '../providers/gamification_provider.dart'; 
import '../screens/gamification_screen.dart'; 

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _userName = 'Boss';

  @override
  void initState() {
    super.initState();
    _loadUserName(); 
  }

  Future<void> _loadUserName() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _userName = prefs.getString('userName') ?? 'Boss';
    });
  }

  void _showCurrencyPicker(BuildContext context, CurrencyProvider provider) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return SafeArea(
          child: Wrap(
            children: provider.availableCurrencies.map((cur) {
              return ListTile(
                leading: Text(cur, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.blueAccent)),
                title: Text(provider.currencyNames[cur]!, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                trailing: provider.symbol == cur ? const Icon(Icons.check_circle, color: Colors.blueAccent) : null,
                onTap: () {
                  provider.setCurrency(cur);
                  Navigator.pop(context);
                },
              );
            }).toList(),
          ),
        );
      },
    );
  }

  void _confirmDelete(BuildContext context, TransactionItem tx, BudgetProvider provider) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(context).cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Delete Transaction?', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
        content: Text('Are you sure you want to delete this ${tx.type}? This action cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel', style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () {
              provider.deleteTransaction(tx.id);
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Transaction deleted', style: TextStyle(color: Colors.white)), backgroundColor: Colors.redAccent),
              );
            },
            child: const Text('Delete', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _showQuickEditDialog(BuildContext context, TransactionItem tx) {
    final budgetProvider = Provider.of<BudgetProvider>(context, listen: false);
    final currencyProvider = Provider.of<CurrencyProvider>(context, listen: false);

    double displayAmount = currencyProvider.convert(tx.amount);

    final amountController = TextEditingController(text: displayAmount.toStringAsFixed(2));
    final categoryController = TextEditingController(text: tx.category);
    final noteController = TextEditingController(text: tx.note);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true, 
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom, 
            left: 20, right: 20, top: 20
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Edit Transaction', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black)),
              const SizedBox(height: 20),
              TextField(
                controller: amountController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'Amount (${currencyProvider.symbol})',
                  filled: true,
                  prefixIcon: const Icon(Icons.attach_money, color: Colors.blueAccent),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: categoryController,
                decoration: InputDecoration(
                  labelText: 'Category',
                  filled: true,
                  prefixIcon: const Icon(Icons.category, color: Colors.blueAccent),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: noteController,
                decoration: InputDecoration(
                  labelText: 'Notes',
                  filled: true,
                  prefixIcon: const Icon(Icons.notes, color: Colors.blueAccent),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: tx.type == 'expense' ? Colors.blueAccent : Colors.green,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))
                  ),
                  onPressed: () {
                    double newDisplayAmount = double.tryParse(amountController.text) ?? displayAmount;
                    double newAmountMYR = currencyProvider.convertToMYR(newDisplayAmount);

                    final updatedTx = TransactionItem(
                      id: tx.id,
                      amount: newAmountMYR, 
                      category: categoryController.text.trim(),
                      type: tx.type,
                      date: tx.date,
                      note: noteController.text.trim(),
                      budgetName: tx.budgetName,
                    );
                    
                    budgetProvider.updateTransaction(updatedTx);
                    Navigator.pop(ctx);
                    
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Transaction updated!', style: TextStyle(color: Colors.white)), backgroundColor: Colors.green),
                    );
                  },
                  child: const Text('Save Changes', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                )
              ),
              const SizedBox(height: 20),
            ]
          )
        );
      }
    );
  }

  @override
  Widget build(BuildContext context) {
    final budgetProvider = Provider.of<BudgetProvider>(context);
    final currencyProvider = Provider.of<CurrencyProvider>(context);
    final gamiProvider = Provider.of<GamificationProvider>(context); 
    
    final String currency = currencyProvider.symbol;

    double totalIncome = 0;
    double totalExpense = 0;
    for (var tx in budgetProvider.transactions) {
      if (tx.type == 'income') {
        totalIncome += tx.amount;
      } else {
        totalExpense += tx.amount;
      }
    }
    double balance = totalIncome - totalExpense;

    double displayBalance = currencyProvider.convert(balance);
    double displayIncome = currencyProvider.convert(totalIncome);
    double displayExpense = currencyProvider.convert(totalExpense);

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : Colors.black;
    final cardColor = Theme.of(context).cardColor;

    return Scaffold(
      appBar: AppBar(
        centerTitle: false, 
        elevation: 0,
        title: Padding(
          padding: const EdgeInsets.only(left: 4.0), 
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start, 
            children: [
              Text(
                'Hello, $_userName!', 
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 24, color: textColor)
              ),
              const Text(
                'BudgetWise', 
                style: TextStyle(fontSize: 13, color: Colors.grey, fontWeight: FontWeight.w600, letterSpacing: 0.5)
              ),
            ],
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: ActionChip(
              label: Text(currency, style: TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 16)),
              backgroundColor: cardColor,
              onPressed: () => _showCurrencyPicker(context, currencyProvider),
            ),
          )
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 10), 

            // profile
            GestureDetector(
              onTap: () {
                Navigator.push(context, MaterialPageRoute(builder: (context) => const GamificationScreen()));
              },
              child: Container(
                margin: const EdgeInsets.only(bottom: 20),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.amberAccent.withAlpha(50), width: 1.5),
                  boxShadow: [BoxShadow(color: Colors.amberAccent.withAlpha(10), blurRadius: 10, offset: const Offset(0, 4))],
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: Colors.amberAccent, 
                              radius: 22, 
                              child: Text(gamiProvider.getAvatarIcon(gamiProvider.currentAvatar), style: const TextStyle(fontSize: 22))
                            ),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(gamiProvider.rankName, style: TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 16)),
                                Row(
                                  children: [
                                    Text('Level ${gamiProvider.level}', style: const TextStyle(color: Colors.grey, fontSize: 13, fontWeight: FontWeight.bold)),
                                    const SizedBox(width: 8),
                                    const Text('•', style: TextStyle(color: Colors.grey)),
                                    const SizedBox(width: 8),
                                    const Text('💰 ', style: TextStyle(fontSize: 12)),
                                    Text('${gamiProvider.coins}', style: const TextStyle(color: Colors.amberAccent, fontSize: 13, fontWeight: FontWeight.bold)),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: gamiProvider.streakFreezes > 0 ? Colors.blueAccent.withAlpha(30) : Colors.orangeAccent.withAlpha(30), 
                            borderRadius: BorderRadius.circular(20)
                          ),
                          child: Row(
                            children: [
                              Text(gamiProvider.streakFreezes > 0 ? '❄️' : '🔥', style: const TextStyle(fontSize: 16)),
                              const SizedBox(width: 6),
                              Text('${gamiProvider.streakDays} Days', style: TextStyle(color: gamiProvider.streakFreezes > 0 ? Colors.blueAccent : Colors.orangeAccent, fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: LinearProgressIndicator(
                              value: (gamiProvider.xp % 100) / 100.0, 
                              backgroundColor: Colors.grey.withAlpha(40),
                              valueColor: const AlwaysStoppedAnimation<Color>(Colors.amberAccent),
                              minHeight: 8,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text('${100 - (gamiProvider.xp % 100)} XP to Lvl ${gamiProvider.level + 1}', style: const TextStyle(color: Colors.grey, fontSize: 11, fontWeight: FontWeight.bold)),
                      ],
                    )
                  ],
                ),
              ),
            ),

            // currency lane 
            Container(
              height: 36, 
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: cardColor, 
                borderRadius: BorderRadius.circular(12), 
                boxShadow: [BoxShadow(color: Colors.black.withAlpha(10), blurRadius: 8, offset: const Offset(0, 3))],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Consumer<CurrencyProvider>(
                  builder: (context, currencyProvider, child) {
                    String tickerText = '';
                    if (currencyProvider.isLoading) {
                      tickerText = '🔄 Fetching live rates... Please wait...';
                    } else if (currencyProvider.rates.isEmpty) {
                      tickerText = '⚠️ Offline mode: Showing last saved rates.';
                    } else {
                      tickerText = '🌐 CURRENCY RATES (1 RM =)   •   '
                          '🇹🇭 ${currencyProvider.rates['THB']?.toStringAsFixed(2)} ฿   •   '
                          '🇸🇬 ${currencyProvider.rates['SGD']?.toStringAsFixed(3)} S\$   •   '
                          '🇮🇩 ${currencyProvider.rates['IDR']?.toStringAsFixed(0)} Rp   •   '
                          '🇰🇿 ${currencyProvider.rates['KZT']?.toStringAsFixed(2)} ₸   •   '
                          '🇺🇸 ${currencyProvider.rates['USD']?.toStringAsFixed(2)} \$   •   '
                          '🇪🇺 ${currencyProvider.rates['EUR']?.toStringAsFixed(2)} €   •   ';
                    }
                    return Marquee(
                      text: tickerText,
                      style: TextStyle(fontWeight: FontWeight.w600, color: textColor, fontSize: 14),
                      scrollAxis: Axis.horizontal, crossAxisAlignment: CrossAxisAlignment.center, blankSpace: 40.0, velocity: 35.0, startPadding: 10.0,
                    );
                  },
                ),
              ),
            ),

            // balance
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: gamiProvider.activeGoldCard
                    ? const LinearGradient(colors: [Color(0xFFFFD700), Color(0xFFFFA500)], begin: Alignment.topLeft, end: Alignment.bottomRight) 
                    : const LinearGradient(colors: [Colors.blueAccent, Colors.cyan], begin: Alignment.topLeft, end: Alignment.bottomRight), 
                borderRadius: BorderRadius.circular(24),
                boxShadow: gamiProvider.activeGoldCard 
                    ? [BoxShadow(color: Colors.amberAccent.withAlpha(50), blurRadius: 15, offset: const Offset(0, 5))]
                    : [],
              ),
              child: Column(
                children: [
                  const Text('Total Balance', style: TextStyle(color: Colors.white70, fontSize: 16)),
                  const SizedBox(height: 8),
                  Text('$currency ${displayBalance.toStringAsFixed(2)}', style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildIncomeExpense('Income', displayIncome, Icons.arrow_downward, Colors.greenAccent, currency),
                      _buildIncomeExpense('Expense', displayExpense, Icons.arrow_upward, Colors.redAccent, currency),
                    ],
                  )
                ],
              ),
            ),
            const SizedBox(height: 14),
            Text('Recent Transactions', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textColor)),
            const SizedBox(height: 14),
            
            // transaction list
            Expanded(
              child: budgetProvider.transactions.isEmpty 
                ? const Center(child: Text('No transactions yet.', style: TextStyle(color: Colors.grey)))
                : ListView.builder(
                    itemCount: budgetProvider.transactions.length,
                    itemBuilder: (context, index) {
                      final tx = budgetProvider.transactions[index];
                      final isIncome = tx.type == 'income';
                      double displayTxAmount = currencyProvider.convert(tx.amount);

                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(16)),
                        child: Theme(
                          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                          child: ExpansionTile(
                            leading: CircleAvatar(
                              backgroundColor: isIncome ? Colors.green.withAlpha(50) : Colors.redAccent.withAlpha(50),
                              child: Icon(isIncome ? Icons.account_balance_wallet : Icons.shopping_bag, color: isIncome ? Colors.green : Colors.redAccent),
                            ),
                            title: Text(tx.category, style: TextStyle(fontWeight: FontWeight.bold, color: textColor)),
                            subtitle: Text(DateFormat('MMM dd, yyyy').format(tx.date), style: const TextStyle(color: Colors.grey, fontSize: 12)),
                            trailing: Text(
                              '${isIncome ? '+' : '-'} $currency ${displayTxAmount.toStringAsFixed(2)}',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: isIncome ? Colors.green : Colors.redAccent),
                            ),
                            childrenPadding: const EdgeInsets.only(left: 20, right: 20, bottom: 16),
                            children: [
                              Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  tx.note.isNotEmpty ? '📝 Note: ${tx.note}' : '📝 No notes attached',
                                  style: TextStyle(color: textColor.withAlpha(200), fontSize: 14, fontStyle: FontStyle.italic),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  TextButton.icon(
                                    onPressed: () => _showQuickEditDialog(context, tx),
                                    icon: const Icon(Icons.edit, color: Colors.blueAccent, size: 20),
                                    label: const Text('Edit', style: TextStyle(color: Colors.blueAccent)),
                                  ),
                                  const SizedBox(width: 8),
                                  TextButton.icon(
                                    onPressed: () => _confirmDelete(context, tx, budgetProvider),
                                    icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20),
                                    label: const Text('Delete', style: TextStyle(color: Colors.redAccent)),
                                  ),
                                ],
                              )
                            ],
                          ),
                        ),
                      );
                    },
                  ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildIncomeExpense(String label, double amount, IconData icon, Color color, String currency) {
    return Row(
      children: [
        CircleAvatar(backgroundColor: Colors.white24, radius: 16, child: Icon(icon, color: color, size: 18)),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
            Text('$currency ${amount.toStringAsFixed(2)}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ],
        )
      ],
    );
  }
}