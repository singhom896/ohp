"use client";

// After-login "My Profile" for artist accounts (/artist/profile).
// One form per account type, following the Opportunity Hub form sheets:
//   role 5 Individual Artist, role 6 Artist Group, role 7 Organisation / Institute.
// API: GET/POST /artist/profile (backend ArtistProfileController). The email is
// the verified login and is read-only; the password has its own page.
/* eslint-disable @next/next/no-img-element -- uploads are served by the Laravel host */
import { useMemo, useRef, useState } from "react";
import { useRouter } from "next/navigation";
import { http } from "@/lib/api/http";
import { ApiError } from "@/lib/api/client";
import { useAuth } from "@/context/AuthContext";
import { isProfileLocked } from "@/lib/auth/profileGate";
import { useApiData } from "../crud/useApi";
import PageBand from "../ui/PageBand";
import LinkPreview from "../ui/LinkPreview";
import { ErrorBox, Loader } from "../ui/PageHeader";
import FormCard from "../ui/FormCard";
import { confirmAction, failure, success } from "../ui/alerts";
import Link from "next/link";
import { FileInput, FormErrorNote, SelectInput, TextArea, TextInput, toOptions, type Option } from "../ui/fields";
import { liveCheck, validateBeforeSubmit } from "@/lib/form-check";
import { socialErrors, socialPayload, toSocialLinks, type SocialLink } from "@/lib/social";
import SocialLinksEditor from "@/components/common/SocialLinksEditor";
import { ArtistStatusBadge, AttemptsNotice, type Attempts } from "../ui/ArtistStatus";
import { CONSOLE_BASE } from "@/lib/console-base";

// ------------------------------------------------------------------ types

type ProfileType = "individual" | "group" | "organisation";
type Values = Record<string, string | boolean | (string | number)[]>;
type IdName = { id: number; name: string };
type Doc = { path: string; name: string; url: string | null };
type Award = { key: string; ref?: string; name: string; year: string; description: string; certificate_url?: string | null; file?: File | null };

type Payload = {
  type: ProfileType;
  type_label: string;
  regno: string | null;
  email: string;
  email_verified?: boolean;
  mobile_verified?: boolean;
  verified_status: number | null;
  changes_requested?: string | null;
  profile_completed: boolean;
  mode: "direct" | "request";
  locked: boolean;
  pending: { id: number; number: number; submitted_at: string | null } | null;
  draft: { id: number; number: number; updated_at: string | null } | null;
  rejected: { number: number; remarks: string | null } | null;
  initial_rejection: string | null;
  /** Read-only fields: identity details already on record, State / UT and District given at registration. */
  identity_locked?: string[];
  attempts?: Attempts;
  zcc_name?: string | null;
  values: Values;
  files: Record<string, string | null | Doc[]>;
  awards: Omit<Award, "key">[];
  options: {
    states: IdName[];
    districts: (IdName & { state_id: number })[];
    /** States / UTs shared by several ZCCs (state id => ZCCs the artist chooses from). */
    state_zccs?: Record<string, IdName[]>;
    /** Reviewing institutions the artist may choose instead of the ZCC (CCRT, Kalakshetra, NSD, SNA). */
    institutions?: IdName[];
    languages: IdName[];
    art_forms: IdName[];
    sub_art_forms?: (IdName & { parent_id: number })[];
    genders?: Option[];
    group_types?: IdName[];
    representative_roles?: string[];
    categories?: Record<string, string[]>;
    registration_required?: string[];
    hosts_programmes?: Option[];
    programme_types?: string[];
    audience_sizes?: string[];
    venue_availability?: string[];
    venue_types?: string[];
    venue_facilities?: string[];
    designations?: string[];
    awards: { name: string; category: string }[];
    limits: { links: number; awards: number; documents: number };
    /** Voter ID / Driving Licence / Passport / PAN Card. */
    id_proof_types?: string[];
  };
};

type Errors = Record<string, string[]>;

const STATUS: Record<number, [string, string, string]> = {
  0: ["Pending verification", "bg-warning text-dark", "Your registration is pending verification by your Zonal Cultural Centre. You can keep your profile up to date in the meantime."],
  1: ["Verified", "bg-success", "Your registration is verified."],
  2: ["Rejected", "bg-danger", "Your registration was not verified. Update your details and contact the helpdesk if you need help."],
  3: ["Changes requested", "bg-info text-dark", "Your Zonal Cultural Centre has asked you to update your profile."],
};

const LOCKED_HELP = "Already on record; cannot be changed here.";
const LOCATION_HELP = "Given at registration; cannot be changed.";
const LOCATION_ONCE_HELP = "Cannot be changed once saved.";

/** Pending registration whose profile the artist has not completed yet. */
const DRAFT_STATUS: [string, string, string] = ["Draft", "bg-secondary", "Your profile is not complete yet."];

let keySeq = 0;
const newKey = () => `n${++keySeq}`;

const words = (s: string) => (s.trim() ? s.trim().split(/\s+/).length : 0);
const asList = (v: Values[string] | undefined) => (Array.isArray(v) ? v.map(String) : []);
const asText = (v: Values[string] | undefined) => (typeof v === "string" ? v : "");

// ------------------------------------------------------------ small parts

function Section({ icon, title, hint, children }: { icon: string; title: string; hint?: string; children: React.ReactNode }) {
  return (
    <section className="ap-section">
      <header className="ap-section-head">
        <i className={`bi ${icon}`} aria-hidden="true" />
        <div>
          <h2>{title}</h2>
          {hint && <p>{hint}</p>}
        </div>
      </header>
      <div className="row g-3">{children}</div>
    </section>
  );
}

function Col({ size = "col-lg-4 col-md-6", children }: { size?: string; children: React.ReactNode }) {
  return <div className={size}>{children}</div>;
}

/** Multi-select as checkbox chips. */
function CheckChips({ name, label, required, options, value, onChange, error, help }: {
  name: string; label: string; required?: boolean; options: Option[]; value: string[];
  onChange: (v: string[]) => void; error?: string; help?: string;
}) {
  const toggle = (v: string) => onChange(value.includes(v) ? value.filter((x) => x !== v) : [...value, v]);
  return (
    <fieldset className="ap-chips-wrap" aria-invalid={!!error || undefined}>
      <legend className="form-label fw-bold mb-2">
        {label} {required && <sup className="text-danger" aria-hidden="true">*</sup>}
      </legend>
      <div className="ap-chips">
        {options.map((o) => {
          const v = String(o.value);
          const on = value.includes(v);
          return (
            <label key={v} className={`ap-chip${on ? " on" : ""}`}>
              <input type="checkbox" name={`${name}[]`} value={v} checked={on} onChange={() => toggle(v)} />
              {on && <i className="bi bi-check2" aria-hidden="true" />} {o.label}
            </label>
          );
        })}
      </div>
      {help && <small className="text-muted d-block mt-1">{help}</small>}
      {error && <small className="text-danger d-block">{error}</small>}
    </fieldset>
  );
}

