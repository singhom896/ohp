import type { Metadata } from "next";
import { Suspense } from "react";
import { Loader } from "@/components/console/ui/PageHeader";
import { DataRequestList } from "@/components/console/modules/data-requests";

export const metadata: Metadata = { title: "Data Requests (DPDP)" };

// Reads search params (?id=), so it renders inside <Suspense>.
export default function Page() {
  return (
    <Suspense fallback={<Loader />}>
      <DataRequestList />
    </Suspense>
  );
}
