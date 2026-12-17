import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../utils/language_manager.dart';
import '../utils/session_manager.dart';

class AppProvider extends ChangeNotifier {
  final LanguageManager _languageManager = LanguageManager.instance;
  final SessionManager _sessionManager = SessionManager.instance;

  int _dataRevision = 0;

  AppProvider() {
    _languageManager.languageNotifier.addListener(_onExternalChange);
    DatabaseHelper.dataChanged.addListener(_onExternalChange);
  }

  void _onExternalChange() {
    _dataRevision++;
    notifyListeners();
  }

  String get languageCode => _languageManager.languageNotifier.value;

  Locale get locale {
    final code = languageCode.trim().toLowerCase();
    if (code.startsWith('ar')) return const Locale('ar');
    if (code.startsWith('it')) return const Locale('it');
    return const Locale('fr');
  }

  TextDirection get textDirection => _languageManager.textDirection;

  bool get isLoggedIn => _sessionManager.isLoggedIn;

  int? get currentUserId => _sessionManager.currentUserId;

  int get dataRevision => _dataRevision;

  String tr(String key) => _languageManager.tr(key);

  Future<void> setLanguage(String code) async {
    await _languageManager.setLanguage(code);
    notifyListeners();
  }

  void notifyDataUpdated() {
    _dataRevision++;
    notifyListeners();
  }

  @override
  void dispose() {
    _languageManager.languageNotifier.removeListener(_onExternalChange);
    DatabaseHelper.dataChanged.removeListener(_onExternalChange);
    super.dispose();
  }
}
