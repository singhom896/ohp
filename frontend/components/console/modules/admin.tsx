"use client";

// User Management + Administration modules.
import Link from "next/link";
import { useState } from "react";
import { useSearchParams } from "next/navigation";
import { useConsole } from "@/context/ConsoleContext";
import { makeCrud } from "../crud/makeCrud";
import ResourceList from "../crud/ResourceList";
import { countryField, dash, formatDate, GENDER_OPTIONS, regionField, statusField } from "../crud/common";
import { toOptions } from "../ui/fields";
import StatusSwitch from "../ui/StatusSwitch";
import type { ListConfig, Values } from "../crud/types";
import { CONSOLE_BASE } from "@/lib/console-base";

type Row = { id: number; status: number } & Record<string, unknown>;

// ---- Users (console staff accounts) -------------------------------------
export const { List: UsersList, Create: UsersCreate, Edit: UsersEdit } = makeCrud<Row>(
  {
    endpoint: "/users",
    module: "/users",
    title: "User Management",
    entity: "User",
    createHref: `${CONSOLE_BASE}/users/create`,
    editHref: (r) => `${CONSOLE_BASE}/users/edit?id=${r.id}`,
    columns: [
      { key: "regno", header: "Reg. No.", render: (r) => dash(r.regno) },
      { key: "full_name", header: "Name" },
      {
        key: "email",
        header: "Email / Mobile",
        render: (r) => (
          <>
            <span className="d-block">{dash(r.email)}</span>
            <small className="text-muted">{dash(r.mobile)}</small>
          </>
        ),
      },
      { key: "role_name", header: "Role", render: (r) => dash(r.role_name) },
      { key: "last_login_at", header: "Last Login", render: (r) => formatDate(r.last_login_at, true) },
    ],
  },
  {
    endpoint: "/users",
    listHref: `${CONSOLE_BASE}/users`,
    entity: "User",
    defaults: {
      firstname: "", lastname: "", email: "", mobile: "", gender: "", role: "", country_id: "", region_id: "",
      city: "", designation: "", address: "", pincode: "", status: "1",
    },
    fromItem: (i) =>
      Object.fromEntries(Object.entries(i).map(([k, v]) => [k, v === null || v === undefined ? "" : String(v)])),
    fields: [
      { name: "firstname", label: "First Name", type: "text", pattern: "[A-Za-z ]+", patternMessage: "Use letters and spaces only.", icon: "bi-person", required: true, maxLength: 100 },
      { name: "lastname", label: "Last Name", type: "text", pattern: "[A-Za-z ]+", patternMessage: "Use letters and spaces only.", icon: "bi-person", required: true, maxLength: 100 },
      { name: "email", label: "Email", type: "email", icon: "bi-envelope", required: true, maxLength: 255 },
      { name: "mobile", label: "Mobile Number", type: "text", icon: "bi-telephone", required: true, maxLength: 10 },
      { name: "gender", label: "Gender", type: "select", icon: "bi-gender-ambiguous", required: true, options: GENDER_OPTIONS, emptyOption: "Select Gender" },
      {
        name: "role",
        label: "Role",
        type: "select",
        icon: "bi-person-gear",
        required: true,
        emptyOption: "Select Role",
        optionsFrom: { url: () => "/users/options", pick: (d) => toOptions((d as { roles: unknown }).roles) },
      },
      countryField(["region_id"]),
      regionField(),
      { name: "city", label: "City / Town", type: "text", icon: "bi-buildings", required: true, maxLength: 255 },
      { name: "designation", label: "Designation", type: "text", icon: "bi-briefcase", maxLength: 255 },
      { name: "pincode", label: "Pincode", type: "text", icon: "bi-mailbox", maxLength: 55 },
      statusField(),
      { name: "address", label: "Address", type: "textarea", col: "col-lg-12", maxLength: 255, rows: 2 },
    ],
  }
);

