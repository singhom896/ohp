import type { Metadata } from "next";
import { Suspense } from "react";
import { Loader } from "@/components/console/ui/PageHeader";
import MessageTemplatesPage from "@/components/console/modules/message-templates";

export const metadata: Metadata = { title: "Email & SMS Templates" };

// Reads search params (?id=), so it renders inside <Suspense>.
export default function Page() {
  return (
    <Suspense fallback={<Loader />}>
      <MessageTemplatesPage />
    </Suspense>
  );
}
