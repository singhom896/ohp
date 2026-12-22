"use client";

// Public Delete Account request (DPDP Act 2023, right to erasure):
//   1. registered email / mobile + captcha  -> POST /api/public/delete-account/otp
//   2. OTP + optional reason + confirmation -> POST /api/public/delete-account
// Laravel AccountDeletionController files an erasure request that an Admin /
// ZCC Nodal Officer processes in Data Requests.
import Link from "next/link";
import { useEffect, useState, type FormEvent } from "react";
import { api, ApiError } from "@/lib/api/client";
import CaptchaField, { useCaptcha } from "@/components/auth/Captcha";

type Errors = { identifier?: string; captcha?: string; otp?: string; reason?: string; confirm?: string };
type OtpInfo = { channel: "email" | "mobile"; expires_in: number; resend_after: number; debug_otp?: string };

const EMAIL_RE = /^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/;
const MOBILE_RE = /^(?:\+?91[\s-]?|0)?[6-9]\d{9}$/;

export const RETENTION_NOTICE =
  "Your account will be closed and personal data erased once the request is approved, except records the law requires us to keep: " +
  "consent and audit logs (kept for at least one year), and registration, verification and engagement records needed for statutory, " +
  "audit or legal purposes. These are kept only as long as required, then deleted.";

function validateIdentifier(value: string): string | undefined {
  const v = value.trim();
  if (!v) return "Please enter your registered email address or mobile number.";
  if (v.includes("@") ? !EMAIL_RE.test(v) : !MOBILE_RE.test(v.replace(/\s+/g, ""))) {
    return "Please enter a valid email address or 10-digit mobile number.";
  }
  return undefined;
}

