import type { Metadata } from "next";
import { MyCalendar } from "@/components/console/modules/calendar";

export const metadata: Metadata = { title: "My Calendar" };

export default function Page() {
  return <MyCalendar />;
}
