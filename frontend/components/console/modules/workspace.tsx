"use client";

// Account workspace screens:
//   Notifications        /artist/notifications, /partner/notifications (own in-app notifications)
//   Members              /artist/group-members        (Artist Group and Artist Organisation accounts)
//   My Artist Groups     /artist/my-groups            (Individual Artists: create groups, switch to them)
//   Registration Card    /artist/registration-card    (Artist / Group / Organisation)
/* eslint-disable @next/next/no-img-element -- uploads are served by the Laravel host */
import Link from "next/link";
import { Fragment, useEffect, useState } from "react";
import { http } from "@/lib/api/http";
import { ApiError } from "@/lib/api/client";
import { useConsole } from "@/context/ConsoleContext";
import { useApiData } from "../crud/useApi";
import { dash, formatDate } from "../crud/common";
import { Pagination } from "../ui/DataTable";
import { ErrorBox, Loader } from "../ui/PageHeader";
import PageBand from "../ui/PageBand";
import Chips from "../ui/Chips";
import { confirmAction, confirmRemove, failure, success } from "../ui/alerts";
import { switchAccount } from "@/lib/auth/switch-account";
import { TextInput } from "../ui/fields";
import { liveCheck, validateBeforeSubmit } from "@/lib/form-check";
import type { Meta } from "./bookings";
import { CONSOLE_BASE } from "@/lib/console-base";
import { MINISTRY_NAME, SITE_NAME, SITE_TAGLINE_LINES } from "@/lib/site";
import QRCode from "qrcode";

// ================================================================ notifications

type Notice = { id: number; title: string; body: string | null; url: string | null; read: boolean; created_at: string };

