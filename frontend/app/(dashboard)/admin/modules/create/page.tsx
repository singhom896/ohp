import type { Metadata } from "next";
import { Suspense } from "react";
import { Loader } from "@/components/console/ui/PageHeader";
import { ModulesCreate } from "@/components/console/modules/admin";

export const metadata: Metadata = { title: "Create Module" };

// Reads search params (?parent_id=), so it renders inside <Suspense>.
export default function Page() {
  return (
    <Suspense fallback={<Loader />}>
      <ModulesCreate />
    </Suspense>
  );
}
