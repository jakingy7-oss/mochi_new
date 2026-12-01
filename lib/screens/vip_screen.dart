import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/mochi_theme.dart';

class VipPrivilegeItem {
  final String title;
  final String assetPath;

  const VipPrivilegeItem({
    required this.title,
    required this.assetPath,
  });
}

class VipTierConfig {
  final String crestAssetPath;
  final String title;
  final String subtitle;
  final String? backgroundAssetPath;
  final int priceCoins;
  final int durationDays;
  final List<VipPrivilegeItem> privileges;

  const VipTierConfig({
    required this.crestAssetPath,
    required this.title,
    required this.subtitle,
    this.backgroundAssetPath,
    required this.priceCoins,
    this.durationDays = 30,
    required this.privileges,
  });
}

class VipScreen extends StatefulWidget {
  const VipScreen({super.key});

  @override
  State<VipScreen> createState() => _VipScreenState();
}

class _VipScreenState extends State<VipScreen> {
  final List<String> _vipCategories = const [
    "VIP 1",
    "VIP 2",
    "VIP 3",
    "VIP 4",
    "VIP 5",
    "VIP 6",
    "VIP 7",
    "VIP 8",
    "VIP 9",
    "VIP 10",
  ];

  int _selectedIndex = 0;
  int _activeVipTier = 0; // 0 means no VIP active yet

  /// Starts completely empty — manually add your VIP 1 to VIP 10 configs here!
  /// Example when you want to add VIP 1:
  /// "VIP 1": VipTierConfig(
  ///   crestAssetPath: "assets/images/vip1_crest.png",
  ///   title: "VIP·1",
  ///   subtitle: "Astral Crownkeeper",
  ///   priceCoins: 30000000,
  ///   durationDays: 30,
  ///   privileges: [
  ///     VipPrivilegeItem(title: "Badge", assetPath: "assets/images/vip1_badge.png"),
  ///     VipPrivilegeItem(title: "Frame", assetPath: "assets/images/vip1_frame.png"),
  ///   ],
  /// ),
  final Map<String, VipTierConfig> _vipLevelsMap = const {};

  @override
  void initState() {
    super.initState();
    _loadActiveVipStatus();
  }

