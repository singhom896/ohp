import type { Metadata } from "next";
import { WorkshopsCreate } from "@/components/console/modules/workshops";

export const metadata: Metadata = { title: "Add Workshop" };

export default function Page() {
  return <WorkshopsCreate />;
}
