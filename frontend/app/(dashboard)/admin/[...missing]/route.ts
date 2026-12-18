import { redirect } from "next/navigation";
import { CONSOLE_BASE } from "@/lib/console-base";

// Every role has the same URL prefix, so a link meant for another role can land
// here: a page this console does not have opens the user's own dashboard.
// (A route handler, not a page: a catch-all page would break the prerendering of the layout.)
export function GET() {
  redirect(`${CONSOLE_BASE}/dashboard`);
}