/** Bootstrap checkbox used by the Declaration & Consent cards (artist and partner profiles). */
export function Check({ name, checked, onChange, required, error, children }: {
  name: string; checked: boolean; onChange: (v: boolean) => void; required?: boolean; error?: string; children: React.ReactNode;
}) {
  return (
    <div className="ap-check">
      <div className="form-check">
        <input className={`form-check-input${error ? " is-invalid" : ""}`} type="checkbox" id={name} checked={checked} onChange={(e) => onChange(e.target.checked)} />
        <label className="form-check-label" htmlFor={name}>
          {children} {required && <sup className="text-danger" aria-hidden="true">*</sup>}
        </label>
      </div>
      {error && <small className="text-danger d-block">{error}</small>}
    </div>
  );
}

function Counter({ value, max, unit = "characters" }: { value: string; max: number; unit?: "characters" | "words" }) {
  const n = unit === "words" ? words(value) : value.length;
  return <small className={`ap-counter${n > max ? " over" : ""}`}>{n} / {max} {unit}</small>;
}

function PhotoField({ name, label, help, current, file, onChange, error, round, required, maxSizeMb = 2 }: {
  name: string; label: string; help: string; current: string | null; file: File | null;
  onChange: (f: File | null) => void; error?: string; round?: boolean; required?: boolean; maxSizeMb?: number;
}) {
  const preview = useMemo(() => (file ? URL.createObjectURL(file) : current), [file, current]);
  return (
    <div className="ap-photo">
      <div className={`ap-photo-img${round ? " round" : ""}`}>
        {preview ? <img src={preview} alt="" /> : <i className="bi bi-image" aria-hidden="true" />}
      </div>
      <div className="flex-grow-1">
        <FileInput name={name} label={label} required={required && !current} maxSizeMb={maxSizeMb} icon="bi-camera" accept=".jpg,.jpeg,.png" help={help} error={error} onChange={(f) => onChange(f[0] ?? null)} />
      </div>
    </div>
  );
}

// ------------------------------------------------------------- the page

export function ArtistProfilePage() {
  const { data, setData, error, loading } = useApiData<Payload>("/artist/profile");
  const [version, setVersion] = useState(0);
  if (loading && !data) return <Loader />;
  if (!data) {
    return (
      <div className="container-fluid ar-page pt-page">
        <PageBand title="My Profile" icon="bi-person-badge" />
        <ErrorBox message={error ?? "Unable to load your profile."} />
      </div>
    );
  }
  // Remount the form after a save / reset so it starts from the saved values.
  return (
    <ProfileForm
      key={version}
      data={data}
      onSaved={(p) => { setData(p); setVersion((n) => n + 1); }}
      onReset={() => setVersion((n) => n + 1)}
    />
  );
}

