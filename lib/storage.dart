import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'card_model.dart';

class CardStorage {
  static const _cardsKey = 'card_yar_cards_v1';
  static const _pinKey = 'card_yar_pin_v1';

  Future<List<BankCard>> loadCards() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_cardsKey);
    if (raw == null) return [];
    try {
      return (jsonDecode(raw) as List)
          .map((e) => BankCard.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveCards(List<BankCard> cards) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _cardsKey, jsonEncode(cards.map((e) => e.toJson()).toList()),
    );
  }

  Future<String?> loadPin() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_pinKey);
  }

  Future<void> savePin(String pin) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_pinKey, pin);
  }

  Future<String> exportJson() async {
    final cards = await loadCards();
    return const JsonEncoder.withIndent('  ')
        .convert(cards.map((e) => e.toJson()).toList());
  }

  Future<void> importJson(String source) async {
    final decoded = jsonDecode(source);
    // Supports both legacy list backups and the newer versioned envelope.
    final List<dynamic> entries;
    if (decoded is List) {
      entries = decoded;
    } else if (decoded is Map<String, dynamic> && decoded['cards'] is List) {
      entries = decoded['cards'] as List<dynamic>;
    } else {
      throw const FormatException('ساختار فایل پشتیبان معتبر نیست');
    }
    final cards = entries.map((e) {
      if (e is! Map) throw const FormatException('رکورد کارت معتبر نیست');
      return BankCard.fromJson(Map<String, dynamic>.from(e));
    }).toList();
    await saveCards(cards);
  }
}
