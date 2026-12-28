/** Envelope returned by every Laravel API endpoint (see backend ApiResponse trait). */
export type ApiSuccess<T> = {
  success: true;
  message: string;
  data: T;
};

export type ApiFailure = {
  success: false;
  message: string;
  /** Stable machine-readable code, e.g. "validation_error", "token_expired", "session_expired". */
  code: string | null;
  /** Field -> messages, present for validation_error. */
  errors?: Record<string, string[]>;
};

export type ApiEnvelope<T> = ApiSuccess<T> | ApiFailure;

export type AuthUser = {
  id: number;
  regno: string | null;
  name: string;
  email: string;
  mobile: string | null;
  role: { id: number; name: string | null };
  last_login_at: string | null;
  /** Artist accounts: has the full profile been submitted? */
  profile_completed?: boolean;
  /** Artist accounts: incomplete profile, but an update is waiting for review. */
  profile_pending?: boolean;
  /** Accounts this login can switch between (Individual Artist + the groups it owns); empty if only one. */
  accounts?: LinkedAccount[];
  /** An Artist Group opened from its owner's login (no password of its own). */
  linked_account?: boolean;
  /** "suspended": signed in read-only (the server refuses changes with code account_suspended). */
  account_status?: "active" | "suspended" | "revoked";
  /** Notice shown while suspended; null otherwise. */
  account_notice?: string | null;
};

export type LinkedAccount = { id: number; regno: string | null; name: string; role: string; current: boolean };

/** data of POST /auth/login and /auth/refresh on the Laravel side. */
export type TokenData = {
  access_token: string;
  token_type: "bearer";
  expires_in: number;
  refresh_ttl: number;
  user: AuthUser;
};

/**
 * Two-step login (2FA): POST /auth/login returns this instead of a token when
 * the user has it on; the OTP sent to `destination` completes the login.
 */
export type TwoFactorChallenge = {
  challenge: string;
  channel: "email" | "mobile";
  /** Masked email / mobile, e.g. "ab•••@gmail.com", "••••••3210". */
  destination: string;
  expires_in: number;
  resend_after: number;
  /** APP_ENV=local only. */
  debug_otp?: string;
};
