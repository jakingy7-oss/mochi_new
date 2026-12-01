import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Shared EXP & Level engine:
/// - Sending Gifts / Buying Store items -> increases Wealth EXP
/// - Receiving Gifts -> increases Charm EXP
/// - Playing Mini-Games -> increases Game EXP
class LevelService {
  static const String _wealthExpKey = 'mochi_wealth_exp';
  static const String _charmExpKey = 'mochi_charm_exp';
  static const String _gameExpKey = 'mochi_game_exp';

  /// 1 Gold Coin = 10 EXP (1,000,000 EXP per Level, max Lv. 120)
  static const int expPerLevel = 1000000;
  static const int maxLevel = 120;

  static Future<int> getWealthExp() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_wealthExpKey) ?? 0;
  }

  static Future<int> getCharmExp() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_charmExpKey) ?? 0;
  }

  static Future<int> getGameExp() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_gameExpKey) ?? 0;
  }

  /// Call this whenever the user sends a gift or buys an item in Store
  static Future<void> addWealthExp(int coinsSpent) async {
    if (coinsSpent <= 0) return;
    final prefs = await SharedPreferences.getInstance();
    final current = prefs.getInt(_wealthExpKey) ?? 0;
    await prefs.setInt(_wealthExpKey, current + (coinsSpent * 10));
  }

  /// Call this whenever the user receives a gift in a voice room
  static Future<void> addCharmExp(int coinsReceived) async {
    if (coinsReceived <= 0) return;
    final prefs = await SharedPreferences.getInstance();
    final current = prefs.getInt(_charmExpKey) ?? 0;
    await prefs.setInt(_charmExpKey, current + (coinsReceived * 10));
  }

  /// Call this whenever the user plays/wins a mini-game
  static Future<void> addGameExp(int coinsPlayed) async {
    if (coinsPlayed <= 0) return;
    final prefs = await SharedPreferences.getInstance();
    final current = prefs.getInt(_gameExpKey) ?? 0;
    await prefs.setInt(_gameExpKey, current + (coinsPlayed * 10));
  }

  static int calculateLevel(int totalExp) {
    final lv = totalExp ~/ expPerLevel;
    return lv.clamp(0, maxLevel);
  }
}

class LevelScreen extends StatefulWidget {
  final int initialTabIndex; // 0 = Wealth, 1 = Charm, 2 = Game

  const LevelScreen({super.key, this.initialTabIndex = 0});

  @override
  State<LevelScreen> createState() => _LevelScreenState();
}

class _LevelScreenState extends State<LevelScreen> {
  late int _selectedTab; // 0: Wealth, 1: Charm, 2: Game

  String _userName = "MIMI USER";
  String _userId = "000000";
  String? _userDpPath;

  int _wealthExp = 0;
  int _charmExp = 0;
  int _gameExp = 0;

  final List<String> _tierRanges = const [
    "1-20",
    "21-40",
    "41-60",
    "61-80",
    "81-100",
    "101-120",
  ];

  @override
  void initState() {
    super.initState();
    _selectedTab = widget.initialTabIndex.clamp(0, 2);
    _loadUserAndLevelData();
  }

  Future<void> _loadUserAndLevelData() async {
    final prefs = await SharedPreferences.getInstance();
    final name = prefs.getString('saved_name') ?? "MIMI USER";
    final id = prefs.getString('saved_user_id') ?? "000000";
    final dp = prefs.getString('saved_dp_path');

    final wExp = await LevelService.getWealthExp();
    final cExp = await LevelService.getCharmExp();
    final gExp = await LevelService.getGameExp();

    if (!mounted) return;
    setState(() {
      _userName = name;
      _userId = id;
      _userDpPath = dp;
      _wealthExp = wExp;
      _charmExp = cExp;
      _gameExp = gExp;
    });
  }

  int get _activeTotalExp {
    if (_selectedTab == 0) return _wealthExp;
    if (_selectedTab == 1) return _charmExp;
    return _gameExp;
  }

