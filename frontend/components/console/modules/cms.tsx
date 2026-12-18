"use client";

// CMS Management modules. Field names match the Laravel forms / API rules.
/* eslint-disable @next/next/no-img-element -- images come from the Laravel host */
import Link from "next/link";
import { useConsole } from "@/context/ConsoleContext";
import { makeCrud } from "../crud/makeCrud";
import ResourceList from "../crud/ResourceList";
import type { ListConfig } from "../crud/types";
import { dash, formatDate, statusField } from "../crud/common";
import { toOptions } from "../ui/fields";
import { CONSOLE_BASE } from "@/lib/console-base";

type Row = { id: number; status: number } & Record<string, unknown>;

const thumb = (url: unknown, alt = "") =>
  url ? (
    <a href={String(url)} target="_blank" rel="noopener noreferrer">
      <img src={String(url)} alt={alt} className="thumb-preview" />
    </a>
  ) : (
    "—"
  );

const sortorderField = { name: "sortorder", label: "Sort Order", type: "number" as const, icon: "bi-sort-numeric-down", required: true };

// ---- Banners ------------------------------------------------------------
const bannersListConfig: ListConfig<Row> = {
  endpoint: "/banners",
  module: "/banners",
  title: "Banner Management",
  entity: "Banner",
  createHref: `${CONSOLE_BASE}/banners/create`,
  editHref: (r) => `${CONSOLE_BASE}/banners/edit?id=${r.id}`,
  deletable: true,
  columns: [
    { key: "image_url", header: "Banner", sortable: false, render: (r) => thumb(r.image_url, String(r.title ?? "Banner")) },
    { key: "title", header: "Title", render: (r) => dash(r.title) },
    { key: "ordering", header: "Priority Ordering" },
    { key: "size_mb", header: "Size (MB)", render: (r) => dash(r.size_mb) },
    { key: "created_by", header: "Created By", render: (r) => dash(r.created_by) },
  ],
};

const bannersCrud = makeCrud<Row>(
  bannersListConfig,
  {
    endpoint: "/banners",
    listHref: `${CONSOLE_BASE}/banners`,
    entity: "Banner",
    multipart: true,
    defaults: { title: "", ordering: "", status: "1" },
    fromItem: (i) => ({ title: i.title ?? "", ordering: i.ordering, status: String(i.status) }),
    fields: [
      { name: "title", label: "Banner Title", type: "text", pattern: "[A-Za-z0-9 ]+", patternMessage: "Use letters, numbers and spaces only.", col: "col-md-6", icon: "bi-card-heading", help: "Optional. Letters, numbers and spaces only." },
      { name: "ordering", label: "Priority Ordering", type: "number", col: "col-md-6", icon: "bi-sort-numeric-down", required: true },
      { ...statusField(), col: "col-md-6" },
      { name: "file", label: "Banner Image", type: "file", maxSizeMb: 5, col: "col-md-6", icon: "bi-image", preview: true, accept: ".jpg,.jpeg,.png", required: true, currentUrlKey: "image_url", help: "JPG, JPEG or PNG, max 5MB." },
    ],
  }
);
export const BannersCreate = bannersCrud.Create;
export const BannersEdit = bannersCrud.Edit;

export function BannersList() {
  const { can } = useConsole();
  return (
    <ResourceList<Row>
      {...bannersListConfig}
      // Drag-and-drop ordering of the home page banners (/admin/banners/ordering).
      toolbarStart={
        can("/banners", "edit") ? (
          <Link href={`${CONSOLE_BASE}/banners/ordering`} className="border-btn rounded-2 d-inline-flex align-items-center">
            <i className="bi bi-arrow-down-up me-2" aria-hidden="true" /> Manage Banner Ordering
          </Link>
        ) : undefined
      }
    />
  );
}

