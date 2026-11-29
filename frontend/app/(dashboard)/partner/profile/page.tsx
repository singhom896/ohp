import type { Metadata } from "next";
import { PartnerProfile } from "@/components/console/modules/partner";

export const metadata: Metadata = { title: "Update Profile" };

// Engagement Partners: organisation profile + account / login details in one form.
export default function Page() {
  return <PartnerProfile />;
}
