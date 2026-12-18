import { GOVERNMENT_NAME, MINISTRY_NAME } from "@/lib/site";

export default function DashboardFooter() {
  return (
    <footer className="backend-footer">
      <strong>Content owned by {MINISTRY_NAME}, {GOVERNMENT_NAME}.</strong>
      Designed &amp; Hosted by National Informatics Centre (NIC).
    </footer>
  );
}
