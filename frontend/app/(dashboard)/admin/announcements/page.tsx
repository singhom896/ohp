import type { Metadata } from "next";
import { AnnouncementsList } from "@/components/console/modules/cms";

export const metadata: Metadata = { title: "What's New – Announcements" };

export default function Page() {
  return <AnnouncementsList />;
}
