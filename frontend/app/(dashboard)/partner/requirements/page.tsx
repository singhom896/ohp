import type { Metadata } from "next";
import { Suspense } from "react";
import { Loader } from "@/components/console/ui/PageHeader";
import { MyOpportunities } from "@/components/console/modules/opportunities-tabs";

export const metadata: Metadata = { title: "My Opportunities" };

// Tabs: My Opportunities | Search Artists (?tab=artists). Reads search params, so it renders inside <Suspense>.
export default function Page() {
  return (
    <Suspense fallback={<Loader />}>
      <MyOpportunities />
    </Suspense>
  );
}
