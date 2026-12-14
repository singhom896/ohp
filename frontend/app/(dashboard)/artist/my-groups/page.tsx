import type { Metadata } from "next";
import { MyGroups } from "@/components/console/modules/workspace";

export const metadata: Metadata = { title: "My Artist Groups" };

export default function Page() {
  return <MyGroups />;
}
