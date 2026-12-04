import type { Metadata } from "next";
import { Suspense } from "react";
import { Loader } from "@/components/console/ui/PageHeader";
import { WorkshopsEdit } from "@/components/console/modules/workshops";

export const metadata: Metadata = { title: "Edit Workshop" };

// Reads search params (?id=), so it renders inside <Suspense>.
export default function Page() {
  return (
    <Suspense fallback={<Loader />}>
      <WorkshopsEdit />
    </Suspense>
  );
}
