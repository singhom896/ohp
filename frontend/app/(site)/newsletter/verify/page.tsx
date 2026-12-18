import type { Metadata } from "next";
import { Suspense } from "react";
import { NewsletterVerify } from "@/components/site/NewsletterActions";
import { SITE_NAME } from "@/lib/site";

export const metadata: Metadata = { title: "Confirm Newsletter Subscription", robots: { index: false } };

export default function Page() {
  return (
    <main id="main-content" className="page">
      <section className="auth-shell">
        <aside className="auth-art">
          <div className="eyebrow">NEWSLETTER</div>
          <h2>
            Stay in
            <br />
            the loop.
          </h2>
          <p>Get upcoming cultural events and opportunities from {SITE_NAME} in your inbox.</p>
        </aside>
        <section className="auth-form">
          <h2>Confirm subscription</h2>
          {/* Reads the link parameters on the client. */}
          <Suspense fallback={<p className="op-loading">Loading…</p>}>
            <NewsletterVerify />
          </Suspense>
        </section>
      </section>
    </main>
  );
}