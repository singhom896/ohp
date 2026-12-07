"use client";

import { useEffect, useState, type FormEvent } from "react";
import { api, ApiError } from "@/lib/api/client";
import type { TwoFactorChallenge } from "@/lib/api/types";
import { useAuth } from "@/components/auth/AuthProvider";
import CaptchaField, { useCaptcha } from "@/components/auth/Captcha";

/** Challenge gone (expired / used / too many codes): back to the password step. */
const RESTART_CODES = new Set(["two_factor_expired", "two_factor_limit"]);

/**
 * Second step of a two-step login: the 6-digit code sent to the user's
 * registered email / mobile. `onRestart` returns to the password form.
 */
function TwoFactorStep({ challenge, onRestart }: { challenge: TwoFactorChallenge; onRestart: (message: string | null) => void }) {
  const { verifyTwoFactor } = useAuth();
  const [info, setInfo] = useState(challenge);
  const [otp, setOtp] = useState("");
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [message, setMessage] = useState<string | null>(null);
  const [wait, setWait] = useState(challenge.resend_after);

  useEffect(() => {
    if (wait <= 0) return;
    const t = window.setTimeout(() => setWait((w) => w - 1), 1000);
    return () => window.clearTimeout(t);
  }, [wait]);

  const fail = (err: unknown) => {
    if (err instanceof ApiError && err.code && RESTART_CODES.has(err.code)) return onRestart(err.message);
    setError(err instanceof ApiError ? err.field("otp") ?? err.message : "Something went wrong. Please try again.");
  };

  const onSubmit = async (e: FormEvent<HTMLFormElement>) => {
    e.preventDefault();
    setMessage(null);
    if (!/^\d{6}$/.test(otp)) {
      setError("Please enter the 6-digit verification code.");
      document.getElementById("login-otp")?.focus();
      return;
    }
    setBusy(true);
    setError(null);
    try {
      await verifyTwoFactor(info.challenge, otp, false);
      // AuthProvider redirects to ?next= or the role's dashboard.
    } catch (err) {
      fail(err);
      setOtp("");
      setBusy(false);
    }
  };

  const resend = async () => {
    setError(null);
    setMessage(null);
    try {
      const res = await api.post<Omit<TwoFactorChallenge, "challenge">>("/auth/login/two-factor/resend", { challenge: info.challenge });
      setInfo({ ...info, ...res.data });
      setWait(res.data.resend_after);
      setMessage(res.message);
    } catch (err) {
      fail(err);
      const retry = err instanceof ApiError ? Number(err.field("retry_after")) : NaN;
      if (retry > 0) setWait(retry);
    }
  };

  const where = info.channel === "email" ? "email address" : "mobile number";

  return (
    <>
      <div className="alert alert-info py-2" role="status">
        <i className="bi bi-shield-lock me-2" aria-hidden="true" />
        For your security, enter the 6-digit code sent to your {where} <b>{info.destination}</b>.
      </div>
      {info.debug_otp && <div className="alert alert-secondary py-2 small">Development only — code: {info.debug_otp}</div>}
      {message && !error && (
        <div className="alert alert-success py-2" role="status">
          {message}
        </div>
      )}
      {error && (
        <div className="alert alert-danger py-2" role="alert">
          {error}
        </div>
      )}

      <form onSubmit={onSubmit} noValidate>
        <div className="field">
          <label htmlFor="login-otp">Verification Code</label>
          <input
            id="login-otp"
            name="otp"
            type="text"
            inputMode="numeric"
            autoComplete="one-time-code"
            maxLength={6}
            placeholder="Enter 6-digit code"
            autoFocus
            value={otp}
            onChange={(e) => setOtp(e.target.value.replace(/\D/g, "").slice(0, 6))}
            aria-invalid={!!error}
          />
        </div>
        <div className="field">
          <button className="submit" type="submit" disabled={busy || otp.length !== 6} aria-busy={busy}>
            {busy ? "Verifying…" : "Verify & Login"}
          </button>
        </div>
        <div className="d-flex justify-content-between small">
          <button type="button" className="btn btn-link p-0 small" onClick={resend} disabled={busy || wait > 0}>
            {wait > 0 ? `Resend code in ${wait}s` : "Resend code"}
          </button>
          <button type="button" className="btn btn-link p-0 small" onClick={() => onRestart(null)} disabled={busy}>
            Back to login
          </button>
        </div>
      </form>
    </>
  );
}

type Field = "login" | "password" | "captcha";
type Values = Record<Field, string>;
type Errors = Partial<Record<Field, string>>;

/** Client-side checks; the same rules are enforced again by Laravel. */
function validate(v: Values): Errors {
  const errs: Errors = {};
  if (!v.login.trim()) errs.login = "Please enter your registered mobile number or email.";
  if (!v.password) errs.password = "Please enter your password.";
  if (!v.captcha.trim()) errs.captcha = "Please enter the CAPTCHA code.";
  return errs;
}

