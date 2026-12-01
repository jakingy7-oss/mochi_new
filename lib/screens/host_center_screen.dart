import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AgencyModel {
  final String agencyId; // Same as Owner UID
  final String ownerName;
  final String whatsappNumber;
  final String? agencyBagAsset; // You can manually attach bag asset later
  final List<String> hostMemberIds;

  AgencyModel({
    required this.agencyId,
    required this.ownerName,
    required this.whatsappNumber,
    this.agencyBagAsset,
    this.hostMemberIds = const [],
  });

  Map<String, dynamic> toJson() => {
        'agencyId': agencyId,
        'ownerName': ownerName,
        'whatsappNumber': whatsappNumber,
        'agencyBagAsset': agencyBagAsset,
        'hostMemberIds': hostMemberIds,
      };

  factory AgencyModel.fromJson(Map<String, dynamic> json) => AgencyModel(
        agencyId: json['agencyId'] ?? '',
        ownerName: json['ownerName'] ?? 'Agency Owner',
        whatsappNumber: json['whatsappNumber'] ?? '',
        agencyBagAsset: json['agencyBagAsset'],
        hostMemberIds: json['hostMemberIds'] != null
            ? List<String>.from(json['hostMemberIds'])
            : [],
      );
}

class HostCenterScreen extends StatefulWidget {
  const HostCenterScreen({super.key});

  @override
  State<HostCenterScreen> createState() => _HostCenterScreenState();
}

class _HostCenterScreenState extends State<HostCenterScreen> {
  int _tabIndex = 0; // 0 = Join Agency, 1 = Create Agency

  final TextEditingController _searchAgentIdCtrl = TextEditingController();
  final TextEditingController _createUidCtrl = TextEditingController();
  final TextEditingController _whatsappCtrl = TextEditingController();

  String _myUserId = "";
  String _myUserName = "MIMI USER";
  AgencyModel? _searchedAgency;
  String? _joinedAgencyId;

  @override
  void initState() {
    super.initState();
    _loadUserInfo();
  }

  Future<void> _loadUserInfo() async {
    final prefs = await SharedPreferences.getInstance();
    final uid = prefs.getString('saved_user_id') ?? "";
    final name = prefs.getString('saved_name') ?? "MIMI USER";
    final joined = prefs.getString('mochi_joined_agency_$uid');

    if (!mounted) return;
    setState(() {
      _myUserId = uid;
      _myUserName = name;
      _createUidCtrl.text = uid;
      _joinedAgencyId = joined;
    });
  }