// ---- Ministers ----------------------------------------------------------
export const { List: MinistersList, Create: MinistersCreate, Edit: MinistersEdit } = makeCrud<Row>(
  {
    endpoint: "/ministers",
    module: "/ministers",
    title: "Ministers Management",
    entity: "Minister",
    createHref: `${CONSOLE_BASE}/ministers/create`,
    editHref: (r) => `${CONSOLE_BASE}/ministers/edit?id=${r.id}`,
    deletable: true,
    columns: [
      { key: "image_url", header: "Photo", sortable: false, render: (r) => thumb(r.image_url, String(r.title)) },
      { key: "title", header: "Name" },
      { key: "designation", header: "Designation", render: (r) => dash(r.designation) },
      { key: "ordering", header: "Priority Ordering" },
    ],
  },
  {
    endpoint: "/ministers",
    listHref: `${CONSOLE_BASE}/ministers`,
    entity: "Minister",
    multipart: true,
    defaults: { title: "", designation: "", ordering: "", status: "1" },
    fromItem: (i) => ({ title: i.title, designation: i.designation ?? "", ordering: i.ordering, status: String(i.status) }),
    fields: [
      { name: "title", label: "Minister Name", type: "text", pattern: "[A-Za-z ]+", patternMessage: "Use letters and spaces only.", icon: "bi-person", required: true },
      { name: "designation", label: "Designation", type: "text", icon: "bi-briefcase" },
      { name: "ordering", label: "Priority Ordering", type: "number", icon: "bi-sort-numeric-down", required: true },
      statusField(),
      { name: "file", label: "Photo", type: "file", maxSizeMb: 5, icon: "bi-image", accept: ".jpg,.jpeg,.png", required: true, currentUrlKey: "image_url", help: "JPG, JPEG or PNG, max 5MB." },
    ],
  }
);

// ---- Content (pages attached to "Content" type menus) -------------------
export const { List: ContentList, Create: ContentCreate, Edit: ContentEdit } = makeCrud<Row>(
  {
    endpoint: "/content",
    module: "/content",
    title: "Content Management",
    entity: "Content",
    createHref: `${CONSOLE_BASE}/content/create`,
    editHref: (r) => `${CONSOLE_BASE}/content/edit?id=${r.id}`,
    // Open the page on the public website (/content/<slug>).
    actions: (r) =>
      r.slug && r.status ? (
        <a href={`/content/${String(r.slug)}`} target="_blank" rel="noopener noreferrer" className="btn btn-sm btn-outline-info" title="View on website" aria-label="View on website">
          <i className="bi bi-box-arrow-up-right" />
        </a>
      ) : null,
    columns: [
      { key: "title", header: "Title" },
      { key: "menu_title", header: "Menu", render: (r) => dash(r.menu_title) },
      { key: "slug", header: "Slug", render: (r) => dash(r.slug) },
      { key: "updated_at", header: "Last Updated", render: (r) => formatDate(r.updated_at, true) },
    ],
  },
  {
    endpoint: "/content",
    listHref: `${CONSOLE_BASE}/content`,
    entity: "Content",
    defaults: { title: "", menu: "", cktext: "", status: "1" },
    fromItem: (i) => ({ ...i, menu: String(i.menu ?? ""), status: String(i.status) }),
    // Menu first: choosing it fills the Title with the menu's name, as long as the
    // Title is empty or still the name filled from the previous menu (not typed over).
    toPayload: (v) => {
      const payload = { ...v };
      delete payload._auto_title;
      return payload;
    },
    fields: [
      {
        name: "menu",
        label: "Menu",
        type: "select",
        icon: "bi-list",
        required: true,
        col: "col-lg-5",
        emptyOption: "Select Menu",
        optionsFrom: {
          // Menus without content, plus this item's own menu when editing.
          url: (v) => `/content/menus${v.id ? `?content_id=${v.id}` : ""}`,
          pick: (d) => toOptions((d as { menus: unknown }).menus, "title"),
        },
        onSelect: (opt, next, prev) => {
          const prevTitle = String(prev.title ?? "").trim();
          if (prevTitle && prevTitle !== prev._auto_title) return next;
          // "About Us → Centre for Cultural Resources and Training" -> the menu's own name.
          const name = opt ? opt.label.split("→").pop()!.trim() : "";
          return { ...next, title: name, _auto_title: name };
        },
      },
      { name: "title", label: "Title", type: "text", icon: "bi-type", required: true, maxLength: 255, col: "col-lg-4" },
      { ...statusField(), col: "col-lg-3" },
      {
        name: "cktext",
        label: "Content",
        type: "richtext",
        required: true,
        col: "col-lg-12",
        help: "Shown on the public website at /content/<menu slug>. Use “Source” to edit the HTML directly.",
      },
    ],
  }
);

