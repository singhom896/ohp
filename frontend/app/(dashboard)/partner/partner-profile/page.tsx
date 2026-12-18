import { redirect } from "next/navigation";
import { CONSOLE_BASE } from "@/lib/console-base";

// The old "Organisation Profile" page is now part of Update Profile; keep old links working.
export default function Page() {
  redirect(`${CONSOLE_BASE}/profile`);
}