export default function LoginForm() {
  const { login } = useAuth();
  const captcha = useCaptcha();
  const [values, setValues] = useState<Values>({ login: "", password: "", captcha: "" });
  const [submitting, setSubmitting] = useState(false);
  const [submitted, setSubmitted] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [fieldErrors, setFieldErrors] = useState<Errors>({});
  const [notice, setNotice] = useState<string | null>(null);
  const [twoFactor, setTwoFactor] = useState<TwoFactorChallenge | null>(null);

  // proxy.ts / AuthProvider add ?reason=expired when a session ran out;
  // /reset-password sends ?reset=1 after a password change.
  const [success, setSuccess] = useState<string | null>(null);
  useEffect(() => {
    const q = new URLSearchParams(window.location.search);
    const msg = q.get("reason") === "expired" ? "Your session has expired. Please log in again." : null;
    const ok = q.get("reset") === "1" ? "Your password has been reset. Please log in with your new password." : null;
    if (!msg && !ok) return;
    const t = window.setTimeout(() => { setNotice(msg); setSuccess(ok); }, 0);
    return () => window.clearTimeout(t);
  }, []);

  // After the first submit, re-check as the user types so errors clear live.
  const change = (field: Field, value: string) => {
    const next = { ...values, [field]: value };
    setValues(next);
    if (submitted) setFieldErrors(validate(next));
  };

  const onSubmit = async (e: FormEvent<HTMLFormElement>) => {
    e.preventDefault();
    setSubmitted(true);
    setError(null);
    setNotice(null);

    const errs = validate(values);
    setFieldErrors(errs);
    if (Object.keys(errs).length) {
      document.getElementById(errs.login ? "login-id" : errs.password ? "login-password" : "captcha")?.focus();
      return;
    }

    setSubmitting(true);
    try {
      // No "Remember me": the session cookie ends when the browser is closed.
      const result = await login(values.login.trim(), values.password, false, { captcha: values.captcha.trim(), captcha_key: captcha.key });
      // Signed in: AuthProvider redirects to ?next= or the role's dashboard.
      // Two-step login on: show the OTP step instead.
      if (result.twoFactor) {
        setTwoFactor(result.twoFactor);
        setValues((v) => ({ ...v, password: "", captcha: "" }));
        setSubmitting(false);
      }
    } catch (err) {
      if (err instanceof ApiError) {
        setError(err.message);
        setFieldErrors({ login: err.field("login"), password: err.field("password"), captcha: err.field("captcha") ?? err.field("captcha_key") });
      } else {
        setError("Something went wrong. Please try again.");
      }
      // A captcha key works once: always load a new one after a failed attempt.
      setValues((v) => ({ ...v, captcha: "" }));
      captcha.refresh();
      setSubmitting(false);
    }
  };

  if (twoFactor) {
    return (
      <TwoFactorStep
        challenge={twoFactor}
        onRestart={(message) => {
          setTwoFactor(null);
          setError(message);
          captcha.refresh();
        }}
      />
    );
  }

  return (
    <>
      {notice && (
        <div className="alert alert-warning py-2" role="status">
          {notice}
        </div>
      )}
      {success && !error && (
        <div className="alert alert-success py-2" role="status">
          {success}
        </div>
      )}
      {error && (
        <div className="alert alert-danger py-2" role="alert">
          {error}
        </div>
      )}

      <form onSubmit={onSubmit} noValidate>
        <div className="field">
          <label htmlFor="login-id">Mobile Number / Email</label>
          <input
            id="login-id"
            name="login"
            type="text"
            autoComplete="username"
            placeholder="Enter registered mobile number or email"
            value={values.login}
            onChange={(e) => change("login", e.target.value)}
            aria-invalid={!!fieldErrors.login}
            aria-describedby={fieldErrors.login ? "login-id-error" : undefined}
          />
          {fieldErrors.login && (
            <div id="login-id-error" className="text-danger small mt-1">
              {fieldErrors.login}
            </div>
          )}
        </div>
        <div className="field">
          <label htmlFor="login-password">Password</label>
          <input
            id="login-password"
            name="password"
            type="password"
            autoComplete="current-password"
            placeholder="Enter password"
            value={values.password}
            onChange={(e) => change("password", e.target.value)}
            aria-invalid={!!fieldErrors.password}
            aria-describedby={fieldErrors.password ? "login-password-error" : undefined}
          />
          {fieldErrors.password && (
            <div id="login-password-error" className="text-danger small mt-1">
              {fieldErrors.password}
            </div>
          )}
        </div>

        <CaptchaField
          captcha={captcha}
          value={values.captcha}
          onChange={(v) => change("captcha", v)}
          error={fieldErrors.captcha}
        />

        <div className="field">
          <button className="submit" type="submit" disabled={submitting || !captcha.key} aria-busy={submitting}>
            {submitting ? "Signing in…" : "Login"}
          </button>
        </div>
      </form>
    </>
  );
}
