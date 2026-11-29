import { redirect } from "next/navigation";

// Engagement Reports are now on the partner dashboard; keep old links working.
export default function Page() {
  redirect("/partner/dashboard#reports");
}
