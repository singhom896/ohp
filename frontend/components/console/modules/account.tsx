"use client";

// Signed-in user's own pages (Topbar dropdown): Update Profile
// (backend/views/backend/users/profile.blade.php) and Change Password
// (users/changePassword.blade.php). Available to every role.
import { useState } from "react";
import { useRouter } from "next/navigation";
import { http } from "@/lib/api/http";
import { liveCheck, validateBeforeSubmit } from "@/lib/form-check";
import { ApiError } from "@/lib/api/client";
import { useAuth } from "@/context/AuthContext";
import { CONSOLE_BASE } from "@/lib/console-base";
import { useApiData } from "../crud/useApi";
import { GENDER_OPTIONS } from "../crud/common";
import { Loader } from "../ui/PageHeader";
import FormCard, { FormFooter, FormSection } from "../ui/FormCard";
import { success } from "../ui/alerts";
import { ErrorList, SelectInput, TextArea, TextInput, toOptions } from "../ui/fields";

type ZccProfile = {
  linked: boolean;
  code?: string;
  name?: string;
  headquarters?: string;
  contact_person?: string | null;
  contact_designation?: string | null;
  contact_mobile?: string | null;
  contact_mobile_alt?: string | null;
  contact_email?: string | null;
  states?: { name: string; short: string | null }[];
};

type ProfileData = {
  user: Record<string, string | number | boolean | null>;
  countries: { id: number; name: string }[];
  regions: { id: number; name: string }[];
  /** Zonal Cultural Centre officials only (role 8). */
  zcc?: ZccProfile | null;
};

/** ZCC officials: their centre and every member State / UT (no State / UT to choose). */
function ZccCard({ zcc }: { zcc: ZccProfile }) {
  if (!zcc.linked) {
    return (
      <div className="alert alert-warning">
        <i className="bi bi-exclamation-triangle me-2" aria-hidden="true" />
        Your account is not linked to a Zonal Cultural Centre. Please contact the administrator.
      </div>
    );
  }
  const states = zcc.states ?? [];
  const phones = [zcc.contact_mobile, zcc.contact_mobile_alt].filter(Boolean).join(" / ");
  return (
    <div className="form-box mb-3">
      <div className="d-flex flex-wrap justify-content-between align-items-start gap-3">
        <div>
          <div className="text-muted small text-uppercase fw-semibold">Zonal Cultural Centre</div>
          <h2 className="h5 fw-bold mb-1">
            <i className="bi bi-bank me-2" aria-hidden="true" />
            {zcc.name} ({zcc.code})
          </h2>
          <div className="small">
            <i className="bi bi-geo-alt me-1" aria-hidden="true" />Headquarters: <b>{zcc.headquarters}</b>
          </div>
        </div>
        <div className="small text-lg-end">
          {zcc.contact_person && (
            <div><i className="bi bi-person-badge me-1" aria-hidden="true" />{zcc.contact_person}{zcc.contact_designation ? `, ${zcc.contact_designation}` : ""}</div>
          )}
          {phones && <div><i className="bi bi-telephone me-1" aria-hidden="true" />{phones}</div>}
          {zcc.contact_email && <div><i className="bi bi-envelope me-1" aria-hidden="true" />{zcc.contact_email}</div>}
        </div>
      </div>
      <hr className="my-3" />
      <div className="fw-semibold mb-2">
        Member States / UTs <span className="badge bg-secondary ms-1">{states.length}</span>
      </div>
      <div className="d-flex flex-wrap gap-2">
        {states.map((s) => (
          <span key={s.name} className="badge rounded-pill bg-light text-dark border px-3 py-2 fw-normal">
            <i className="bi bi-geo-alt-fill me-1 text-danger" aria-hidden="true" />
            {s.name}
          </span>
        ))}
      </div>
      <div className="small text-muted mt-2">You review and manage the artists registered in these States / UTs.</div>
    </div>
  );
}

function useSubmit() {
  const [busy, setBusy] = useState(false);
  const [errors, setErrors] = useState<Record<string, string[]>>({});
  const [message, setMessage] = useState<string | null>(null);

  async function run(fn: () => Promise<{ message: string }>) {
    setBusy(true);
    setErrors({});
    setMessage(null);
    try {
      const res = await fn();
      await success(res.message);
      return true;
    } catch (e) {
      if (e instanceof ApiError) {
        setErrors(e.errors);
        setMessage(e.message);
      } else setMessage("Something went wrong. Please try again.");
      return false;
    } finally {
      setBusy(false);
    }
  }
  return { busy, errors, message, run, setErrors };
}

const PROFILE_FIELDS = ["firstname", "lastname", "gender", "email", "mobile", "designation", "region_id", "city", "pincode", "address"] as const;

