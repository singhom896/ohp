import type { Metadata } from "next";
import { Cinzel_Decorative } from "next/font/google";
import { RegistrationCard } from "@/components/console/modules/workspace";

export const metadata: Metadata = { title: "Registration Card" };

// Decorative lettering of "Opportunity Hub" on the card (self-hosted by next/font).
const cardFont = Cinzel_Decorative({ subsets: ["latin"], weight: "700", variable: "--font-card", display: "swap" });

export default function Page() {
  return (
    <div className={cardFont.variable}>
      <RegistrationCard />
    </div>
  );
}