// ---- Roles --------------------------------------------------------------

/** "2FA (Login)" column: OTP after the password for every user of the role (PATCH /roles/{id}/two-factor). */
function RoleTwoFactorSwitch({ row }: { row: Row }) {
  const { can } = useConsole();
  const [on, setOn] = useState(!!row.two_factor_login);
  const name = String(row.name);

  return (
    <StatusSwitch
      checked={on}
      canEdit={can("/role", "edit")}
      endpoint={`/roles/${row.id}/two-factor`}
      entity="Role"
      activeLabel="On"
      inactiveLabel="Off"
      confirmText={(turnOn) =>
        turnOn
          ? `Require an OTP after the password for every ${name} user at login?`
          : `Turn off the login OTP for ${name} users? They will sign in with the password only.`
      }
      onChanged={(s) => setOn(!!s)}
    />
  );
}

export const { List: RolesList, Create: RolesCreate, Edit: RolesEdit } = makeCrud<Row>(
  {
    endpoint: "/roles",
    module: "/role",
    title: "Role Management",
    entity: "Role",
    createHref: `${CONSOLE_BASE}/role/create`,
    editHref: (r) => `${CONSOLE_BASE}/role/edit?id=${r.id}`,
    columns: [
      { key: "role_id", header: "Role ID" },
      { key: "name", header: "Role Name" },
      { key: "users_count", header: "Users" },
      {
        key: "permissions_count",
        header: "Permissions",
        render: (r) => (
          <Link href={`${CONSOLE_BASE}/permissions?role_id=${r.role_id}`} className="view">
            {String(r.permissions_count)} <i className="bi bi-box-arrow-up-right ms-1" />
          </Link>
        ),
      },
      {
        key: "two_factor_login",
        header: "2FA (Login)",
        sortable: false,
        value: (r) => (r.two_factor_login ? "On" : "Off"),
        render: (r) => <RoleTwoFactorSwitch row={r} />,
      },
    ],
  },
  {
    endpoint: "/roles",
    listHref: `${CONSOLE_BASE}/role`,
    entity: "Role",
    defaults: { roleid: "", role: "", status: "1" },
    fields: [
      { name: "roleid", label: "Role ID", type: "number", icon: "bi-hash", required: true },
      { name: "role", label: "Role Name", type: "text", pattern: "[A-Za-z ]+", patternMessage: "Use letters and spaces only.", icon: "bi-person-gear", required: true },
      statusField(),
    ],
  }
);

/** ?parent_id= of a child list, or null. */
function useParentId(): string | null {
  const id = useSearchParams().get("parent_id");
  return id && /^\d+$/.test(id) ? id : null;
}

// ---- Modules (sidebar entries) ------------------------------------------
const moduleForm = {
  endpoint: "/modules",
  listHref: `${CONSOLE_BASE}/modules`,
  childLists: true,
  entity: "Module",
  defaults: { moduleid: "", parent: "", name: "", url: "", position: "", icon: "", status: "1" },
  fields: [
    { name: "moduleid", label: "Module ID", type: "number" as const, icon: "bi-hash", required: true },
    {
      name: "parent",
      label: "Parent Module",
      type: "select" as const,
      icon: "bi-diagram-3",
      emptyOption: "No Parent (Top Level)",
      optionsFrom: {
        url: (v: Record<string, unknown>) => `/modules/options${v.id ? `?exclude_id=${v.id}` : ""}`,
        pick: (d: unknown) => toOptions((d as { parents: unknown }).parents),
      },
    },
    { name: "name", label: "Module Name", type: "text" as const, pattern: "[A-Za-z &]+", patternMessage: "Use letters, spaces and & only.", icon: "bi-type", required: true },
    { name: "url", label: "Page URL", type: "text" as const, icon: "bi-link-45deg", required: true, placeholder: "/module-url or #" },
    { name: "position", label: "Position", type: "number" as const, icon: "bi-sort-numeric-down", required: true },
    { name: "icon", label: "Icon (Bootstrap Icons)", type: "text" as const, icon: "bi-emoji-smile", required: true, placeholder: "bi bi-speedometer2", help: <a href="https://icons.getbootstrap.com/" target="_blank" rel="noopener noreferrer">Browse icons</a> },
    statusField(),
  ],
};