  Future<List<AgencyModel>> _getAllAgencies() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('mochi_agencies_db');
    if (raw == null || raw.isEmpty) return [];
    return (jsonDecode(raw) as List)
        .map((e) => AgencyModel.fromJson(e))
        .toList();
  }

  Future<void> _saveAllAgencies(List<AgencyModel> list) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'mochi_agencies_db',
      jsonEncode(list.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> _searchAgencyById() async {
    final queryId = _searchAgentIdCtrl.text.trim();
    if (queryId.isEmpty) return;

    final all = await _getAllAgencies();
    final match = all.where((a) => a.agencyId == queryId).toList();

    setState(() {
      _searchedAgency = match.isNotEmpty ? match.first : null;
    });

    if (match.isEmpty && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("No agency found with this Agent ID"),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  Future<void> _joinSearchedAgency() async {
    if (_searchedAgency == null) return;
    final prefs = await SharedPreferences.getInstance();
    final all = await _getAllAgencies();
    final idx =
        all.indexWhere((a) => a.agencyId == _searchedAgency!.agencyId);
    if (idx != -1 && !all[idx].hostMemberIds.contains(_myUserId)) {
      all[idx].hostMemberIds.add(_myUserId);
      await _saveAllAgencies(all);
    }
    await prefs.setString(
      'mochi_joined_agency_$_myUserId',
      _searchedAgency!.agencyId,
    );

    if (!mounted) return;
    setState(() => _joinedAgencyId = _searchedAgency!.agencyId);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          "Joined Agency ${_searchedAgency!.ownerName} (ID: ${_searchedAgency!.agencyId})!",
          style: const TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: const Color(0xFFFFD60A),
      ),
    );
  }

  Future<void> _createAgency() async {
    final uidInput = _createUidCtrl.text.trim();
    final phoneInput = _whatsappCtrl.text.trim();

    if (uidInput.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please enter your User UID"),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    if (phoneInput.length != 11 || int.tryParse(phoneInput) == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please enter a valid 11-digit WhatsApp number"),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    final all = await _getAllAgencies();
    if (all.any((a) => a.agencyId == uidInput)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("An agency already exists on this UID!"),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    final newAgency = AgencyModel(
      agencyId: uidInput,
      ownerName: _myUserName,
      whatsappNumber: phoneInput,
      agencyBagAsset: null, // Ready for you to manually attach bag in panel
      hostMemberIds: [uidInput],
    );

    all.add(newAgency);
    await _saveAllAgencies(all);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('mochi_joined_agency_$_myUserId', uidInput);

    if (!mounted) return;
    setState(() {
      _joinedAgencyId = uidInput;
      _tabIndex = 0;
      _searchAgentIdCtrl.text = uidInput;
      _searchedAgency = newAgency;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          "Agency Created! Your Agency ID is $uidInput",
          style: const TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: const Color(0xFFFFD60A),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF14100C),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF2B2112),
              Color(0xFF15110B),
              Color(0xFF0E0C08),
            ],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
            child: Column(
              children: [
                // Top Bar
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        color: Colors.white,
                      ),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const Expanded(
                      child: Text(
                        "Apply to join the team",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 40),
                  ],
                ),

                const SizedBox(height: 16),

                // Join Agency | Create Agency Toggle Pill
                Container(
                  height: 48,
                  decoration: BoxDecoration(
                    color: const Color(0xFF1F1912),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: const Color(0xFFF3C64F).withOpacity(0.5),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _tabIndex = 0),
                          child: Container(
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(24),
                              gradient: _tabIndex == 0
                                  ? const LinearGradient(
                                      colors: [
                                        Color(0xFFFFCA28),
                                        Color(0xFFF57F17),
                                      ],
                                    )
                                  : null,
                            ),
                            child: Text(
                              "Join Agency",
                              style: TextStyle(
                                color: _tabIndex == 0
                                    ? Colors.white
                                    : Colors.white60,
                                fontSize: 15.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _tabIndex = 1),
                          child: Container(
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(24),
                              gradient: _tabIndex == 1
                                  ? const LinearGradient(
                                      colors: [
                                        Color(0xFFFFCA28),
                                        Color(0xFFF57F17),
                                      ],
                                    )
                                  : null,
                            ),
                            child: Text(
                              "Create Agency",
                              style: TextStyle(
                                color: _tabIndex == 1
                                    ? Colors.white
                                    : Colors.white60,
                                fontSize: 15.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                if (_tabIndex == 0)
                  // JOIN AGENCY CARD
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: const Color(0xFF241D15),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Colors.white.withOpacity(0.08),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "Agent ID",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _searchAgentIdCtrl,
                          keyboardType: TextInputType.number,
                          style: const TextStyle(color: Colors.white),
                          decoration: InputDecoration(
                            hintText: "Please enter the agent ID",
                            hintStyle: TextStyle(
                              color: Colors.white.withOpacity(0.4),
                            ),
                            filled: true,
                            fillColor: const Color(0xFF332A20),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          "Enter the ID of your agent, and you will become the host after the host apply is approved. After becoming an hoster, your income will be entrusted to your agent",
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.82),
                            fontSize: 13,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 22),
                        Center(
                          child: SizedBox(
                            width: 210,
                            height: 48,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFFFD60A),
                                foregroundColor: const Color(0xFF3E2608),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(24),
                                ),
                              ),
                              onPressed: _searchAgencyById,
                              child: const Text(
                                "Apply",
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ),
                        ),

                        // Searched Agency Result + Join Option
                        if (_searchedAgency != null) ...[
                          const SizedBox(height: 20),
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: const Color(0xFF18130D),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: const Color(0xFFFFD60A),
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.verified_user_rounded,
                                  color: Color(0xFFFFD60A),
                                  size: 36,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        "${_searchedAgency!.ownerName}'s Agency",
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 15,
                                        ),
                                      ),
                                      Text(
                                        "Agency ID: ${_searchedAgency!.agencyId}",
                                        style: const TextStyle(
                                          color: Color(0xFFFFD60A),
                                          fontSize: 12.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFFFFD60A),
                                    foregroundColor: Colors.black,
                                  ),
                                  onPressed: _joinSearchedAgency,
                                  child: Text(
                                    _joinedAgencyId ==
                                            _searchedAgency!.agencyId
                                        ? "Joined"
                                        : "Join",
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  )
                else
                  // CREATE AGENCY CARD
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: const Color(0xFF241D15),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Colors.white.withOpacity(0.08),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "Your User UID (Agency ID)",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _createUidCtrl,
                          keyboardType: TextInputType.number,
                          style: const TextStyle(color: Colors.white),
                          decoration: InputDecoration(
                            hintText: "Enter your UID",
                            hintStyle: TextStyle(
                              color: Colors.white.withOpacity(0.4),
                            ),
                            filled: true,
                            fillColor: const Color(0xFF332A20),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          "WhatsApp Number (11 Digits)",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _whatsappCtrl,
                          keyboardType: TextInputType.phone,
                          maxLength: 11,
                          style: const TextStyle(color: Colors.white),
                          decoration: InputDecoration(
                            counterStyle:
                                const TextStyle(color: Colors.white54),
                            hintText: "e.g. 03001234567",
                            hintStyle: TextStyle(
                              color: Colors.white.withOpacity(0.4),
                            ),
                            filled: true,
                            fillColor: const Color(0xFF332A20),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Center(
                          child: SizedBox(
                            width: 220,
                            height: 48,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFFFD60A),
                                foregroundColor: const Color(0xFF3E2608),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(24),
                                ),
                              ),
                              onPressed: _createAgency,
                              child: const Text(
                                "Create Agency",
                                style: TextStyle(
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}