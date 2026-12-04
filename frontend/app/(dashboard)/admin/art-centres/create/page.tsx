import type { Metadata } from "next";
import { ArtCentresCreate } from "@/components/console/modules/art-centres";

export const metadata: Metadata = { title: "Add Centre" };

export default function Page() {
  return <ArtCentresCreate />;
}
