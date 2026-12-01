"use client";

// Art form + Sub art form selects of a GET filter form: the second list shows
// only the sub art forms of the chosen art form.
import { useState } from "react";

type Option = { id: number; name: string };
type Props = { artForms: Option[]; subArtForms: (Option & { parent_id: number })[]; artForm?: string; subArtForm?: string };

export default function ArtFormFilter({ artForms, subArtForms, artForm = "", subArtForm = "" }: Props) {
  const [form, setForm] = useState(artForm);
  const [sub, setSub] = useState(subArtForm);
  const subs = subArtForms.filter((s) => String(s.parent_id) === form);

  return (
    <>
      <label className="op-field">
        <span>Art form</span>
        <select name="art_form" value={form} onChange={(e) => { setForm(e.target.value); setSub(""); }}>
          <option value="">All art forms</option>
          {artForms.map((a) => <option key={a.id} value={a.id}>{a.name}</option>)}
        </select>
      </label>
      <label className="op-field">
        <span>Sub art form</span>
        <select name="sub_art_form" value={sub} onChange={(e) => setSub(e.target.value)} disabled={!subs.length}>
          <option value="">{!form ? "Select art form first" : subs.length ? "All sub art forms" : "No sub art forms"}</option>
          {subs.map((s) => <option key={s.id} value={s.id}>{s.name}</option>)}
        </select>
      </label>
    </>
  );
}
