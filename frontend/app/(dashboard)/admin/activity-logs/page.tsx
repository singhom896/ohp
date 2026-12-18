import type { Metadata } from "next";
import ActivityLogsPage from "@/components/console/modules/activity-logs";

export const metadata: Metadata = { title: "Activity Log" };

export default function Page() {
  return <ActivityLogsPage />;
}