function ProfileForm({ data, onSaved, onReset }: { data: Payload; onSaved: (p: Payload) => void; onReset: () => void }) {
  const router = useRouter();
  const { verify } = useAuth();
  const { type, options: o } = data;
  const [v, setV] = useState<Values>(() => ({ ...data.values }));
  const [files, setFiles] = useState<Record<string, File | null>>({});
  const [newDocs, setNewDocs] = useState<File[]>([]);
  const [keepDocs, setKeepDocs] = useState<string[]>(() => ((data.files.supporting_documents as Doc[] | undefined) ?? []).map((d) => d.path));
  const [links, setLinks] = useState<{ key: string; url: string }[]>(() => asList(data.values.portfolio_links).map((url) => ({ key: newKey(), url })));
  // Social media, added one by one like an Engagement Partner's: platform + handle / link.
  const [social, setSocial] = useState<SocialLink[]>(() => toSocialLinks(data.values.social_links));
  const [awards, setAwards] = useState<Award[]>(() => data.awards.map((a) => ({ ...a, key: newKey() })));
  const [errors, setErrors] = useState<Errors>({});
  const [busy, setBusy] = useState(false);
  const topRef = useRef<HTMLDivElement>(null);

  // Changing a field clears its own error from the last save attempt.
  const clearErr = (k: string) => setErrors((cur) => {
    if (!cur[k]) return cur;
    const next = { ...cur };
    delete next[k];
    return next;
  });
  const set = (k: string) => (val: string | boolean | string[]) => {
    setV((cur) => ({ ...cur, [k]: val }));
    clearErr(k);
  };
  const setFile = (k: string, f: File | null) => {
    setFiles((cur) => ({ ...cur, [k]: f }));
    clearErr(k);
  };
  const text = (k: string) => asText(v[k]);
  const list = (k: string) => asList(v[k]);
  const err = (k: string) => errors[k]?.[0];

  // ---- dependent options
  const districts = o.districts.filter((d) => String(d.state_id) === text("state_id"));
  const zccChoices = o.state_zccs?.[text("state_id")] ?? [];
  // Verifying organisation: a reviewing institution (its id is sent as zcc_id) or "zcc" (the State's ZCC).
  const institutions = o.institutions ?? [];
  const isInstitution = (id: string) => institutions.some((i) => String(i.id) === id);
  const verifier = isInstitution(text("zcc_id")) ? text("zcc_id") : "zcc";
  const byZcc = verifier === "zcc";
  const subArtForms = (o.sub_art_forms ?? []).filter((s) => String(s.parent_id) === text("art_form_id"));
  // Performance languages are asked only for a vocal art form (same list as BookingService::VOCAL_SUB_ART_FORMS).
  const isVocal = (id: string) => (o.sub_art_forms ?? []).some((x) => String(x.id) === id && ["hindustani vocal", "carnatic vocal"].includes(x.name.trim().toLowerCase()));
  const vocal = isVocal(text("subgenre_id"));
  const hasSubArtForms = subArtForms.length > 0;
  const groupTypeName = o.group_types?.find((g) => String(g.id) === text("group_type_id"))?.name ?? "";
  const category = text("category");
  const regRequired =
    type === "group" ? groupTypeName.startsWith("Registered") : type === "organisation" ? (o.registration_required ?? []).includes(category) : false;
  const languageOptions = toOptions(o.languages);
  const artFormOptions = toOptions(o.art_forms).sort((a, b) => a.label.localeCompare(b.label, "en", { sensitivity: "base" }));
  const strings = (xs?: string[]) => (xs ?? []).map((x) => ({ value: x, label: x }));

  // ---- client-side checks (the server validates everything again)
  function validate(): Errors {
    const e: Errors = {};
    const need = (k: string, label: string) => { if (!text(k).trim()) e[k] = [`${label} is required.`]; };
    const nameOk = (k: string) => { if (text(k).trim() && !/^[\p{L}\p{M}\s.'-]+$/u.test(text(k))) e[k] = ["Use letters, spaces and . ' - only."]; };

    need("full_name", type === "individual" ? "Artist's full name" : type === "group" ? "Representative's full name" : "Contact person name");
    nameOk("full_name");
    if (type === "individual") nameOk("teacher_guru");
    if (!/^[6-9]\d{9}$/.test(text("mobile"))) e.mobile = ["Enter a valid 10-digit Indian mobile number."];
    need("state_id", "State / Union Territory");
    need("district_id", "District");
    if (byZcc && zccChoices.length > 1) need("zcc_id", "Zonal Cultural Centre");
    need("city", type === "individual" ? "City / Town / Village" : "City / Town"); need("pincode", "PIN code");
    if (type !== "individual") { need("address", "Address"); need("designation", "Designation"); }
    if (text("pincode") && !/^[1-9]\d{5}$/.test(text("pincode"))) e.pincode = ["Enter a valid 6-digit PIN code."];
    links.forEach((l, i) => { if (l.url.trim() && !/^https:\/\/\S+\.\S+/.test(l.url.trim())) e[`portfolio_links.${i}`] = ["Use a full https:// link."]; });
    for (const [k, m] of Object.entries(socialErrors(social))) e[k] = [m];
    awards.forEach((a, i) => { if (!a.name.trim()) e[`awards.${i}.name`] = ["Select the award."]; });
    if (!v.declaration) e.declaration = ["Please confirm that the information is accurate."];
    if (!v.privacy) e.privacy = ["Please accept the Privacy Policy / data processing consent."];
    need("id_proof_type", "Identity proof");
    if (!files.identity_document && !fileUrl("identity_document")) e.identity_document = ["Please upload a copy of the selected identity proof."];
    if (type === "group" && !files.profile_photo && !fileUrl("profile_photo")) e.profile_photo = ["Please upload a photograph of the group."];

    if (type === "individual") {
      need("art_form_id", "Art form");
      if (hasSubArtForms) need("subgenre_id", "Sub art form");
      if (text("subgenre_id") === "other") need("other_subgenre", "Art form name");
      need("years_of_practice", "Years of practice");
      need("biography", "Artist introduction");
      if (text("biography").length > 500) e.biography = ["Keep the introduction within 500 characters."];
      if (!files.profile_photo && !fileUrl("profile_photo")) e.profile_photo = ["Please upload your profile photograph."];
    } else if (type === "group") {
      need("group_name", "Group name");
      need("group_type_id", "Group type");
      if (groupTypeName === "Other") need("other_group_type", "Group type");
      if (regRequired) need("registration_number", "Group registration number");
      need("total_members", "Total number of members");
      need("primary_art_form_id", "Primary art form");
      need("group_description", "Group description");
      if (words(text("group_description")) > 500) e.group_description = ["Keep the description within 500 words."];
    } else {
      need("institution_name", "Organisation / institution name");
      need("category", "Organisation category");
      if (regRequired) need("registration_number", "Registration / establishment number");
      need("institution_description", "About the organisation");
      if (words(text("institution_description")) > 500) e.institution_description = ["Keep this within 500 words."];
      if (words(text("major_events")) > 500) e.major_events = ["Keep this within 500 words."];
      need("hosts_programmes", "This answer");
      if (text("hosts_programmes") && text("hosts_programmes") !== "no" && !list("programme_types").length) e.programme_types = ["Select the types of programmes you host."];
      if (!v.authorisation) e.authorisation = ["Please confirm that you are authorised to manage this account."];
    }
    return e;
  }

  function buildForm(): FormData {
    const fd = new FormData();
    const skip = new Set(["portfolio_links", "social_links"]);
    for (const [k, val] of Object.entries(v)) {
      if (skip.has(k)) continue;
      if (Array.isArray(val)) val.forEach((x) => fd.append(`${k}[]`, String(x)));
      else if (typeof val === "boolean") { if (val) fd.append(k, "1"); }
      else if (val !== "") fd.append(k, val);
    }
    if (type === "organisation" && text("hosts_programmes") === "no") fd.delete("programme_types[]");
    links.filter((l) => l.url.trim()).forEach((l) => fd.append("portfolio_links[]", l.url.trim()));
    fd.append("social_links", socialPayload(social)); // JSON [{platform, value}]; blank rows are skipped by the API
    awards.forEach((a, i) => {
      if (a.ref) fd.append(`awards[${i}][ref]`, a.ref);
      fd.append(`awards[${i}][name]`, a.name);
      if (a.year) fd.append(`awards[${i}][year]`, a.year);
      if (a.description) fd.append(`awards[${i}][description]`, a.description);
      if (a.file) fd.append(`awards[${i}][certificate]`, a.file);
    });
    for (const [k, f] of Object.entries(files)) if (f) fd.append(k, f);
    if (!newDocs.length) keepDocs.forEach((p) => fd.append("keep_documents[]", p));
    newDocs.forEach((f) => fd.append("supporting_documents[]", f));
    return fd;
  }

  const requestMode = data.mode === "request";
  const locked = data.locked;

  async function submit(e: React.FormEvent<HTMLFormElement>) {
    e.preventDefault();
    if (locked) return;
    const submitter = (e.nativeEvent as SubmitEvent).submitter as HTMLButtonElement | null;
    const action = requestMode ? (submitter?.value === "draft" ? "draft" : "submit") : "save";
    // Field rules (required, format, file type / size) plus this form's own checks, all before sending.
    if (!validateBeforeSubmit(e.currentTarget, setErrors, { extra: validate() })) return;
    if (action === "submit" && !(await confirmAction("Submit for verification?", "Your changes will be sent to the ZCC Nodal Officer / Admin for verification. You cannot edit again until a decision is made.", "Yes, submit"))) return;
    setBusy(true);
    try {
      const fd = buildForm();
      fd.append("action", action);
      const res = await http.post<Payload>("/artist/profile", fd);
      await success(res.message, action === "submit" ? "Submitted!" : "Saved!", action === "submit" ? "pending" : "success");
      const me = await verify(); // refresh the name in the top bar and the profile lock (ProfileGate)
      onSaved(res.data);
      // A draft stays open for editing; so does a profile that is still incomplete.
      if (action !== "draft" && me && !isProfileLocked(me)) router.push(`${CONSOLE_BASE}/dashboard`);
    } catch (ex) {
      if (ex instanceof ApiError && Object.keys(ex.errors).length) {
        setErrors(ex.errors);
        topRef.current?.scrollIntoView({ behavior: "smooth" });
      } else await failure(ex);
    } finally {
      setBusy(false);
    }
  }

  // Until the artist completes the profile, a pending registration is shown as "Draft".
  const isDraft = data.verified_status === 0 && !data.profile_completed;
  const status = isDraft ? DRAFT_STATUS : data.verified_status !== null ? STATUS[data.verified_status] : null;
  const serverErrors = Object.values(errors).flat();
  const docs = (data.files.supporting_documents as Doc[] | undefined) ?? [];
  const fileUrl = (k: string) => (typeof data.files[k] === "string" ? (data.files[k] as string) : null);
  // Identity details already on record are read-only (the API keeps them unchanged too).
  const idLocked = new Set(data.identity_locked ?? []);
  const lockedProps = (k: string, withHelp = true) =>
    idLocked.has(k) ? { readOnly: true, className: "bg-input-disabled", ...(withHelp ? { help: LOCKED_HELP } : {}) } : {};

  // ---- shared sections
  const locationFields = (
    <>
      <Col>
        <SelectInput name="state_id" label="State / Union Territory" icon="bi-map" required value={text("state_id")}
          onChange={(val) => setV((cur) => ({ ...cur, state_id: val, district_id: "", zcc_id: byZcc ? "" : cur.zcc_id }))} options={toOptions(o.states)} placeholder="Select State / UT" error={err("state_id")}
          disabled={idLocked.has("state_id")} help={idLocked.has("state_id") ? LOCATION_HELP : LOCATION_ONCE_HELP} />
      </Col>
      <Col>
        <SelectInput name="district_id" label="District" icon="bi-geo" required value={text("district_id")} onChange={set("district_id")}
          options={toOptions(districts)} placeholder={text("state_id") ? "Select District" : "Select State / UT first"} disabled={idLocked.has("district_id") || !text("state_id")} error={err("district_id")}
          help={idLocked.has("district_id") ? LOCATION_HELP : LOCATION_ONCE_HELP} />
      </Col>
      {/* Who verifies the profile: CCRT, Kalakshetra, NSD, SNA, or the Zonal Cultural Centre. */}
      {institutions.length > 0 && (
        <Col>
          <SelectInput name="verifier" label="Verifying Organisation" icon="bi-patch-check" required value={verifier}
            onChange={(val) => setV((cur) => ({ ...cur, zcc_id: val === "zcc" ? "" : val }))}
            options={[...toOptions(institutions), { value: "zcc", label: "Zonal Cultural Centre (ZCC)" }]} error={byZcc ? undefined : err("zcc_id")}
            help="This organisation reviews and verifies your profile." />
        </Col>
      )}
      {/* One ZCC for the State / UT: shown and selected (read-only). Several: the artist chooses. */}
      {byZcc && zccChoices.length > 0 && (
        <Col>
          <SelectInput name="zcc_id" label="Zonal Cultural Centre" icon="bi-bank" required
            value={zccChoices.length === 1 ? String(zccChoices[0].id) : text("zcc_id")} onChange={set("zcc_id")}
            options={toOptions(zccChoices)} placeholder="Select ZCC" error={err("zcc_id")} disabled={zccChoices.length === 1}
            help={zccChoices.length === 1
              ? "The ZCC for your State / UT. It reviews your registration and profile updates."
              : "Your State / UT is covered by more than one ZCC. The ZCC you choose reviews your registration and profile updates."} />
        </Col>
      )}
      <Col>
        <TextInput name="city" label={type === "individual" ? "City / Town / Village" : "City / Town"} icon="bi-buildings" required
          value={text("city")} onChange={set("city")} maxLength={100} error={err("city")} />
      </Col>
      <Col>
        <TextInput name="pincode" label="PIN Code" icon="bi-mailbox" inputMode="numeric" required value={text("pincode")}
          onChange={(val) => set("pincode")(val.replace(/\D/g, "").slice(0, 6))} maxLength={6} error={err("pincode")} />
      </Col>
    </>
  );

  const contactFields = (
    <>
      <Col>
        <TextInput name="email" label={type === "organisation" ? "Official Email Address" : "Email Address"} icon="bi-envelope-check" value={data.email}
          onChange={() => undefined} disabled className="bg-input-disabled" help="Verified login email — cannot be changed here." />
      </Col>
      <Col>
        {data.mobile_verified ? (
          // Verified mobile = login identifier: read-only (the API rejects a change too).
          <TextInput name="mobile" label="Mobile Number" icon="bi-phone" required value={text("mobile")}
            onChange={() => undefined} disabled className="bg-input-disabled" error={err("mobile")} help="Verified mobile number — cannot be changed here." />
        ) : (
          <TextInput name="mobile" label="Mobile Number" icon="bi-phone" required inputMode="numeric" value={text("mobile")}
            onChange={(val) => set("mobile")(val.replace(/\D/g, "").slice(0, 10))} maxLength={10} error={err("mobile")} help="10-digit Indian mobile number." />
        )}
      </Col>
    </>
  );

  const linksSection = (
    <Section icon="bi-link-45deg" title="Performance Link"
      hint="YouTube, website or any other page that shows your work. Use full https:// links.">
      <div className="col-12">
        {links.length > 0 && (
          <div className="ap-links">
            {links.map((l, i) => (
              <div key={l.key} className="ap-link">
                <div className="ap-repeat-row">
                  <div className="flex-grow-1">
                    <TextInput name={`portfolio_links_${i}`} data-error-key={`portfolio_links.${i}`} pattern="https://.+" title="Use a full https:// link." label={`Link ${i + 1}`} icon="bi-globe2" type="url" placeholder="https://"
                      value={l.url} onChange={(url) => setLinks((cur) => cur.map((x) => (x.key === l.key ? { ...x, url } : x)))} error={err(`portfolio_links.${i}`)} />
                  </div>
                  <button type="button" className="btn btn-outline-danger ap-remove" aria-label={`Remove link ${i + 1}`} onClick={() => setLinks((cur) => cur.filter((x) => x.key !== l.key))}>
                    <i className="bi bi-trash" />
                  </button>
                </div>
                <LinkPreview url={l.url} label={`Link ${i + 1}`} />
              </div>
            ))}
          </div>
        )}
        {links.length < o.limits.links && (
          <button type="button" className="border-btn rounded-2 ap-add" onClick={() => setLinks((cur) => [...cur, { key: newKey(), url: "" }])}>
            <i className="bi bi-plus-lg me-1" /> Add link
          </button>
        )}
      </div>
    </Section>
  );

  const socialSection = (
    <Section icon="bi-share" title="Social Media"
      hint="Optional: choose a platform, then enter your handle (e.g. @name) or the full link to your page.">
      <div className="col-12">
        <SocialLinksEditor rows={social} onChange={setSocial} errors={Object.fromEntries(Object.entries(errors).map(([k, m]) => [k, m?.[0]]))} />
        {err("social_links") && <small className="text-danger d-block">{err("social_links")}</small>}
      </div>
    </Section>
  );

  const awardsSection = (
    <Section icon="bi-trophy" title="Awards & Recognition" hint="Optional. Select each award and add its year and certificate, if available.">
      <div className="col-12">
        {awards.map((a, i) => {
          // An award already on the profile stays selectable even if it is not in the list (any more).
          const saved = data.awards.find((x) => x.ref === a.ref)?.name;
          const options: Option[] = o.awards.map((x) => ({ value: x.name, label: x.name, group: x.category }));
          if (saved && !o.awards.some((x) => x.name === saved)) options.unshift({ value: saved, label: saved });
          const upd = (patch: Partial<Award>) => setAwards((cur) => cur.map((x) => (x.key === a.key ? { ...x, ...patch } : x)));
          return (
            <div key={a.key} className="ap-award">
              <div className="ap-award-head">
                <b>Award {i + 1}</b>
                <button type="button" className="btn btn-sm btn-outline-danger" onClick={() => setAwards((cur) => cur.filter((x) => x.key !== a.key))}>
                  <i className="bi bi-trash me-1" /> Remove
                </button>
              </div>
              <div className="row g-3">
                <Col size="col-lg-4 col-md-6">
                  <SelectInput searchable name={`award_name_${i}`} errorKey={`awards.${i}.name`} label="Award" icon="bi-award" required value={a.name} placeholder="Select award"
                    onChange={(name) => { upd({ name }); clearErr(`awards.${i}.name`); }} options={options} error={err(`awards.${i}.name`)} />
                </Col>
                <Col size="col-lg-4 col-md-6">
                  <TextInput name={`award_year_${i}`} data-error-key={`awards.${i}.year`} pattern="(19|20)[0-9]{2}" title="Enter a 4-digit year." label="Award Year" icon="bi-calendar" inputMode="numeric" placeholder="YYYY" value={a.year}
                    onChange={(year) => upd({ year: year.replace(/\D/g, "").slice(0, 4) })} error={err(`awards.${i}.year`)} />
                </Col>
                <Col size="col-lg-4">
                  <FileInput name={`award_certificate_${i}`} errorKey={`awards.${i}.certificate`} label="Certificate" maxSizeMb={1} accept=".pdf" help="PDF, max 1 MB."
                    currentUrl={a.certificate_url} currentLabel="View current certificate" error={err(`awards.${i}.certificate`)} onChange={(f) => upd({ file: f[0] ?? null })} />
                </Col>
                <div className="col-12">
                  <TextArea name={`award_description_${i}`} label="Description" rows={2} maxLength={500} value={a.description}
                    onChange={(description) => upd({ description })} error={err(`awards.${i}.description`)} />
                  <Counter value={a.description} max={500} />
                </div>
              </div>
            </div>
          );
        })}
        {awards.length < o.limits.awards && (
          <button type="button" className="border-btn rounded-2 ap-add"
            onClick={() => setAwards((cur) => [...cur, { key: newKey(), name: "", year: "", description: "" }])}>
            <i className="bi bi-plus-lg me-1" /> Add award
          </button>
        )}
      </div>
    </Section>
  );

  // Voter ID / Driving Licence / Passport / PAN Card and a copy of it (mandatory).
  const idProofFields = (
    <>
      <Col>
        <SelectInput name="id_proof_type" label={type === "individual" ? "Identity Proof" : "Identity Proof of the Representative"} icon="bi-person-vcard" required
          value={text("id_proof_type")} onChange={set("id_proof_type")} options={strings(o.id_proof_types)} placeholder="Select" error={err("id_proof_type")} />
      </Col>
      <Col size="col-lg-6">
        <FileInput name="identity_document" label="Copy of the Identity Proof" required={!fileUrl("identity_document")} maxSizeMb={2} accept=".pdf,.jpg,.jpeg,.png"
          help="PDF/JPG/PNG, max 2 MB. Voter ID, Driving Licence, Passport or PAN Card." currentUrl={fileUrl("identity_document")} currentLabel="View current document"
          error={err("identity_document")} onChange={(f) => setFile("identity_document", f[0] ?? null)} />
      </Col>
    </>
  );

  const documentsField = (
    <div className="col-12">
      <FileInput name="supporting_documents" label="Supporting Documents" maxSizeMb={1} accept=".pdf"
        help={`One PDF file, max 1 MB.${docs.length ? " A new file replaces the current one." : ""}`} error={err("supporting_documents") ?? err("supporting_documents.0")}
        onChange={(f) => setNewDocs(f)} />
      {docs.length > 0 && (
        <ul className="ap-docs">
          {docs.map((d, i) => {
            const kept = !newDocs.length && keepDocs.includes(d.path);
            return (
              <li key={d.path} className={kept ? "" : "removed"}>
                <i className="bi bi-file-earmark-text" aria-hidden="true" />
                {d.url ? <a href={d.url} target="_blank" rel="noopener noreferrer">Document {i + 1}</a> : `Document ${i + 1}`}
                {newDocs.length > 0 ? <small className="ms-auto text-muted">Will be replaced</small> : (
                  <button type="button" className="btn btn-sm btn-link" onClick={() => setKeepDocs((cur) => (kept ? cur.filter((p) => p !== d.path) : [...cur, d.path]))}>
                    {kept ? "Remove" : "Undo"}
                  </button>
                )}
              </li>
            );
          })}
        </ul>
      )}
    </div>
  );

  return (
    <div className="container-fluid ap-page pt-form" ref={topRef}>

      <div className="ap-summary">
        <div className="ap-summary-icon"><i className={`bi ${type === "individual" ? "bi-person-badge" : type === "group" ? "bi-people" : "bi-building"}`} aria-hidden="true" /></div>
        <div className="flex-grow-1">
          <div className="ap-summary-type">{data.type_label}</div>
          <div className="ap-summary-meta">
            {data.regno && <span><i className="bi bi-hash" /> {data.regno}</span>}
            <span><i className="bi bi-envelope" /> {data.email}</span>
          </div>
        </div>
        {data.verified_status !== null && (
          <ArtistStatusBadge verifiedStatus={data.verified_status} profileCompleted={data.profile_completed} zccName={data.zcc_name} className="ap-status" />
        )}
      </div>
      {data.verified_status === 2 && <AttemptsNotice a={data.attempts} />}
      {locked && data.pending ? (
        <div className="alert alert-info d-flex flex-wrap align-items-center gap-2">
          <i className="bi bi-hourglass-split" aria-hidden="true" />
          <span className="flex-grow-1">
            Update request #{data.pending.number} is waiting for review by the ZCC Nodal Officer / Admin. The form below shows your submitted changes and can be edited again after the decision.
          </span>
          <Link href={`${CONSOLE_BASE}/application/preview`} className="border-btn rounded-2 py-1 px-3">View request</Link>
        </div>
      ) : !data.profile_completed ? (
        <>
          <div className="alert alert-light border"><i className="bi bi-info-circle me-2" />Complete your profile so organisers can discover you. Fields marked <span className="text-danger">*</span> are required.</div>
        </>
      ) : null}
      {data.verified_status === 3 && (
        <div className="alert alert-warning">
          <b><i className="bi bi-pencil-square me-2" aria-hidden="true" />Your Zonal Cultural Centre has requested changes to your registration.</b>
          {data.changes_requested && <div className="mt-1">Remarks: {data.changes_requested}</div>}
          <div className="small mt-1">Update the details below and save; your profile goes back to your Zonal Cultural Centre for review.</div>
        </div>
      )}
      {data.verified_status === 0 && data.profile_completed && !locked && (
        <div className="alert alert-light border">
          <i className="bi bi-hourglass-split me-2" aria-hidden="true" />
          {status?.[2]}
        </div>
      )}
      {!locked && data.initial_rejection && (
        <div className="alert alert-danger">
          <b><i className="bi bi-x-octagon me-2" aria-hidden="true" />Your registration was not verified.</b>
          <div className="mt-1">Reason: {data.initial_rejection}</div>
          <div className="small mt-1">Correct the details below and submit them for verification again.</div>
        </div>
      )}
      {!locked && data.rejected && (
        <div className="alert alert-danger">
          <b><i className="bi bi-arrow-counterclockwise me-2" aria-hidden="true" />Update request #{data.rejected.number} was rejected.</b>
          {data.rejected.remarks && <div className="mt-1">Remarks: {data.rejected.remarks}</div>}
          <div className="small mt-1">Your rejected changes are loaded below. Correct them and submit again.</div>
        </div>
      )}
      {!locked && data.draft && (
        <div className="alert alert-light border">
          <i className="bi bi-pencil-square me-2" aria-hidden="true" />
          You have an unsent draft (request #{data.draft.number}). It is not visible to the reviewers until you submit it.
        </div>
      )}
      {!locked && requestMode && !data.draft && !data.rejected && !data.initial_rejection && (
        <div className="alert alert-light border">
          <i className="bi bi-info-circle me-2" aria-hidden="true" />
          {status?.[2]} Changes to your profile are reviewed by the ZCC Nodal Officer / Admin before they go live.
        </div>
      )}

      {serverErrors.length > 0 && (
        <div className="alert alert-danger" role="alert">
          Please correct the highlighted fields{serverErrors.length <= 5 ? ":" : "."}
          {serverErrors.length <= 5 && <ul className="mb-0 mt-1">{serverErrors.map((m, i) => <li key={i}>{m}</li>)}</ul>}
        </div>
      )}

      <FormCard title="My Profile" icon="bi-person-badge">
      <form className="form-box pf-form ap-form" noValidate onSubmit={submit} {...liveCheck(setErrors)}>
        <FormErrorNote errors={errors} />
        <fieldset disabled={locked} className="ap-fieldset">
        {type === "individual" && (
          <>
            <Section icon="bi-person-vcard" title="Artist Identity"
              hint={idLocked.size ? "Identity details already on record cannot be changed here. Contact your Zonal Cultural Centre to correct them." : undefined}>
              <Col>
                <TextInput name="full_name" label="Artist's Full Name" icon="bi-person" required value={text("full_name")} onChange={set("full_name")} maxLength={150} error={err("full_name")}
                  {...lockedProps("full_name")} />
              </Col>
              <Col>
                <TextInput name="stage_name" label="Artist / Stage Name" icon="bi-stars" value={text("stage_name")} onChange={set("stage_name")} maxLength={150}
                  error={err("stage_name")} help={idLocked.has("stage_name") ? LOCKED_HELP : "If you are known professionally by another name."} {...lockedProps("stage_name", false)} />
              </Col>
              <Col size="col-lg-2 col-md-6">
                <TextInput name="dob" label="Date of Birth" type="date" icon="bi-calendar-event" value={text("dob")} onChange={set("dob")}
                  max={new Date().toISOString().slice(0, 10)} error={err("dob")} help={idLocked.has("dob") ? LOCKED_HELP : "Optional."} {...lockedProps("dob", false)} />
              </Col>
              <Col size="col-lg-2 col-md-6">
                <SelectInput name="gender" label="Gender" icon="bi-gender-ambiguous" value={text("gender")} onChange={set("gender")} options={o.genders ?? []} placeholder="Select" error={err("gender")}
                  disabled={idLocked.has("gender")} help={idLocked.has("gender") ? LOCKED_HELP : undefined} />
              </Col>
            </Section>

            <Section icon="bi-shield-check" title="Identity Proof" hint="Mandatory. Your Zonal Cultural Centre checks it before verifying the registration.">
              {idProofFields}
            </Section>

            <Section icon="bi-palette" title="Artistic Profile">
              <Col>
                <SelectInput searchable name="art_form_id" label="Art Form" icon="bi-grid" required value={text("art_form_id")}
                  onChange={(val) => setV((cur) => ({ ...cur, art_form_id: val, subgenre_id: "", other_subgenre: "", language_ids: [] }))} options={artFormOptions} placeholder="Select art form" error={err("art_form_id")} />
              </Col>
              {/* Art forms without sub art forms (Contemporary Dance, Theatre, Exhibitions) take none. */}
              {(!text("art_form_id") || hasSubArtForms) && (
                <Col>
                  <SelectInput searchable name="subgenre_id" label="Sub Art Form" icon="bi-music-note-beamed" required value={text("subgenre_id")}
                    onChange={(val) => setV((cur) => ({ ...cur, subgenre_id: val, ...(isVocal(val) ? {} : { language_ids: [] }) }))}
                    options={toOptions(subArtForms)} trailing={text("art_form_id") ? [{ value: "other", label: "Other (please specify)" }] : []}
                    placeholder={text("art_form_id") ? "Select sub art form" : "Select art form first"} disabled={!text("art_form_id")} error={err("subgenre_id")} />
                </Col>
              )}
              {text("subgenre_id") === "other" && (
                <Col>
                  <TextInput name="other_subgenre" label="Name of Art Form" icon="bi-pencil" required value={text("other_subgenre")} onChange={set("other_subgenre")} maxLength={150} error={err("other_subgenre")} />
                </Col>
              )}
              <Col>
                <TextInput name="art_tradition" label="Art Form Details / Tradition" icon="bi-flower1" value={text("art_tradition")} onChange={set("art_tradition")} maxLength={255}
                  error={err("art_tradition")} help="e.g. regional style, gharana, folk tradition or speciality." />
              </Col>
              {vocal && (
                <div className="col-12">
                  <CheckChips name="language_ids" label="Languages Used in Performance" options={languageOptions} value={list("language_ids")} onChange={set("language_ids")} error={err("language_ids")} />
                </div>
              )}
              <Col size="col-lg-2 col-md-6">
                <TextInput name="years_of_practice" label="Years of Practice" required icon="bi-hourglass-split" inputMode="numeric" value={text("years_of_practice")}
                  onChange={(val) => set("years_of_practice")(val.replace(/\D/g, "").slice(0, 3))} error={err("years_of_practice")} />
              </Col>
              <Col>
                <TextInput name="teacher_guru" label="Guru Name" icon="bi-person-workspace" value={text("teacher_guru")} onChange={set("teacher_guru")} maxLength={255}
                  error={err("teacher_guru")} help="Optional." />
              </Col>
              <Col>
                <TextInput name="gharana" label="Gharana" icon="bi-diagram-3" value={text("gharana")} onChange={set("gharana")} maxLength={255}
                  error={err("gharana")} help="Optional. e.g. Kirana, Jaipur, Lucknow." />
              </Col>
              <div className="col-12">
                <CheckChips name="spoken_language_ids" label="Spoken Languages" options={languageOptions} value={list("spoken_language_ids")} onChange={set("spoken_language_ids")}
                  error={err("spoken_language_ids")} />
                <div className="form-text">Optional. Select all the languages you speak.</div>
              </div>
              <div className="col-12">
                <TextArea name="biography" label="Artist Introduction" required rows={4} maxLength={500} value={text("biography")} onChange={set("biography")}
                  error={err("biography")} help="A short public introduction for organisers browsing artist profiles." />
                <Counter value={text("biography")} max={500} />
              </div>
            </Section>

            <Section icon="bi-geo-alt" title="Location & Contact">
              {contactFields}
              <div className="w-100" />
              {locationFields}
            </Section>

            <Section icon="bi-images" title="Artist Materials">
              <Col size="col-lg-6">
                <PhotoField name="profile_photo" label="Profile Photograph" required round current={fileUrl("profile_photo")}
                  help="Mandatory: a clear, recent photograph of yourself (not a logo, poster or scenery). JPG/JPEG/PNG, max 2 MB."
                  file={files.profile_photo ?? null} onChange={(f) => setFile("profile_photo", f)} error={err("profile_photo")} />
              </Col>
              <Col size="col-lg-6">
                <TextInput name="institutional_affiliation" label="Institution / Cultural Group Affiliation" icon="bi-bank" value={text("institutional_affiliation")}
                  onChange={set("institutional_affiliation")} maxLength={255} error={err("institutional_affiliation")} placeholder="e.g. Independent Artist" />
              </Col>
            </Section>
            {linksSection}
            {socialSection}
            {awardsSection}
          </>
        )}

        {type === "group" && (
          <>
            <Section icon="bi-people" title="Group Information">
              <Col>
                <TextInput name="group_name" label="Group Name" icon="bi-people" required value={text("group_name")} onChange={set("group_name")} maxLength={150} error={err("group_name")} />
              </Col>
              <Col>
                <SelectInput name="group_type_id" label="Group Type" icon="bi-diagram-3" required value={text("group_type_id")} onChange={set("group_type_id")}
                  options={toOptions(o.group_types)} placeholder="Select group type" error={err("group_type_id")} />
              </Col>
              {groupTypeName === "Other" && (
                <Col>
                  <TextInput name="other_group_type" label="Describe Group Type" icon="bi-pencil" required value={text("other_group_type")} onChange={set("other_group_type")} maxLength={150} error={err("other_group_type")} />
                </Col>
              )}
              <Col size="col-lg-2 col-md-6">
                <TextInput name="establishment_year" label="Year of Establishment" icon="bi-calendar" inputMode="numeric" placeholder="YYYY" value={text("establishment_year")}
                  onChange={(val) => set("establishment_year")(val.replace(/\D/g, "").slice(0, 4))} error={err("establishment_year")} />
              </Col>
              <Col size="col-lg-2 col-md-6">
                <TextInput name="total_members" label="Total Members" icon="bi-person-plus" required inputMode="numeric" value={text("total_members")}
                  onChange={(val) => set("total_members")(val.replace(/\D/g, "").slice(0, 5))} error={err("total_members")} />
              </Col>
              <Col>
                <TextInput name="registration_number" label="Group Registration Number" icon="bi-hash" required={regRequired} value={text("registration_number")}
                  onChange={set("registration_number")} maxLength={100} error={err("registration_number")}
                  help={regRequired ? "Required for a registered group." : "Only if the group is formally registered."} />
              </Col>
              <Col>
                <SelectInput searchable name="primary_art_form_id" label="Primary Art Form" icon="bi-palette" required value={text("primary_art_form_id")}
                  onChange={(val) => setV((cur) => ({ ...cur, primary_art_form_id: val, other_art_form_ids: asList(cur.other_art_form_ids).filter((x) => x !== val) }))}
                  options={artFormOptions} placeholder="Select art form" error={err("primary_art_form_id")} />
              </Col>
              <div className="col-12">
                <CheckChips name="other_art_form_ids" label="Other Art Forms" options={artFormOptions.filter((a) => String(a.value) !== text("primary_art_form_id"))}
                  value={list("other_art_form_ids")} onChange={set("other_art_form_ids")} error={err("other_art_form_ids")} />
              </div>
              <div className="col-12">
                <CheckChips name="language_ids" label="Languages Used in Performances" options={languageOptions} value={list("language_ids")} onChange={set("language_ids")} error={err("language_ids")} />
              </div>
              <div className="col-12">
                <TextArea name="group_description" label="Group Description" required rows={5} value={text("group_description")} onChange={set("group_description")}
                  error={err("group_description")} help="The group's style, cultural practice and performance focus." />
                <Counter value={text("group_description")} max={500} unit="words" />
              </div>
            </Section>

            <Section icon="bi-person-badge" title="Representative Details" hint="The person authorised to manage this group account.">
              <Col>
                <TextInput name="full_name" label="Full Name" icon="bi-person" required value={text("full_name")} onChange={set("full_name")} maxLength={150} error={err("full_name")} />
              </Col>
              <Col>
                <datalist id="rep-roles">{(o.representative_roles ?? []).map((r) => <option key={r} value={r} />)}</datalist>
                <TextInput name="designation" label="Designation / Role in Group" icon="bi-briefcase" required list="rep-roles" value={text("designation")} onChange={set("designation")}
                  maxLength={100} error={err("designation")} help="e.g. Founder, Group Leader, Manager." />
              </Col>
              <div className="w-100" />
              {contactFields}
              <div className="col-12">
                <TextArea name="address" label="Address" required rows={2} maxLength={500} value={text("address")} onChange={set("address")} error={err("address")} />
              </div>
              {locationFields}
              {idProofFields}
            </Section>

            <Section icon="bi-images" title="Portfolio">
              <Col size="col-lg-6">
                <PhotoField name="profile_photo" label="Group Photograph" required current={fileUrl("profile_photo")}
                  help="Mandatory: a clear photograph of the group members (not a logo or poster). JPG/JPEG/PNG, max 2 MB."
                  file={files.profile_photo ?? null} onChange={(f) => setFile("profile_photo", f)} error={err("profile_photo")} />
              </Col>
              {documentsField}
            </Section>
            {linksSection}
            {socialSection}
            {awardsSection}
          </>
        )}

        {type === "organisation" && (
          <>
            <Section icon="bi-building" title="Organisation Identity">
              <Col size="col-lg-6">
                <TextInput name="institution_name" label="Organisation / Institution Name" icon="bi-building" required value={text("institution_name")}
                  onChange={set("institution_name")} maxLength={200} error={err("institution_name")} />
              </Col>
              <Col size="col-lg-3 col-md-6">
                <SelectInput name="category" label="Organisation Category" icon="bi-diagram-3" required value={category}
                  onChange={(val) => setV((cur) => ({ ...cur, category: val, sub_category: "" }))} options={strings(Object.keys(o.categories ?? {}))} placeholder="Select category" error={err("category")} />
              </Col>
              <Col size="col-lg-3 col-md-6">
                <SelectInput name="sub_category" label="Organisation Sub-category" icon="bi-diagram-2" value={text("sub_category")} onChange={set("sub_category")}
                  options={strings(o.categories?.[category])} placeholder={category ? "Select sub-category" : "Select category first"}
                  disabled={!(o.categories?.[category] ?? []).length} error={err("sub_category")} />
              </Col>
              <Col size="col-lg-2 col-md-6">
                <TextInput name="establishment_year" label="Year of Establishment" icon="bi-calendar" inputMode="numeric" placeholder="YYYY" value={text("establishment_year")}
                  onChange={(val) => set("establishment_year")(val.replace(/\D/g, "").slice(0, 4))} error={err("establishment_year")} />
              </Col>
              <Col>
                <TextInput name="registration_number" label="Registration / Establishment Ref. No." icon="bi-hash" required={regRequired} value={text("registration_number")}
                  onChange={set("registration_number")} maxLength={100} error={err("registration_number")} help={regRequired ? "Required for this category." : "Only if your organisation has one."} />
              </Col>
              <Col size="col-lg-6">
                <TextInput name="website" label="Official Website" icon="bi-globe" type="url" placeholder="https://" value={text("website")} onChange={set("website")} maxLength={255} error={err("website")} />
              </Col>
              <div className="col-12">
                <TextArea name="institution_description" label="About the Organisation" required rows={5} value={text("institution_description")}
                  onChange={set("institution_description")} error={err("institution_description")} help="Briefly describe the institution and its activities." />
                <Counter value={text("institution_description")} max={500} unit="words" />
              </div>
            </Section>

            <Section icon="bi-person-badge" title="Authorised Representative">
              <Col>
                <TextInput name="full_name" label="Authorised Contact Person Name" icon="bi-person" required value={text("full_name")} onChange={set("full_name")} maxLength={150} error={err("full_name")} />
              </Col>
              <Col>
                <datalist id="org-designations">{(o.designations ?? []).map((r) => <option key={r} value={r} />)}</datalist>
                <TextInput name="designation" label="Designation / Official Role" icon="bi-briefcase" required list="org-designations" value={text("designation")}
                  onChange={set("designation")} maxLength={100} error={err("designation")} help="e.g. Principal, Cultural Coordinator, Nodal Officer." />
              </Col>
              <div className="w-100" />
              {contactFields}
              <div className="w-100" />
              {idProofFields}
            </Section>

            <Section icon="bi-geo-alt" title="Organisation Location">
              <div className="col-12">
                <TextArea name="address" label="Office Address" required rows={2} maxLength={500} value={text("address")} onChange={set("address")} error={err("address")} />
              </div>
              {locationFields}
            </Section>

            <Section icon="bi-mic" title="Performance Hosting Profile">
              <div className="col-12">
                <span className="form-label fw-bold mb-2 d-block">Do You Host / Organise Cultural Programmes? <sup className="text-danger">*</sup></span>
                <div className="ap-radios" role="radiogroup" aria-label="Do you host or organise cultural programmes?">
                  {(o.hosts_programmes ?? []).map((h) => (
                    <label key={String(h.value)} className={`ap-chip${text("hosts_programmes") === h.value ? " on" : ""}`}>
                      <input type="radio" name="hosts_programmes" value={String(h.value)} checked={text("hosts_programmes") === h.value} onChange={() => set("hosts_programmes")(String(h.value))} />
                      {h.label}
                    </label>
                  ))}
                </div>
                {err("hosts_programmes") && <small className="text-danger d-block">{err("hosts_programmes")}</small>}
              </div>
              {text("hosts_programmes") && text("hosts_programmes") !== "no" && (
                <div className="col-12">
                  <CheckChips name="programme_types" label="Types of Programmes Hosted" required options={strings(o.programme_types)} value={list("programme_types")}
                    onChange={set("programme_types")} error={err("programme_types")} />
                </div>
              )}
              <div className="col-12">
                <CheckChips name="art_form_ids" label="Preferred Art Forms" options={artFormOptions} value={list("art_form_ids")} onChange={set("art_form_ids")} error={err("art_form_ids")} />
              </div>
              <div className="col-12">
                <CheckChips name="language_ids" label="Languages Preferred" options={languageOptions} value={list("language_ids")} onChange={set("language_ids")} error={err("language_ids")} />
              </div>
              <Col>
                <SelectInput name="audience_size" label="Typical Audience Size" icon="bi-people" value={text("audience_size")} onChange={set("audience_size")}
                  options={strings(o.audience_sizes)} placeholder="Select" error={err("audience_size")} />
              </Col>
            </Section>

            <Section icon="bi-house-door" title="Venue Details" hint="Optional. Detailed technical needs can be shared per event.">
              <Col>
                <SelectInput name="venue_availability" label="Venue Availability" icon="bi-door-open" value={text("venue_availability")} onChange={set("venue_availability")}
                  options={strings(o.venue_availability)} placeholder="Select" error={err("venue_availability")} />
              </Col>
              <Col size="col-lg-8">
                <TextInput name="venue_locations" label="Venue City / State" icon="bi-pin-map" value={text("venue_locations")} onChange={set("venue_locations")} maxLength={500}
                  error={err("venue_locations")} help="List each venue location if you operate at more than one site." />
              </Col>
              <div className="col-12">
                <CheckChips name="venue_types" label="Venue Type" options={strings(o.venue_types)} value={list("venue_types")} onChange={set("venue_types")} error={err("venue_types")} />
              </div>
              <div className="col-12">
                <CheckChips name="venue_facilities" label="Venue Facilities Available" options={strings(o.venue_facilities)} value={list("venue_facilities")}
                  onChange={set("venue_facilities")} error={err("venue_facilities")} />
              </div>
            </Section>

            <Section icon="bi-folder2-open" title="Institutional Portfolio">
              <Col size="col-lg-6">
                <PhotoField name="institution_logo" label="Organisation Logo" maxSizeMb={5} help="JPG/JPEG/PNG, max 5 MB." current={fileUrl("institution_logo")}
                  file={files.institution_logo ?? null} onChange={(f) => setFile("institution_logo", f)} error={err("institution_logo")} />
              </Col>
              <Col size="col-lg-6">
                <FileInput name="brochure" label="Brochure / Organisation Profile" maxSizeMb={5} accept=".pdf" help="PDF, max 5 MB." currentUrl={fileUrl("brochure")}
                  currentLabel="View current brochure" error={err("brochure")} onChange={(f) => setFile("brochure", f[0] ?? null)} />
              </Col>
              <div className="col-12">
                <TextArea name="major_events" label="Major Events / Programmes Organised" rows={4} value={text("major_events")} onChange={set("major_events")} error={err("major_events")} />
                <Counter value={text("major_events")} max={500} unit="words" />
              </div>
              <div className="col-12">
                <TextArea name="collaborations" label="Past Artist / Cultural Collaborations" rows={3} maxLength={2000} value={text("collaborations")}
                  onChange={set("collaborations")} error={err("collaborations")} />
              </div>
              {documentsField}
            </Section>
            {linksSection}
            {socialSection}
            {awardsSection}
          </>
        )}

        <Section icon="bi-shield-check" title="Declaration & Consent">
          <div className="col-12">
            {type === "organisation" && (
              <Check name="authorisation" required checked={!!v.authorisation} onChange={set("authorisation")} error={err("authorisation")}>
                I confirm that I am authorised to manage this organisation account.
              </Check>
            )}
            <Check name="declaration" required checked={!!v.declaration} onChange={set("declaration")} error={err("declaration")}>
              {type === "group"
                ? "I confirm that the group information submitted is accurate and that I am authorised to submit it."
                : "I confirm that the information submitted is accurate."}
            </Check>
            {/* DPDP: Privacy Policy consent is separate from the accuracy declaration (every type). */}
            <Check name="privacy" required checked={!!v.privacy} onChange={set("privacy")} error={err("privacy")}>
              I consent to the processing of {type === "individual" ? "my" : "this"} personal data for registration, verification and engagement as described in the{" "}
              <a href="/content/privacy-policy" target="_blank" rel="noopener noreferrer">Privacy Policy</a>.
            </Check>
            <Check name="public_profile" checked={!!v.public_profile} onChange={set("public_profile")}>
              {type === "individual" ? "Show my verified profile details in the public artist directory." : type === "group"
                ? "Show the verified group details, photo and portfolio in the public directory."
                : "Show the verified organisation details and logo in the public directory."}{" "}
              <span className="text-muted">(optional)</span>
            </Check>
          </div>
        </Section>

        </fieldset>

        {locked ? (
          <div className="ap-actions">
            <Link href={`${CONSOLE_BASE}/application`} className="cms-btn rounded-2">
              <i className="bi bi-clipboard-check me-2" aria-hidden="true" />My Application
            </Link>
          </div>
        ) : (
          <div className="ap-actions">
            <button type="button" className="border-btn rounded-2" disabled={busy} onClick={onReset}>
              Reset
            </button>
            {requestMode ? (
              <>
                <button type="submit" name="action" value="draft" className="border-btn rounded-2" disabled={busy}>
                  <i className="bi bi-save me-2" aria-hidden="true" />Save as Draft
                </button>
                <button type="submit" name="action" value="submit" className="cms-btn rounded-2" disabled={busy}>
                  {busy ? <span className="spinner-border spinner-border-sm me-2" aria-hidden="true" /> : <i className="bi bi-send me-2" aria-hidden="true" />}
                  Submit for Verification
                </button>
              </>
            ) : (
              <button type="submit" name="action" value="save" className="cms-btn rounded-2" disabled={busy}>
                {busy && <span className="spinner-border spinner-border-sm me-2" aria-hidden="true" />}
                Save Profile
              </button>
            )}
          </div>
        )}
      </form>
      </FormCard>
    </div>
  );
}