// ---- Documents (PDF upload or external URL) -----------------------------
export const { List: DocumentsList, Create: DocumentsCreate, Edit: DocumentsEdit } = makeCrud<Row>(
  {
    endpoint: "/documents",
    module: "/documents",
    title: "Document Management",
    entity: "Document",
    createHref: `${CONSOLE_BASE}/documents/create`,
    editHref: (r) => `${CONSOLE_BASE}/documents/edit?id=${r.id}`,
    deletable: true,
    columns: [
      { key: "title", header: "Title" },
      { key: "menu_title", header: "Menu", render: (r) => dash(r.menu_title) },
      { key: "document_type_label", header: "Type" },
      {
        key: "file",
        header: "Document",
        sortable: false,
        render: (r) => {
          const href = (r.file_url || r.document_url) as string | null;
          return href ? (
            <a href={href} target="_blank" rel="noopener noreferrer" className="view">
              <i className="bi bi-file-earmark-pdf me-1" />
              View{r.size_mb ? ` (${r.size_mb} MB)` : ""}
            </a>
          ) : (
            "—"
          );
        },
      },
      { key: "publish_start_date", header: "Publish From", render: (r) => formatDate(r.publish_start_date, true) },
      { key: "publish_end_date", header: "Publish To", render: (r) => formatDate(r.publish_end_date, true) },
    ],
  },
  {
    endpoint: "/documents",
    listHref: `${CONSOLE_BASE}/documents`,
    entity: "Document",
    multipart: true,
    defaults: { title: "", description: "", menu: "", document_type: "1", document_url: "", publish_start_date: "", publish_end_date: "", status: "1" },
    fromItem: (i) => ({ ...i, menu: String(i.menu ?? ""), document_type: String(i.document_type), document_url: i.document_url ?? "", description: i.description ?? "", status: String(i.status) }),
    fields: [
      { name: "title", label: "Document Title", type: "text", pattern: String.raw`[A-Za-z0-9 .\-_]+`, patternMessage: "Use letters, numbers, spaces and . - _ only.", icon: "bi-type", required: true },
      {
        name: "menu",
        label: "Menu",
        type: "select",
        icon: "bi-list",
        required: true,
        emptyOption: "Select Menu",
        optionsFrom: { url: () => "/documents/options", pick: (d) => toOptions((d as { menus: unknown }).menus, "title") },
      },
      {
        name: "document_type",
        label: "Document Type",
        type: "select",
        icon: "bi-file-earmark",
        required: true,
        options: [
          { value: "1", label: "PDF Upload" },
          { value: "2", label: "External URL" },
        ],
      },
      statusField(),
      { name: "file", label: "PDF Document", type: "file", maxSizeMb: 10, icon: "bi-file-earmark-pdf", accept: ".pdf", required: true, currentUrlKey: "file_url", showIf: (v) => v.document_type === "1", help: "PDF only, max 10MB." },
      { name: "document_url", label: "Document URL", type: "url", icon: "bi-link-45deg", required: true, showIf: (v) => v.document_type === "2", maxLength: 555 },
      { name: "publish_start_date", label: "Publish Start Date", type: "datetime-local", icon: "bi-calendar-event", required: true },
      { name: "publish_end_date", label: "Publish End Date", type: "datetime-local", icon: "bi-calendar-x", required: true },
      { name: "description", label: "Description", type: "textarea", col: "col-lg-12" },
    ],
  }
);

