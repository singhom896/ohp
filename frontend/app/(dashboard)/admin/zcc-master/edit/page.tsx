import type { Metadata } from "next";
import { Suspense } from "react";
import { Loader } from "@/components/console/ui/PageHeader";
import { ZccMasterEdit } from "@/components/console/modules/cms";

export const metadata: Metadata = { title: "Edit Zonal Cultural Centre" };

// Reads search params (?id=), so it renders inside <Suspense>.
export default function Page() {
  return (
    <Suspense fallback={<Loader />}>
      <ZccMasterEdit />
    </Suspense>
  );
}
