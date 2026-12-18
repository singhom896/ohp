import type { Metadata } from "next";
import { Suspense } from "react";
import RegisterChooser from "@/components/auth/RegisterChooser";
import { SITE_NAME } from "@/lib/site";

export const metadata: Metadata = { title: "Registration" };

export default function RegisterPage() {
  return (
    <main id="main-content" className="page register-page arts-bg">
      {/* Same width as the header and the content pages; card styled like .cms-card. */}
      <div className="container">
        <section className="register-card">
          {/* Reads ?as=artist|partner, so it renders inside <Suspense>. */}
          <Suspense fallback={<div className="intro"><h1>Create your {SITE_NAME} account</h1></div>}>
            <RegisterChooser />
          </Suspense>
        </section>
      </div>
    </main>
  );
}