/** /artist/notifications and /partner/notifications */
export function Notifications() {
  const { base, console: folder } = useConsole();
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
    <div className="container-fluid ar-page ar-page-full pt-page">
      <PageBand title="Notifications" icon="bi-bell"
        subtitle={folder === "partner" ? "Artist responses, bookings and messages about your account." : "Booking requests, opportunities and messages about your account."} />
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

/** Tagline in two lines ("One Portal for Artists" / "& Engagement Partners."), for the registration card. */
const tagline = SITE_TAGLINE_LINES.map((line, i) => <Fragment key={i}>{i > 0 && <>{" "}<br /></>}{line}</Fragment>);

// ================================================================ group members

type Member = { id: number; name: string; regno: string | null; location: string; art_forms: string[]; photo: string | null; verified_status: number; member_role?: string; added_at?: string };

/** users.verified_status of a member; artists can join a group before the ZCC verifies them. */
const MEMBER_STATUS: Record<number, [string, string, string]> = {
  0: ["Pending Verification", "bg-warning text-dark", "bi-hourglass-split"],
  1: ["Verified", "bg-success", "bi-check2"],
  2: ["Not Verified", "bg-danger", "bi-x-lg"],
  3: ["Changes Requested", "bg-info text-dark", "bi-pencil-square"],
};

function MemberStatus({ status }: { status: number }) {
  const [label, cls, icon] = MEMBER_STATUS[status] ?? MEMBER_STATUS[0];
  return <span className={`badge ${cls}`}><i className={`bi ${icon} me-1`} aria-hidden="true" />{label}</span>;
}

type MemberData = { group: string; kind?: "group" | "organisation"; verified_only?: boolean; items: Member[]; roles: string[]; options?: { art_forms: { id: number; name: string }[]; states: { id: number; name: string }[] } };

/** Search box of Group Members: finds artists while typing, each result has its own role + Add button. */
export function MemberSearch({ data, onAdded }: { data: MemberData | null; onAdded: () => void }) {
  const [text, setText] = useState("");
  const [q, setQ] = useState(""); // text after a short pause in typing
  const [artForm, setArtForm] = useState("");
  const [stateId, setStateId] = useState("");
  const [page, setPage] = useState(1);
  const [roles, setRoles] = useState<Record<number, string>>({});
  const [busy, setBusy] = useState(0);

  useEffect(() => {
    const t = window.setTimeout(() => { setQ(text.trim()); setPage(1); }, 350);
    return () => window.clearTimeout(t);
  }, [text]);

  const active = q.length >= 2 || !!artForm || !!stateId;
  const qs = new URLSearchParams(Object.entries({ q: q.length >= 2 ? q : "", art_form: artForm, state_id: stateId, page: String(page) }).filter(([, v]) => v));
  const { data: res, error, loading, reload } = useApiData<{ items: (Member & { is_member: boolean })[]; meta: Meta }>(active ? `/artist/group-members/search?${qs}` : null);
  const memberIds = new Set(data?.items.map((m) => m.id));
  const unit = data?.kind === "organisation" ? "organisation" : "group";

  function clear() {
    setText(""); setQ(""); setArtForm(""); setStateId(""); setPage(1);
  }

  async function add(a: Member) {
    setBusy(a.id);
    try {
      const r = await http.post("/artist/group-members", { regno: a.regno, member_role: roles[a.id] ?? "Artist Member" });
      await success(r.message, "Added!");
      reload();
      onAdded();
    } catch (ex) {
      await failure(ex);
    } finally {
      setBusy(0);
    }
  }

  return (
    <section className="oh-card oh-panel ar-panel" aria-labelledby="gm-search-title">
      <div className="oh-panel-head"><h2 id="gm-search-title"><i className="bi bi-person-plus" aria-hidden="true" /> Add Artists</h2></div>
      <form className="gm-search" role="search" onSubmit={(e) => { e.preventDefault(); setQ(text.trim()); setPage(1); }}>
        <div className="gm-search-text">
          <label className="form-label" htmlFor="gm-q">Search artist</label>
          <div className="gm-search-box">
            <i className="bi bi-search" aria-hidden="true" />
            <input id="gm-q" type="search" className="form-control" maxLength={100} autoComplete="off" placeholder="Name, email, mobile, Registration ID, art form or city" value={text} onChange={(e) => setText(e.target.value)} />
          </div>
        </div>
        <div>
          <label className="form-label" htmlFor="gm-art">Art Form</label>
          <select id="gm-art" className="form-select" value={artForm} onChange={(e) => { setArtForm(e.target.value); setPage(1); }}>
            <option value="">All</option>
            {data?.options?.art_forms.map((o) => <option key={o.id} value={o.id}>{o.name}</option>)}
          </select>
        </div>
        <div>
          <label className="form-label" htmlFor="gm-state">State / UT</label>
          <select id="gm-state" className="form-select" value={stateId} onChange={(e) => { setStateId(e.target.value); setPage(1); }}>
            <option value="">All</option>
            {data?.options?.states.map((o) => <option key={o.id} value={o.id}>{o.name}</option>)}
          </select>
        </div>
        <button type="button" className="border-btn rounded-2 py-2 px-3" onClick={clear} disabled={!text && !artForm && !stateId}>Clear</button>
      </form>

      {!active ? (
        <p className="gm-hint"><i className="bi bi-info-circle" aria-hidden="true" /> Type at least 2 letters, or choose an art form or state. {data?.verified_only ? "Only verified artists are shown and can be added." : "Artists whose profile is not verified yet can also be added."}</p>
      ) : error ? <ErrorBox message={error} /> : !res ? <Loader /> : (
        <div className={loading ? "gm-results is-loading" : "gm-results"} aria-busy={loading}>
          <p className="gm-count" role="status">{res.meta.total === 0 ? "No artist found" : `${res.meta.total} ${res.meta.total === 1 ? "artist" : "artists"} found`}</p>
          {!res.items.length ? (
            <div className="ar-empty"><i className="bi bi-search" aria-hidden="true" /><p>Check the spelling, or try the Registration ID (e.g. OH-AI-00012).</p></div>
          ) : (
            <ul className="gm-list">
              {res.items.map((a) => (
                <li key={a.id}>
                  <span className="bk-avatar">{a.photo ? <img src={a.photo} alt="" /> : <i className="bi bi-person" aria-hidden="true" />}</span>
                  <div className="gm-info">
                    <div className="gm-name"><b>{a.name}</b> <MemberStatus status={a.verified_status} /></div>
                    <small>{a.regno} · <i className="bi bi-geo-alt" aria-hidden="true" /> {a.location || "—"}</small>
                    {a.art_forms.length > 0 && <Chips names={a.art_forms} />}
                  </div>
                  {a.is_member || memberIds.has(a.id) ? <span className="gm-in"><i className="bi bi-check-circle-fill" aria-hidden="true" /> Already in {unit}</span> : (
                    <div className="gm-add">
                      <select className="form-select" aria-label={`Role of ${a.name}`} value={roles[a.id] ?? "Artist Member"} onChange={(e) => setRoles((c) => ({ ...c, [a.id]: e.target.value }))}>
                        {(data?.roles ?? ["Artist Member"]).map((r) => <option key={r} value={r}>{r}</option>)}
                      </select>
                      <button type="button" className="cms-btn rounded-2 py-2 px-3" aria-label={`Add ${a.name} to the ${unit}`} onClick={() => add(a)} disabled={busy !== 0}><i className="bi bi-plus-lg me-1" aria-hidden="true" />Add</button>
                    </div>
                  )}
                </li>
              ))}
            </ul>
          )}
          {res.meta.last_page > 1 && <div className="d-flex justify-content-end mt-3"><Pagination current={res.meta.current_page} pages={res.meta.last_page} onPage={setPage} /></div>}
        </div>
      )}
    </section>
  );
}

/** /artist/group-members (Artist Group and Artist Organisation accounts) */
export function GroupMembers() {
  const { can } = useConsole();
  const { data, error, loading, reload } = useApiData<MemberData>("/artist/group-members");
  const isOrg = data?.kind === "organisation";
  const unit = isOrg ? "organisation" : "group";
  const title = isOrg ? "Organisation Members" : "Group Members";

  async function remove(m: Member) {
    if (!(await confirmRemove("Remove this member?", `${m.name} will be removed from your ${unit}. You can add this artist again later.`))) return;
    try {
      const res = await http.delete(`/artist/group-members/${m.id}`);
      await success(res.message, "Removed!");
      reload();
    } catch (e) {
      await failure(e);
    }
  }

  return (
    <div className="container-fluid ar-page ar-page-full pt-page">
      <PageBand title={title} icon="bi-people" subtitle={data ? <>Artists who are members of <b>{data.group}</b>.</> : "Artists who are members of your group or organisation."} />
      {can("/group-members", "create") && <MemberSearch data={data} onAdded={reload} />}
      <ErrorBox message={error} />
      {loading && !data ? <Loader /> : (
        <section className="oh-card oh-panel ar-panel">
          <div className="oh-panel-head"><h2><i className="bi bi-people" aria-hidden="true" /> Current {title}</h2><span className="badge bg-light text-dark border">{data?.items.length ?? 0} members</span></div>
          {!data?.items.length ? <div className="ar-empty"><i className="bi bi-people" aria-hidden="true" /><p>No members added yet.</p></div> : (
          <div className="table-responsive">
            <table className="table table-bordered table-data align-middle mb-0">
              <thead><tr><th>Artist</th><th>Artist ID</th><th>Art Form</th><th>Role</th><th>Verification</th>{can("/group-members", "delete") && <th className="bk-col-view">Action</th>}</tr></thead>
              <tbody>
                {data.items.map((m) => (
                  <tr key={m.id}>
                    <td><div className="d-flex align-items-center gap-2"><span className="bk-avatar">{m.photo ? <img src={m.photo} alt="" /> : <i className="bi bi-person" aria-hidden="true" />}</span><div><b>{m.name}</b><small className="d-block text-muted">{m.location || "—"}</small></div></div></td>
                    <td className="small">{dash(m.regno)}</td>
                    <td><Chips names={m.art_forms} /></td>
                    <td>{m.member_role}</td>
                    <td><MemberStatus status={m.verified_status} /></td>
                    {can("/group-members", "delete") && <td><button type="button" className="btn btn-sm btn-outline-danger text-nowrap" onClick={() => remove(m)}><i className="bi bi-person-dash me-1" aria-hidden="true" />Remove</button></td>}
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
          )}
        </section>
      )}
    </div>
  );
}

// ================================================================ my artist groups

type OwnedGroup = { id: number; regno: string | null; name: string; verified_status: number; profile_completed: boolean; created_at: string | null };

const GROUP_STATUS: Record<number, [string, string]> = {
  0: ["Pending", "bg-warning text-dark"],
  1: ["Verified", "bg-success"],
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

  async function open(id: number, landing = `${CONSOLE_BASE}/dashboard`) {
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
      if (go) await open(res.data.group.id, `${CONSOLE_BASE}/profile`);
    } catch (ex) {
      if (ex instanceof ApiError && Object.keys(ex.errors).length) setErrors(ex.errors);
      else await failure(ex);
    } finally {
      setBusy(false);
    }
  }

  return (
    <div className="container-fluid ar-page ar-page-full pt-page">
      <PageBand title="My Artist Groups" icon="bi-people" subtitle={<>Create an Artist Group and manage it from this same login. Use <b>Switch Profile</b> at the top of the page to move between your artist profile and your groups.</>} />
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
          {!data?.items.length ? <div className="ar-empty"><i className="bi bi-people" aria-hidden="true" /><p>You have not created any artist group yet.</p></div> : (
          <div className="table-responsive">
            <table className="table table-bordered table-data align-middle mb-0">
              <thead><tr><th>Group</th><th>Group ID</th><th>Profile</th><th>Registration</th><th>Created</th><th className="bk-col-view">Action</th></tr></thead>
              <tbody>
                {data.items.map((g) => {
                  const [label, cls] = GROUP_STATUS[g.verified_status] ?? ["—", "bg-secondary"];
                  return (
                    <tr key={g.id}>
                      <td><b>{g.name}</b></td>
                      <td className="small">{dash(g.regno)}</td>
                      <td>{g.profile_completed ? <span className="badge bg-success">Completed</span> : <span className="badge bg-warning text-dark">To be completed</span>}</td>
                      <td><span className={`badge ${cls}`}>{label}</span></td>
                      <td className="small">{g.created_at ? formatDate(g.created_at) : "—"}</td>
                      <td>
                        <button type="button" className="btn btn-sm btn-outline-primary text-nowrap" disabled={opening !== null} onClick={() => open(g.id, g.profile_completed ? `${CONSOLE_BASE}/dashboard` : `${CONSOLE_BASE}/profile`)}>
                          <i className="bi bi-box-arrow-in-right me-1" />{opening === g.id ? "Opening…" : "Open Group"}
                        </button>
                      </td>
                    </tr>
                  );
                })}
              </tbody>
            </table>
          </div>
          )}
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

/** QR code of the public profile link: scanning it opens the profile. */
function ProfileQr({ url }: { url: string }) {
  const [svg, setSvg] = useState("");
  useEffect(() => {
    let live = true;
    QRCode.toString(url, { type: "svg", margin: 0, errorCorrectionLevel: "M", color: { dark: "#1d1a1c", light: "#ffffff" } })
      .then((out) => { if (live) setSvg(out); })
      .catch(() => { if (live) setSvg(""); });
    return () => { live = false; };
  }, [url]);
  return (
    <figure className="rc-qr">
      <span className="rc-qr-code" role="img" aria-label="QR code of the public profile" dangerouslySetInnerHTML={{ __html: svg }} />
      <figcaption>Scan to view profile</figcaption>
    </figure>
  );
}

/** /artist/registration-card */
export function RegistrationCard() {
  const { data, error, loading } = useApiData<Card>("/artist/registration-card");
  const [back, setBack] = useState(false);
  const flip = () => setBack((b) => !b);
  return (
    <div className="container-fluid ar-page ar-page-full pt-page">
      <PageBand title="Digital Registration Card" icon="bi-person-vcard" subtitle={`Your ${SITE_NAME} identity card. Print it or save it as a PDF.`} />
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
                  <b className="rc-brand">{SITE_NAME}</b>
                  <small className="rc-tag">{tagline}</small>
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
                {data.verify_url && <ProfileQr url={`${data.verify_url}${data.verify_url.includes("?") ? "&" : "?"}card=1`} />}
              </div>
              <footer className="rc-foot">
                <span className={data.valid ? "rc-ok" : "rc-wait"}><i className={`bi ${data.valid ? "bi-patch-check-fill" : "bi-hourglass-split"}`} aria-hidden="true" /> {data.status_label}{data.valid ? `, ${MINISTRY_NAME}` : ""}</span>
              </footer>
            </article>
            <article className={`rc-card rc-back rc-kind-${data.type_key ?? "individual"}${data.valid ? "" : " pending"}`} aria-hidden={!back}>
              <header className="rc-back-head">
                <span className="rc-back-logo"><img src="/assets/console/oh-mark.png" alt="" width={46} height={50} /></span>
                <b>{SITE_NAME}</b>
                <small>{tagline}</small>
              </header>
              <ul>
                <li>This card is issued digitally to <b>{data.name}</b> on registration with {SITE_NAME}.</li>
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
