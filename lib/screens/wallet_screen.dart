import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/mochi_theme.dart';
import '../widgets/wavy_background.dart';
import 'message_screen.dart';

class CoinPackageModel {
  final int coins;
  final String priceLabel;

  const CoinPackageModel({
    required this.coins,
    required this.priceLabel,
  });
}

class CoinSellerModel {
  final String sellerId;
  final String sellerName;
  final String? avatarPath;
  final int coinBalance;
  final String whatsappNumber; // Include country code without '+', e.g. '923001234567'

  const CoinSellerModel({
    required this.sellerId,
    required this.sellerName,
    this.avatarPath,
    required this.coinBalance,
    required this.whatsappNumber,
  });
}

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  int _myGoldCoins = 2000000000;
  String _currentUserId = "";
  List<String> _coinHistory = [];

  // Starts empty — add your official coin packages here manually whenever ready:
  // Example: const CoinPackageModel(coins: 800000, priceLabel: '\$1.00'),
  final List<CoinPackageModel> _coinPackages = const [];

  // Starts empty — add your hired Coin Sellers here later:
  // Example:
  // CoinSellerModel(
  //   sellerId: '11143',
  //   sellerName: 'P rincess',
  //   coinBalance: 432550000,
  //   whatsappNumber: '923001234567',
  // ),
  final List<CoinSellerModel> _coinSellers = const [];

  @override
  void initState() {
    super.initState();
    _loadWalletData();
  }

  Future<void> _loadWalletData() async {
    final prefs = await SharedPreferences.getInstance();
    final coins = prefs.getInt('saved_user_coins') ?? 0;
    final uid = prefs.getString('saved_user_id') ?? "";
    final history = prefs.getStringList('mochi_coin_history') ?? [];

    if (!mounted) return;
    setState(() {
      _myGoldCoins = coins;
      _currentUserId = uid;
      _coinHistory = history;
    });
  }

  // Opens an in-app direct message session with the selected Coin Seller
  Future<void> _openInAppMessageWithSeller(CoinSellerModel seller) async {
    final prefs = await SharedPreferences.getInstance();
    final relRaw = prefs.getString('mochi_social_relations');
    final List<SocialUserModel> relations = relRaw != null && relRaw.isNotEmpty
        ? (jsonDecode(relRaw) as List)
            .map((e) => SocialUserModel.fromJson(e))
            .toList()
        : [];

    SocialUserModel sellerChatUser;
    final idx = relations.indexWhere((r) => r.userId == seller.sellerId);
    if (idx != -1) {
      relations[idx].relationStatus = 'accepted';
      sellerChatUser = relations[idx];
    } else {
      sellerChatUser = SocialUserModel(
        userId: seller.sellerId,
        userName: seller.sellerName,
        avatarPath: seller.avatarPath,
        relationStatus: 'accepted',
      );
      relations.insert(0, sellerChatUser);
    }

    await prefs.setString(
      'mochi_social_relations',
      jsonEncode(relations.map((r) => r.toJson()).toList()),
    );

    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _SellerDirectChatPage(
          currentUserId: _currentUserId,
          sellerUser: sellerChatUser,
          onMessageSent: (String text) async {
            final now = DateTime.now();
            final timeStr =
                "${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}";
            sellerChatUser.messages.add(
              ChatMessageItem(
                senderId: _currentUserId,
                text: text,
                time: timeStr,
              ),
            );
            await prefs.setString(
              'mochi_social_relations',
              jsonEncode(relations.map((r) => r.toJson()).toList()),
            );
          },
        ),
      ),
    );
  }

  // Launches WhatsApp directly to the Coin Seller's number
  Future<void> _openSellerWhatsApp(CoinSellerModel seller) async {
    final cleanPhone = seller.whatsappNumber.replaceAll(RegExp(r'[^0-9]'), '');
    final waUrl = "https://wa.me/$cleanPhone";

    // Uses platform channel / clipboard fallback so no extra package error occurs
    try {
      await const MethodChannel('plugins.flutter.io/url_launcher')
          .invokeMethod('launch', <String, Object>{
        'url': waUrl,
        'useSafariVC': false,
        'useWebView': false,
        'enableJavaScript': true,
        'enableDomStorage': true,
        'universalLinksOnly': false,
        'headers': <String, String>{},
      });
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: waUrl));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            "WhatsApp link copied: $waUrl",
            style: const TextStyle(color: Colors.white),
          ),
          backgroundColor: const Color(0xFF1B8A3D),
        ),
      );
    }
  }

  void _openTransactionHistory() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _WalletHistoryPage(history: _coinHistory),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: WavyBackground(
        child: SafeArea(
          child: Column(
            children: [
              // ===============================================================
              // 1. TOP APP BAR (<   Wallet   [History Icon])
              // ===============================================================
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 10, 14, 10),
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
                        "Wallet",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: _openTransactionHistory,
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: MochiTheme.goldTop.withOpacity(0.6),
                          ),
                          color: Colors.black.withOpacity(0.25),
                        ),
                        child: const Icon(
                          Icons.receipt_long_rounded,
                          color: MochiTheme.goldTop,
                          size: 19,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // ===============================================================
              // 2. BODY CONTENT
              // ===============================================================
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 6),

                      // MY GOLD COINS CARD (Exact Warm Gold/Cream Theme Color)
                      Container(
                        height: 132,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Color(0xFFF7EBD2),
                              Color(0xFFE5C896),
                              Color(0xFFD2AA6B),
                            ],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFE5C896).withOpacity(0.25),
                              blurRadius: 14,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: Stack(
                          children: [
                            // Right-side 3D Wallet & Coins Illustration
                            Positioned(
                              right: 8,
                              bottom: 0,
                              top: 4,
                              child: Image.asset(
                                'assets/images/wallet_card_art.png',
                                width: 145,
                                fit: BoxFit.contain,
                                errorBuilder: (_, __, ___) => Padding(
                                  padding: const EdgeInsets.only(right: 14),
                                  child: Icon(
                                    Icons.account_balance_wallet_rounded,
                                    size: 76,
                                    color: const Color(0xFF4A3214)
                                        .withOpacity(0.85),
                                  ),
                                ),
                              ),
                            ),

                            // Left-side Title & Dynamic User Coin Balance
                            Padding(
                              padding: const EdgeInsets.fromLTRB(18, 18, 16, 18),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Text(
                                    "My Gold Coins",
                                    style: TextStyle(
                                      color: Color(0xFF5A3E1B),
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      _buildGoldCoinBadge(size: 26),
                                      const SizedBox(width: 8),
                                      Text(
                                        "$_myGoldCoins",
                                        style: const TextStyle(
                                          color: Color(0xFF2B1B08),
                                          fontSize: 30,
                                          fontWeight: FontWeight.w900,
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

                      // MANUAL COIN PACKAGES GRID (Shown only when you add packages)
                      if (_coinPackages.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _coinPackages.length,
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                            childAspectRatio: 1.38,
                          ),
                          itemBuilder: (context, index) {
                            final pkg = _coinPackages[index];
                            return Container(
                              decoration: BoxDecoration(
                                color:
                                    const Color(0xFF1F1D1B).withOpacity(0.85),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: Colors.white.withOpacity(0.08),
                                ),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      _buildGoldCoinBadge(size: 20),
                                      const SizedBox(width: 6),
                                      Text(
                                        "${pkg.coins}",
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 18,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    pkg.priceLabel,
                                    style: const TextStyle(
                                      color: Color(0xFFFFD54F),
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ],

                      // COINS SELLER SECTION (Hidden when empty; displays hired sellers)
                      if (_coinSellers.isNotEmpty) ...[
                        const SizedBox(height: 22),
                        const Text(
                          "Coins Seller",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _coinSellers.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final seller = _coinSellers[index];
                            return _buildCoinSellerCard(seller);
                          },
                        ),
                      ],

                      const SizedBox(height: 24),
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

  Widget _buildGoldCoinBadge({double size = 22}) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFFFE57F),
            Color(0xFFFFB300),
          ],
        ),
        border: Border.all(
          color: const Color(0xFFFFF8E1),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFFFB300).withOpacity(0.45),
            blurRadius: 6,
          ),
        ],
      ),
      child: Center(
        child: Icon(
          Icons.music_note_rounded,
          color: const Color(0xFF7A4900),
          size: size * 0.62,
        ),
      ),
    );
  }

  Widget _buildCoinSellerCard(CoinSellerModel seller) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF1C1B1A).withOpacity(0.88),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Colors.white.withOpacity(0.08),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              // Seller DP
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: const Color(0xFF0A0922),
                  border: Border.all(
                    color: MochiTheme.goldTop.withOpacity(0.6),
                  ),
                  image: seller.avatarPath != null
                      ? DecorationImage(
                          image: kIsWeb
                              ? NetworkImage(seller.avatarPath!)
                              : FileImage(File(seller.avatarPath!))
                                  as ImageProvider,
                          fit: BoxFit.cover,
                        )
                      : null,
                ),
                child: seller.avatarPath == null
                    ? const Icon(
                        Icons.person_rounded,
                        color: Colors.white70,
                        size: 28,
                      )
                    : null,
              ),
              const SizedBox(width: 12),

              // Seller Name & ID
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      seller.sellerName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      "ID:${seller.sellerId}",
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.65),
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),

              // Seller Coin Balance
              Row(
                children: [
                  _buildGoldCoinBadge(size: 18),
                  const SizedBox(width: 5),
                  Text(
                    "Balance:${seller.coinBalance}",
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Message & WhatsApp Buttons
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => _openInAppMessageWithSeller(seller),
                  child: Container(
                    height: 40,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: Colors.white.withOpacity(0.35),
                        width: 1.2,
                      ),
                      color: Colors.transparent,
                    ),
                    child: const Center(
                      child: Text(
                        "Message",
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GestureDetector(
                  onTap: () => _openSellerWhatsApp(seller),
                  child: Container(
                    height: 40,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFFFFE042),
                          Color(0xFFFFC107),
                        ],
                      ),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.chat_rounded,
                          color: Color(0xFF1B8A3D),
                          size: 20,
                        ),
                        SizedBox(width: 6),
                        Text(
                          "WhatsApp",
                          style: TextStyle(
                            color: Color(0xFF2B1B08),
                            fontSize: 14.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WalletHistoryPage extends StatelessWidget {
  final List<String> history;

  const _WalletHistoryPage({required this.history});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: WavyBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 10, 16, 10),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        color: Colors.white,
                      ),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const Text(
                      "Coin Records",
                      style: TextStyle(
                        color: MochiTheme.goldTop,
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: history.isEmpty
                    ? Center(
                        child: Text(
                          "No coin transactions yet",
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.55),
                            fontSize: 15,
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: history.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, idx) => Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFF150D38).withOpacity(0.85),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: MochiTheme.goldTop.withOpacity(0.4),
                            ),
                          ),
                          child: Text(
                            history[idx],
                            style: const TextStyle(color: Colors.white),
                          ),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SellerDirectChatPage extends StatefulWidget {
  final String currentUserId;
  final SocialUserModel sellerUser;
  final Future<void> Function(String text) onMessageSent;

  const _SellerDirectChatPage({
    required this.currentUserId,
    required this.sellerUser,
    required this.onMessageSent,
  });

  @override
  State<_SellerDirectChatPage> createState() => _SellerDirectChatPageState();
}

class _SellerDirectChatPageState extends State<_SellerDirectChatPage> {
  final TextEditingController _msgCtrl = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: WavyBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 10, 16, 10),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        color: Colors.white,
                      ),
                      onPressed: () => Navigator.pop(context),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.sellerUser.userName,
                          style: const TextStyle(
                            color: MochiTheme.goldTop,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          "Official Coin Seller • ID: ${widget.sellerUser.userId}",
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.6),
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Expanded(
                child: widget.sellerUser.messages.isEmpty
                    ? Center(
                        child: Text(
                          "Message ${widget.sellerUser.userName} to buy Gold Coins",
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.55),
                            fontSize: 14,
                          ),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: widget.sellerUser.messages.length,
                        itemBuilder: (context, idx) {
                          final m = widget.sellerUser.messages[idx];
                          final isMe = m.senderId == widget.currentUserId;
                          return Align(
                            alignment: isMe
                                ? Alignment.centerRight
                                : Alignment.centerLeft,
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16),
                                color: isMe
                                    ? MochiTheme.neonPurple
                                    : const Color(0xFF150D38),
                                border: Border.all(
                                  color: isMe
                                      ? MochiTheme.goldTop
                                      : MochiTheme.neonPurple,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    m.text,
                                    style: const TextStyle(color: Colors.white),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    m.time,
                                    style: TextStyle(
                                      color: Colors.white.withOpacity(0.55),
                                      fontSize: 10,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 16),
                color: const Color(0xFF0A0922),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _msgCtrl,
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          hintText: "Write a message to seller...",
                          hintStyle: TextStyle(
                            color: Colors.white.withOpacity(0.45),
                          ),
                          filled: true,
                          fillColor: const Color(0xFF150D38),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    IconButton(
                      icon: const Icon(
                        Icons.send_rounded,
                        color: MochiTheme.goldTop,
                        size: 28,
                      ),
                      onPressed: () async {
                        final txt = _msgCtrl.text.trim();
                        if (txt.isEmpty) return;
                        _msgCtrl.clear();
                        await widget.onMessageSent(txt);
                        setState(() {});
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}