const modulesList = (parentId: string | null): ListConfig<Row> => ({
  endpoint: "/modules",
  query: parentId ? `parent_id=${parentId}` : undefined,
  backHref: parentId ? `${CONSOLE_BASE}/modules` : undefined,
  module: "/modules",
  title: parentId ? "Child Modules" : "Module Management",
  entity: "Module",
  // Create returns to the child list it was opened from.
  createHref: `${CONSOLE_BASE}/modules/create${parentId ? `?parent_id=${parentId}` : ""}`,
  editHref: (r) => `${CONSOLE_BASE}/modules/edit?id=${r.id}`,
  deletable: true,
  columns: [
    { key: "module_id", header: "Module ID" },
    { key: "name", header: "Module Name", render: (r) => <><i className={`bi ${String(r.icon).replace(/^bi\s+/, "")} me-2`} />{String(r.name)}</> },
    { key: "url", header: "Page URL" },
    { key: "position", header: "Position" },
    {
      key: "children_count",
      header: "Child Modules",
      render: (r) =>
        Number(r.children_count) > 0 ? (
          <Link href={`${CONSOLE_BASE}/modules?parent_id=${r.module_id}`} className="view">
            {String(r.children_count)} <i className="bi bi-arrow-right-short" />
          </Link>
        ) : (
          "—"
        ),
    },
  ],
});

const modulesCrud = makeCrud<Row>(modulesList(null), moduleForm);
/** Reads ?parent_id=: wrap in <Suspense>. */
export function ModulesCreate() {
  return <modulesCrud.Create parentId={useParentId()} />;
}
export const ModulesEdit = modulesCrud.Edit;

/** /admin/modules and /admin/modules?parent_id=2 (children). Wrap in <Suspense>. */
export function ModulesList() {
  const parent = useParentId();
  return <ResourceList<Row> key={parent ?? "root"} {...modulesList(parent)} />;
}

// ---- Menus (public website navigation) ----------------------------------
const PAGE_TYPES = [
  { value: "1", label: "Custom" },
  { value: "2", label: "Content" },
  { value: "3", label: "Document" },
];
const MENU_TYPES = [
  { value: "1", label: "Main Menu" },
  { value: "2", label: "Footer Menu" },
  { value: "3", label: "Main Menu & Footer Menu" },
];

const menusList = (parentId: string | null): ListConfig<Row> => ({
  endpoint: "/menus",
  query: parentId ? `parent_id=${parentId}` : undefined,
  backHref: parentId ? `${CONSOLE_BASE}/menus` : undefined,
  module: "/menus",
  title: parentId ? "Child Menus" : "Menu Management",
  entity: "Menu",
  // Create returns to the child list it was opened from.
  createHref: `${CONSOLE_BASE}/menus/create${parentId ? `?parent_id=${parentId}` : ""}`,
  editHref: (r) => `${CONSOLE_BASE}/menus/edit?id=${r.id}`,
  deletable: true,
  columns: [
    { key: "title", header: "Title" },
    { key: "url", header: "URL" },
    { key: "page_type_label", header: "Page Type" },
    { key: "menu_type_label", header: "Menu Type" },
    { key: "order_index", header: "Main Order", render: (r) => (String(r.menu_type_label).includes("Main") ? String(r.order_index) : "—") },
    { key: "footer_order", header: "Footer Order", render: (r) => (String(r.menu_type_label).includes("Footer") ? dash(r.footer_order) : "—") },
    {
      key: "children_count",
      header: "Child Menus",
      render: (r) =>
        Number(r.children_count) > 0 ? (
          <Link href={`${CONSOLE_BASE}/menus?parent_id=${r.id}`} className="view">
            {String(r.children_count)} <i className="bi bi-arrow-right-short" />
          </Link>
        ) : (
          "—"
        ),
    },
  ],
});

