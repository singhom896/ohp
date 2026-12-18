import { redirect } from "next/navigation";
import { CONSOLE_BASE } from "@/lib/console-base";

// Engagement Reports are now on the partner dashboard; keep old links working.
export default function Page() {
  redirect(`${CONSOLE_BASE}/dashboard#reports`);
}
