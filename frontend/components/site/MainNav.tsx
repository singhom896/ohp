// Header with the menu managed in the admin console: Administration -> Menus
// (Menu Type "Main Menu", ordered by "Order", active items only; a parent with
// child menus becomes a drop-down). Saving a menu refreshes it (CMS cache tag).
import { Suspense } from "react";
import { getMainMenu } from "@/lib/api/public";
import { mainNav, resolveMenuHref, type NavItem, type NavLink } from "@/lib/data/site-navigation";
import Navbar from "./Navbar";

async function LiveNavbar() {
  const menu = await getMainMenu();
  if (!menu.length) return <Navbar items={mainNav} />;

  const items: NavItem[] = menu.map((m, i) => {
    const external = m.target === "_blank";
    const children = m.children.flatMap((c): NavLink[] => {
      const href = resolveMenuHref(c.url);
      return href === null ? [] : [{
        label: c.title, href, external: c.target === "_blank",
        desc: c.description ?? undefined, icon: c.icon ?? undefined,
      }];
    });
    if (children.length) {
      return { id: `menu-${i}`, label: m.title, children, desc: m.description ?? undefined, icon: m.icon ?? undefined };
    }
    return { label: m.title, href: resolveMenuHref(m.url) ?? "/", external };
  });

  return <Navbar items={items} />;
}

export default function MainNav() {
  return (
    <Suspense fallback={<Navbar items={mainNav} />}>
      <LiveNavbar />
    </Suspense>
  );
}
