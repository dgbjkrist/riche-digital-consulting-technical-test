class SignedInSession {
  const SignedInSession({
    required this.userId,
    required this.phoneNumber,
    required this.accessToken,
    required this.refreshToken,
    required this.expiresIn,
    this.displayName,
  });

  final String userId;
  final String phoneNumber;
  final String accessToken;
  final String refreshToken;
  final int expiresIn;
  final String? displayName;

  SignedInSession copyWithTokens({
    required String accessToken,
    required String refreshToken,
    required int expiresIn,
  }) {
    return SignedInSession(
      userId: userId,
      phoneNumber: phoneNumber,
      accessToken: accessToken,
      refreshToken: refreshToken,
      expiresIn: expiresIn,
      displayName: displayName,
    );
  }
}
