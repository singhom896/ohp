import type { Metadata } from "next";
import { Suspense } from "react";
import { Loader } from "@/components/console/ui/PageHeader";
import { AnnouncementsEdit } from "@/components/console/modules/cms";

export const metadata: Metadata = { title: "Edit Announcement" };

// Reads search params (?id=), so it renders inside <Suspense>.
export default function Page() {
  return (
    <Suspense fallback={<Loader />}>
      <AnnouncementsEdit />
    </Suspense>
  );
}
