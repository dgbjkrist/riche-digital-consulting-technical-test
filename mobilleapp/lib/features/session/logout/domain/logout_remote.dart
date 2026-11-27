/// Port for remote logout — domain stays free of Dio/HTTP.
abstract class LogoutRemote {
  Future<void> logout();
}
