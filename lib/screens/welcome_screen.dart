import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../main.dart'; 

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  final PageController _pageController = PageController();
  final TextEditingController _nameController = TextEditingController();
  int _currentPage = 0;

  @override
  void dispose() {
    _pageController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _completeOnboarding(BuildContext context) async {
    // if no name then boss
    String userName = _nameController.text.trim().isNotEmpty ? _nameController.text.trim() : '';

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isFirstRun', false); 
    await prefs.setString('userName', userName); // save name 
    
    if (context.mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const HomePage()),
      );
    }
  }

  Widget _buildSlide({required IconData icon, required String title, required String subtitle, Widget? extraWidget, required Color textColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 30.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: Colors.blueAccent.withAlpha(20), shape: BoxShape.circle),
            child: Icon(icon, size: 80, color: Colors.blueAccent),
          ),
          const SizedBox(height: 32),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.blueAccent, letterSpacing: 1.2),
          ),
          const SizedBox(height: 16),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, color: textColor.withAlpha(200), height: 1.5),
          ),
          if (extraWidget != null) ...[
            const SizedBox(height: 30),
            extraWidget,
          ]
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : Colors.black;

    return Scaffold(
      body: Stack(
        children: [
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isDark ? [const Color(0xFF0D0D12), const Color(0xFF1C1C23)] : [const Color(0xFFF3F4F6), Colors.white],
                begin: Alignment.topLeft, end: Alignment.bottomRight,
              ),
            ),
          ),
          
          PageView(
            controller: _pageController,
            onPageChanged: (int page) => setState(() => _currentPage = page),
            children: [
              //first slide
              _buildSlide(
                icon: Icons.account_balance_wallet,
                title: 'Welcome to BudgetWise',
                subtitle: 'Your ultimate personal finance companion. Track expenses and income effortlessly.',
                textColor: textColor,
              ),
              
              // slide 2
              _buildSlide(
                icon: Icons.sports_esports,
                title: 'Level Up Your Finances',
                subtitle: 'Earn coins by logging transactions. Unlock exclusive themes, avatars, and AI features!',
                textColor: textColor,
              ),

              // slide3
              _buildSlide(
                icon: Icons.person_pin,
                title: 'Let\'s Get Personal',
                subtitle: 'What should we call you?',
                textColor: textColor,
                extraWidget: TextField(
                  controller: _nameController,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: textColor),
                  decoration: InputDecoration(
                    hintText: '',
                    filled: true,
                    fillColor: isDark ? Colors.white.withAlpha(10) : Colors.black.withAlpha(5),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
                  ),
                ),
              ),
            ],
          ),

          Positioned(
            bottom: 40, left: 30, right: 30,
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(3, (index) => AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: _currentPage == index ? 24 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: _currentPage == index ? Colors.blueAccent : Colors.grey.withAlpha(100),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  )),
                ),
                const SizedBox(height: 30),
                
                SizedBox(
                  width: double.infinity, height: 55,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blueAccent,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      elevation: 5,
                    ),
                    onPressed: () {
                      if (_currentPage < 2) {
                        _pageController.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
                      } else {
                        _completeOnboarding(context); // save name
                      }
                    },
                    child: Text(
                      _currentPage == 2 ? 'START SAVING' : 'NEXT',
                      style: const TextStyle(fontSize: 16, color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 1.5),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}