export function ProfilePage() {
  const { data, loading, reload } = useApiData<ProfileData>("/console/profile");
  const router = useRouter();
  const { verify } = useAuth();
  const [values, setValues] = useState<Record<string, string> | null>(null);
  const s = useSubmit();

  if (loading && !data) return <Loader />;
  if (!data) return null;

  const loaded = Object.fromEntries(PROFILE_FIELDS.map((k) => [k, data.user[k] == null ? "" : String(data.user[k])]));
  const v = values ?? loaded;
  const set = (k: string) => (val: string) => setValues({ ...v, [k]: val });
  const err = (k: string) => s.errors[k]?.[0];
  const emailVerified = Boolean(data.user.email_verified);

  const dirty = values !== null && PROFILE_FIELDS.some((k) => v[k] !== loaded[k]);

  return (
    <div className="container-fluid">
      {/* The page title is the card's header (no separate PageHeader). */}
      <ErrorList errors={s.errors} message={s.message} />
      {data.zcc && <ZccCard zcc={data.zcc} />}

      <FormCard title="Update Profile" icon="bi-person-lines-fill">
        <form
          className="form-box pf-form"
          noValidate
          {...liveCheck(s.setErrors)}
          onSubmit={async (e) => {
            e.preventDefault();
            if (!validateBeforeSubmit(e.currentTarget, s.setErrors)) return;
            const ok = await s.run(() => http.put("/console/profile", { ...v, region_id: v.region_id || null }));
            if (!ok) return;
            verify(); // refresh the name shown in the top bar
            await reload(); // the form shows the saved values when it is opened again
            setValues(null);
            router.push(`${CONSOLE_BASE}/dashboard`);
          }}
        >
          <FormSection
            title="Account"
            icon="bi-person-badge"
            extra={<span className="pf-locked"><i className="bi bi-lock-fill" aria-hidden="true" />Cannot be changed</span>}
          >
            {/* Every read-only field is here, at the top; the sections below are editable. */}
            <div className="row">
              <div className="col-md-6 mb-3">
                <TextInput name="regno" label="Registration No." icon="bi-hash" value={String(data.user.regno ?? "—")} onChange={() => undefined} disabled className="bg-input-disabled" />
              </div>
              <div className="col-md-6 mb-3">
                <TextInput name="role" label="Role" icon="bi-person-gear" value={String(data.user.role ?? "—")} onChange={() => undefined} disabled className="bg-input-disabled" />
              </div>
              <div className="col-md-6 mb-3">
                {/* Email and mobile are the login IDs: always read-only (the API ignores a change too). */}
                <TextInput name="email" label="Email" type="email" icon={emailVerified ? "bi-envelope-check" : "bi-envelope"} value={v.email} onChange={() => undefined} disabled className="bg-input-disabled" />
              </div>
              <div className="col-md-6 mb-3">
                <TextInput name="mobile" label="Mobile Number" icon="bi-telephone" value={v.mobile} onChange={() => undefined} disabled className="bg-input-disabled" />
              </div>
              {data.zcc && (
                // ZCC: the zone is the centre's member States / UTs (shown above), nothing to choose.
                <div className="col-md-6 mb-3">
                  <TextInput name="zcc" label="Zonal Cultural Centre" icon="bi-bank" value={data.zcc.linked ? `${data.zcc.code} – ${data.zcc.headquarters}` : "Not linked"} onChange={() => undefined} disabled className="bg-input-disabled" />
                </div>
              )}
            </div>
          </FormSection>

          <FormSection title="Personal Details" icon="bi-person-vcard">
            <div className="row">
              <div className="col-md-6 mb-3">
                <TextInput name="firstname" label="First Name" icon="bi-person" required value={v.firstname} onChange={set("firstname")} maxLength={100} pattern="[A-Za-z ]+" title="First Name must contain letters and spaces only." error={err("firstname")} />
              </div>
              <div className="col-md-6 mb-3">
                <TextInput name="lastname" label="Last Name" icon="bi-person" required value={v.lastname} onChange={set("lastname")} maxLength={100} pattern="[A-Za-z ]+" title="Last Name must contain letters and spaces only." error={err("lastname")} />
              </div>
              <div className="col-md-6 mb-3">
                <SelectInput name="gender" label="Gender" icon="bi-gender-ambiguous" required value={v.gender} onChange={set("gender")} options={GENDER_OPTIONS} placeholder="Select Gender" error={err("gender")} />
              </div>
              <div className="col-md-6 mb-3">
                <TextInput name="designation" label="Designation" icon="bi-briefcase" value={v.designation} onChange={set("designation")} maxLength={255} error={err("designation")} />
              </div>
            </div>
          </FormSection>

          <FormSection title="Location & Address" icon="bi-geo-alt">
            <div className="row">
              {!data.zcc && (
                <div className="col-md-6 mb-3">
                  <SelectInput name="region_id" label="State / UT" icon="bi-geo-alt" value={v.region_id} onChange={set("region_id")} options={toOptions(data.regions)} placeholder="Select State / UT" error={err("region_id")} />
                </div>
              )}
              <div className="col-md-6 mb-3">
                <TextInput name="city" label="City / Town" icon="bi-buildings" required value={v.city} onChange={set("city")} maxLength={255} error={err("city")} />
              </div>
              <div className="col-md-6 mb-3">
                <TextInput name="pincode" label="Pincode" icon="bi-mailbox" value={v.pincode} onChange={set("pincode")} maxLength={55} error={err("pincode")} />
              </div>
              <div className="col-12 mb-3">
                <TextArea name="address" label="Address" value={v.address} onChange={set("address")} rows={3} maxLength={255} error={err("address")} />
              </div>
            </div>
          </FormSection>

          <FormFooter note={dirty ? <><i className="bi bi-pencil me-1" aria-hidden="true" />You have unsaved changes.</> : undefined}>
            <button type="button" className="border-btn rounded-2" onClick={() => setValues(null)} disabled={s.busy || !dirty}>
              Reset
            </button>
            <button type="submit" className="cms-btn rounded-2" disabled={s.busy}>
              {s.busy && <span className="spinner-border spinner-border-sm me-2" aria-hidden="true" />}
              Update Profile
            </button>
          </FormFooter>
        </form>
      </FormCard>
    </div>
  );
}