  Future<void> _loadActiveVipStatus() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _activeVipTier = prefs.getInt('mochi_active_vip_tier') ?? 0;
    });
  }

  Future<void> _buyVipForSelf(String tierName, VipTierConfig config) async {
    final prefs = await SharedPreferences.getInstance();
    final currentCoins = prefs.getInt('saved_user_coins') ?? 0;

    if (currentCoins < config.priceCoins) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            "Insufficient Gold Coins (${config.priceCoins} needed, you have $currentCoins)",
            style: const TextStyle(color: Colors.white),
          ),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    await prefs.setInt('saved_user_coins', currentCoins - config.priceCoins);
    final tierNumber = _selectedIndex + 1;
    await prefs.setInt('mochi_active_vip_tier', tierNumber);

    final history = prefs.getStringList('mochi_coin_history') ?? [];
    history.insert(
      0,
      "Activated $tierName (${config.durationDays} Days) for ${config.priceCoins} Gold Coins",
    );
    await prefs.setStringList('mochi_coin_history', history);

    if (!mounted) return;
    setState(() => _activeVipTier = tierNumber);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          "$tierName Activated for ${config.durationDays} Days!",
          style: const TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: MochiTheme.goldTop,
      ),
    );
  }

  void _openSendVipDialog(String tierName, VipTierConfig config) {
    final TextEditingController targetIdCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1A1512),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: Color(0xFFF3C64F), width: 1.4),
        ),
        title: Text(
          "Send $tierName",
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Color(0xFFF3C64F),
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              "Cost: ${config.priceCoins} Gold Coins / ${config.durationDays} Days",
              style: TextStyle(
                color: Colors.white.withOpacity(0.75),
                fontSize: 12.5,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: targetIdCtrl,
              keyboardType: TextInputType.number,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: "Enter Receiver User ID",
                hintStyle: TextStyle(color: Colors.white.withOpacity(0.45)),
                filled: true,
                fillColor: const Color(0xFF28211C),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              "Cancel",
              style: TextStyle(color: Colors.white60),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFF3C64F),
            ),
            onPressed: () async {
              final receiverId = targetIdCtrl.text.trim();
              if (receiverId.isEmpty) return;

              final prefs = await SharedPreferences.getInstance();
              final currentCoins = prefs.getInt('saved_user_coins') ?? 0;

              if (currentCoins < config.priceCoins) {
                if (!ctx.mounted) return;
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text("Insufficient Gold Coins to send VIP"),
                    backgroundColor: Colors.redAccent,
                  ),
                );
                return;
              }

              await prefs.setInt(
                'saved_user_coins',
                currentCoins - config.priceCoins,
              );

              final history = prefs.getStringList('mochi_coin_history') ?? [];
              history.insert(
                0,
                "Sent $tierName to ID: $receiverId (${config.priceCoins} Gold Coins)",
              );
              await prefs.setStringList('mochi_coin_history', history);

              if (!ctx.mounted) return;
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    "Sent $tierName to ID: $receiverId!",
                    style: const TextStyle(
                      color: Colors.black,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  backgroundColor: const Color(0xFFF3C64F),
                ),
              );
            },
            child: const Text(
              "Send",
              style: TextStyle(
                color: Colors.black,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeCategory = _vipCategories[_selectedIndex];
    final VipTierConfig? config = _vipLevelsMap[activeCategory];
    final bool isThisTierActive = _activeVipTier == (_selectedIndex + 1);

    return Scaffold(
      backgroundColor: const Color(0xFF0E0D0C),
      body: Stack(
        children: [
          // Optional background image when you configure one
          if (config?.backgroundAssetPath != null)
            Positioned.fill(
              child: Image.asset(
                config!.backgroundAssetPath!,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
            ),
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    const Color(0xFF1F1B18).withOpacity(0.92),
                    const Color(0xFF12100E).withOpacity(0.96),
                    const Color(0xFF0B0A09),
                  ],
                ),
              ),
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                // =============================================================
                // 1. TOP BAR (<   VIP)
                // =============================================================
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 16, 4),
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
                      const Expanded(
                        child: Text(
                          "VIP",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1,
                          ),
                        ),
                      ),
                      const SizedBox(width: 40),
                    ],
                  ),
                ),

                // =============================================================
                // 2. HORIZONTAL TABS (VIP 1 to VIP 10)
                // =============================================================
                SizedBox(
                  height: 40,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _vipCategories.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 22),
                    itemBuilder: (context, index) {
                      final isSelected = _selectedIndex == index;
                      return GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => setState(() => _selectedIndex = index),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              _vipCategories[index],
                              style: TextStyle(
                                color: isSelected
                                    ? const Color(0xFFF3C64F)
                                    : Colors.white.withOpacity(0.55),
                                fontSize: 15,
                                fontWeight: isSelected
                                    ? FontWeight.w800
                                    : FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 5),
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              height: 2.5,
                              width: isSelected ? 28 : 0,
                              decoration: BoxDecoration(
                                color: const Color(0xFFF3C64F),
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),

                // =============================================================
                // 3. BODY (Empty until you manually add VIP configs)
                // =============================================================
                Expanded(
                  child: config == null
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.workspace_premium_outlined,
                                color:
                                    const Color(0xFFF3C64F).withOpacity(0.45),
                                size: 54,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                "$activeCategory not configured yet",
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.55),
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        )
                      : SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                          child: Column(
                            children: [
                              // Crest Artwork
                              SizedBox(
                                height: 130,
                                child: Image.asset(
                                  config.crestAssetPath,
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, __, ___) => const Icon(
                                    Icons.workspace_premium_rounded,
                                    color: Color(0xFFF3C64F),
                                    size: 84,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              // Title (added manually by you)
                              Text(
                                config.title,
                                style: const TextStyle(
                                  color: Color(0xFFF3C64F),
                                  fontSize: 30,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1,
                                ),
                              ),
                              const SizedBox(height: 2),
                              // Subtitle (added manually by you)
                              Text(
                                config.subtitle,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.auto_awesome,
                                    color: const Color(0xFFF3C64F)
                                        .withOpacity(0.8),
                                    size: 15,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    "Exclusive privileges designed for you.",
                                    style: TextStyle(
                                      color: Colors.white.withOpacity(0.82),
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Icon(
                                    Icons.auto_awesome,
                                    color: const Color(0xFFF3C64F)
                                        .withOpacity(0.8),
                                    size: 15,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),

                              // 2-Column Privilege Boxes (exact same box style as image)
                              GridView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: config.privileges.length,
                                gridDelegate:
                                    const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 2,
                                  crossAxisSpacing: 12,
                                  mainAxisSpacing: 12,
                                  childAspectRatio: 1.28,
                                ),
                                itemBuilder: (context, idx) {
                                  final item = config.privileges[idx];
                                  return Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF28211B),
                                      borderRadius: BorderRadius.circular(18),
                                      border: Border.all(
                                        color: const Color(0xFFA68657)
                                            .withOpacity(0.55),
                                        width: 1.1,
                                      ),
                                    ),
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Expanded(
                                          child: Padding(
                                            padding: const EdgeInsets.all(4),
                                            child: Image.asset(
                                              item.assetPath,
                                              fit: BoxFit.contain,
                                              errorBuilder: (_, __, ___) =>
                                                  const Icon(
                                                Icons.stars_rounded,
                                                color: Color(0xFFF3C64F),
                                                size: 40,
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Flexible(
                                              child: Text(
                                                item.title,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  color: Color(0xFFEBD7B7),
                                                  fontSize: 13.5,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 2),
                                            const Icon(
                                              Icons.chevron_right_rounded,
                                              color: Color(0xFFEBD7B7),
                                              size: 16,
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                ),

                // =============================================================
                // 4. BOTTOM BUY & SEND BAR (Shown when you configure a VIP tier)
                // =============================================================
                if (config != null)
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1F1A16),
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(22),
                      ),
                      border: Border(
                        top: BorderSide(
                          color: const Color(0xFFF3C64F).withOpacity(0.25),
                        ),
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 20,
                              height: 20,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  colors: [
                                    Color(0xFFFFE57F),
                                    Color(0xFFFFB300),
                                  ],
                                ),
                              ),
                              child: const Icon(
                                Icons.music_note_rounded,
                                color: Color(0xFF7A4900),
                                size: 12,
                              ),
                            ),
                            const SizedBox(width: 7),
                            Text(
                              "${config.priceCoins}",
                              style: const TextStyle(
                                color: Color(0xFFF3C64F),
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            Text(
                              " / ${config.durationDays} Days",
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.8),
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            // Send Button
                            Expanded(
                              flex: 2,
                              child: SizedBox(
                                height: 48,
                                child: OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    side: const BorderSide(
                                      color: Color(0xFFF3C64F),
                                      width: 1.4,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(24),
                                    ),
                                  ),
                                  onPressed: () =>
                                      _openSendVipDialog(activeCategory, config),
                                  child: const Text(
                                    "Send",
                                    style: TextStyle(
                                      color: Color(0xFFF3C64F),
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            // Buy Button
                            Expanded(
                              flex: 3,
                              child: SizedBox(
                                height: 48,
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFFFFD60A),
                                    foregroundColor: Colors.black,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(24),
                                    ),
                                  ),
                                  onPressed: () =>
                                      _buyVipForSelf(activeCategory, config),
                                  child: Text(
                                    isThisTierActive ? "Active (Renew)" : "Buy",
                                    style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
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