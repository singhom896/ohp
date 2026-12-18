// Registration status of an artist / group / organisation account, shown the
// same way on the Dashboard, My Application and My Profile:
//   verified   green, with a tick           "Registered & Verified"
//   review     watch icon                   "Under review at <ZCC>"
//   incomplete black, blinking              "Profile incomplete"
//   rejected / changes requested            red / blue
// users.verified_status: 0 pending, 1 approved, 2 rejected, 3 changes requested.
import Link from "next/link";

export type ArtistState = "verified" | "review" | "incomplete" | "rejected" | "changes";

export function artistState(verifiedStatus: number | null | undefined, profileCompleted: boolean): ArtistState {
  if (verifiedStatus === 1) return "verified";
  if (verifiedStatus === 2) return "rejected";
  if (verifiedStatus === 3) return "changes";
  return profileCompleted ? "review" : "incomplete";
}

/** "the North Central Zone Cultural Centre" / "your Zonal Cultural Centre". */
export const zccLabel = (zccName?: string | null) => zccName || "your Zonal Cultural Centre";

const BADGE: Record<ArtistState, [string, (zcc: string) => string]> = {
  verified: ["bi-patch-check-fill", () => "Registered & Verified"],
  review: ["bi-stopwatch", (zcc) => `Under review at ${zcc}`],
  incomplete: ["bi-exclamation-circle-fill", () => "Profile incomplete"],
  rejected: ["bi-x-octagon-fill", () => "Not Verified"],
  changes: ["bi-pencil-square", () => "Changes Requested"],
};

export function ArtistStatusBadge({ verifiedStatus, profileCompleted, zccName, className = "" }: {
  verifiedStatus: number | null | undefined; profileCompleted: boolean; zccName?: string | null; className?: string;
}) {
  const state = artistState(verifiedStatus, profileCompleted);
  const [icon, label] = BADGE[state];
  return (
    <span className={`oh-astatus is-${state} ${className}`.trim()}>
      <i className={`bi ${icon}`} aria-hidden="true" /> {label(zccLabel(zccName))}
    </span>
  );
}

/** Shown until the profile is complete: the ZCC reviews only completed profiles. */
export function CompleteProfileNotice({ zccName, href }: { zccName?: string | null; href?: string }) {
  return (
    <div className="alert alert-warning d-flex flex-wrap align-items-center gap-2 oh-complete-notice" role="status">
      <i className="bi bi-info-circle-fill" aria-hidden="true" />
      <span className="flex-grow-1">
        Your profile will be verified by <b>{zccName ? `the ${zccName}` : "your Zonal Cultural Centre (ZCC)"}</b> only after you complete your profile.
      </span>
      {href && <Link href={href} className="border-btn rounded-2 py-1 px-3">Complete profile</Link>}
    </div>
  );
}

export type Attempts = { max: number; lock_months: number; rejections: number; submission: number; left: number; locked: boolean; resubmit_after: string | null; blocked: boolean };

const ddmmyyyy = (iso: string | null) => (iso ? iso.split("-").reverse().join("-") : "");

/** Rejected registration: 6-month lock before resubmitting, permanent block after the 3rd rejection. */
export function AttemptsNotice({ a }: { a: Attempts | null | undefined }) {
  if (!a || a.rejections < 1) return null;
  if (a.blocked) {
    return (
      <div className="alert alert-dark">
        <b><i className="bi bi-slash-circle me-2" aria-hidden="true" />Your registration was rejected {a.max} times and is permanently blocked.</b>
      </div>
    );
  }
  return (
    <div className={`alert ${a.locked ? "alert-danger" : "alert-warning"}`}>
      <b><i className="bi bi-lock me-2" aria-hidden="true" />Rejected {a.rejections} of {a.max} allowed times.</b>
      <div className="small mt-1">
        {a.locked
          ? <>You can send your corrected profile to the ZCC again from <b>{ddmmyyyy(a.resubmit_after)}</b> ({a.lock_months} months after the rejection). </>
          : <>You can now correct your profile and send it to the ZCC again. </>}
        After {a.max} rejections the account is blocked permanently.
      </div>
    </div>
  );
}
