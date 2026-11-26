class AccessCredentials {
  String accessToken = '';
  String refreshToken = '';

  bool get hasAccess => accessToken.isNotEmpty;
  bool get hasRefresh => refreshToken.isNotEmpty;

  void apply({required String access, required String refresh}) {
    accessToken = access;
    refreshToken = refresh;
  }

  void clear() {
    accessToken = '';
    refreshToken = '';
  }
}
