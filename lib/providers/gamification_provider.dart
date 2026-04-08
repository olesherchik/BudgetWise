import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class GamificationProvider with ChangeNotifier {
  int _xp = 0;
  int _streakDays = 0;
  String _lastActionDate = '';
  
  int _coins = 0;
  int _streakFreezes = 0; 
  List<String> _ownedAvatars = ['av_default'];
  String _currentAvatar = 'av_default';

  bool _unlockedGoldCard = false;
  bool _activeGoldCard = false; 

  bool _unlockedRoastMode = false;
  bool _activeRoastMode = false; 

  List<String> _ownedThemes = ['theme_default'];
  String _currentTheme = 'theme_default';

  GamificationProvider() {
    _loadData();
  }

  int get xp => _xp;
  int get level => (_xp ~/ 100) + 1;
  int get streakDays => _streakDays;
  int get coins => _coins;
  int get streakFreezes => _streakFreezes;
  String get currentAvatar => _currentAvatar;
  List<String> get ownedAvatars => _ownedAvatars;
  
  bool get unlockedGoldCard => _unlockedGoldCard;
  bool get activeGoldCard => _activeGoldCard;

  bool get unlockedRoastMode => _unlockedRoastMode;
  bool get activeRoastMode => _activeRoastMode;

  List<String> get ownedThemes => _ownedThemes;
  String get currentTheme => _currentTheme;

  String get rankName {
    if (level < 3) return "Novice Saver";
    if (level < 7) return "Smart Planner";
    if (level < 15) return "Finance Strategist";
    if (level < 30) return "Wealth Master";
    return "Budget Guru";
  }

  final List<Map<String, dynamic>> allRanks = [
    {'lvl': 1, 'name': 'Novice Saver', 'icon': '🌱'},
    {'lvl': 3, 'name': 'Smart Planner', 'icon': '📘'},
    {'lvl': 7, 'name': 'Finance Strategist', 'icon': '♟️'},
    {'lvl': 15, 'name': 'Wealth Master', 'icon': '💎'},
    {'lvl': 30, 'name': 'Budget Guru', 'icon': '👑'},
  ];

  final List<Map<String, dynamic>> shopItems = [
    // functions
    {'id': 'freeze', 'name': 'Streak Freeze', 'type': 'powerup', 'cost': 50, 'icon': '❄️', 'desc': 'Saves your streak if you miss a day.'},
    {'id': 'feat_gold', 'name': 'VIP Gold Card', 'type': 'feature', 'cost': 300, 'icon': '💳', 'desc': 'Upgrades your home screen balance card to solid gold.'},
    {'id': 'feat_roast', 'name': 'AI Guru: Roast Mode', 'type': 'feature', 'cost': 500, 'icon': '🌶️', 'desc': 'Unlocks ruthless, sarcastic personality for your AI advisor.'},
    
    // themes
    {'id': 'theme_default', 'name': 'Classic Blue', 'type': 'theme', 'cost': 0, 'icon': '📱', 'desc': 'The original BudgetWise look. Clean and simple.'},
    {'id': 'theme_neon', 'name': 'Night City Neon', 'type': 'theme', 'cost': 400, 'icon': '🌆', 'desc': 'Cyberpunk vibes. Neon green and deep black UI.'},
    {'id': 'theme_gold', 'name': 'Los Santos Premium', 'type': 'theme', 'cost': 500, 'icon': '✨', 'desc': 'Pure luxury. Gold accents and elegant dark tones.'},

    // avatar pictures
    {'id': 'av_boss', 'name': 'Los Santos Boss', 'type': 'avatar', 'cost': 150, 'icon': '🕶️', 'desc': 'Rule the financial streets.'},
    {'id': 'av_cyber', 'name': 'Night City Hacker', 'type': 'avatar', 'cost': 200, 'icon': '🦾', 'desc': 'The best cyberdeck for your budget.'},
    {'id': 'av_vending', 'name': 'Vending Tycoon', 'type': 'avatar', 'cost': 300, 'icon': '🏪', 'desc': 'Passive income master.'},
    {'id': 'av_explorer', 'name': 'Batu Explorer', 'type': 'avatar', 'cost': 100, 'icon': '🐒', 'desc': 'Travel smart.'},
  ];

  String getAvatarIcon(String id) {
    if (id == 'av_default') return '⭐';
    return shopItems.firstWhere((item) => item['id'] == id, orElse: () => {'icon': '⭐'})['icon'];
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    _xp = prefs.getInt('gami_xp') ?? 0;
    _streakDays = prefs.getInt('gami_streak') ?? 0;
    _lastActionDate = prefs.getString('gami_last_date') ?? '';
    _coins = prefs.getInt('gami_coins') ?? 0;
    _streakFreezes = prefs.getInt('gami_freezes') ?? 0;
    _ownedAvatars = prefs.getStringList('gami_owned_avatars') ?? ['av_default'];
    _currentAvatar = prefs.getString('gami_current_avatar') ?? 'av_default';
    _unlockedGoldCard = prefs.getBool('gami_gold_card') ?? false;
    _activeGoldCard = prefs.getBool('gami_active_gold') ?? _unlockedGoldCard;
    _unlockedRoastMode = prefs.getBool('gami_roast_mode') ?? false;
    _activeRoastMode = prefs.getBool('gami_active_roast') ?? _unlockedRoastMode;
    _ownedThemes = prefs.getStringList('gami_owned_themes') ?? ['theme_default'];
    _currentTheme = prefs.getString('gami_current_theme') ?? 'theme_default';
    notifyListeners();
  }

  Future<void> _saveData() async {
    final prefs = await SharedPreferences.getInstance();
    prefs.setInt('gami_xp', _xp);
    prefs.setInt('gami_streak', _streakDays);
    prefs.setString('gami_last_date', _lastActionDate);
    prefs.setInt('gami_coins', _coins);
    prefs.setInt('gami_freezes', _streakFreezes);
    prefs.setStringList('gami_owned_avatars', _ownedAvatars);
    prefs.setString('gami_current_avatar', _currentAvatar);
    prefs.setBool('gami_gold_card', _unlockedGoldCard);
    prefs.setBool('gami_active_gold', _activeGoldCard);
    prefs.setBool('gami_roast_mode', _unlockedRoastMode);
    prefs.setBool('gami_active_roast', _activeRoastMode);
    prefs.setStringList('gami_owned_themes', _ownedThemes);
    prefs.setString('gami_current_theme', _currentTheme);
  }

  void recordAction({bool isAiScan = false, bool isIncome = false}) {
    String today = DateTime.now().toIso8601String().split('T')[0];
    int earnedXp = 10;
    int earnedCoins = 5;

    if (isIncome) {
      earnedXp += 5;
      earnedCoins += 5;
    }
    if (isAiScan) {
      earnedXp += 15;
      earnedCoins += 10;
    }

    _xp += earnedXp;
    _coins += earnedCoins;

    if (_lastActionDate != today) {
      if (_lastActionDate.isNotEmpty) {
        DateTime lastDate = DateTime.parse(_lastActionDate);
        DateTime currentDate = DateTime.now();
        int diff = currentDate.difference(lastDate).inDays;

        if (diff == 1) {
          _streakDays++;
        } else if (diff > 1) {
          if (_streakFreezes > 0) {
            _streakFreezes--; 
            _streakDays++; 
          } else {
            _streakDays = 1; 
          }
        }
      } else {
        _streakDays = 1;
      }
      _lastActionDate = today;
    }
    _saveData();
    notifyListeners();
  }

  void buyItem(String id, int cost, String type) {
    if (_coins >= cost) {
      _coins -= cost;
      if (type == 'powerup' && id == 'freeze') {
        _streakFreezes++;
      } else if (type == 'avatar') {
        if (!_ownedAvatars.contains(id)) _ownedAvatars.add(id);
      } else if (type == 'feature') {
        if (id == 'feat_gold') {
          _unlockedGoldCard = true;
          _activeGoldCard = true; // on when bought
        }
        if (id == 'feat_roast') {
          _unlockedRoastMode = true;
          _activeRoastMode = true;
        }
      } else if (type == 'theme') {
        if (!_ownedThemes.contains(id)) _ownedThemes.add(id);
      }
      _saveData();
      notifyListeners();
    }
  }

  void equipAvatar(String id) {
    if (_ownedAvatars.contains(id)) {
      _currentAvatar = id;
      _saveData();
      notifyListeners();
    }
  }

  void equipTheme(String id) {
    if (_ownedThemes.contains(id)) {
      _currentTheme = id;
      _saveData();
      notifyListeners();
    }
  }

  // on off purchases 
  void toggleFeature(String id) {
    if (id == 'feat_gold' && _unlockedGoldCard) {
      _activeGoldCard = !_activeGoldCard;
    } else if (id == 'feat_roast' && _unlockedRoastMode) {
      _activeRoastMode = !_activeRoastMode;
    }
    _saveData();
    notifyListeners();
  }

  void developerCheat({int addCoins = 0, int addXp = 0, int addStreak = 0}) {
    _coins += addCoins;
    _xp += addXp;
    _streakDays += addStreak;
    _saveData();
    notifyListeners();
  }
}