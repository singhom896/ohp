"use client";

// Basic self-registration, two separate paths (see RegisterChooser):
//   path "artist":  Individual Artist / Artist Group / Organisation / Institute
//                   (fields per "Opportunity Hub_Forms.xlsx")
//   path "partner": Engagement Partner (hotels, wedding / event / festival
//                   organisers, corporates, cultural institutions, government departments)
// Laravel re-checks every rule in Api\V1\AuthController::register. No payment.
// Email OTP and Mobile OTP are each shown only when switched on (backend .env
// OTP_EMAIL_ENABLED / OTP_MOBILE_ENABLED, read via GET /api/registration/options);
// when off, the plain field is shown and the form goes ahead without the OTP.
import { useCallback, useEffect, useState, type FormEvent } from "react";
import PolicyModal, { type PolicySlug } from "@/components/auth/PolicyModal";
import { useRouter } from "next/navigation";
import { api, ApiError } from "@/lib/api/client";
import CaptchaField, { useCaptcha } from "@/components/auth/Captcha";
import OtpField from "@/components/auth/OtpField";
import { SOCIAL_MAX, socialErrors, socialPayload, type SocialLink } from "@/lib/social";
import SocialLinksEditor from "@/components/common/SocialLinksEditor";
import { SITE_NAME } from "@/lib/site";

type AccountType = "artist" | "group" | "organisation" | "partner";
export type RegisterPath = "artist" | "partner";

type Values = {
  group_name: string;
  organisation_name: string;
  organisation_type: string;
  partner_type: string;
  address: string;
  // Engagement Partner organisation profile (captured at sign-up, edited later in Update Profile).
  description: string;
  official_email: string;
  contact_number: string;
  website: string;
  // Social media, added one by one (platform + handle / link).
  social_links: SocialLink[];
  first_name: string;
  last_name: string;
  designation: string;
  mobile: string;
  email: string;
  password: string;
  password_confirmation: string;
  // Location (same fields as My Profile / Organisation Profile): maps the account to its ZCC.
  state_id: string;
  district_id: string;
  city: string;
  pincode: string;
  // DPDP Declaration & Consent: separate (unbundled) checkboxes.
  declaration: boolean;    // accuracy declaration (required)
  terms: boolean;          // Terms & Conditions + Disclaimer (required)
  privacy: boolean;        // Privacy Policy processing consent (required)
  public_profile: boolean; // artists: show the verified profile in the public directory (optional)
  captcha: string;
};
// `social_links.{i}`: one social media row (ids match SocialLinksEditor).
type Field = keyof Values | "email_otp" | "mobile_otp" | "logo" | `social_links.${number}`;
/** Optional partner uploads. */
// The supporting document is added after login (Update Profile), not here.
type Files = { logo: File | null };
const NO_FILES: Files = { logo: null };

/** Which OTPs are on, and the verified tokens. */
type Otp = { emailOn: boolean; mobileOn: boolean; emailToken: string; mobileToken: string };
type Errors = Partial<Record<Field, string>>;

type IdName = { id: number; name: string };
type Options = {
  organisation_types: string[];
  partner_types: string[];
  states: IdName[];
  districts: (IdName & { state_id: number })[];
  email_otp_enabled: boolean;
  mobile_otp_enabled: boolean;
};

const EMPTY: Values = {
  group_name: "", organisation_name: "", organisation_type: "", partner_type: "", address: "",
  description: "", official_email: "", contact_number: "", website: "", social_links: [], first_name: "", last_name: "", designation: "",
  mobile: "", email: "", password: "", password_confirmation: "", state_id: "", district_id: "", city: "", pincode: "", declaration: false, terms: false, privacy: false, public_profile: false, captcha: "",
};