  String get _activeTabTitle {
    if (_selectedTab == 0) return "Wealth";
    if (_selectedTab == 1) return "Charm";
    return "Game";
  }

  int get _currentLevel => LevelService.calculateLevel(_activeTotalExp);

  int get _currentLevelProgressExp {
    if (_currentLevel >= LevelService.maxLevel) {
      return LevelService.expPerLevel;
    }
    return _activeTotalExp % LevelService.expPerLevel;
  }

  int get _activeTierIndex {
    if (_currentLevel <= 20) return 0;
    if (_currentLevel <= 40) return 1;
    if (_currentLevel <= 60) return 2;
    if (_currentLevel <= 80) return 3;
    if (_currentLevel <= 100) return 4;
    return 5;
  }

  String _formatWithCommas(int number) {
    final str = number.toString();
    final buf = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) {
        buf.write(',');
      }
      buf.write(str[i]);
    }
    return buf.toString();
  }

  String _formatNeededExp(int needed) {
    if (needed >= 1000000) {
      return "${(needed / 1000000).toStringAsFixed(2)}M";
    }
    if (needed >= 1000) {
      return "${(needed / 1000).toStringAsFixed(2)}K";
    }
    return "$needed";
  }

  Widget _buildRealUserAvatar() {
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: const Color(0xFFFFD56B).withOpacity(0.75),
          width: 1.5,
        ),
        color: const Color(0xFF2A2421),
      ),
      child: ClipOval(
        child: (_userDpPath == null || _userDpPath!.isEmpty)
            ? const Icon(
                Icons.person_rounded,
                color: Colors.white70,
                size: 30,
              )
            : (kIsWeb
                ? Image.network(
                    _userDpPath!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const Icon(
                      Icons.person_rounded,
                      color: Colors.white70,
                      size: 30,
                    ),
                  )
                : Image.file(
                    File(_userDpPath!),
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const Icon(
                      Icons.person_rounded,
                      color: Colors.white70,
                      size: 30,
                    ),
                  )),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentLv = _currentLevel;
    final progressExp = _currentLevelProgressExp;
    final neededExp = currentLv >= LevelService.maxLevel
        ? 0
        : (LevelService.expPerLevel - progressExp);
    final progressRatio =
        (progressExp / LevelService.expPerLevel).clamp(0.0, 1.0);
    final activeRangeLabel = _tierRanges[_activeTierIndex].replaceAll('-', ' - ');

    return Scaffold(
      backgroundColor: const Color(0xFF0E0D0C),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. TOP NAVIGATION & 3 TABS (Wealth | Charm | Game)
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 10, 16, 8),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        color: Colors.white,
                        size: 21,
                      ),
                      onPressed: () => Navigator.pop(context),
                    ),
                    Expanded(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _buildTopTabItem("Wealth", 0),
                          _buildTopTabItem("Charm", 1),
                          _buildTopTabItem("Game", 2),
                        ],
                      ),
                    ),
                    const SizedBox(width: 24),
                  ],
                ),
              ),

              const SizedBox(height: 8),

              // 2. MAIN LEVEL HERO CARD (Real User DP/Name/ID + Lv. X + EXP Bar)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: _selectedTab == 0
                          ? const [
                              Color(0xFF2B2420),
                              Color(0xFF3D2E24),
                              Color(0xFF241D19),
                            ]
                          : _selectedTab == 1
                              ? const [
                                  Color(0xFF2D1E2B),
                                  Color(0xFF42243B),
                                  Color(0xFF221720),
                                ]
                              : const [
                                  Color(0xFF1B2536),
                                  Color(0xFF22334D),
                                  Color(0xFF151D2B),
                                ],
                    ),
                    border: Border.all(
                      color: const Color(0xFFFFD56B).withOpacity(0.28),
                      width: 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.45),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          _buildRealUserAvatar(),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _userName.toUpperCase(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16.5,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.4,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  "ID: $_userId",
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.68),
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 18),

                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "CURRENT LEVEL",
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.65),
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.8,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  "Lv. $currentLv",
                                  style: TextStyle(
                                    color: _selectedTab == 0
                                        ? const Color(0xFFF3C64F)
                                        : _selectedTab == 1
                                            ? const Color(0xFFFF7EB9)
                                            : const Color(0xFF56C8FF),
                                    fontSize: 42,
                                    fontWeight: FontWeight.w900,
                                    height: 1.08,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  "Level $activeRangeLabel",
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.75),
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          _buildCrestMedal(
                            tierIndex: _activeTierIndex,
                            size: 86,
                          ),
                        ],
                      ),

                      const SizedBox(height: 18),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            "EXP",
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.75),
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            "${_formatWithCommas(progressExp)} /${_formatWithCommas(LevelService.expPerLevel)}",
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 7),

                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: LinearProgressIndicator(
                          value: progressRatio,
                          minHeight: 7,
                          backgroundColor: Colors.white.withOpacity(0.14),
                          valueColor: AlwaysStoppedAnimation<Color>(
                            _selectedTab == 0
                                ? const Color(0xFFF3C64F)
                                : _selectedTab == 1
                                    ? const Color(0xFFFF7EB9)
                                    : const Color(0xFF56C8FF),
                          ),
                        ),
                      ),

                      const SizedBox(height: 9),

                      Text(
                        currentLv >= LevelService.maxLevel
                            ? "Max Level 120 Reached!"
                            : "Need ${_formatNeededExp(neededExp)} EXP to upgrade Lv.${currentLv + 1}",
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.78),
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 22),

              // 3. TIER PROGRESSION TIMELINE (1 - 120)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "$_activeTabTitle Level",
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      "1 - 120",
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.75),
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: List.generate(6, (idx) {
                        return _buildCrestMedal(
                          tierIndex: idx,
                          size: 46,
                          isHighlighted: idx == _activeTierIndex,
                        );
                      }),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 14,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Container(
                            height: 1.5,
                            margin: const EdgeInsets.symmetric(horizontal: 20),
                            color: Colors.white.withOpacity(0.18),
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: List.generate(6, (idx) {
                              final isActive = idx == _activeTierIndex;
                              return Container(
                                width: isActive ? 8 : 5,
                                height: isActive ? 8 : 5,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: isActive
                                      ? const Color(0xFFF3C64F)
                                      : Colors.white.withOpacity(0.28),
                                  boxShadow: isActive
                                      ? [
                                          BoxShadow(
                                            color: const Color(0xFFF3C64F)
                                                .withOpacity(0.8),
                                            blurRadius: 6,
                                          ),
                                        ]
                                      : null,
                                ),
                              );
                            }),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: List.generate(6, (idx) {
                        final isActive = idx == _activeTierIndex;
                        return Expanded(
                          child: Text(
                            _tierRanges[idx],
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: isActive
                                  ? Colors.white
                                  : Colors.white.withOpacity(0.55),
                              fontSize: 11,
                              fontWeight:
                                  isActive ? FontWeight.w800 : FontWeight.w500,
                            ),
                          ),
                        );
                      }),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 22),

              // 4. HOW TO UPGRADE CARD
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(14, 18, 14, 20),
                  decoration: BoxDecoration(
                    color: const Color(0xFF191716),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.07),
                    ),
                  ),
                  child: Column(
                    children: [
                      const Text(
                        "How to upgrade",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 18),
                      if (_selectedTab == 0)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _buildUpgradeMethodItem(
                              icon: Icons.card_giftcard_rounded,
                              iconColor: const Color(0xFFFF6B8B),
                              label: "Sending\nGifts",
                            ),
                            _buildUpgradeMethodItem(
                              icon: Icons.directions_car_filled_rounded,
                              iconColor: const Color(0xFFFFD56B),
                              label: "Buy a\nVehicle",
                            ),
                            _buildUpgradeMethodItem(
                              icon: Icons.account_circle_outlined,
                              iconColor: const Color(0xFFE5C170),
                              label: "Buy Avatar\nFrame",
                            ),
                          ],
                        )
                      else if (_selectedTab == 1)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _buildUpgradeMethodItem(
                              icon: Icons.volunteer_activism_rounded,
                              iconColor: const Color(0xFFFF7EB9),
                              label: "Receiving\nGifts",
                            ),
                            _buildUpgradeMethodItem(
                              icon: Icons.mic_rounded,
                              iconColor: const Color(0xFFFFD56B),
                              label: "Host Voice\nRoom",
                            ),
                            _buildUpgradeMethodItem(
                              icon: Icons.favorite_rounded,
                              iconColor: const Color(0xFFFF5277),
                              label: "Room\nPopularity",
                            ),
                          ],
                        )
                      else
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _buildUpgradeMethodItem(
                              icon: Icons.sports_esports_rounded,
                              iconColor: const Color(0xFF56C8FF),
                              label: "Play\nMini-Games",
                            ),
                            _buildUpgradeMethodItem(
                              icon: Icons.emoji_events_rounded,
                              iconColor: const Color(0xFFFFD56B),
                              label: "Win\nMatches",
                            ),
                            _buildUpgradeMethodItem(
                              icon: Icons.local_fire_department_rounded,
                              iconColor: const Color(0xFFFF8A50),
                              label: "Daily Game\nStreak",
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopTabItem(String title, int index) {
    final isSelected = _selectedTab == index;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() => _selectedTab = index),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            style: TextStyle(
              color: isSelected ? Colors.white : Colors.white.withOpacity(0.55),
              fontSize: 16.5,
              fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
            ),
          ),
          const SizedBox(height: 5),
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            height: 2.5,
            width: isSelected ? 22 : 0,
            decoration: BoxDecoration(
              color: const Color(0xFFF3C64F),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCrestMedal({
    required int tierIndex,
    required double size,
    bool isHighlighted = true,
  }) {
    final bool hasRubyCore = tierIndex >= 2;

    return Opacity(
      opacity: isHighlighted ? 1.0 : 0.85,
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: size * 0.88,
              height: size * 0.88,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFFFFF0A8),
                    Color(0xFFE5A93B),
                    Color(0xFF9E6B16),
                  ],
                ),
                border: Border.all(
                  color: const Color(0xFFFFE58F),
                  width: size > 60 ? 2.2 : 1.3,
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFF3C64F)
                        .withOpacity(size > 60 ? 0.35 : 0.2),
                    blurRadius: size > 60 ? 14 : 6,
                  ),
                ],
              ),
            ),
            Container(
              width: size * 0.56,
              height: size * 0.56,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: hasRubyCore
                      ? const [
                          Color(0xFFFF7A3D),
                          Color(0xFFB82914),
                        ]
                      : const [
                          Color(0xFFFFF6C2),
                          Color(0xFFD99B26),
                        ],
                ),
                border: Border.all(
                  color: const Color(0xFFFFE89E),
                  width: 1.2,
                ),
              ),
              child: Icon(
                Icons.diamond_rounded,
                color: hasRubyCore
                    ? const Color(0xFFFFE58F)
                    : const Color(0xFFFFFDF0),
                size: size * 0.32,
              ),
            ),
            Positioned(
              top: 0,
              child: Icon(
                Icons.workspace_premium_rounded,
                color: const Color(0xFFFFE07D),
                size: size * 0.28,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUpgradeMethodItem({
    required IconData icon,
    required Color iconColor,
    required String label,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFF25211F),
            border: Border.all(
              color: Colors.white.withOpacity(0.08),
            ),
          ),
          child: Icon(
            icon,
            color: iconColor,
            size: 28,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white.withOpacity(0.88),
            fontSize: 12,
            fontWeight: FontWeight.w500,
            height: 1.2,
          ),
        ),
      ],
    );
  }
}