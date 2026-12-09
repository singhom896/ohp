import type { Metadata } from "next";
import { ZccTransferList } from "@/components/console/modules/zcc-transfers";

export const metadata: Metadata = { title: "ZCC Transfers" };

export default function Page() {
  return <ZccTransferList />;
}
