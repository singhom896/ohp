import { redirect } from "next/navigation";
import { CONSOLE_BASE } from "@/lib/console-base";

export default function ArtistIndex() {
  redirect(`${CONSOLE_BASE}/dashboard`);
}