// ---- Testimonials -------------------------------------------------------
export const { List: TestimonialsList, Create: TestimonialsCreate, Edit: TestimonialsEdit } = makeCrud<Row>(
  {
    endpoint: "/testimonials",
    module: "/testimonial",
    title: "Testimonial Management",
    entity: "Testimonial",
    createHref: `${CONSOLE_BASE}/testimonial/create`,
    editHref: (r) => `${CONSOLE_BASE}/testimonial/edit?id=${r.id}`,
    deletable: true,
    columns: [
      { key: "photo_url", header: "Photo", sortable: false, render: (r) => thumb(r.photo_url, String(r.name)) },
      { key: "name", header: "Name" },
      { key: "age", header: "Age", render: (r) => dash(r.age) },
      { key: "address", header: "Address", render: (r) => dash(r.address) },
      { key: "testimonial", header: "Testimonial", render: (r) => <span className="d-inline-block text-truncate" style={{ maxWidth: 320 }}>{String(r.testimonial)}</span> },
      { key: "sortorder", header: "Sort Order" },
    ],
  },
  {
    endpoint: "/testimonials",
    listHref: `${CONSOLE_BASE}/testimonial`,
    entity: "Testimonial",
    multipart: true,
    defaults: { name: "", age: "", address: "", testimonial: "", sortorder: "0", status: "1" },
    fromItem: (i) => ({ ...i, age: i.age ?? "", address: i.address ?? "", status: String(i.status) }),
    fields: [
      { name: "name", label: "Name", type: "text", pattern: "[A-Za-z ]+", patternMessage: "Use letters and spaces only.", icon: "bi-person", required: true, maxLength: 150 },
      { name: "age", label: "Age", type: "number", icon: "bi-123" },
      { name: "address", label: "Address", type: "text", icon: "bi-geo-alt", maxLength: 250 },
      sortorderField,
      statusField(),
      { name: "photo", label: "Photo", type: "file", maxSizeMb: 2, icon: "bi-image", accept: ".jpg,.jpeg,.png", required: true, currentUrlKey: "photo_url", help: "JPG/PNG, max 2MB, max 400x400 px.", col: "col-lg-6" },
      { name: "testimonial", label: "Testimonial", type: "textarea", required: true, maxLength: 1000, col: "col-lg-12" },
    ],
  }
);

// ---- Gallery ------------------------------------------------------------
export const { List: GalleryList, Create: GalleryCreate, Edit: GalleryEdit } = makeCrud<Row>(
  {
    endpoint: "/gallery",
    module: "/gallery",
    title: "Gallery Management",
    entity: "Gallery",
    createHref: `${CONSOLE_BASE}/gallery/create`,
    editHref: (r) => `${CONSOLE_BASE}/gallery/edit?id=${r.id}`,
    deletable: true,
    columns: [
      { key: "image_url", header: "Image", sortable: false, render: (r) => thumb(r.image_url, String(r.title)) },
      { key: "title", header: "Title" },
      { key: "location", header: "Location", render: (r) => dash(r.location) },
      { key: "type", header: "Type", render: (r) => dash(r.type) },
      { key: "date", header: "Date", render: (r) => formatDate(r.date) },
      { key: "sortorder", header: "Sort Order" },
    ],
  },
  {
    endpoint: "/gallery",
    listHref: `${CONSOLE_BASE}/gallery`,
    entity: "Gallery",
    multipart: true,
    defaults: { title: "", location: "", type: "", date: "", sortorder: "0", status: "1" },
    fromItem: (i) => ({
      ...i,
      location: i.location ?? "",
      type: i.type ?? "",
      date: i.date ?? "",
      status: String(i.status),
    }),
    fields: [
      { name: "title", label: "Title", type: "text", icon: "bi-type", required: true, maxLength: 255 },
      { name: "location", label: "Location", type: "text", icon: "bi-geo-alt", maxLength: 150, help: "Shown under the title on the website, e.g. Hotel Grand Palace, Jaipur." },
      { name: "type", label: "Type", type: "text", icon: "bi-tag", maxLength: 50 },
      { name: "date", label: "Date", type: "date", icon: "bi-calendar" },
      sortorderField,
      statusField(),
      { name: "image", label: "Image", type: "file", maxSizeMb: 2, icon: "bi-image", accept: ".jpg,.jpeg,.png", required: true, currentUrlKey: "image_url", help: "JPG/PNG, max 2MB." },
    ],
  }
);

