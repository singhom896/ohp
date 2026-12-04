import type { Metadata } from "next";
import { WorkshopsList } from "@/components/console/modules/workshops";

export const metadata: Metadata = { title: "Workshops" };

export default function Page() {
  return <WorkshopsList />;
}
