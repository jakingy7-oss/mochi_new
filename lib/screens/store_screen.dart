import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/mochi_theme.dart';
import '../widgets/wavy_background.dart';
import 'level_screen.dart';

class StoreItemModel {
  final String itemId;
  final String category;
  final String name;
  final String assetPath;
  final int pricePerDay;
  final List<int> availableDays;

  const StoreItemModel({
    required this.itemId,
    required this.category,
    required this.name,
    required this.assetPath,
    required this.pricePerDay,
    this.availableDays = const [1, 7, 30],
  });
}

class StoreScreen extends StatefulWidget {
  const StoreScreen({super.key});

  @override
  State<StoreScreen> createState() => _StoreScreenState();
}

class _StoreScreenState extends State<StoreScreen> {
  final List<String> _categories = const [
    "Frames",
    "Entry",
    "Chat Bubble",
    "Room lock",
    "Theme",
    "Personal Page",
    "Personal decoration",
  ];

  int _selectedCategoryIndex = 0;
  final Map<String, int> _selectedDaysMap = {};
  final List<StoreItemModel> _allStoreItems = const [];

  int _selectedDurationFor(StoreItemModel item) {
    return _selectedDaysMap[item.itemId] ??
        (item.availableDays.isNotEmpty ? item.availableDays.first : 1);
  }

  Future<void> _purchaseItem(StoreItemModel item) async {
    final days = _selectedDurationFor(item);
    final totalCost = item.pricePerDay * days;

    final prefs = await SharedPreferences.getInstance();
    final currentCoins = prefs.getInt('saved_user_coins') ?? 0;

    if (currentCoins < totalCost) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            "Insufficient Gold Coins ($totalCost needed, you have $currentCoins)",
            style: const TextStyle(color: Colors.white),
          ),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    await prefs.setInt('saved_user_coins', currentCoins - totalCost);
    await LevelService.addWealthExp(totalCost);

    final bagRaw = prefs.getString('mochi_user_bag');
    final List<dynamic> bagItems =
        bagRaw != null && bagRaw.isNotEmpty ? jsonDecode(bagRaw) : [];

    bagItems.insert(0, {
      'itemId': item.itemId,
      'category': item.category,
      'name': item.name,
      'assetPath': item.assetPath,
      'days': days,
      'purchasedAt': DateTime.now().toIso8601String(),
    });
    await prefs.setString('mochi_user_bag', jsonEncode(bagItems));

