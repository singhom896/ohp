import type { Metadata } from "next";
import { ArtCentresList } from "@/components/console/modules/art-centres";

export const metadata: Metadata = { title: "Art / Performance Centres" };

export default function Page() {
  return <ArtCentresList />;
}
