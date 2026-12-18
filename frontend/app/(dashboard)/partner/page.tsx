import { redirect } from "next/navigation";
import { CONSOLE_BASE } from "@/lib/console-base";

export default function PartnerIndex() {
  redirect(`${CONSOLE_BASE}/dashboard`);
}