// ---- Videos (YouTube URL or MP4 upload) ----------------------------------
export const { List: VideosList, Create: VideosCreate, Edit: VideosEdit } = makeCrud<Row>(
  {
    endpoint: "/videos",
    module: "/video",
    title: "Video Management",
    entity: "Video",
    createHref: `${CONSOLE_BASE}/video/create`,
    editHref: (r) => `${CONSOLE_BASE}/video/edit?id=${r.id}`,
    deletable: true,
    columns: [
      {
        key: "preview",
        header: "Video",
        sortable: false,
        render: (r) =>
          r.youtube_id ? (
            <a href={String(r.video_url)} target="_blank" rel="noopener noreferrer">
              <img src={`https://img.youtube.com/vi/${r.youtube_id}/default.jpg`} alt="" className="thumb-preview" />
            </a>
          ) : r.file_url ? (
            <a href={String(r.file_url)} target="_blank" rel="noopener noreferrer" className="view">
              <i className="bi bi-play-btn me-1" />
              MP4
            </a>
          ) : (
            "—"
          ),
      },
      { key: "title", header: "Title" },
      { key: "video_type", header: "Type", value: (r) => (Number(r.video_type) === 1 ? "YouTube" : "MP4"), render: (r) => (Number(r.video_type) === 1 ? "YouTube" : "MP4 Upload") },
      { key: "date", header: "Date", render: (r) => formatDate(r.date) },
      { key: "sortorder", header: "Sort Order" },
    ],
  },
  {
    endpoint: "/videos",
    listHref: `${CONSOLE_BASE}/video`,
    entity: "Video",
    multipart: true,
    defaults: { title: "", video_type: "1", video_url: "", date: "", sortorder: "0", status: "1" },
    fromItem: (i) => ({ ...i, video_type: String(i.video_type), video_url: i.video_url ?? "", date: i.date ?? "", status: String(i.status) }),
    fields: [
      { name: "title", label: "Title", type: "text", icon: "bi-type", required: true, maxLength: 255 },
      {
        name: "video_type",
        label: "Video Type",
        type: "select",
        icon: "bi-camera-video",
        required: true,
        options: [
          { value: "1", label: "YouTube URL" },
          { value: "2", label: "MP4 Upload" },
        ],
      },
      { name: "video_url", label: "YouTube URL", type: "url", icon: "bi-youtube", required: true, showIf: (v) => v.video_type === "1", maxLength: 500 },
      { name: "video", label: "MP4 Video", type: "file", maxSizeMb: 10, icon: "bi-film", accept: ".mp4", required: true, currentUrlKey: "file_url", showIf: (v) => v.video_type === "2", help: "MP4 only, max 10MB." },
      { name: "date", label: "Date", type: "date", icon: "bi-calendar" },
      sortorderField,
      statusField(),
    ],
  }
);

// ---- Announcements (shown on the home page) ------------------------
// Decentralised: the Ministry / Admin and every ZCC post their own; a ZCC
// official sees only the own centre's announcements (AnnouncementController).
export const { List: AnnouncementsList, Create: AnnouncementsCreate, Edit: AnnouncementsEdit } = makeCrud<Row>(
  {
    endpoint: "/announcements",
    module: "/announcements",
    title: "Announcements",
    entity: "Announcement",
    createHref: `${CONSOLE_BASE}/announcements/create`,
    editHref: (r) => `${CONSOLE_BASE}/announcements/edit?id=${r.id}`,
    deletable: true,
    statusLabel: "Published",
    columns: [
      { key: "title", header: "Title", render: (r) => <span className="oh-wrap">{String(r.title)}</span> },
      { key: "posted_by", header: "Posted By", render: (r) => dash(r.posted_by) },
      { key: "publish_from", header: "Show From", render: (r) => formatDate(r.publish_from) },
      { key: "publish_to", header: "Show Until", render: (r) => (r.publish_to ? formatDate(r.publish_to) : "No end date") },
      {
        key: "attachment_url",
        header: "Link / File",
        sortable: false,
        render: (r) => (
          <>
            {r.link_url ? <a href={String(r.link_url)} target="_blank" rel="noopener noreferrer" className="d-block">Link</a> : null}
            {r.attachment_url ? <a href={String(r.attachment_url)} target="_blank" rel="noopener noreferrer" className="d-block">Attachment</a> : null}
            {!r.link_url && !r.attachment_url ? "—" : null}
          </>
        ),
      },
    ],
  },
  {
    endpoint: "/announcements",
    listHref: `${CONSOLE_BASE}/announcements`,
    entity: "Announcement",
    multipart: true,
    defaults: { title: "", body: "", link_url: "", publish_from: new Date().toISOString().slice(0, 10), publish_to: "", status: "1" },
    fromItem: (i) => ({ ...i, body: i.body ?? "", link_url: i.link_url ?? "", publish_to: i.publish_to ?? "", status: String(i.status) }),
    fields: [
      { name: "title", label: "Title", type: "text", icon: "bi-megaphone", required: true, maxLength: 255, col: "col-lg-8" },
      { ...statusField(), col: "col-lg-4" },
      { name: "body", label: "Details", type: "richtext", col: "col-lg-12", help: "Optional. Shown on the announcement's detail page; a short summary appears in the list of announcements." },
      { name: "link_url", label: "Link", type: "url", icon: "bi-link-45deg", maxLength: 2048, col: "col-lg-6", placeholder: "https://", help: "Optional. Opens when the announcement is clicked." },
      { name: "attachment", label: "Attachment", type: "file", maxSizeMb: 5, icon: "bi-paperclip", accept: ".pdf,.jpg,.jpeg,.png", currentUrlKey: "attachment_url", col: "col-lg-6", help: "Optional. PDF, JPG or PNG, max 5MB." },
      { name: "publish_from", label: "Show From", type: "date", icon: "bi-calendar-check", required: true, col: "col-lg-3" },
      { name: "publish_to", label: "Show Until", type: "date", icon: "bi-calendar-x", col: "col-lg-3", help: "Leave empty to keep it on the home page." },
    ],
  }
);

