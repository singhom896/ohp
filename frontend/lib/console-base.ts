// The one place that decides the URL prefix of every page after login:
//
//   /{NEXT_PUBLIC_CONSOLE_BASE}/dashboard, /{NEXT_PUBLIC_CONSOLE_BASE}/profile, ...
//
// It is the same for every role (Admin, ZCC, Artist, Engagement Partner). To
// change it, set NEXT_PUBLIC_CONSOLE_BASE in frontend/.env.local and CONSOLE_BASE
// (links in emails) in backend/.env to the same value. next.config.ts checks it.
//
// The pages themselves live in app/(dashboard)/admin, /artist and /partner;
// proxy.ts opens the folder that belongs to the signed-in role.
//
// Only for page links. API paths ("/artist/opportunities" in http.get) are Laravel
// routes and never take this prefix.
export const CONSOLE_BASE = `/${(process.env.NEXT_PUBLIC_CONSOLE_BASE || "admin").trim().replace(/^\/+|\/+$/g, "")}`;
