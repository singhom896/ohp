// Root layout for the Ministry of Culture design console (/ministry), kept
// separate from app/(dashboard) which now mirrors the Laravel /cp panel.
// Each root layout loads its own stylesheet; navigating between them does a
// full page load, so backend.css never mixes with the console styles.
import type { Metadata } from "next";
import Script from "next/script";
import "bootstrap/dist/css/bootstrap.min.css";
import "@/styles/backend.css";
import BootstrapClient from "@/components/BootstrapClient";
import AuthProvider from "@/components/auth/AuthProvider";
import DashboardHeader from "@/components/dashboard/DashboardHeader";
import DashboardFooter from "@/components/dashboard/DashboardFooter";
import { BHASHINI_SCRIPT_URL, SITE_NAME } from "@/lib/site";

export const metadata: Metadata = {
  title: { default: SITE_NAME, template: `%s — ${SITE_NAME}` },
};

export default function MocRootLayout({ children }: { children: React.ReactNode }) {
  return (
    <html lang="en">
      <body suppressHydrationWarning>
        <AuthProvider>
          <DashboardHeader />
          <main id="main-content">{children}</main>
          <DashboardFooter />
        </AuthProvider>
        <BootstrapClient />
        {/* BHASHINI Translation Plugin (see app/(site)/layout.tsx): fills the
            .bhashini-plugin-container in DashboardHeader with the language picker. */}
        <Script src={BHASHINI_SCRIPT_URL} strategy="lazyOnload" />
      </body>
    </html>
  );
}