/**
 * Icons a child menu can show in the website's header drop-down (Bootstrap Icons).
 * Shown with the icon itself in a searchable list (search by name or icon class).
 */
const MENU_ICONS = ([
  ["bi-stars", "Stars (about / highlights)"],
  ["bi-info-circle", "Information"],
  ["bi-bank2", "Ministry / government"],
  ["bi-building", "Building / office"],
  ["bi-geo-alt", "Location / centres"],
  ["bi-map", "Map / States"],
  ["bi-people", "People / artists"],
  ["bi-person-badge", "Artist profile"],
  ["bi-person-plus", "Register / join"],
  ["bi-palette", "Palette / art forms"],
  ["bi-music-note-beamed", "Music"],
  ["bi-person-arms-up", "Dance"],
  ["bi-mask", "Theatre / drama"],
  ["bi-flower1", "Folk / tradition"],
  ["bi-brush", "Painting / craft"],
  ["bi-easel", "Easel / workshop"],
  ["bi-mortarboard", "Training / learning"],
  ["bi-briefcase", "Briefcase / opportunities"],
  ["bi-people-fill", "Partners / organisers"],
  ["bi-award", "Awards / recognition"],
  ["bi-calendar-event", "Calendar / events"],
  ["bi-megaphone", "Megaphone / announcements"],
  ["bi-bell", "Notifications"],
  ["bi-newspaper", "Newspaper / bulletin"],
  ["bi-images", "Photos / gallery"],
  ["bi-camera", "Camera"],
  ["bi-camera-video", "Video"],
  ["bi-play-circle", "Play / watch"],
  ["bi-file-earmark-text", "Document / publication"],
  ["bi-file-earmark-pdf", "PDF"],
  ["bi-download", "Downloads"],
  ["bi-journal-text", "Guidelines / notes"],
  ["bi-question-circle", "Question / FAQ"],
  ["bi-life-preserver", "Help"],
  ["bi-headset", "Support / helpdesk"],
  ["bi-envelope", "Email / contact"],
  ["bi-telephone", "Phone"],
  ["bi-chat-dots", "Feedback / chat"],
  ["bi-shield-check", "Policy / security"],
  ["bi-universal-access", "Accessibility"],
  ["bi-diagram-3", "Sitemap"],
  ["bi-link-45deg", "Link"],
  ["bi-box-arrow-up-right", "External link"],
] as const).map(([value, label]) => ({ value, label, icon: value }));

/** Same as Laravel's Str::slug for Latin text: "Sangeet Natak Akademi (SNA)" -> "sangeet-natak-akademi-sna". */
const slugify = (s: string) =>
  s.normalize("NFKD").replace(/[̀-ͯ]/g, "").toLowerCase()
    .replace(/@/g, "-at-").replace(/_/g, "-").replace(/[^a-z0-9\s-]/g, "").replace(/[\s-]+/g, "-").replace(/^-+|-+$/g, "");

