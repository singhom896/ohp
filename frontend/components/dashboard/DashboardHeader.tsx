import UserMenu from "@/components/auth/UserMenu";
import { GOVERNMENT_NAME, GOVERNMENT_NAME_HI, MINISTRY_NAME, MINISTRY_NAME_HI } from "@/lib/site";

export default function DashboardHeader() {
  return (
    <header className="gov-strip">
      <div className="gov-inner">
        <div className="gov-brand">
          <span className="gov-emblem">×</span>
          <span>
            <strong>{GOVERNMENT_NAME} | {MINISTRY_NAME}</strong>
            <br />
            <span className="gov-hi">{GOVERNMENT_NAME_HI} | {MINISTRY_NAME_HI}</span>
          </span>
        </div>
        <div className="gov-tools">
          <a href="#main-content">Skip to main content</a>
          <button type="button">A−</button>
          <button type="button">A</button>
          <button type="button">A+</button>
          <a href="#">Screen Reader</a>
          {/* Select Language: BHASHINI plugin (script in app/(moc)/layout.tsx). Leave empty. */}
          <div className="bhashini-plugin-container" title="Select Language" suppressHydrationWarning />
          <a href="#">English | हिंदी</a>
          <UserMenu />
        </div>
      </div>
    </header>
  );
}
