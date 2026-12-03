import type { Metadata } from "next";
import { AnnouncementsList } from "@/components/console/modules/cms";

export const metadata: Metadata = { title: "Announcements" };

export default function Page() {
  return <AnnouncementsList />;
}
