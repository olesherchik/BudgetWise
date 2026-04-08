import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../providers/theme_provider.dart';
import '../providers/currency_provider.dart';
import '../providers/budget_provider.dart'; 
import '../services/notification_service.dart'; 
import '../main.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _alertsEnabled = false;
  TimeOfDay _alertTime = const TimeOfDay(hour: 20, minute: 0); 

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  // on off and time
  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _alertsEnabled = prefs.getBool('alertsEnabled') ?? false;
      int hour = prefs.getInt('alertHour') ?? 20;
      int minute = prefs.getInt('alertMinute') ?? 0;
      _alertTime = TimeOfDay(hour: hour, minute: minute);
    });
  }

  // on off push with time
  Future<void> _toggleAlerts(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _alertsEnabled = value;
    });
    await prefs.setBool('alertsEnabled', value);

    if (value) {
      // time to notification
      await NotificationService.scheduleDailyNotifications(hour: _alertTime.hour, minute: _alertTime.minute);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Alerts set for ${_alertTime.format(context)} daily!'), backgroundColor: Colors.green),
        );
      }
    } else {
      await NotificationService.cancelAll();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Daily alerts disabled.'), backgroundColor: Colors.grey),
        );
      }
    }
  }

  // notification time 
  Future<void> _selectAlertTime(BuildContext context) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _alertTime,
      builder: (context, child) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: isDark 
              ? const ColorScheme.dark(primary: Colors.orange, onPrimary: Colors.white, surface: Color(0xFF1C1C23), onSurface: Colors.white)
              : const ColorScheme.light(primary: Colors.orange, onPrimary: Colors.white, surface: Colors.white, onSurface: Colors.black),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && picked != _alertTime) {
      setState(() {
        _alertTime = picked;
      });
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('alertHour', picked.hour);
      await prefs.setInt('alertMinute', picked.minute);

      if (_alertsEnabled) {
        await NotificationService.scheduleDailyNotifications(hour: picked.hour, minute: picked.minute);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Time updated to ${picked.format(context)}!'), backgroundColor: Colors.green),
          );
        }
      }
    }
  }

  // instuctions
  void _showInstructionsDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(context).cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.menu_book, color: Colors.blueAccent),
            SizedBox(width: 10),
            Text('App Guide', style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        content: const SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('AI Receipt Scanner', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.purpleAccent)),
              Text('Tap the scan button when adding a transaction to auto-fill the amount and category from a photo.', style: TextStyle(fontSize: 14)),
              SizedBox(height: 15),
              Text('Ask AI Guru', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.purpleAccent)),
              Text('Go to the Analytics tab and press "Ask AI Guru" for personalized financial roasts and tips based on your spending.', style: TextStyle(fontSize: 14)),
              SizedBox(height: 15),
              Text('Gamification & Streaks', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.orangeAccent)),
              Text('Add transactions daily to keep your streak alive. Earn XP to level up from Novice Saver to Budget Guru!', style: TextStyle(fontSize: 14)),
              SizedBox(height: 15),
              Text('Budgets & Limits', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blueAccent)),
              Text('Create limits for specific categories (e.g. "Trip to KL") on the Budgets tab. Link your expenses to track your progress.', style: TextStyle(fontSize: 14)),
            ],
          ),
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.blueAccent, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Awesome!', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
  // add categor and budgets from settings
  void _showAddCategoryDialog(BuildContext context) {
    final catController = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(context).cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Add Category', style: TextStyle(fontWeight: FontWeight.bold)),
        content: TextField(
          controller: catController,
          decoration: InputDecoration(
            hintText: 'Category Name',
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
                Provider.of<BudgetProvider>(context, listen: false).addCategory(catController.text.trim());
                Navigator.pop(ctx);
              }
            },
            child: const Text('Add', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showAddBudgetDialog(BuildContext context) {
    final nameController = TextEditingController();
    final amountController = TextEditingController();
    final curProvider = Provider.of<CurrencyProvider>(context, listen: false);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(context).cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Add Budget', style: TextStyle(fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: InputDecoration(
                labelText: 'Budget Name',
                filled: true,
                fillColor: Theme.of(context).scaffoldBackgroundColor,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 15),
            TextField(
              controller: amountController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Limit (${curProvider.symbol})',
                filled: true,
                fillColor: Theme.of(context).scaffoldBackgroundColor,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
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
                double amountInMYR = curProvider.convertToMYR(enteredAmount);
                Provider.of<BudgetProvider>(context, listen: false).addBudget(nameController.text.trim(), amountInMYR);
                Navigator.pop(ctx);
              }
            },
            child: const Text('Save', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
  // manage categ and budgets 
  void _showManageCategories() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Consumer<BudgetProvider>(
        builder: (context, provider, child) {
          return SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Padding(
                  padding: EdgeInsets.all(16.0),
                  child: Text('Manage Categories', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                ),
                Expanded(
                  child: ListView.builder(
                    itemCount: provider.categories.length,
                    itemBuilder: (context, index) {
                      final category = provider.categories[index];
                      return ListTile(
                        leading: const Icon(Icons.label_outline, color: Colors.blueAccent),
                        title: Text(category),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                          onPressed: () => provider.deleteCategory(category),
                        ),
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(minimumSize: const Size(double.infinity, 50), side: const BorderSide(color: Colors.blueAccent), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))),
                    icon: const Icon(Icons.add, color: Colors.blueAccent),
                    label: const Text('Add Category', style: TextStyle(color: Colors.blueAccent, fontWeight: FontWeight.bold)),
                    onPressed: () => _showAddCategoryDialog(context),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 50), backgroundColor: Colors.blueAccent, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))),
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Done', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                )
              ],
            ),
          );
        },
      ),
    );
  }

  void _showManageBudgets() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Consumer<BudgetProvider>(
        builder: (context, provider, child) {
          final budgets = provider.budgets.keys.toList();
          return SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Padding(
                  padding: EdgeInsets.all(16.0),
                  child: Text('Manage Budgets', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                ),
                budgets.isEmpty
                    ? const Padding(padding: EdgeInsets.all(20), child: Text("No budgets available.", style: TextStyle(color: Colors.grey)))
                    : Expanded(
                        child: ListView.builder(
                          itemCount: budgets.length,
                          itemBuilder: (context, index) {
                            final budgetName = budgets[index];
                            return ListTile(
                              leading: const Icon(Icons.account_balance_wallet, color: Colors.teal),
                              title: Text(budgetName),
                              trailing: IconButton(
                                icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                                onPressed: () => provider.deleteBudget(budgetName),
                              ),
                            );
                          },
                        ),
                      ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(minimumSize: const Size(double.infinity, 50), side: const BorderSide(color: Colors.teal), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))),
                    icon: const Icon(Icons.add, color: Colors.teal),
                    label: const Text('Add Budget', style: TextStyle(color: Colors.teal, fontWeight: FontWeight.bold)),
                    onPressed: () => _showAddBudgetDialog(context),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 50), backgroundColor: Colors.teal, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))),
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Done', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                )
              ],
            ),
          );
        },
      ),
    );
  }

  void _showResetDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(context).cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Reset All Data?', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.redAccent)),
        content: const Text('This will permanently delete all your transactions, budgets, and custom categories. You will need to restart the app.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel', style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () async {
              final prefs = await SharedPreferences.getInstance();
              await prefs.clear(); 
              Navigator.pop(ctx);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Data cleared! Please fully close and restart the app.'), backgroundColor: Colors.redAccent, duration: Duration(seconds: 5)),
                );
              }
            },
            child: const Text('DELETE ALL', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _buildLeadingIcon(IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(color: color.withAlpha(40), borderRadius: BorderRadius.circular(10)),
      child: Icon(icon, color: color, size: 22),
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final currencyProvider = Provider.of<CurrencyProvider>(context);
    final isDark = themeProvider.isDarkMode;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings', style: TextStyle(fontWeight: FontWeight.bold)), centerTitle: true, elevation: 0),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          
          // preferences list
          const Padding(padding: EdgeInsets.only(left: 8, bottom: 8), child: Text('PREFERENCES', style: TextStyle(color: Colors.grey, fontSize: 12, fontWeight: FontWeight.bold))),
          Container(
            decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(20)),
            child: Column(
              children: [

                Divider(color: Colors.grey.withAlpha(50), height: 1, indent: 55),
                ListTile(
                  leading: _buildLeadingIcon(Icons.person, Colors.purpleAccent),
                  title: const Text('Edit Profile Name'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
                  onTap: () async {
                    final prefs = await SharedPreferences.getInstance();
                    String currentName = prefs.getString('userName') ?? 'Boss';
                    TextEditingController editNameCtrl = TextEditingController(text: currentName);

                    showDialog(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        backgroundColor: Theme.of(context).cardColor,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                        title: const Text('Change Name'),
                        content: TextField(
                          controller: editNameCtrl,
                          decoration: InputDecoration(
                            hintText: 'Enter your name',
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
                          ),
                        ),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(backgroundColor: Colors.blueAccent),
                            onPressed: () async {
                              if (editNameCtrl.text.trim().isNotEmpty) {
                                await prefs.setString('userName', editNameCtrl.text.trim());
                                if (context.mounted) {
                                  Navigator.pop(ctx);
                                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Name updated! Restarting...'), backgroundColor: Colors.green));
                                  Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const BudgetWiseApp()));
                                }
                              }
                            },
                            child: const Text('Save', style: TextStyle(color: Colors.white)),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                Divider(color: Colors.grey.withAlpha(50), height: 1, indent: 55),

                ListTile(
                  leading: _buildLeadingIcon(Icons.dark_mode, Colors.indigoAccent),
                  title: const Text('Dark Mode'),
                  trailing: Switch.adaptive(value: isDark, activeTrackColor: Colors.indigoAccent, onChanged: (val) => themeProvider.toggleTheme(val)),
                ),
                Divider(color: Colors.grey.withAlpha(50), height: 1, indent: 55), 
                
                // on off tumblers
                ListTile(
                  leading: _buildLeadingIcon(Icons.notifications_active, Colors.orange),
                  title: const Text('Daily Budget Alerts'),
                  trailing: Switch.adaptive(value: _alertsEnabled, activeTrackColor: Colors.orange, onChanged: _toggleAlerts),
                ),
                
                // only if on 
                if (_alertsEnabled) ...[
                  Divider(color: Colors.grey.withAlpha(50), height: 1, indent: 55),
                  ListTile(
                    leading: _buildLeadingIcon(Icons.access_time, Colors.orangeAccent),
                    title: const Text('Alert Time'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_alertTime.format(context), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        const SizedBox(width: 8),
                        const Icon(Icons.arrow_forward_ios, size: 14),
                      ],
                    ),
                    onTap: () => _selectAlertTime(context),
                  ),
                ],
                
              //chart type
                  Divider(color: Colors.grey.withAlpha(50), height: 1, indent: 55),
                  ListTile(
                  leading: _buildLeadingIcon(Icons.pie_chart, Colors.blueAccent), 
                  title: const Text('Overview Chart Type'), 
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                    decoration: BoxDecoration(color: Colors.blueAccent.withAlpha(20), borderRadius: BorderRadius.circular(10)),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: Provider.of<ThemeProvider>(context).chartType,
                        dropdownColor: Theme.of(context).cardColor,
                        style: const TextStyle(color: Colors.blueAccent, fontWeight: FontWeight.bold),
                        items: ['Pie', 'Bar'].map((e) => DropdownMenuItem(value: e, child: Text('$e Chart'))).toList(),
                        onChanged: (val) {
                          if (val != null) {
                            Provider.of<ThemeProvider>(context, listen: false).setChartType(val);
                          }
                        },
                      ),
                    ),
                  ),
                ),
                Divider(color: Colors.grey.withAlpha(50), height: 1, indent: 55), 

                ListTile(
                  leading: _buildLeadingIcon(Icons.monetization_on, Colors.green),
                  title: const Text('Default Currency'),
                  subtitle: Text('${currencyProvider.symbol} - ${currencyProvider.fullName}', style: const TextStyle(fontSize: 12)),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 14),
                  onTap: () {
                    showModalBottomSheet(
                      context: context, backgroundColor: Theme.of(context).cardColor, shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
                      builder: (context) => SafeArea(
                        child: Wrap(
                          children: currencyProvider.availableCurrencies.map((cur) {
                            return ListTile(
                              leading: Text(cur, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.blueAccent)),
                              title: Text(currencyProvider.currencyNames[cur]!, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                              trailing: currencyProvider.symbol == cur ? const Icon(Icons.check_circle, color: Colors.blueAccent) : null,
                              onTap: () {
                                currencyProvider.setCurrency(cur);
                                Navigator.pop(context);
                              },
                            );
                          }).toList(),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // data management
          const Padding(padding: EdgeInsets.only(left: 8, bottom: 8), child: Text('DATA MANAGEMENT', style: TextStyle(color: Colors.grey, fontSize: 12, fontWeight: FontWeight.bold))),
          Container(
            decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(20)),
            child: Column(
              children: [
                ListTile(
                  leading: _buildLeadingIcon(Icons.category, Colors.purpleAccent),
                  title: const Text('Manage Categories'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 14),
                  onTap: _showManageCategories,
                ),
                Divider(color: Colors.grey.withAlpha(50), height: 1, indent: 55),
                ListTile(
                  leading: _buildLeadingIcon(Icons.account_balance_wallet, Colors.teal),
                  title: const Text('Manage Budgets'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 14),
                  onTap: _showManageBudgets,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // help and guide
          const Padding(padding: EdgeInsets.only(left: 8, bottom: 8), child: Text('HELP & GUIDE', style: TextStyle(color: Colors.grey, fontSize: 12, fontWeight: FontWeight.bold))),
          Container(
            decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(20)),
            child: ListTile(
              leading: _buildLeadingIcon(Icons.help_outline, Colors.blueAccent),
              title: const Text('How to use BudgetWise'),
              trailing: const Icon(Icons.arrow_forward_ios, size: 14),
              onTap: _showInstructionsDialog,
            ),
          ),
          const SizedBox(height: 24),

          // clear data
          Container(
            margin: const EdgeInsets.only(bottom: 24),
            decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(20)),
            child: ListTile(
              leading: _buildLeadingIcon(Icons.delete_forever, Colors.redAccent),
              title: const Text('Clear All Data', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
              onTap: () => _showResetDialog(context),
            ),
          ),

        ],
      ),
    );
  }
}