    final history = prefs.getStringList('mochi_coin_history') ?? [];
    history.insert(
      0,
      "Purchased ${item.name} ($days Days) for $totalCost Gold Coins",
    );
    await prefs.setStringList('mochi_coin_history', history);

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          "Purchased ${item.name} ($days Days)! Wealth EXP increased.",
          style: const TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: MochiTheme.goldTop,
      ),
    );
  }

  void _openItemPreviewDialog(StoreItemModel item) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF150D38),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: MochiTheme.goldTop, width: 1.5),
        ),
        title: Text(
          item.name,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: MochiTheme.goldTop,
            fontWeight: FontWeight.bold,
            fontSize: 17,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 140,
              height: 140,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF0A0922),
                border: Border.all(color: MochiTheme.neonPurple, width: 2),
              ),
              child: ClipOval(
                child: Image.asset(
                  item.assetPath,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const Icon(
                    Icons.auto_awesome_rounded,
                    color: MochiTheme.goldTop,
                    size: 56,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              "Category: ${item.category}",
              style: TextStyle(
                color: Colors.white.withOpacity(0.75),
                fontSize: 13,
              ),
            ),
          ],
        ),
        actions: [
          Center(
            child: TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                "Close Preview",
                style: TextStyle(
                  color: MochiTheme.goldTop,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeCategory = _categories[_selectedCategoryIndex];
    final categoryItems = _allStoreItems
        .where((item) =>
            item.category.toLowerCase() == activeCategory.toLowerCase())
        .toList();

    return Scaffold(
      body: WavyBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 10, 16, 6),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        color: Colors.white,
                        size: 22,
                      ),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const Expanded(
                      child: Text(
                        "Store",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 40),
                  ],
                ),
              ),
              SizedBox(
                height: 42,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: _categories.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 22),
                  itemBuilder: (context, index) {
                    final isSelected = _selectedCategoryIndex == index;
                    return GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () =>
                          setState(() => _selectedCategoryIndex = index),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            _categories[index],
                            style: TextStyle(
                              color: isSelected
                                  ? MochiTheme.goldTop
                                  : Colors.white.withOpacity(0.65),
                              fontSize: 15,
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Container(
                            height: 2.5,
                            width: isSelected ? 34 : 0,
                            decoration: BoxDecoration(
                              color: MochiTheme.goldTop,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: categoryItems.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 82,
                              height: 82,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(22),
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    MochiTheme.goldTop.withOpacity(0.22),
                                    const Color(0xFF150D38).withOpacity(0.8),
                                  ],
                                ),
                                border: Border.all(
                                  color: MochiTheme.goldTop.withOpacity(0.55),
                                  width: 1.5,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: MochiTheme.goldTop.withOpacity(0.2),
                                    blurRadius: 16,
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.inventory_2_rounded,
                                color: MochiTheme.goldTop,
                                size: 42,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              "No $activeCategory available yet",
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.55),
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      )
                    : GridView.builder(
                        padding: const EdgeInsets.fromLTRB(14, 6, 14, 20),
                        itemCount: categoryItems.length,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 0.78,
                        ),
                        itemBuilder: (context, index) {
                          return _buildStoreItemCard(categoryItems[index]);
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStoreItemCard(StoreItemModel item) {
    final selectedDays = _selectedDurationFor(item);
    final totalPrice = item.pricePerDay * selectedDays;

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1528).withOpacity(0.88),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withOpacity(0.08),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              PopupMenuButton<int>(
                color: const Color(0xFF150D38),
                onSelected: (val) {
                  setState(() {
                    _selectedDaysMap[item.itemId] = val;
                  });
                },
                itemBuilder: (_) => item.availableDays
                    .map(
                      (d) => PopupMenuItem<int>(
                        value: d,
                        child: Text(
                          "Days $d",
                          style: const TextStyle(
                            color: MochiTheme.goldTop,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    )
                    .toList(),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.access_time_rounded,
                      color: MochiTheme.goldTop,
                      size: 14,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      "Days $selectedDays",
                      style: const TextStyle(
                        color: MochiTheme.goldTop,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Icon(
                      Icons.arrow_drop_down_rounded,
                      color: MochiTheme.goldTop,
                      size: 18,
                    ),
                  ],
                ),
              ),
            ],
          ),
          Expanded(
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        const Color(0xFF265C6E).withOpacity(0.75),
                        const Color(0xFF132D38).withOpacity(0.2),
                      ],
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Image.asset(
                      item.assetPath,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.auto_awesome_rounded,
                        color: MochiTheme.goldTop,
                        size: 40,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  right: 2,
                  bottom: 4,
                  child: GestureDetector(
                    onTap: () => _openItemPreviewDialog(item),
                    child: Container(
                      width: 28,
                      height: 20,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.18),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.remove_red_eye_rounded,
                        color: Colors.white70,
                        size: 14,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: () => _purchaseItem(item),
            child: Container(
              height: 36,
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: Colors.white.withOpacity(0.28),
                  width: 1.1,
                ),
                color: Colors.black.withOpacity(0.22),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 18,
                    height: 18,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [Color(0xFFFFE57F), Color(0xFFFFB300)],
                      ),
                    ),
                    child: const Icon(
                      Icons.music_note_rounded,
                      color: Color(0xFF7A4900),
                      size: 11,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    "$totalPrice",
                    style: const TextStyle(
                      color: Color(0xFFE5C896),
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}