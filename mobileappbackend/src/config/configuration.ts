export default () => ({
  nodeEnv: process.env.NODE_ENV ?? 'development',
  port: parseInt(process.env.PORT ?? '3000', 10),
  databaseUrl: process.env.DATABASE_URL,
  dbSync: (process.env.DB_SYNC ?? 'true') === 'true',
  /** Allows /dev/simulation even when NODE_ENV=production (demo / staging on Render). */
  simulationEnabled:
    (process.env.SIMULATION_ENABLED ?? 'false') === 'true' ||
    (process.env.NODE_ENV ?? 'development') !== 'production',
  /**
   * Include OTP plaintext as `devCode` in /auth/otp/request.
   * For the technical-test demo (no real SMS). Never enable on a real banking prod.
   */
  otpExposeInResponse:
    (process.env.OTP_EXPOSE_IN_RESPONSE ?? 'false') === 'true' ||
    (process.env.SIMULATION_ENABLED ?? 'false') === 'true' ||
    (process.env.NODE_ENV ?? 'development') !== 'production',
  jwt: {
    accessSecret: process.env.JWT_ACCESS_SECRET,
    accessTtlSeconds: parseInt(process.env.JWT_ACCESS_TTL_SECONDS ?? '900', 10),
    refreshTtlSeconds: parseInt(process.env.JWT_REFRESH_TTL_SECONDS ?? '2592000', 10),
  },
  otp: {
    ttlSeconds: parseInt(process.env.OTP_TTL_SECONDS ?? '300', 10),
    length: parseInt(process.env.OTP_LENGTH ?? '6', 10),
  },
  throttle: {
    ttlMs: parseInt(process.env.THROTTLE_TTL_MS ?? '60000', 10),
    limit: parseInt(process.env.THROTTLE_LIMIT ?? '100', 10),
  },
  firebase: {
    /** Raw JSON string of the Firebase service-account key (preferred on Render). */
    serviceAccountJson: process.env.FIREBASE_SERVICE_ACCOUNT_JSON ?? '',
    /** Or path to the downloaded service-account JSON file (local/dev). */
    serviceAccountPath: process.env.FIREBASE_SERVICE_ACCOUNT_PATH ?? '',
  },
});
