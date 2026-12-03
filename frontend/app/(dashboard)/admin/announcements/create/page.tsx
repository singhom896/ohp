import type { Metadata } from "next";
import { AnnouncementsCreate } from "@/components/console/modules/cms";

export const metadata: Metadata = { title: "Create Announcement" };

export default function Page() {
  return <AnnouncementsCreate />;
}
