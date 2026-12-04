import type { Metadata } from "next";
import { Suspense } from "react";
import { Loader } from "@/components/console/ui/PageHeader";
import { ArtCentresEdit } from "@/components/console/modules/art-centres";

export const metadata: Metadata = { title: "Edit Centre" };

// Reads search params (?id=), so it renders inside <Suspense>.
export default function Page() {
  return (
    <Suspense fallback={<Loader />}>
      <ArtCentresEdit />
    </Suspense>
  );
}