const PLACE = /^[\p{L}\p{M}\p{N}\s.,'()/-]+$/u;

/** Artist / Group path: three sub-categories. */
const accountTypes: { id: AccountType; icon: string; title: string; desc: string }[] = [
  { id: "artist", icon: "🎭", title: "Individual Artist", desc: "Create an individual artist account" },
  { id: "group", icon: "👥", title: "Artist Group (Leader Details)", desc: "Create a group account and complete group details after login" },
  { id: "organisation", icon: "🏛️", title: "Organisation / Institute / Business Entity", desc: "Arts organisation, academy or institute: complete details after login" },
];

/** Labels change with the account type, as in the spec sheets. */
const LABELS: Record<AccountType, { first: string; last: string; password: string }> = {
  artist: { first: "First Name", last: "Last Name", password: "Password" },
  group: { first: "Leader First Name", last: "Leader Last Name", password: "Create Password" },
  organisation: { first: "Authorised Contact Person First Name", last: "Authorised Contact Person Last Name", password: "Create Password" },
  partner: { first: "Contact Person First Name", last: "Contact Person Last Name", password: "Create Password" },
};

/** Laravel field -> form field (for server-side errors). */
const SERVER_FIELDS: Record<string, Field> = {
  email_otp_token: "email_otp",
  email_otp: "email_otp",
  mobile_otp_token: "mobile_otp",
  mobile_otp: "mobile_otp",
  captcha_key: "captcha",
  account_type: "first_name",
  privacy: "privacy",
  declaration: "declaration",
  public_profile: "public_profile",
};

const PERSON = /^[\p{L}\p{M}\s.'-]+$/u;
const ORG = /^[\p{L}\p{M}\p{N}\s&.,'()/-]+$/u;
const squash = (s: string) => s.trim().replace(/\s+/g, " ");

function validate(type: AccountType, v: Values, otp: Otp, files: Files = NO_FILES): Errors {
  const e: Errors = {};
  const L = LABELS[type];
  const person = (field: "first_name" | "last_name", label: string) => {
    const s = squash(v[field]);
    if (!s) e[field] = `Please enter the ${label.toLowerCase()}.`;
    else if (s.length > 100) e[field] = `${label} may not be greater than 100 characters.`;
    else if (!PERSON.test(s)) e[field] = `${label} can only contain letters, spaces, dots, hyphens and apostrophes.`;
  };

  if (type === "group") {
    const s = squash(v.group_name);
    if (!s) e.group_name = "Please enter the group name.";
    else if (s.length > 150) e.group_name = "Group name may not be greater than 150 characters.";
    else if (!ORG.test(s)) e.group_name = "Group name contains characters that are not allowed.";
  }
  if (type === "organisation" || type === "partner") {
    const s = squash(v.organisation_name);
    if (!s) e.organisation_name = type === "partner" ? "Please enter the organisation / business name." : "Please enter the organisation / institute name.";
    else if (s.length > 200) e.organisation_name = "Organisation name may not be greater than 200 characters.";
    else if (!ORG.test(s)) e.organisation_name = "Organisation name contains characters that are not allowed.";
  }
  if (type === "organisation" && !v.organisation_type) e.organisation_type = "Please select the organisation type.";
  if (type === "partner" && !v.partner_type) e.partner_type = "Please select the engagement partner type.";
  person("first_name", L.first);
  person("last_name", L.last);
  if (type === "organisation" || type === "partner") {
    const s = squash(v.designation);
    if (!s && type === "organisation") e.designation = "Please enter the designation.";
    else if (s && (s.length > 100 || !ORG.test(s))) e.designation = "Please enter a valid designation (max 100 characters).";
  }
  if (type === "partner") {
    // Organisation profile: same rules as Update Profile (EngagementPartnerProfile::organisationRules).
    const desc = v.description.trim();
    if (!desc) e.description = "Please enter the organisation description.";
    else if (desc.length > 3000) e.description = "Description may not be greater than 3000 characters.";
    const addr = squash(v.address);
    if (!addr) e.address = "Please enter the registered address.";
    else if (addr.length > 500) e.address = "Address may not be greater than 500 characters.";
    const oe = v.official_email.trim();
    if (oe && (oe.length > 191 || !/^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/.test(oe))) e.official_email = "Please enter a valid official email.";
    const cn = v.contact_number.trim();
    if (cn && !/^[6-9][0-9]{9}$/.test(cn)) e.contact_number = "Enter a valid 10-digit Indian mobile number.";
    const web = v.website.trim();
    if (web && (web.length > 255 || !/^https?:\/\/[^\s.]+\.[^\s]{2,}$/i.test(web))) e.website = "Enter a valid website address starting with http:// or https://.";
    Object.assign(e, socialErrors(v.social_links));
    if (files.logo && (!["image/jpeg", "image/png", "image/webp"].includes(files.logo.type) || files.logo.size > 2 * 1024 * 1024))
      e.logo = "The logo must be a JPG, PNG or WebP image of up to 2 MB.";
  }

  if (!v.mobile.trim()) e.mobile = "Please enter the mobile number.";
  else if (!/^[6-9][0-9]{9}$/.test(v.mobile.trim())) e.mobile = "Please enter a valid 10-digit Indian mobile number.";
  else if (otp.mobileOn && !otp.mobileToken) e.mobile_otp = "Please verify your mobile number with the OTP.";

  const email = v.email.trim();
  if (!email) e.email = "Please enter the email address.";
  else if (email.length > 255 || !/^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/.test(email)) e.email = "Please enter a valid email address.";
  else if (otp.emailOn && !otp.emailToken) e.email_otp = "Please verify your email address with the OTP.";

  if (!v.state_id) e.state_id = "Please select the State / UT.";
  if (!v.district_id) e.district_id = v.state_id ? "Please select the district." : "Please select the State / UT first.";
  const city = squash(v.city);
  if (!city) e.city = type === "artist" ? "Please enter the city / town / village." : "Please enter the city / town.";
  else if (city && (city.length > 100 || !PLACE.test(city))) e.city = "Please enter a valid city / town (max 100 characters).";
  const pin = v.pincode.trim();
  if (!pin) e.pincode = "Please enter the PIN code.";
  else if (pin && !/^[1-9][0-9]{5}$/.test(pin)) e.pincode = "Please enter a valid 6-digit PIN code.";

  if (!v.password) e.password = "Please enter a password.";
  else if (v.password.length < 8 || !/[A-Za-z]/.test(v.password) || !/[0-9]/.test(v.password))
    e.password = "Password must be at least 8 characters and contain both letters and numbers.";
  if (!v.password_confirmation) e.password_confirmation = "Please confirm the password.";
  else if (v.password_confirmation !== v.password) e.password_confirmation = "Password and Confirm Password must match.";

  if (!v.declaration) e.declaration = "Please confirm that the information you have provided is accurate.";
  if (!v.terms) e.terms = "Please accept the Terms & Conditions and the Disclaimer.";
  if (!v.privacy) e.privacy = "Please consent to the processing of your personal data as described in the Privacy Policy.";

  if (!v.captcha.trim()) e.captcha = "Please enter the CAPTCHA code.";
  return e;
}

/** Field order per account type (spec order), for focusing the first error. */
const LOCATION: Field[] = ["state_id", "district_id", "city", "pincode"];
const ORDER: Record<AccountType, Field[]> = {
  artist: ["first_name", "last_name", "mobile", "mobile_otp", "email", "email_otp", ...LOCATION, "password", "password_confirmation", "captcha", "declaration", "terms", "privacy"],
  group: ["group_name", "first_name", "last_name", "mobile", "mobile_otp", "email", "email_otp", ...LOCATION, "password", "password_confirmation", "captcha", "declaration", "terms", "privacy"],
  organisation: ["organisation_name", "organisation_type", "first_name", "last_name", "designation", "email", "email_otp", "mobile", "mobile_otp", ...LOCATION, "password", "password_confirmation", "captcha", "declaration", "terms", "privacy"],
  // Follows the grouped sections: Organisation, Contact Person, Login Details, Address, Social Media, Document.
  partner: ["organisation_name", "partner_type", "description", "website", "logo", "first_name", "last_name", "designation", "contact_number", "official_email",
    "mobile", "mobile_otp", "email", "email_otp", "password", "password_confirmation", "address", ...LOCATION,
    "social_links", ...Array.from({ length: SOCIAL_MAX }, (_, i) => `social_links.${i}` as const), "captcha", "declaration", "terms", "privacy"],
};

/** A titled group of fields (same sections as the partner Update Profile page). */
function RegSection({ icon, title, note, children }: { icon: string; title: string; note?: string; children: React.ReactNode }) {
  return (
    <fieldset className="reg-section">
      <legend className="reg-section-head">
        <i className={`bi ${icon}`} aria-hidden="true" />
        <span>
          <span className="reg-section-title">{title}</span>
          {note && <span className="reg-section-note">{note}</span>}
        </span>
      </legend>
      <div className="form-grid">{children}</div>
    </fieldset>
  );
}

function FieldError({ id, message }: { id: string; message?: string }) {
  if (!message) return null;
  return (
    <div id={`${id}-error`} className="text-danger small mt-1">
      {message}
    </div>
  );
}

export default function RegisterForm({ path = "artist", onChangePath }: { path?: RegisterPath; onChangePath?: () => void }) {
  const router = useRouter();
  const captcha = useCaptcha();
  const [accountType, setAccountType] = useState<AccountType>(path === "partner" ? "partner" : "artist");
  const [options, setOptions] = useState<Options | null>(null);
  const [values, setValues] = useState<Values>(EMPTY);
  const [emailToken, setEmailToken] = useState("");
  const [mobileToken, setMobileToken] = useState("");
  const [submitted, setSubmitted] = useState(false);
  const [submitting, setSubmitting] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [fieldErrors, setFieldErrors] = useState<Errors>({});
  const [showSuccess, setShowSuccess] = useState(false);
  const [files, setFiles] = useState<Files>(NO_FILES);
  const [policy, setPolicy] = useState<PolicySlug | null>(null);
  const closePolicy = useCallback(() => setPolicy(null), []);
  const [fileKey, setFileKey] = useState(0);

  useEffect(() => {
    let live = true;
    api
      .get<Options>("/registration/options")
      .then((r) => live && setOptions(r.data))
      .catch(() => live && setError("Unable to load the registration form. Please refresh the page."));
    return () => {
      live = false;
    };
  }, []);

  const otp: Otp = {
    emailOn: options?.email_otp_enabled ?? true,
    mobileOn: options?.mobile_otp_enabled ?? true,
    emailToken,
    mobileToken,
  };
  const L = LABELS[accountType];

  // After the first submit, re-validate while typing so errors clear live.
  const change = <K extends keyof Values>(field: K, value: Values[K]) => {
    const next = { ...values, [field]: value };
    setValues(next);
    if (submitted) setFieldErrors(validate(accountType, next, otp, files));
  };

  const changeFile = (field: keyof Files, file: File | null) => {
    const next = { ...files, [field]: file };
    setFiles(next);
    if (submitted) setFieldErrors(validate(accountType, values, otp, next));
  };

  const switchType = (t: AccountType) => {
    setAccountType(t);
    setFieldErrors(submitted ? validate(t, values, otp, files) : {});
  };

  // Choosing "Artist Group" first asks "Are you an Artist?": an artist registers
  // (or logs in) as an Individual Artist and creates the group from the
  // dashboard (My Artist Groups), so the group shares their login.
  const [artistAsk, setArtistAsk] = useState<null | "ask" | "artist">(null);
  const chooseType = (t: AccountType) => {
    if (t === "group" && accountType !== "group") setArtistAsk("ask");
    else switchType(t);
  };
  useEffect(() => {
    if (!artistAsk) return;
    const onKey = (e: KeyboardEvent) => { if (e.key === "Escape") setArtistAsk(null); };
    window.addEventListener("keydown", onKey);
    return () => window.removeEventListener("keydown", onKey);
  }, [artistAsk]);

  const setToken = (channel: "email" | "mobile", token: string) => {
    if (channel === "email") setEmailToken(token);
    else setMobileToken(token);
    if (submitted) setFieldErrors(validate(accountType, values, { ...otp, [channel === "email" ? "emailToken" : "mobileToken"]: token }, files));
  };

  const focusFirst = (errs: Errors) => {
    const first = ORDER[accountType].find((f) => errs[f]);
    if (first) document.getElementById(first)?.focus();
  };

  const onSubmit = async (e: FormEvent<HTMLFormElement>) => {
    e.preventDefault();
    setSubmitted(true);
    setError(null);

    const errs = validate(accountType, values, otp, files);
    setFieldErrors(errs);
    if (Object.keys(errs).length) {
      setError("Please correct the highlighted fields.");
      focusFirst(errs);
      return;
    }

    setSubmitting(true);
    try {
      const common = {
        account_type: accountType,
        first_name: squash(values.first_name),
        last_name: squash(values.last_name),
        mobile: values.mobile.trim(),
        email: values.email.trim(),
        email_otp_token: otp.emailOn ? emailToken : undefined,
        mobile_otp_token: otp.mobileOn ? mobileToken : undefined,
        password: values.password,
        password_confirmation: values.password_confirmation,
        state_id: values.state_id,
        district_id: values.district_id,
        city: squash(values.city) || undefined,
        pincode: values.pincode.trim() || undefined,
        // DPDP: each consent is sent (and logged) separately.
        declaration: values.declaration,
        terms: values.terms,
        privacy: values.privacy,
        public_profile: accountType === "partner" ? undefined : values.public_profile,
        captcha: values.captcha.trim(),
        captcha_key: captcha.key,
      };
      const extra =
        accountType === "group"
          ? { group_name: squash(values.group_name) }
          : accountType === "organisation"
            ? { organisation_name: squash(values.organisation_name), organisation_type: values.organisation_type, designation: squash(values.designation) }
            : accountType === "partner"
              ? {
                  organisation_name: squash(values.organisation_name), partner_type: values.partner_type, designation: squash(values.designation) || undefined,
                  description: values.description.trim(), address: squash(values.address),
                  official_email: values.official_email.trim() || undefined, contact_number: values.contact_number.trim() || undefined,
                  website: values.website.trim() || undefined,
                  social_links: values.social_links.length ? socialPayload(values.social_links) : undefined,
                }
              : {};
      const payload: Record<string, string | boolean | undefined | null> = { ...common, ...extra };
      if (accountType === "partner" && files.logo) {
        // Multipart only when a file is attached (the BFF route forwards both forms).
        const fd = new FormData();
        for (const [k, v] of Object.entries(payload)) {
          if (v === undefined || v === null) continue;
          fd.append(k, typeof v === "boolean" ? (v ? "1" : "0") : v);
        }
        if (files.logo) fd.append("logo", files.logo);
        await api.post("/auth/register", fd);
      } else {
        await api.post("/auth/register", payload);
      }
      setFiles(NO_FILES);
      setFileKey((k) => k + 1);
      setValues(EMPTY);
      setEmailToken("");
      setMobileToken("");
      setSubmitted(false);
      setFieldErrors({});
      setShowSuccess(true);
    } catch (err) {
      if (err instanceof ApiError) {
        const byField: Errors = {};
        for (const [field, messages] of Object.entries(err.errors)) {
          const key = field.split(".")[0];
          // Social rows keep their index: social_links.{i}.value -> social_links.{i}
          const f = (key === "social_links" && /^social_links\.\d+/.test(field)
            ? field.split(".").slice(0, 2).join(".")
            : SERVER_FIELDS[key] ?? key) as Field;
          if (!byField[f]) byField[f] = messages[0];
        }
        // A spent / expired OTP token must be verified again.
        if (byField.email_otp) setEmailToken("");
        if (byField.mobile_otp) setMobileToken("");
        setFieldErrors(byField);
        setError(Object.keys(byField).length ? "Please correct the highlighted fields." : err.message);
        focusFirst(byField);
      } else {
        setError("Something went wrong. Please try again.");
      }
      setValues((v) => ({ ...v, captcha: "" }));
    } finally {
      // A captcha key works once: load a new image after every attempt.
      captcha.refresh();
      setSubmitting(false);
    }
  };

  const err = fieldErrors;
  const inputProps = (f: Field) => ({
    "aria-invalid": !!err[f],
    "aria-describedby": err[f] ? `${f}-error` : undefined,
  });

  type TextKey = "group_name" | "organisation_name" | "first_name" | "last_name" | "designation" | "address" | "official_email" | "contact_number" | "website";
  const textField = (f: TextKey, label: string, opts: { max: number; placeholder: string; autoComplete?: string; full?: boolean; optional?: boolean; type?: string; numeric?: boolean; hint?: string }) => (
    <div className={`field${opts.full ? " full-row" : ""}`} key={f}>
      <label htmlFor={f}>
        {label} {opts.optional ? <span className="opt">(optional)</span> : <span className="req">*</span>}
      </label>
      <input
        id={f}
        name={f}
        type={opts.type ?? "text"}
        inputMode={opts.numeric ? "numeric" : undefined}
        maxLength={opts.max}
        autoComplete={opts.autoComplete ?? "off"}
        placeholder={opts.placeholder}
        value={values[f]}
        onChange={(e) => change(f, opts.numeric ? e.target.value.replace(/\D/g, "").slice(0, opts.max) : e.target.value)}
        {...inputProps(f)}
      />
      {opts.hint && !err[f] && <div className="small text-muted mt-1">{opts.hint}</div>}
      <FieldError id={f} message={err[f]} />
    </div>
  );

  const fileField = (f: keyof Files, label: string, accept: string, hint: string) => (
    <div className="field" key={`${f}-${fileKey}`}>
      <label htmlFor={f}>
        {label} <span className="opt">(optional)</span>
      </label>
      <input id={f} name={f} type="file" accept={accept} onChange={(e) => changeFile(f, e.target.files?.[0] ?? null)} {...inputProps(f)} />
      {!err[f] && <div className="small text-muted mt-1">{hint}</div>}
      <FieldError id={f} message={err[f]} />
    </div>
  );

  // Mobile / Email: with their OTP step when switched on, else a plain field.
  const mobileField = otp.mobileOn ? (
    <OtpField
      key="mobile"
      channel="mobile"
      value={values.mobile}
      onValueChange={(v) => {
        change("mobile", v);
        if (mobileToken) setToken("mobile", "");
      }}
      token={mobileToken}
      onToken={(t) => setToken("mobile", t)}
      valueError={err.mobile}
      otpError={err.mobile_otp}
    />
  ) : (
    <div className="field" key="mobile">
      <label htmlFor="mobile">
        Mobile Number <span className="req">*</span>
      </label>
      <input
        id="mobile"
        name="mobile"
        type="tel"
        inputMode="numeric"
        maxLength={10}
        autoComplete="tel-national"
        placeholder="10-digit mobile number"
        value={values.mobile}
        // Digits only, like the backend rule.
        onChange={(e) => change("mobile", e.target.value.replace(/\D/g, ""))}
        {...inputProps("mobile")}
      />
      <FieldError id="mobile" message={err.mobile} />
    </div>
  );

  const emailFields = otp.emailOn ? (
    <OtpField
      key="email"
      channel="email"
      value={values.email}
      onValueChange={(v) => {
        change("email", v);
        if (emailToken) setToken("email", "");
      }}
      token={emailToken}
      onToken={(t) => setToken("email", t)}
      valueError={err.email}
      otpError={err.email_otp}
    />
  ) : (
    <div className="field" key="email">
      <label htmlFor="email">
        Email Address <span className="req">*</span>
      </label>
      <input id="email" name="email" type="email" maxLength={255} autoComplete="email" placeholder="name@example.com" value={values.email} onChange={(e) => change("email", e.target.value)} {...inputProps("email")} />
      <FieldError id="email" message={err.email} />
    </div>
  );

  const passwordFields = (
    <>
      <div className="field">
        <label htmlFor="password">
          {L.password} <span className="req">*</span>
        </label>
        <input id="password" name="password" type="password" maxLength={72} autoComplete="new-password" placeholder="Min 8 characters, letters and numbers" value={values.password} onChange={(e) => change("password", e.target.value)} {...inputProps("password")} />
        <FieldError id="password" message={err.password} />
      </div>
      <div className="field">
        <label htmlFor="password_confirmation">
          Confirm Password <span className="req">*</span>
        </label>
        <input id="password_confirmation" name="password_confirmation" type="password" maxLength={72} autoComplete="new-password" placeholder="Re-enter password" value={values.password_confirmation} onChange={(e) => change("password_confirmation", e.target.value)} {...inputProps("password_confirmation")} />
        <FieldError id="password_confirmation" message={err.password_confirmation} />
      </div>
    </>
  );

  // Location: same State / UT, District, City and PIN fields as the profile pages.
  const districts = (options?.districts ?? []).filter((d) => String(d.state_id) === values.state_id);

  const locationFields = (
    <>
      <div className="field">
        <label htmlFor="state_id">
          State / Union Territory <span className="req">*</span>
        </label>
        <select
          id="state_id"
          name="state_id"
          value={values.state_id}
          onChange={(e) => {
            const next = { ...values, state_id: e.target.value, district_id: "" };
            setValues(next);
            if (submitted) setFieldErrors(validate(accountType, next, otp));
          }}
          {...inputProps("state_id")}
        >
          <option value="">Select State / UT</option>
          {(options?.states ?? []).map((s) => (
            <option key={s.id} value={String(s.id)}>
              {s.name}
            </option>
          ))}
        </select>
        <FieldError id="state_id" message={err.state_id} />
      </div>
      <div className="field">
        <label htmlFor="district_id">
          District <span className="req">*</span>
        </label>
        <select id="district_id" name="district_id" value={values.district_id} disabled={!values.state_id} onChange={(e) => change("district_id", e.target.value)} {...inputProps("district_id")}>
          <option value="">{values.state_id ? "Select District" : "Select State / UT first"}</option>
          {districts.map((d) => (
            <option key={d.id} value={String(d.id)}>
              {d.name}
            </option>
          ))}
        </select>
        <FieldError id="district_id" message={err.district_id} />
      </div>
      <div className="field">
        <label htmlFor="city">
          {accountType === "artist" ? "City / Town / Village" : "City / Town"} <span className="req">*</span>
        </label>
        <input id="city" name="city" type="text" maxLength={100} autoComplete="address-level2" placeholder="Enter city / town" value={values.city} onChange={(e) => change("city", e.target.value)} {...inputProps("city")} />
        <FieldError id="city" message={err.city} />
      </div>
      <div className="field">
        <label htmlFor="pincode">
          PIN Code <span className="req">*</span>
        </label>
        <input
          id="pincode"
          name="pincode"
          type="text"
          inputMode="numeric"
          maxLength={6}
          autoComplete="postal-code"
          placeholder="6-digit PIN code"
          value={values.pincode}
          onChange={(e) => change("pincode", e.target.value.replace(/\D/g, "").slice(0, 6))}
          {...inputProps("pincode")}
        />
        <FieldError id="pincode" message={err.pincode} />
      </div>
    </>
  );

  const isPartner = path === "partner";

  // Terms & Conditions / Privacy Policy / Disclaimer open in a popup (one by one);
  // Ctrl / middle click still opens the page in a new tab.
  const policyLink = (slug: PolicySlug, label: string) => (
    <a
      href={`/content/${slug}`}
      target="_blank"
      rel="noopener noreferrer"
      onClick={(e) => {
        if (e.ctrlKey || e.metaKey || e.shiftKey || e.button !== 0) return;
        e.preventDefault();
        setPolicy(slug);
      }}
    >
      {label}
    </a>
  );

  return (
    <>
      <div className="intro">
        <div className="d-flex flex-wrap justify-content-between align-items-center gap-2">
          <div className="kicker">{isPartner ? "ENGAGEMENT PARTNER REGISTRATION" : "ARTIST REGISTRATION"}</div>
          {onChangePath && (
            <button type="button" className="reg-switch" onClick={onChangePath}>
              ← Register as {isPartner ? "Artist" : "Engagement Partner"} instead
            </button>
          )}
        </div>
        <h1>{isPartner ? "Register as an Engagement Partner" : `Create your ${SITE_NAME} account`}</h1>
        <div className="subtitle">
          {isPartner
            ? "For hotels, wedding / event / festival organisers, corporates, cultural institutions, government departments and Resident Welfare Associations (RWA) that want to discover artists and manage performance opportunities. Enter your organisation details below; you can update them any time from Update Profile."
            : "Start with only your basic contact and login details. Your detailed Artist, Group or Organisation / Institute / Business Entity profile will be completed after login from the respective dashboard."}
        </div>
        {!isPartner && (
        <div className="type-grid" role="radiogroup" aria-label="Account type">
          {accountTypes.map((t) => (
            <div
              key={t.id}
              role="radio"
              tabIndex={0}
              aria-checked={accountType === t.id}
              className={`type-card${accountType === t.id ? " selected" : ""}`}
              onClick={() => chooseType(t.id)}
              onKeyDown={(e) => {
                if (e.key === "Enter" || e.key === " ") {
                  e.preventDefault();
                  chooseType(t.id);
                }
              }}
            >
              <div className="type-title">
                <span className="type-icon">{t.icon}</span>
                {t.title}
              </div>
              <div className="type-desc">{t.desc}</div>
            </div>
          ))}
        </div>
        )}
      </div>

      <div className="form-area">
        <div className="notice">
          {isPartner ? (
            <>
              <strong>Your organisation profile is captured at registration.</strong> Once registered you can post opportunities straight away and edit these details later from Update Profile.
            </>
          ) : (
            <>
              <strong>Only basic registration is required now.</strong> Detailed profile information, documents, experience and portfolio are completed after login from your dashboard.
            </>
          )}{" "}
          Registration on {SITE_NAME} is free; there is no fee or payment.
        </div>
        {error && (
          <div className="alert alert-danger py-2" role="alert">
            {error}
          </div>
        )}
        <form id="registrationForm" onSubmit={onSubmit} noValidate>
          <div className="form-grid">
            {accountType === "artist" && (
              <>
                {textField("first_name", L.first, { max: 100, placeholder: "Enter first name", autoComplete: "given-name" })}
                {textField("last_name", L.last, { max: 100, placeholder: "Enter last name", autoComplete: "family-name" })}
                {mobileField}
                {emailFields}
              </>
            )}

            {accountType === "group" && (
              <>
                {textField("group_name", "Group Name", { max: 150, placeholder: "Name by which the group is known", full: true })}
                {textField("first_name", L.first, { max: 100, placeholder: "Leader's first name", autoComplete: "given-name" })}
                {textField("last_name", L.last, { max: 100, placeholder: "Leader's last name", autoComplete: "family-name" })}
                {mobileField}
                {emailFields}
              </>
            )}

            {accountType === "organisation" && (
              <>
                {textField("organisation_name", "Organisation / Institute / Business Entity Name", { max: 200, placeholder: "Official or commonly used name", autoComplete: "organization" })}
                <div className="field">
                  <label htmlFor="organisation_type">
                    Organisation Type <span className="req">*</span>
                  </label>
                  <select
                    id="organisation_type"
                    name="organisation_type"
                    value={values.organisation_type}
                    onChange={(e) => change("organisation_type", e.target.value)}
                    {...inputProps("organisation_type")}
                  >
                    <option value="">Select organisation type</option>
                    {(options?.organisation_types ?? []).map((o) => (
                      <option key={o} value={o}>
                        {o}
                      </option>
                    ))}
                  </select>
                  <FieldError id="organisation_type" message={err.organisation_type} />
                </div>
                {textField("first_name", L.first, { max: 100, placeholder: "Contact person's first name", autoComplete: "given-name" })}
                {textField("last_name", L.last, { max: 100, placeholder: "Contact person's last name", autoComplete: "family-name" })}
                {textField("designation", "Designation", { max: 100, placeholder: "Official designation / role", autoComplete: "organization-title", full: true })}
                {emailFields}
                {mobileField}
              </>
            )}

            {accountType !== "partner" && (
              <>
                {locationFields}
                {passwordFields}
                <CaptchaField captcha={captcha} value={values.captcha} onChange={(v) => change("captcha", v)} error={err.captcha} />
              </>
            )}
          </div>

          {/* Engagement Partner: grouped in the same sections as Update Profile. */}
          {accountType === "partner" && (
            <>
              <RegSection icon="bi-building" title="Organisation">
                {textField("organisation_name", "Organisation / Business Name", { max: 200, placeholder: "Registered or commonly used name", autoComplete: "organization" })}
                <div className="field">
                  <label htmlFor="partner_type">
                    Engagement Partner Type <span className="req">*</span>
                  </label>
                  <select id="partner_type" name="partner_type" value={values.partner_type} onChange={(e) => change("partner_type", e.target.value)} {...inputProps("partner_type")}>
                    <option value="">Select type</option>
                    {(options?.partner_types ?? []).map((o) => (
                      <option key={o} value={o}>
                        {o}
                      </option>
                    ))}
                  </select>
                  <FieldError id="partner_type" message={err.partner_type} />
                </div>
                <div className="field full-row">
                  <label htmlFor="description">
                    Organisation Description <span className="req">*</span>
                  </label>
                  <textarea
                    id="description"
                    name="description"
                    rows={4}
                    maxLength={3000}
                    placeholder="What your organisation does and the kind of events you host"
                    value={values.description}
                    onChange={(e) => change("description", e.target.value)}
                    {...inputProps("description")}
                  />
                  <FieldError id="description" message={err.description} />
                </div>
                {textField("website", "Website", { max: 255, placeholder: "https://", type: "url", autoComplete: "url", optional: true })}
                {fileField("logo", "Organisation Logo", "image/jpeg,image/png,image/webp", "JPG, PNG or WebP, up to 2 MB.")}
              </RegSection>

              <RegSection icon="bi-person-lines-fill" title="Contact Person" note="The account holder and contact person for the organisation.">
                {textField("first_name", L.first, { max: 100, placeholder: "Contact person's first name", autoComplete: "given-name" })}
                {textField("last_name", L.last, { max: 100, placeholder: "Contact person's last name", autoComplete: "family-name" })}
                {textField("designation", "Designation", { max: 100, placeholder: "e.g. Events Manager", autoComplete: "organization-title", optional: true, full: true })}
                {textField("contact_number", "Contact Number", { max: 10, placeholder: "10-digit contact number", type: "tel", numeric: true, optional: true, hint: "Leave blank to use your login mobile number." })}
                {textField("official_email", "Official Email", { max: 191, placeholder: "events@organisation.com", type: "email", optional: true, hint: "Leave blank to use your login email." })}
              </RegSection>

              <RegSection icon="bi-shield-lock" title="Login Details" note="Used to sign in and for account messages.">
                {mobileField}
                {emailFields}
                {passwordFields}
              </RegSection>

              <RegSection icon="bi-geo-alt" title="Registered Address">
                {textField("address", "Address", { max: 500, placeholder: "Office / registered address", autoComplete: "street-address", full: true })}
                {locationFields}
              </RegSection>

              <RegSection icon="bi-share" title="Social Media" note="Optional: choose a platform, then enter your handle (e.g. @name) or the full link to your page.">
                <div className="full-row mb-3">
                  <SocialLinksEditor rows={values.social_links} onChange={(rows) => change("social_links", rows)} errors={err} />
                  <FieldError id="social_links" message={err.social_links} />
                </div>
              </RegSection>

              <div className="form-grid">
                <CaptchaField captcha={captcha} value={values.captcha} onChange={(v) => change("captcha", v)} error={err.captcha} />
              </div>
            </>
          )}

          {/* DPDP Act 2023: separate, unbundled checkboxes (each consent is logged on its own). */}
          <RegSection icon="bi-shield-check" title="Declaration & Consent">
            <div className="full-row">
              <label className="terms mb-1">
                <input id="declaration" name="declaration" type="checkbox" checked={values.declaration} onChange={(e) => change("declaration", e.target.checked)} {...inputProps("declaration")} />
                <span>
                  {isPartner
                    ? "I confirm that the information submitted is accurate and that I am authorised to register this organisation."
                    : "I confirm that the information submitted is accurate."} <span className="req">*</span>
                </span>
              </label>
              <FieldError id="declaration" message={err.declaration} />

              <label className="terms mb-1 mt-2">
                <input id="terms" name="terms" type="checkbox" checked={values.terms} onChange={(e) => change("terms", e.target.checked)} {...inputProps("terms")} />
                <span>
                  I accept the {policyLink("terms-conditions", "Terms & Conditions")} and the {policyLink("disclaimer", "Disclaimer")}. <span className="req">*</span>
                </span>
              </label>
              <FieldError id="terms" message={err.terms} />

              <label className="terms mb-1 mt-2">
                <input id="privacy" name="privacy" type="checkbox" checked={values.privacy} onChange={(e) => change("privacy", e.target.checked)} {...inputProps("privacy")} />
                <span>
                  I consent to the processing of my personal data for registration, verification and engagement as described in the{" "}
                  {policyLink("privacy-policy", "Privacy Policy")}. <span className="req">*</span>
                </span>
              </label>
              <FieldError id="privacy" message={err.privacy} />

              {!isPartner && (
                <label className="terms mb-1 mt-2">
                  <input id="public_profile" name="public_profile" type="checkbox" checked={values.public_profile} onChange={(e) => change("public_profile", e.target.checked)} />
                  <span>
                    Show my profile in the public artist directory once it is verified. <span className="text-muted">(optional — you can change this anytime in Privacy &amp; Data Settings)</span>
                  </span>
                </label>
              )}
            </div>
          </RegSection>

          <div className="bottom">
            <div className="helper">{isPartner ? "You can update these details later from Update Profile." : "Detailed information will be requested after login."}</div>
            <button className="create" type="submit" disabled={submitting || !captcha.key || !options} aria-busy={submitting}>
              {submitting ? "Creating…" : "Create Account"}
            </button>
          </div>
        </form>
      </div>

      <div
        className={`overlay${showSuccess ? " show" : ""}`}
        onClick={(e) => {
          if (e.target === e.currentTarget) setShowSuccess(false);
        }}
      >
        <div className="success-modal" role="dialog" aria-modal="true" aria-labelledby="success-title">
          <div className="modal-top">
            <div className="check-icon">✓</div>
            <h2 id="success-title">Account Successfully Created</h2>
            <p>Your {SITE_NAME} account has been created successfully.</p>
          </div>
          <div className="modal-body">
            <div className="modal-note">
              Your registration is complete. You can now login and complete your profile from your dashboard.
            </div>
            <div className="modal-actions">
              <button className="ok" type="button" onClick={() => router.push("/login")}>
                Go to Login
              </button>
            </div>
          </div>
        </div>
      </div>

      {artistAsk && (
        <div
          className="overlay show artist-ask"
          onClick={(e) => {
            if (e.target === e.currentTarget) setArtistAsk(null);
          }}
        >
          <div className="success-modal" role="dialog" aria-modal="true" aria-labelledby="artist-ask-title">
            <button type="button" className="ask-close" aria-label="Close" onClick={() => setArtistAsk(null)}>×</button>
            <div className="modal-top">
              <div className="check-icon" aria-hidden="true">?</div>
              <h2 id="artist-ask-title">Are you an Artist?</h2>
              <p>
                {artistAsk === "ask"
                  ? "Do you perform as an artist yourself?"
                  : "Register or log in as an Individual Artist. You can then create and manage your Artist Group from your dashboard with the same login."}
              </p>
            </div>
            <div className="modal-body">
              {artistAsk === "ask" ? (
                <>
                  <div className="modal-note">
                    Artists first register as an <b>Individual Artist</b> and then create their group from <b>My Artist Groups</b> in the dashboard. Choose <b>No</b> to register a group account without an individual artist profile.
                  </div>
                  <div className="modal-actions">
                    <button
                      className="ok-outline"
                      type="button"
                      onClick={() => {
                        setArtistAsk(null);
                        switchType("group");
                      }}
                    >
                      No, register as Artist Group
                    </button>
                    <button className="ok" type="button" autoFocus onClick={() => setArtistAsk("artist")}>
                      Yes, I am an Artist
                    </button>
                  </div>
                </>
              ) : (
                <div className="modal-actions">
                  <button className="ok-outline" type="button" onClick={() => router.push("/login")}>
                    Login
                  </button>
                  <button
                    className="ok"
                    type="button"
                    autoFocus
                    onClick={() => {
                      setArtistAsk(null);
                      switchType("artist");
                    }}
                  >
                    Register as Individual Artist
                  </button>
                </div>
              )}
            </div>
          </div>
        </div>
      )}

      <PolicyModal slug={policy} onChange={setPolicy} onClose={closePolicy} />
    </>
  );
}