// ---- Zonal Cultural Centres (master) ------------------------------------
// The 7 centres are fixed: no create / delete. The building photo is shown
// to the centre's own officials on their dashboard.
export const { List: ZccMasterList, Edit: ZccMasterEdit } = makeCrud<Row>(
  {
    endpoint: "/zcc-master",
    module: "/zcc-master",
    title: "Zonal Cultural Centres",
    entity: "Zonal Cultural Centre",
    editHref: (r) => `${CONSOLE_BASE}/zcc-master/edit?id=${r.id}`,
    columns: [
      { key: "building_photo_url", header: "Building", sortable: false, render: (r) => thumb(r.building_photo_url, `Building of ${String(r.name)}`) },
      { key: "code", header: "Code" },
      { key: "name", header: "Name", render: (r) => <span className="oh-wrap">{String(r.name)}, {String(r.headquarters)}</span> },
      { key: "contact_person", header: "Contact", render: (r) => <>{dash(r.contact_person)}{r.contact_mobile ? <small className="d-block text-muted">{String(r.contact_mobile)}</small> : null}</> },
      { key: "states", header: "Member States / UTs", sortable: false, render: (r) => <small className="oh-wrap">{dash(r.states)}</small> },
    ],
  },
  {
    endpoint: "/zcc-master",
    listHref: `${CONSOLE_BASE}/zcc-master`,
    entity: "Zonal Cultural Centre",
    multipart: true,
    defaults: { name: "", headquarters: "", contact_person: "", contact_designation: "", contact_mobile: "", contact_email: "", status: "1" },
    fromItem: (i) => ({
      ...i,
      contact_person: i.contact_person ?? "", contact_designation: i.contact_designation ?? "",
      contact_mobile: i.contact_mobile ?? "", contact_email: i.contact_email ?? "", status: String(i.status),
    }),
    fields: [
      { name: "name", label: "Centre Name", type: "text", icon: "bi-bank", required: true, maxLength: 150, col: "col-lg-6" },
      { name: "headquarters", label: "Headquarters", type: "text", icon: "bi-geo-alt", required: true, maxLength: 100, col: "col-lg-3" },
      { ...statusField(), col: "col-lg-3" },
      { name: "contact_person", label: "Contact Person", type: "text", icon: "bi-person", maxLength: 150, col: "col-lg-3" },
      { name: "contact_designation", label: "Designation", type: "text", icon: "bi-briefcase", maxLength: 150, col: "col-lg-3" },
      { name: "contact_mobile", label: "Phone", type: "text", icon: "bi-telephone", maxLength: 15, col: "col-lg-3" },
      { name: "contact_email", label: "Email", type: "email", icon: "bi-envelope", maxLength: 191, col: "col-lg-3" },
      {
        name: "building_photo", label: "Photo of the ZCC Building", type: "file", maxSizeMb: 5, icon: "bi-image", preview: true,
        accept: ".jpg,.jpeg,.png,.webp", currentUrlKey: "building_photo_url", col: "col-lg-6",
        help: "JPG, PNG or WEBP, max 5MB. Shown to this centre's officials on their dashboard.",
      },
    ],
  }
);
