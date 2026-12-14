"use client";

// Account workspace screens:
//   Notifications        /artist/notifications, /partner/notifications (own in-app notifications)
//   Group Members        /artist/group-members        (Artist Group accounts)
//   My Artist Groups     /artist/my-groups            (Individual Artists: create groups, switch to them)
//   Registration Card    /artist/registration-card    (Artist / Group / Organisation)
/* eslint-disable @next/next/no-img-element -- uploads are served by the Laravel host */
import Link from "next/link";
import { useState } from "react";
import { http } from "@/lib/api/http";
import { ApiError } from "@/lib/api/client";
import { useConsole } from "@/context/ConsoleContext";
import { useApiData } from "../crud/useApi";
import { dash, formatDate } from "../crud/common";
import { Pagination } from "../ui/DataTable";
import PageHeader, { ErrorBox, Loader } from "../ui/PageHeader";
import { confirmAction, confirmDelete, failure, deleted, success } from "../ui/alerts";
import { switchAccount } from "@/lib/auth/switch-account";
import { SelectInput, TextInput } from "../ui/fields";
import { liveCheck, validateBeforeSubmit } from "@/lib/form-check";
import type { Meta } from "./bookings";

// ================================================================ notifications

type Notice = { id: number; title: string; body: string | null; url: string | null; read: boolean; created_at: string };

/** /artist/notifications and /partner/notifications */
export function Notifications() {
  const { base } = useConsole();
  const [unreadOnly, setUnreadOnly] = useState(false);
  const [page, setPage] = useState(1);
  const { data, error, loading, setData } = useApiData<{ items: Notice[]; meta: Meta; unread: number }>(`/notifications?page=${page}${unreadOnly ? "&unread=1" : ""}`);

  async function markRead(n: Notice) {
    if (n.read || !data) return;
    try {
      const res = await http.patch<{ unread: number }>(`/notifications/${n.id}/read`);
      setData({ ...data, unread: res.data.unread, items: data.items.map((x) => (x.id === n.id ? { ...x, read: true } : x)) });
    } catch {
      /* not critical */
    }
  }

  async function readAll() {
    if (!data) return;
    try {
      const res = await http.post("/notifications/read-all");
      setData({ ...data, unread: 0, items: data.items.map((x) => ({ ...x, read: true })) });
      await success(res.message, "Done!");
    } catch (e) {
      await failure(e);
    }
  }

  return (
    <div className="container-fluid ar-page">
      <PageHeader title="Notifications" />
      <div className="d-flex flex-wrap justify-content-between align-items-center gap-2 mb-3">
        <div className="form-check form-switch">
          <input className="form-check-input" type="checkbox" role="switch" id="nt-unread" checked={unreadOnly} onChange={(e) => { setUnreadOnly(e.target.checked); setPage(1); }} />
          <label className="form-check-label" htmlFor="nt-unread">Unread only{data ? ` (${data.unread})` : ""}</label>
        </div>
        <button type="button" className="border-btn rounded-2 py-2 px-3" onClick={readAll} disabled={!data?.unread}><i className="bi bi-check2-all me-1" />Mark all as read</button>
      </div>
      <ErrorBox message={error} />
      {loading && !data ? <Loader /> : !data?.items.length ? (
        <div className="ar-empty"><i className="bi bi-bell-slash" aria-hidden="true" /><p>No notifications.</p></div>
      ) : (
        <>
          <ul className="nt-list">
            {data.items.map((n) => {
              const body = (
                <>
                  <span className={`nt-dot${n.read ? " read" : ""}`} aria-hidden="true" />
                  <div className="min-w-0 flex-grow-1">
                    <b className="d-block">{n.title}</b>
                    {n.body && <span className="d-block text-muted small">{n.body}</span>}
                  </div>
                  <time className="small text-muted text-nowrap" dateTime={n.created_at}>{formatDate(n.created_at, true)}</time>
                </>
              );
              return (
                <li key={n.id} className={n.read ? "" : "unread"}>
                  {n.url ? <Link href={`${base}${n.url}`} onClick={() => markRead(n)}>{body}</Link> : <button type="button" onClick={() => markRead(n)}>{body}</button>}
                </li>
              );
            })}
          </ul>
          <div className="d-flex justify-content-end mt-3"><Pagination current={data.meta.current_page} pages={data.meta.last_page} onPage={setPage} /></div>
        </>
      )}
    </div>
  );
}

