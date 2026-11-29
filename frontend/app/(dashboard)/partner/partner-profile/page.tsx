import { redirect } from "next/navigation";

// The old "Organisation Profile" page is now part of Update Profile; keep old links working.
export default function Page() {
  redirect("/partner/profile");
}