export default function DeleteAccountForm() {
  const captcha = useCaptcha();
  const [identifier, setIdentifier] = useState("");
  const [code, setCode] = useState("");
  const [otp, setOtp] = useState("");
  const [reason, setReason] = useState("");
  const [confirm, setConfirm] = useState(false);
  const [info, setInfo] = useState<OtpInfo | null>(null);
  const [notice, setNotice] = useState<string | null>(null);
  const [errors, setErrors] = useState<Errors>({});
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);
  const [wait, setWait] = useState(0);
  const [done, setDone] = useState<string | null>(null);

  useEffect(() => {
    if (wait <= 0) return;
    const t = window.setTimeout(() => setWait((w) => w - 1), 1000);
    return () => window.clearTimeout(t);
  }, [wait]);

  const fail = (err: unknown) => {
    if (err instanceof ApiError) {
      setError(err.message);
      setErrors({
        identifier: err.field("identifier"), captcha: err.field("captcha") ?? err.field("captcha_key"),
        otp: err.field("otp"), reason: err.field("reason"), confirm: err.field("confirm"),
      });
    } else {
      setError("Something went wrong. Please try again.");
    }
  };

  // Step 1: send the OTP. A captcha key works once, so a new one is loaded after every try.
  const sendOtp = async (e: FormEvent<HTMLFormElement>) => {
    e.preventDefault();
    setError(null);
    const errs: Errors = { identifier: validateIdentifier(identifier), captcha: code.trim() ? undefined : "Please enter the CAPTCHA code." };
    setErrors(errs);
    if (errs.identifier || errs.captcha) {
      document.getElementById(errs.identifier ? "da-identifier" : "captcha")?.focus();
      return;
    }

    setBusy(true);
    try {
      const res = await api.post<OtpInfo>("/public/delete-account/otp", { identifier: identifier.trim(), captcha: code.trim(), captcha_key: captcha.key });
      setInfo(res.data);
      setNotice(res.message);
      setWait(res.data.resend_after);
      setOtp("");
      window.setTimeout(() => document.getElementById("da-otp")?.focus(), 0);
    } catch (err) {
      fail(err);
    } finally {
      setCode("");
      captcha.refresh();
      setBusy(false);
    }
  };

  // Step 2: OTP + confirmation -> erasure request.
  const submit = async (e: FormEvent<HTMLFormElement>) => {
    e.preventDefault();
    setError(null);
    const errs: Errors = {
      otp: /^\d{6}$/.test(otp.trim()) ? undefined : "Please enter the 6-digit OTP.",
      confirm: confirm ? undefined : "Please confirm that you have read the retention notice.",
    };
    setErrors(errs);
    if (errs.otp || errs.confirm) {
      document.getElementById(errs.otp ? "da-otp" : "da-confirm")?.focus();
      return;
    }

    setBusy(true);
    try {
      const res = await api.post("/public/delete-account", { identifier: identifier.trim(), otp: otp.trim(), reason: reason.trim() || null, confirm: true });
      setDone(res.message);
    } catch (err) {
      fail(err);
    } finally {
      setBusy(false);
    }
  };

  const startOver = () => {
    setInfo(null); setNotice(null); setOtp(""); setReason(""); setConfirm(false); setErrors({}); setError(null); setWait(0);
  };

  if (done) {
    return (
      <div className="auth-done" role="status">
        <div className="auth-done-icon ok" aria-hidden="true"><i className="bi bi-check2-circle" /></div>
        <h3>Request submitted</h3>
        <p>{done}</p>
        <div className="auth-done-actions">
          <Link className="submit as-link" href="/">Back to Home</Link>
        </div>
      </div>
    );
  }

  return (
    <>
      {error && <div className="alert alert-danger py-2" role="alert">{error}</div>}

      {!info ? (
        <form onSubmit={sendOtp} noValidate>
          <div className="field">
            <label htmlFor="da-identifier">Registered Email Address or Mobile Number <span className="req">*</span></label>
            <input
              id="da-identifier"
              name="identifier"
              type="text"
              autoComplete="username"
              placeholder="Enter your registered email or mobile number"
              value={identifier}
              onChange={(e) => setIdentifier(e.target.value)}
              aria-invalid={!!errors.identifier}
              aria-describedby={errors.identifier ? "da-identifier-error" : undefined}
            />
            {errors.identifier && <div id="da-identifier-error" className="text-danger small mt-1">{errors.identifier}</div>}
          </div>

          <CaptchaField captcha={captcha} value={code} onChange={setCode} error={errors.captcha} />

          <div className="field">
            <button className="submit" type="submit" disabled={busy || !captcha.key} aria-busy={busy}>
              {busy ? "Sending…" : "Send OTP"}
            </button>
          </div>
        </form>
      ) : (
        <form onSubmit={submit} noValidate>
          {notice && <div className="alert alert-info py-2 small" role="status">{notice}</div>}
          {info.debug_otp && <div className="alert alert-secondary py-2 small">Development only — code: {info.debug_otp}</div>}

          <div className="field">
            <label htmlFor="da-otp">
              OTP sent to {info.channel === "email" ? "email" : "mobile"} {identifier.trim()} <span className="req">*</span>
            </label>
            <input
              id="da-otp"
              name="otp"
              type="text"
              inputMode="numeric"
              autoComplete="one-time-code"
              maxLength={6}
              placeholder="Enter the 6-digit OTP"
              value={otp}
              onChange={(e) => setOtp(e.target.value.replace(/\D/g, "").slice(0, 6))}
              aria-invalid={!!errors.otp}
              aria-describedby={errors.otp ? "da-otp-error" : undefined}
            />
            {errors.otp && <div id="da-otp-error" className="text-danger small mt-1">{errors.otp}</div>}
            <div className="small mt-1">
              {wait > 0 ? (
                <span className="muted">Resend OTP in {wait}s</span>
              ) : (
                <button type="button" className="link-btn" onClick={startOver}>Didn&apos;t get it? Request a new OTP</button>
              )}
            </div>
          </div>

          <div className="field">
            <label htmlFor="da-reason">Reason for deleting your account (optional)</label>
            <textarea
              id="da-reason"
              name="reason"
              rows={3}
              maxLength={1000}
              value={reason}
              onChange={(e) => setReason(e.target.value)}
              aria-invalid={!!errors.reason}
            />
            {errors.reason && <div className="text-danger small mt-1">{errors.reason}</div>}
          </div>

          <div className="alert alert-warning py-2 small" role="note">{RETENTION_NOTICE}</div>

          <label className="terms">
            <input id="da-confirm" name="confirm" type="checkbox" checked={confirm} onChange={(e) => setConfirm(e.target.checked)} aria-invalid={!!errors.confirm} />
            <span>I have read the notice above and want my account to be deleted. <span className="req">*</span></span>
          </label>
          {errors.confirm && <div className="text-danger small mt-1">{errors.confirm}</div>}

          <div className="field">
            <button className="submit" type="submit" disabled={busy} aria-busy={busy}>
              {busy ? "Submitting…" : "Submit Deletion Request"}
            </button>
          </div>
          <div className="text-center">
            <button type="button" className="link-btn" onClick={startOver}>Change email / mobile</button>
          </div>
        </form>
      )}
    </>
  );
}
