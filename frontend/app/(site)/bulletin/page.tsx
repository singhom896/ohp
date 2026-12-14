// /bulletin was merged into Announcements; old links land there.
import { permanentRedirect } from "next/navigation";

export default function BulletinPage() {
  permanentRedirect("/announcements");
}