// ================================================================ group members

type Member = { id: number; name: string; regno: string | null; location: string; art_forms: string[]; photo: string | null; member_role?: string; added_at?: string };

/** /artist/group-members (Artist Group accounts) */
export function GroupMembers() {
  const { can } = useConsole();
  const { data, error, loading, reload } = useApiData<{ group: string; items: Member[]; roles: string[] }>("/artist/group-members");
  const [regno, setRegno] = useState("");
  const [role, setRole] = useState("Artist Member");
  const [found, setFound] = useState<Member | null>(null);
  const [errors, setErrors] = useState<Record<string, string[]>>({});
  const [busy, setBusy] = useState(false);
  const canAdd = can("/group-members", "create");

  async function lookup(e: React.FormEvent<HTMLFormElement>) {
    e.preventDefault();
    if (!validateBeforeSubmit(e.currentTarget, setErrors)) return;
    setBusy(true);
    setErrors({});
    setFound(null);
    try {
      const res = await http.get<{ artist: Member }>(`/artist/group-members/lookup?regno=${encodeURIComponent(regno.trim())}`);
      setFound(res.data.artist);
    } catch (ex) {
      if (ex instanceof ApiError) setErrors(Object.keys(ex.errors).length ? ex.errors : { regno: [ex.message] });
      else await failure(ex);
    } finally {
      setBusy(false);
    }
  }

  async function add() {
    if (!found) return;
    setBusy(true);
    try {
      const res = await http.post("/artist/group-members", { regno: found.regno, member_role: role });
      await success(res.message, "Added!");
      setFound(null);
      setRegno("");
      reload();
    } catch (ex) {
      if (ex instanceof ApiError && Object.keys(ex.errors).length) setErrors(ex.errors);
      else await failure(ex);
    } finally {
      setBusy(false);
    }
  }

  async function remove(m: Member) {
    if (!(await confirmDelete(`${m.name} from the group`))) return;
    try {
      const res = await http.delete(`/artist/group-members/${m.id}`);
      await deleted(res.message);
      reload();
    } catch (e) {
      await failure(e);
    }
  }

  return (
    <div className="container-fluid ar-page">
      <PageHeader title="Group Members" />
      {data && <p className="text-muted">Registered artists who are members of <b>{data.group}</b>.</p>}
      {canAdd && (
        <section className="oh-card oh-panel ar-panel">
          <div className="alert alert-warning py-2"><i className="bi bi-info-circle me-2" />Only registered individual artists can be added. Enter the Registration ID shown on the artist&apos;s Opportunity Hub profile.</div>
          <form className="row g-3 align-items-end" onSubmit={lookup} noValidate {...liveCheck(setErrors)}>
            <div className="col-lg-5 col-md-6"><TextInput name="regno" label="Artist Registration ID" icon="bi-hash" required maxLength={50} placeholder="e.g. OH-AI-00012" value={regno} onChange={setRegno} error={errors.regno?.[0]} /></div>
            <div className="col-lg-4 col-md-6"><SelectInput name="member_role" label="Member Role" icon="bi-person-badge" required value={role} onChange={setRole} options={(data?.roles ?? []).map((r) => ({ value: r, label: r }))} error={errors.member_role?.[0]} /></div>
            <div className="col-lg-3 d-flex gap-2">
              <button type="button" className="border-btn rounded-2 py-2 px-3" onClick={() => { setRegno(""); setFound(null); setErrors({}); }}>Clear</button>
              <button type="submit" className="cms-btn rounded-2 py-2 px-3" disabled={busy}>Find Artist</button>
            </div>
          </form>
          {found && (
            <div className="gm-found">
              <span className="bk-avatar">{found.photo ? <img src={found.photo} alt="" /> : <i className="bi bi-person" aria-hidden="true" />}</span>
              <div className="flex-grow-1 min-w-0">
                <b className="d-block">{found.name}</b>
                <small className="text-muted">{found.regno} · {found.art_forms.join(", ") || "—"} · {found.location || "—"}</small>
              </div>
              <button type="button" className="cms-btn rounded-2 py-2 px-3" onClick={add} disabled={busy}><i className="bi bi-person-plus me-1" />Add as {role}</button>
            </div>
          )}
        </section>
      )}
      <ErrorBox message={error} />
      {loading && !data ? <Loader /> : (
        <section className="oh-card oh-panel ar-panel">
          <div className="oh-panel-head"><h2><i className="bi bi-people" aria-hidden="true" /> Current Group Members</h2><span className="badge bg-light text-dark border">{data?.items.length ?? 0} members</span></div>
          <div className="table-responsive">
            <table className="table table-bordered align-middle mb-0">
              <thead><tr><th>Artist</th><th>Artist ID</th><th>Art Form</th><th>Role</th><th>Registration</th>{can("/group-members", "delete") && <th className="bk-col-view">Action</th>}</tr></thead>
              <tbody>
                {!data?.items.length ? <tr><td colSpan={6} className="text-center py-3 text-muted">No members added yet.</td></tr> : data.items.map((m) => (
                  <tr key={m.id}>
                    <td><div className="d-flex align-items-center gap-2"><span className="bk-avatar">{m.photo ? <img src={m.photo} alt="" /> : <i className="bi bi-person" aria-hidden="true" />}</span><div><b>{m.name}</b><small className="d-block text-muted">{m.location || "—"}</small></div></div></td>
                    <td className="small">{dash(m.regno)}</td>
                    <td className="small">{m.art_forms.join(", ") || "—"}</td>
                    <td>{m.member_role}</td>
                    <td><span className="badge bg-success"><i className="bi bi-check2 me-1" />Registered</span></td>
                    {can("/group-members", "delete") && <td><button type="button" className="btn btn-sm btn-outline-danger" onClick={() => remove(m)}>Remove</button></td>}
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </section>
      )}
    </div>
  );
}

// ================================================================ my artist groups

type OwnedGroup = { id: number; regno: string | null; name: string; verified_status: number; profile_completed: boolean; created_at: string | null };

const GROUP_STATUS: Record<number, [string, string]> = {
  0: ["Pending", "bg-warning text-dark"],
  1: ["Approved", "bg-success"],
  2: ["Rejected", "bg-danger"],
  3: ["Changes Requested", "bg-info text-dark"],
};

/** /artist/my-groups (Individual Artists): create Artist Groups and open them from the same login. */
export function MyGroups() {
  const { can } = useConsole();
  const { data, error, loading, reload } = useApiData<{ items: OwnedGroup[]; max: number }>("/artist/my-groups");
  const [name, setName] = useState("");
  const [errors, setErrors] = useState<Record<string, string[]>>({});
  const [busy, setBusy] = useState(false);
  const [opening, setOpening] = useState<number | null>(null);
  const canCreate = can("/my-groups", "create") && (data ? data.items.length < data.max : true);

  async function open(id: number, landing = "/artist/dashboard") {
    setOpening(id);
    try {
      await switchAccount(id, landing);
    } catch (e) {
      setOpening(null);
      await failure(e);
    }
  }

  async function create(e: React.FormEvent<HTMLFormElement>) {
    e.preventDefault();
    if (!validateBeforeSubmit(e.currentTarget, setErrors)) return;
    setBusy(true);
    setErrors({});
    try {
      const res = await http.post<{ group: { id: number; name: string } }>("/artist/my-groups", { group_name: name.trim() });
      setName("");
      reload();
      const go = await confirmAction("Group created!", `${res.message} Open "${res.data.group.name}" now?`, "Yes, open group", "success");
      if (go) await open(res.data.group.id, "/artist/profile");
    } catch (ex) {
      if (ex instanceof ApiError && Object.keys(ex.errors).length) setErrors(ex.errors);
      else await failure(ex);
    } finally {
      setBusy(false);
    }
  }

  return (
    <div className="container-fluid ar-page">
      <PageHeader title="My Artist Groups" />
      <p className="text-muted">Create an Artist Group and manage it from this same login. Use <b>Switch account</b> in the menu at the top right to move between your artist account and your groups.</p>
      {canCreate && (
        <section className="oh-card oh-panel ar-panel">
          <div className="alert alert-warning py-2">
            <i className="bi bi-info-circle me-2" />You will be the group&apos;s leader and its Lead Artist. Your name, mobile number and location are used for the group; complete the group profile after creating it.
          </div>
          <form className="row g-3 align-items-end" onSubmit={create} noValidate {...liveCheck(setErrors)}>
            <div className="col-lg-8 col-md-8">
              <TextInput name="group_name" label="Group Name" icon="bi-people" required maxLength={150} placeholder="Name by which the group is known" value={name} onChange={setName} error={errors.group_name?.[0]} />
            </div>
            <div className="col-lg-4 col-md-4">
              <button type="submit" className="cms-btn rounded-2 py-2 px-3" disabled={busy}>
                <i className="bi bi-plus-lg me-1" />{busy ? "Creating…" : "Create Artist Group"}
              </button>
            </div>
          </form>
        </section>
      )}
      <ErrorBox message={error} />
      {loading && !data ? <Loader /> : (
        <section className="oh-card oh-panel ar-panel">
          <div className="oh-panel-head"><h2><i className="bi bi-people" aria-hidden="true" /> Your Artist Groups</h2><span className="badge bg-light text-dark border">{data?.items.length ?? 0} of {data?.max ?? 0}</span></div>
          <div className="table-responsive">
            <table className="table table-bordered align-middle mb-0">
              <thead><tr><th>Group</th><th>Group ID</th><th>Profile</th><th>Registration</th><th>Created</th><th className="bk-col-view">Action</th></tr></thead>
              <tbody>
                {!data?.items.length ? <tr><td colSpan={6} className="text-center py-3 text-muted">You have not created any artist group yet.</td></tr> : data.items.map((g) => {
                  const [label, cls] = GROUP_STATUS[g.verified_status] ?? ["—", "bg-secondary"];
                  return (
                    <tr key={g.id}>
                      <td><b>{g.name}</b></td>
                      <td className="small">{dash(g.regno)}</td>
                      <td>{g.profile_completed ? <span className="badge bg-success">Completed</span> : <span className="badge bg-warning text-dark">To be completed</span>}</td>
                      <td><span className={`badge ${cls}`}>{label}</span></td>
                      <td className="small">{g.created_at ? formatDate(g.created_at) : "—"}</td>
                      <td>
                        <button type="button" className="btn btn-sm btn-outline-primary text-nowrap" disabled={opening !== null} onClick={() => open(g.id, g.profile_completed ? "/artist/dashboard" : "/artist/profile")}>
                          <i className="bi bi-box-arrow-in-right me-1" />{opening === g.id ? "Opening…" : "Open Group"}
                        </button>
                      </td>
                    </tr>
                  );
                })}
              </tbody>
            </table>
          </div>
        </section>
      )}
    </div>
  );
}

// ================================================================ registration card

type Card = {
  regno: string | null; name: string; holder: string; stage_name: string | null; individual: boolean; type: string; art_forms: string[]; location: string; photo: string | null;
  /** Card colour: individual green, group saffron (bhagwa), organisation white. */
  type_key?: "individual" | "group" | "organisation";
  status: number; status_label: string; valid: boolean; issued_on: string; member_since: string; verify_url: string | null;
};

/** /artist/registration-card */
export function RegistrationCard() {
  const { data, error, loading } = useApiData<Card>("/artist/registration-card");
  const [back, setBack] = useState(false);
  const flip = () => setBack((b) => !b);
  return (
    <div className="container-fluid ar-page">
      <PageHeader title="Digital Registration Card" />
      <ErrorBox message={error} />
      {loading && !data ? <Loader /> : data && (
        <>
          <div className="rc-wrap">
            <div
              className={`rc-flip${back ? " is-back" : ""}`}
              role="button"
              tabIndex={0}
              aria-pressed={back}
              aria-label={back ? "Registration card, back side. Show the front side" : "Registration card, front side. Show the back side"}
              onClick={flip}
              onKeyDown={(e) => { if (e.key === "Enter" || e.key === " ") { e.preventDefault(); flip(); } }}
            >
            <article className={`rc-card rc-front rc-kind-${data.type_key ?? "individual"}${data.valid ? "" : " pending"}`} aria-hidden={back}>
              <header className="rc-head">
                <img className="rc-logo" src="/assets/console/oh-mark.png" alt="" width={46} height={50} />
                <div>
                  <b className="rc-brand">Opportunity Hub</b>
                  <small className="rc-tag">For Indian Artists</small>
                </div>
                <div className="rc-side">
                  <span className="rc-type">{data.type}</span>
                  <small>Issued {formatDate(data.issued_on)}</small>
                </div>
              </header>
              <div className="rc-body">
                <span className="rc-photo">{data.photo ? <img src={data.photo} alt="" /> : <i className="bi bi-person" aria-hidden="true" />}</span>
                <dl>
                  <dt>Name</dt><dd className="rc-name">{data.name}</dd>
                  {data.individual
                    ? <><dt>Stage Name</dt><dd>{dash(data.stage_name)}</dd></>
                    : data.holder !== data.name && (<><dt>Account Holder</dt><dd>{data.holder}</dd></>)}
                  <dt>Registration ID</dt><dd className="rc-id">{dash(data.regno)}</dd>
                  <dt>Art Form</dt><dd>{data.art_forms.join(", ") || "—"}</dd>
                  <dt>Location</dt><dd>{data.location || "—"}</dd>
                </dl>
              </div>
              <footer className="rc-foot">
                <span className={data.valid ? "rc-ok" : "rc-wait"}><i className={`bi ${data.valid ? "bi-patch-check-fill" : "bi-hourglass-split"}`} aria-hidden="true" /> {data.status_label}{data.valid ? ", Ministry of Culture" : ""}</span>
              </footer>
            </article>
            <article className={`rc-card rc-back rc-kind-${data.type_key ?? "individual"}${data.valid ? "" : " pending"}`} aria-hidden={!back}>
              <header className="rc-back-head">
                <span className="rc-back-logo"><img src="/assets/console/oh-mark.png" alt="" width={46} height={50} /></span>
                <b>Opportunity Hub</b>
                <small>For Indian Artists</small>
              </header>
              <ul>
                <li>This card is issued digitally to <b>{data.name}</b> on registration with Opportunity Hub.</li>
                <li>It is valid only while the registration is active and verified.</li>
                <li>It is personal to the registered account and cannot be transferred.</li>
                <li>Check the registration on the public profile before relying on this card.</li>
              </ul>
              <dl>
                <div><dt>Registration ID</dt><dd>{dash(data.regno)}</dd></div>
                <div><dt>Member Since</dt><dd>{formatDate(data.member_since)}</dd></div>
              </dl>
              {data.verify_url && <footer>Verify at {data.verify_url.replace(/^https?:\/\//, "")}</footer>}
            </article>
            </div>
          </div>
          <p className="rc-hint"><i className="bi bi-arrow-repeat me-1" aria-hidden="true" />Click the card to see the {back ? "front" : "back"} side</p>
          <div className="d-flex flex-wrap justify-content-center gap-2 mt-3 rc-actions">
            <button type="button" className="cms-btn rounded-2 py-2 px-3" onClick={() => window.print()}><i className="bi bi-printer me-1" />Print / Save as PDF</button>
            {data.verify_url && <a href={data.verify_url} target="_blank" rel="noopener noreferrer" className="border-btn rounded-2 py-2 px-3"><i className="bi bi-box-arrow-up-right me-1" />Public profile</a>}
          </div>
          {!data.valid && <p className="text-center text-muted small mt-2">The card becomes valid once your registration is verified by the Ministry / ZCC.</p>}
        </>
      )}
    </div>
  );
}
