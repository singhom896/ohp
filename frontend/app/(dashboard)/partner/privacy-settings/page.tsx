import type { Metadata } from "next";
import { PrivacySettingsPage } from "@/components/console/modules/privacy-settings";

export const metadata: Metadata = { title: "Privacy & Data Settings" };

export default function Page() {
  return <PrivacySettingsPage />;
}
