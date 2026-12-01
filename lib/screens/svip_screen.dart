import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/mochi_theme.dart';

class SvipPrivilegeItem {
  final String title;
  final String assetPath;

  const SvipPrivilegeItem({
    required this.title,
    required this.assetPath,
  });
}

class SvipTierConfig {
  final String crestAssetPath;
  final String title;
  final String subtitle;
  final String? backgroundAssetPath;
  final int priceCoins;
  final int durationDays;
  final List<SvipPrivilegeItem> privileges;

  const SvipTierConfig({
    required this.crestAssetPath,
    required this.title,
    required this.subtitle,
    this.backgroundAssetPath,
    required this.priceCoins,
    this.durationDays = 30,
    required this.privileges,
  });
}

class SvipScreen extends StatefulWidget {
  const SvipScreen({super.key});

  @override
  State<SvipScreen> createState() => _SvipScreenState();
}

class _SvipScreenState extends State<SvipScreen> {
  final List<String> _svipCategories = const [
    "SVIP 1",
    "SVIP 2",
    "SVIP 3",
    "SVIP 4",
    "SVIP 5",
  ];

  int _selectedIndex = 0;
  int _activeSvipTier = 0; // 0 means SVIP is NOT active until user purchases

  /// Starts completely empty — manually add your SVIP 1 to SVIP 5 configs here!
  /// Example when you want to add SVIP 1:
  /// "SVIP 1": SvipTierConfig(
  ///   crestAssetPath: "assets/images/svip1_crest.png",
  ///   title: "Silver Lynx",
  ///   subtitle: "Astral Crownkeeper",
  ///   priceCoins: 50000000,
  ///   durationDays: 30,
  ///   privileges: [
  ///     SvipPrivilegeItem(title: "Special Room Welcome", assetPath: "assets/images/svip1_welcome.png"),
  ///     SvipPrivilegeItem(title: "Special Medal", assetPath: "assets/images/svip1_medal.png"),
  ///   ],
  /// ),
  final Map<String, SvipTierConfig> _svipLevelsMap = const {};

  @override
  void initState() {
    super.initState();
    _loadActiveSvipStatus();
  }

  Future<void> _loadActiveSvipStatus() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _activeSvipTier = prefs.getInt('mochi_active_svip_tier') ?? 0;
    });
  }

  void _handleGetSvipTap() {
    final activeCategory = _svipCategories[_selectedIndex];
    final SvipTierConfig? config = _svipLevelsMap[activeCategory];

    if (config == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            "$activeCategory package is not configured yet.",
            style: const TextStyle(color: Colors.white),
          ),
          backgroundColor: const Color(0xFF28211B),
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1A1512),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: Color(0xFFF3C64F), width: 1.5),
        ),
        title: Text(
          "Activate $activeCategory",
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Color(0xFFF3C64F),
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          "Purchase $activeCategory (${config.title}) for ${config.priceCoins} Gold Coins / ${config.durationDays} Days?\n\nSVIP privileges become active immediately after purchase.",
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white.withOpacity(0.85),
            fontSize: 13.5,
          ),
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
              final prefs = await SharedPreferences.getInstance();
              final currentCoins = prefs.getInt('saved_user_coins') ?? 0;

              if (currentCoins < config.priceCoins) {
                if (!ctx.mounted) return;
                Navigator.pop(ctx);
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

              await prefs.setInt(
                'saved_user_coins',
                currentCoins - config.priceCoins,
              );
              final tierNum = _selectedIndex + 1;
              await prefs.setInt('mochi_active_svip_tier', tierNum);

              final history = prefs.getStringList('mochi_coin_history') ?? [];
              history.insert(
                0,
                "Purchased $activeCategory (${config.durationDays} Days) for ${config.priceCoins} Gold Coins",
              );
              await prefs.setStringList('mochi_coin_history', history);

              if (!ctx.mounted) return;
              Navigator.pop(ctx);
              setState(() => _activeSvipTier = tierNum);

              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    "$activeCategory is now ACTIVE!",
                    style: const TextStyle(
                      color: Colors.black,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  backgroundColor: MochiTheme.goldTop,
                ),
              );
            },
            child: const Text(
              "Purchase & Activate",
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
    final activeCategory = _svipCategories[_selectedIndex];
    final SvipTierConfig? config = _svipLevelsMap[activeCategory];
    final bool isThisSvipActive = _activeSvipTier == (_selectedIndex + 1);

    return Scaffold(
      backgroundColor: const Color(0xFF0E0D0C),
      body: Stack(
        children: [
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
                    const Color(0xFF1C1824).withOpacity(0.92),
                    const Color(0xFF121014).withOpacity(0.96),
                    const Color(0xFF0B0A0C),
                  ],
                ),
              ),
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                // =============================================================
                // 1. TOP BAR (<   Pyara sa "SVIP" Title   [Get SVIP] Pill)
                // =============================================================
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 10, 14, 6),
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
                      const SizedBox(width: 24),
                      // Pyara sa SVIP Title (replacing Riwa Play)
                      Expanded(
                        child: Center(
                          child: ShaderMask(
                            shaderCallback: (bounds) => const LinearGradient(
                              colors: [
                                Color(0xFFFFF2B2),
                                Color(0xFFF3C64F),
                                Color(0xFFFF9E6D),
                              ],
                            ).createShader(bounds),
                            child: const Text(
                              "SVIP",
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 2.2,
                              ),
                            ),
                          ),
                        ),
                      ),
                      // Get SVIP Pill Button
                      GestureDetector(
                        onTap: _handleGetSvipTap,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            gradient: const LinearGradient(
                              colors: [
                                Color(0xFFFFCE54),
                                Color(0xFFFF6E7F),
                              ],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFFFF8E6E).withOpacity(0.35),
                                blurRadius: 10,
                              ),
                            ],
                          ),
                          child: Text(
                            isThisSvipActive ? "Active" : "Get SVIP",
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // =============================================================
                // 2. CATEGORIES (SVIP 1 to SVIP 5)
                // =============================================================
                SizedBox(
                  height: 40,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: List.generate(_svipCategories.length, (index) {
                      final isSelected = _selectedIndex == index;
                      return GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => setState(() => _selectedIndex = index),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              _svipCategories[index],
                              style: TextStyle(
                                color: isSelected
                                    ? const Color(0xFFF3C64F)
                                    : Colors.white.withOpacity(0.55),
                                fontSize: 14.5,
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
                    }),
                  ),
                ),

                // =============================================================
                // 3. BODY (Empty until you manually add SVIP configs)
                // =============================================================
                Expanded(
                  child: config == null
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.military_tech_outlined,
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
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                          child: Column(
                            children: [
                              // Crest Artwork
                              SizedBox(
                                height: 140,
                                child: Image.asset(
                                  config.crestAssetPath,
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, __, ___) => const Icon(
                                    Icons.military_tech_rounded,
                                    color: Color(0xFFF3C64F),
                                    size: 86,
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
                                  letterSpacing: 0.8,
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
              ],
            ),
          ),
        ],
      ),
    );
  }
}