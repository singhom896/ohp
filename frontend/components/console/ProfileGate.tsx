"use client";

// Profile gate for artist accounts. While the profile is incomplete (and no
// update is waiting for review), every artist page except My Profile and
// Change Password redirects to My Profile and shows the "Complete your profile"
// popup. The lock lifts as soon as the profile is saved / submitted: the profile
// form calls verify(), which refreshes profile_completed / profile_pending.
import { useEffect, useRef, useState } from "react";
import { usePathname, useRouter } from "next/navigation";
import { useAuth } from "@/context/AuthContext";
import { useConsole } from "@/context/ConsoleContext";
import { PROFILE_PATH, isAllowedWhileLocked, isProfileLocked } from "@/lib/auth/profileGate";
import { Loader } from "./ui/PageHeader";
import { notice } from "./ui/alerts";

export default function ProfileGate({ children }: { children: React.ReactNode }) {
  const { user, status } = useAuth();
  const { console: folder } = useConsole();
  const pathname = usePathname();
  const router = useRouter();
  const [popup, setPopup] = useState(false);

  const locked = isProfileLocked(user);
  const blocked = locked && !isAllowedWhileLocked(pathname);
  // Artist pages wait for /auth/me, so a locked page never flashes or loads its data.
  const waiting = status === "loading" && folder === "artist";

  useEffect(() => {
    if (!blocked) return;
    router.replace(PROFILE_PATH);
    const t = window.setTimeout(() => setPopup(true), 0);
    return () => window.clearTimeout(t);
  }, [blocked, router, pathname]);

  return (
    <>
      {waiting || blocked ? <Loader /> : children}
      {popup && locked && <CompleteProfileDialog name={user?.name} onClose={() => setPopup(false)} />}
    </>
  );
}

/** Same themed popup as the rest of the panel (ui/alerts.ts). */
function CompleteProfileDialog({ name, onClose }: { name?: string; onClose: () => void }) {
  const close = useRef(onClose);
  useEffect(() => { close.current = onClose; }, [onClose]);

  useEffect(() => {
    const body = document.createElement("div");
    const hello = document.createElement("p");
    hello.className = "mb-2";
    hello.textContent = `Hello${name ? ` ${name}` : ""}, your artist profile is not complete yet.`;
    const text = document.createElement("p");
    text.className = "mb-0";
    text.innerHTML = 'Please fill in all required details (marked <span class="text-danger">*</span>) and save or submit your profile. Other sections of your account will open after that.';
    body.append(hello, text);
    return notice("Complete your profile", body, "bi-person-exclamation", "Update Profile", () => close.current());
  }, [name]);

  return null;
}
