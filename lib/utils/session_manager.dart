class SessionManager {
  SessionManager._();

  static final SessionManager instance = SessionManager._();

  int? _currentUserId;
  String? _currentUserName;
  String? _currentUserEmail;

  int? get currentUserId => _currentUserId;
  String? get currentUserName => _currentUserName;
  String? get currentUserEmail => _currentUserEmail;

  bool get isLoggedIn => _currentUserId != null;

  void setUser({
    required int id,
    required String name,
    required String email,
  }) {
    _currentUserId = id;
    _currentUserName = name;
    _currentUserEmail = email;
  }

  void clear() {
    _currentUserId = null;
    _currentUserName = null;
    _currentUserEmail = null;
  }
}