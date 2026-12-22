// /delete-account - request deletion of an account (DPDP Act 2023, right to erasure)
// without signing in: registered email / mobile + captcha, then an OTP.
// Linked only from the Site Map (app/(site)/site-map/page.tsx).
import type { Metadata } from "next";
import Link from "next/link";
import DeleteAccountForm from "@/components/auth/DeleteAccountForm";

export const metadata: Metadata = { title: "Delete Account" };

export default function DeleteAccountPage() {
  return (
    <main id="main-content" className="page arts-bg">
      <section className="auth-shell">
        <aside className="auth-art">
          <div className="eyebrow">YOUR DATA, YOUR CHOICE</div>
          <h2>
            Delete your
            <br />
            account
          </h2>
          <p>
            Under the Digital Personal Data Protection Act, 2023 you can ask us to close your account and erase your
            personal data.
          </p>
          <ul className="feature-list">
            <li>✓ Verify with an OTP sent to your registered email or mobile</li>
            <li>✓ Your request goes to the officer responsible for your account</li>
            <li>✓ You will be informed of the outcome</li>
          </ul>
        </aside>

        <section className="auth-form">
          <h2>Delete account</h2>
          <p className="muted">Enter the email address or mobile number registered with your account.</p>
          <DeleteAccountForm />
          <div className="auth-links">
            <span className="muted">Can sign in?</span> <Link href="/login">Login</Link>
            <span className="muted"> and use Privacy &amp; Data Settings instead.</span>
          </div>
        </section>
      </section>
    </main>
  );
}