export function ChangePasswordPage() {
  const [v, setV] = useState({ current_password: "", password: "", password_confirmation: "" });
  const [show, setShow] = useState(false);
  const s = useSubmit();
  const err = (k: string) => s.errors[k]?.[0];
  const type = show ? "text" : "password";

  return (
    <div className="container-fluid">
      <ErrorList errors={s.errors} message={s.message} />

      <FormCard title="Change Password" icon="bi-shield-lock">
      <form
        className="form-box pf-form"
        noValidate
        {...liveCheck(s.setErrors)}
        onSubmit={async (e) => {
          e.preventDefault();
          const mismatch: Record<string, string[]> = v.password_confirmation && v.password !== v.password_confirmation ? { password_confirmation: ["Passwords do not match."] } : {};
          if (!validateBeforeSubmit(e.currentTarget, s.setErrors, { extra: mismatch })) return;
          const ok = await s.run(() => http.put("/console/password", v));
          if (ok) setV({ current_password: "", password: "", password_confirmation: "" });
        }}
      >
        <FormSection title="Current Password" icon="bi-lock">
          <div className="row">
            <div className="col-md-6 mb-3">
              <TextInput name="current_password" label="Current Password" type={type} icon="bi-lock" required autoComplete="current-password" value={v.current_password} onChange={(x) => setV({ ...v, current_password: x })} error={err("current_password")} />
            </div>
          </div>
        </FormSection>

        <FormSection title="New Password" icon="bi-key">
          <div className="row">
            <div className="col-md-6 mb-3">
              <TextInput name="password" label="New Password" type={type} icon="bi-key" required autoComplete="new-password" minLength={12} maxLength={72} value={v.password} onChange={(x) => setV({ ...v, password: x })} error={err("password")} help="12 to 72 characters, different from your current password." />
            </div>
            <div className="col-md-6 mb-3">
              <TextInput
                name="password_confirmation"
                label="Confirm New Password"
                type={type}
                icon="bi-key-fill"
                required
                autoComplete="new-password"
                value={v.password_confirmation}
                onChange={(x) => setV({ ...v, password_confirmation: x })}
                error={err("password_confirmation") ?? (v.password_confirmation && v.password !== v.password_confirmation ? "Passwords do not match." : undefined)}
              />
            </div>
            <div className="col-12 mb-3">
              <div className="form-check">
                <input className="form-check-input" type="checkbox" id="show_password" checked={show} onChange={(e) => setShow(e.target.checked)} />
                <label className="form-check-label" htmlFor="show_password">Show passwords</label>
              </div>
            </div>
          </div>
        </FormSection>

        <FormFooter>
          <button type="submit" className="cms-btn rounded-2" disabled={s.busy || !v.password || v.password !== v.password_confirmation}>
            {s.busy && <span className="spinner-border spinner-border-sm me-2" aria-hidden="true" />}
            Update Password
          </button>
        </FormFooter>
      </form>
      </FormCard>
    </div>
  );
}
