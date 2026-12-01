import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// One assigned profile item, such as level, badge, relation, or bag item.
class MochiProfileBagItem {
  final String type;
  final String label;
  final String value;

  const MochiProfileBagItem({
    required this.type,
    required this.label,
    required this.value,
  });

  Map<String, dynamic> toJson() => {
        'type': type,
        'label': label,
        'value': value,
      };

  factory MochiProfileBagItem.fromJson(Map<String, dynamic> json) {
    return MochiProfileBagItem(
      type: (json['type'] ?? '').toString(),
      label: (json['label'] ?? '').toString(),
      value: (json['value'] ?? '').toString(),
    );
  }
}

/// Stores profile items separately for each user ID.
/// Assigning an item of an existing type replaces that type for that user.
class MochiProfileBagStore {
  MochiProfileBagStore._();

  static final MochiProfileBagStore instance = MochiProfileBagStore._();

  String _key(String userId) => 'mochi_profile_bag_$userId';

  Future<List<MochiProfileBagItem>> getItemsForUserId(String userId) async {
    final id = userId.trim();
    if (id.isEmpty) return [];

    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key(id));
    if (raw == null || raw.isEmpty) return [];

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return decoded
          .whereType<Map>()
          .map((item) => MochiProfileBagItem.fromJson(
                Map<String, dynamic>.from(item),
              ))
          .where((item) =>
              item.type.isNotEmpty &&
              item.label.isNotEmpty &&
              item.value.isNotEmpty)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> assignItemToUserId({
    required String userId,
    required String type,
    required String label,
    required String value,
  }) async {
    final id = userId.trim();
    final itemType = type.trim();
    final itemLabel = label.trim();
    final itemValue = value.trim();

    if (id.isEmpty ||
        itemType.isEmpty ||
        itemLabel.isEmpty ||
        itemValue.isEmpty) {
      throw ArgumentError('userId, type, label and value are required.');
    }

    final items = await getItemsForUserId(id);
    items.removeWhere((item) => item.type == itemType);
    items.add(MochiProfileBagItem(
      type: itemType,
      label: itemLabel,
      value: itemValue,
    ));

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key(id),
      jsonEncode(items.map((item) => item.toJson()).toList()),
    );
  }
}
