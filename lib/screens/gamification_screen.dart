import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/gamification_provider.dart';
import '../providers/theme_provider.dart';

class GamificationScreen extends StatefulWidget {
  const GamificationScreen({super.key});

  @override
  State<GamificationScreen> createState() => _GamificationScreenState();
}

class _GamificationScreenState extends State<GamificationScreen> {
  //developer mode
  int _secretTapCount = 0;

  void _showDeveloperMenu(GamificationProvider provider) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('developer menu', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.redAccent, letterSpacing: 2)),
            const Text('add coins', style: TextStyle(color: Colors.grey, fontSize: 12)),
            const SizedBox(height: 20),
            ListTile(
              leading: const Text('💰', style: TextStyle(fontSize: 28)),
              title: const Text('+ 1,000 Coins', style: TextStyle(fontWeight: FontWeight.bold)),
              tileColor: Colors.amberAccent.withAlpha(20),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
              onTap: () { 
                provider.developerCheat(addCoins: 1000); 
                Navigator.pop(ctx); 
              },
            ),
            const SizedBox(height: 10),
            ListTile(
              leading: const Text('⭐', style: TextStyle(fontSize: 28)),
              title: const Text('+ 500 XP (Level Up!)', style: TextStyle(fontWeight: FontWeight.bold)),
              tileColor: Colors.blueAccent.withAlpha(20),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
              onTap: () { 
                provider.developerCheat(addXp: 500); 
                Navigator.pop(ctx); 
              },
            ),
            const SizedBox(height: 10),
            ListTile(
              leading: const Text('🔥', style: TextStyle(fontSize: 28)),
              title: const Text('+ 10 Days Streak', style: TextStyle(fontWeight: FontWeight.bold)),
              tileColor: Colors.orangeAccent.withAlpha(20),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
              onTap: () { 
                provider.developerCheat(addStreak: 10); 
                Navigator.pop(ctx); 
              },
            ),
          ],
        ),
      ),
    );
  }

