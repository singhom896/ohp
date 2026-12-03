import type { Metadata } from "next";
import { ZccMasterList } from "@/components/console/modules/cms";

export const metadata: Metadata = { title: "Zonal Cultural Centres" };

export default function Page() {
  return <ZccMasterList />;
}
