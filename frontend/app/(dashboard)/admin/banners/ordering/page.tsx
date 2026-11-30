import type { Metadata } from "next";
import { BannerOrdering } from "@/components/console/modules/banner-ordering";

export const metadata: Metadata = { title: "Manage Banner Ordering" };

export default function Page() {
  return <BannerOrdering />;
}