Widget _buildShopItem(Map<String, dynamic> item, GamificationProvider gamiProvider, BuildContext context, Color cardColor, Color textColor) {
    bool isOwned = false;
    bool isEquipped = false; // avatar pics and themes
    bool isActive = false;   
    bool canAfford = gamiProvider.coins >= item['cost'];

    if (item['type'] == 'avatar') {
      isOwned = gamiProvider.ownedAvatars.contains(item['id']);
      isEquipped = gamiProvider.currentAvatar == item['id'];
    } else if (item['type'] == 'theme') {
      isOwned = gamiProvider.ownedThemes.contains(item['id']);
      isEquipped = gamiProvider.currentTheme == item['id'];
    } else if (item['id'] == 'feat_gold') {
      isOwned = gamiProvider.unlockedGoldCard;
      isActive = gamiProvider.activeGoldCard; 
    } else if (item['id'] == 'feat_roast') {
      isOwned = gamiProvider.unlockedRoastMode;
      isActive = gamiProvider.activeRoastMode; 
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(20)),
      child: Row(
        children: [
          CircleAvatar(
            radius: 25,
            backgroundColor: item['type'] == 'avatar' ? Colors.purpleAccent.withAlpha(30) : 
                             item['type'] == 'theme' ? Colors.cyanAccent.withAlpha(30) : Colors.orangeAccent.withAlpha(30),
            child: Text(item['icon'], style: const TextStyle(fontSize: 24)),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item['name'], style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: textColor)),
                const SizedBox(height: 4),
                Text(item['desc'], style: const TextStyle(color: Colors.grey, fontSize: 12)),
                const SizedBox(height: 8),
                
                // button logics
                if (isOwned && item['type'] != 'powerup')
                  if (item['type'] == 'feature')
                    // features on off
                    GestureDetector(
                      onTap: () => gamiProvider.toggleFeature(item['id']),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: isActive ? Colors.redAccent.withAlpha(20) : Colors.green.withAlpha(20),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: isActive ? Colors.redAccent : Colors.green)
                        ),
                        child: Text(isActive ? 'DISABLE' : 'ENABLE', style: TextStyle(color: isActive ? Colors.redAccent : Colors.green, fontWeight: FontWeight.bold, fontSize: 12)),
                      ),
                    )
                  else
                    // equip unequip 
                    isEquipped 
                        ? const Text('EQUIPPED', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 12))
                        : GestureDetector(
                            onTap: () {
                              if (item['type'] == 'avatar') gamiProvider.equipAvatar(item['id']);
                              if (item['type'] == 'theme') {
                                gamiProvider.equipTheme(item['id']);
                                Provider.of<ThemeProvider>(context, listen: false).setCustomTheme(item['id']);
                              }
                            },
                            child: const Text('TAP TO EQUIP', style: TextStyle(color: Colors.blueAccent, fontWeight: FontWeight.bold, fontSize: 12)),
                          )
                else
                  Row(
                    children: [
                      const Text('💰 ', style: TextStyle(fontSize: 14)),
                      Text('${item['cost']}', style: TextStyle(color: canAfford ? Colors.amberAccent : Colors.redAccent, fontWeight: FontWeight.bold)),
                    ],
                  ),
              ],
            ),
          ),
          if (!isOwned || item['type'] == 'powerup')
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: canAfford ? Colors.amberAccent : Colors.grey,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: canAfford ? () {
                gamiProvider.buyItem(item['id'], item['cost'], item['type']);
              } : null,
              child: const Text('BUY', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final gamiProvider = Provider.of<GamificationProvider>(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = Theme.of(context).cardColor;
    final textColor = isDark ? Colors.white : Colors.black;

    final functionalItems = gamiProvider.shopItems.where((item) => item['type'] != 'avatar' && item['type'] != 'theme').toList();
    final themeItems = gamiProvider.shopItems.where((item) => item['type'] == 'theme').toList();
    final avatarItems = gamiProvider.shopItems.where((item) => item['type'] == 'avatar').toList();

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Player Profile', style: TextStyle(fontWeight: FontWeight.bold)),
          centerTitle: true,
          elevation: 0,
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 16.0),
              child: Center(
                // tap 5 times to get cheats
                child: GestureDetector(
                  onTap: () {
                    _secretTapCount++;
                    if (_secretTapCount >= 5) {
                      _secretTapCount = 0; 
                      _showDeveloperMenu(gamiProvider); 
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(color: Colors.amberAccent.withAlpha(40), borderRadius: BorderRadius.circular(20)),
                    child: Row(
                      children: [
                        const Text('💰', style: TextStyle(fontSize: 16)),
                        const SizedBox(width: 4),
                        Text('${gamiProvider.coins}', style: const TextStyle(color: Colors.amberAccent, fontWeight: FontWeight.bold, fontSize: 16)),
                      ],
                    ),
                  ),
                ),
              ),
            )
          ],
          bottom: const TabBar(
            indicatorColor: Colors.amberAccent,
            labelColor: Colors.amberAccent,
            unselectedLabelColor: Colors.grey,
            tabs: [
              Tab(icon: Icon(Icons.military_tech), text: 'Ranks & Progress'),
              Tab(icon: Icon(Icons.storefront), text: 'Rewards Shop'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // progress
            ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text('Upcoming Ranks', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textColor)),
                const SizedBox(height: 16),
                ...gamiProvider.allRanks.map((rank) {
                  bool isUnlocked = gamiProvider.level >= rank['lvl'];
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: isUnlocked ? Colors.amberAccent.withAlpha(20) : cardColor,
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(color: isUnlocked ? Colors.amberAccent : Colors.transparent),
                    ),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: isUnlocked ? Colors.amberAccent : Colors.grey.withAlpha(50),
                        child: Text(rank['icon'], style: const TextStyle(fontSize: 20)),
                      ),
                      title: Text(rank['name'], style: TextStyle(fontWeight: FontWeight.bold, color: isUnlocked ? textColor : Colors.grey)),
                      subtitle: Text('Unlocks at Level ${rank['lvl']}'),
                      trailing: isUnlocked ? const Icon(Icons.check_circle, color: Colors.amberAccent) : const Icon(Icons.lock, color: Colors.grey),
                    ),
                  );
                }),
              ],
            ),

            // store
            ListView(
              padding: const EdgeInsets.all(20),
              children: [
                if (gamiProvider.streakFreezes > 0)
                  Container(
                    margin: const EdgeInsets.only(bottom: 20),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: Colors.blueAccent.withAlpha(30), borderRadius: BorderRadius.circular(15)),
                    child: Row(
                      children: [
                        const Icon(Icons.ac_unit, color: Colors.blueAccent),
                        const SizedBox(width: 10),
                        Text('Active Streak Freezes: ${gamiProvider.streakFreezes}', style: const TextStyle(color: Colors.blueAccent, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),

                Text('🚀 Power-ups & Features', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textColor)),
                const SizedBox(height: 16),
                ...functionalItems.map((item) => _buildShopItem(item, gamiProvider, context, cardColor, textColor)),

                const SizedBox(height: 24),

                Text('🎨 Custom Themes', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textColor)),
                const SizedBox(height: 16),
                ...themeItems.map((item) => _buildShopItem(item, gamiProvider, context, cardColor, textColor)),

                const SizedBox(height: 24),

                Text('🎭 Exclusive Avatars', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textColor)),
                const SizedBox(height: 16),
                ...avatarItems.map((item) => _buildShopItem(item, gamiProvider, context, cardColor, textColor)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}