// Client helper: switch the session to a linked account (an Individual Artist
// and the Artist Groups it owns share one login). The httpOnly cookie is
// replaced by /api/auth/switch-account; the page is then fully reloaded so the
// console menu, permissions and auth state all come from the new account.
import { ApiError } from "@/lib/api/client";
import { CONSOLE_BASE } from "@/lib/console-base";

export async function switchAccount(accountId: number, landing = `${CONSOLE_BASE}/dashboard`): Promise<void> {
  const res = await fetch("/api/auth/switch-account", {
    method: "POST",
    headers: { "Content-Type": "application/json", Accept: "application/json" },
    body: JSON.stringify({ account_id: accountId }),
    credentials: "same-origin",
  });
  const body = await res.json().catch(() => ({}));
  if (!res.ok || !body.success) throw new ApiError(res.status, body);

  window.location.assign(landing);
}
