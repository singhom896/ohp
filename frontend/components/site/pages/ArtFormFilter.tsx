"use client";

// Art form + Sub art form selects of a GET filter form: the second list shows
// only the sub art forms of the chosen art form. Both are searchable, A-Z.
import { useState } from "react";
import SearchSelect from "@/components/common/SearchSelect";

type Option = { id: number; name: string };
type Props = { artForms: Option[]; subArtForms: (Option & { parent_id: number })[]; artForm?: string; subArtForm?: string };

const opts = (rows: Option[]) => rows.map((r) => ({ value: r.id, label: r.name }));

export default function ArtFormFilter({ artForms, subArtForms, artForm = "", subArtForm = "" }: Props) {
  const [form, setForm] = useState(artForm);
  const [sub, setSub] = useState(subArtForm);
  const subs = subArtForms.filter((s) => String(s.parent_id) === form);

  return (
    <>
      <div className="op-field">
        <span>Art form</span>
        <SearchSelect name="art_form" ariaLabel="Art form" placeholder="All art forms" value={form}
          onChange={(v) => { setForm(v); setSub(""); }} options={opts(artForms)} />
      </div>
      <div className="op-field">
        <span>Sub art form</span>
        <SearchSelect name="sub_art_form" ariaLabel="Sub art form" value={sub} onChange={setSub} options={opts(subs)} disabled={!subs.length}
          placeholder={!form ? "Select art form first" : subs.length ? "All sub art forms" : "No sub art forms"} />
      </div>
    </>
  );
}