/** Page Type Content with a /content/... URL (or none yet): the URL follows the title. */
const isContentPageUrl = (v: Values) => String(v.page_type) === "2" && (!v.url || /^\/?content\//i.test(String(v.url)));

const menusCrud = makeCrud<Row>(menusList(null), {
  endpoint: "/menus",
  listHref: `${CONSOLE_BASE}/menus`,
  childLists: true,
  entity: "Menu Item",
  // Content page: URL = /content/{title-slug}; the server makes it unique if needed.
  // A content menu on a page of its own (e.g. /about-us) keeps its URL when edited.
  derive: (v, ctx) => {
    if (String(v.page_type) !== "2" || (ctx.editing && !isContentPageUrl(v))) return v;
    return { ...v, url: `/content/${slugify(String(v.title ?? "")) || "page"}` };
  },
  defaults: { title: "", url: "", parent: "", description: "", icon: "", target: "_self", page_type: "", menu_type: "", ordering: "", status: "1" },
  fields: [
    // Letters (any script), digits, spaces and common punctuation (same rule as MenuController); no < > { } ; \ =.
    { name: "title", label: "Title", type: "text", pattern: "[\\p{L}\\p{M}\\p{N}\\s\\(\\)\\.,&'\\/:\\+!\\?#@%\"\\-]+", patternMessage: "Use letters, numbers, spaces and ( ) . , & ' - / : + ! ? # @ % \" only.", icon: "bi-type", required: true, maxLength: 100 },
    { name: "page_type", label: "Page Type", type: "select", icon: "bi-file-earmark", required: true, options: PAGE_TYPES, emptyOption: "Select Page Type" },
    {
      name: "url", label: "URL", type: "text", icon: "bi-link-45deg", required: true,
      // Content pages: built from the title (derive below), not typed.
      disabledIf: (v) => isContentPageUrl(v),
      help: "Page Type Content: /content/{title} is filled in from the title.",
    },
    {
      name: "parent",
      label: "Parent Menu",
      type: "select",
      icon: "bi-diagram-3",
      emptyOption: "No Parent (Top Level)",
      optionsFrom: {
        url: (v) => `/menus/options${v.id ? `?exclude_id=${v.id}` : ""}`,
        pick: (d) => toOptions((d as { parents: unknown }).parents, "title"),
      },
    },
    // Header mega menu text: for a child menu, the line under its title; for a main menu with
    // child menus, the introduction shown beside its links.
    {
      name: "description",
      label: "Description",
      type: "text",
      icon: "bi-card-text",
      maxLength: 120,
      placeholder: "e.g. Upcoming workshops by the ZCCs",
      help: "Header drop-down: shown under a child menu, or as the introduction of a main menu that has child menus.",
    },
    {
      name: "icon",
      label: "Icon",
      type: "select",
      icon: "bi-emoji-smile",
      options: MENU_ICONS,
      searchable: true,
      emptyOption: "Default icon",
      help: "Shown beside this menu in the header drop-down.",
    },
    {
      name: "target",
      label: "Target",
      type: "select",
      icon: "bi-box-arrow-up-right",
      required: true,
      options: [
        { value: "_self", label: "_self" },
        { value: "_blank", label: "_blank" },
      ],
    },
    { name: "menu_type", label: "Menu Type", type: "select", icon: "bi-menu-button-wide", required: true, options: MENU_TYPES, emptyOption: "Select Menu Type" },
    { name: "ordering", label: "Order (Main Menu)", type: "number", icon: "bi-sort-numeric-down", required: true, help: "Footer Menu order: use Manage Menu Ordering." },
    statusField(),
  ],
});
/** Reads ?parent_id=: wrap in <Suspense>. */
export function MenusCreate() {
  return <menusCrud.Create parentId={useParentId()} />;
}
export const MenusEdit = menusCrud.Edit;

export function MenusList() {
  const parent = useParentId();
  const { can } = useConsole();
  return (
    <ResourceList<Row>
      key={parent ?? "root"}
      {...menusList(parent)}
      // Drag-and-drop ordering of the public Main Menu / Footer Menu (/admin/menus/ordering).
      toolbarStart={
        !parent && can("/menus", "edit") ? (
          <Link href={`${CONSOLE_BASE}/menus/ordering`} className="border-btn rounded-2 d-inline-flex align-items-center">
            <i className="bi bi-arrow-down-up me-2" aria-hidden="true" /> Manage Menu Ordering
          </Link>
        ) : undefined
      }
    />
  );
}
