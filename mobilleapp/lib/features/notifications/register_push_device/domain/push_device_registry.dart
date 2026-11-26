abstract class PushDeviceRegistry {
  Future<void> register({
    required String token,
    String? deviceId,
    String? platform,
  });

  Future<void> unregister(String registryId);
}
