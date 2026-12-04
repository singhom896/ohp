import type { Metadata } from "next";
import { ArtistWorkshops } from "@/components/console/modules/workshops";

export const metadata: Metadata = { title: "Workshops" };

export default function Page() {
  return <ArtistWorkshops />;
}
