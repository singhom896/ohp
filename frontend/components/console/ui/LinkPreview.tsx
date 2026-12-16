// Preview of a Performance Link while the profile form is being filled:
// YouTube / Vimeo / public Facebook videos play here, video files too; any other page is shown
// as a card that opens it (most sites do not allow being embedded).

type Preview = { kind: "embed" | "file" | "page"; src: string; host: string; portrait?: boolean };

/** Address of a Facebook video as its player wants it, or null when the link is not a video. */
function facebookVideo(url: URL, host: string): string | null {
  if (host === "fb.watch") return url.pathname.length > 1 ? `https://fb.watch${url.pathname}` : null;
  const path = url.pathname;
  const id = /^\/(watch\/?|video\.php)$/.test(path) ? url.searchParams.get("v") : null;
  if (id && /^\d+$/.test(id)) return `https://www.facebook.com/watch/?v=${id}`;
  return /^\/(reel\/\d+|share\/[rv]\/[\w-]+|[^/]+\/videos\/([^/]+\/)?\d+)\/?$/.test(path) ? `https://www.facebook.com${path}` : null;
}

/** Null until the text is a complete https:// address. */
export function previewOf(value: string): Preview | null {
  let url: URL;
  try {
    url = new URL(value.trim());
  } catch {
    return null;
  }
  const host = url.hostname.toLowerCase().replace(/^(www|m|music)\./, "");
  if (url.protocol !== "https:" || !/^[^.]+(\.[^.]+)*\.[a-z]{2,}$/.test(host)) return null;

  if (host === "youtube.com" || host === "youtu.be" || host === "youtube-nocookie.com") {
    const id = host === "youtu.be" ? url.pathname.slice(1).split("/")[0] : url.searchParams.get("v") ?? /^\/(?:embed|shorts|live)\/([^/]+)/.exec(url.pathname)?.[1];
    if (id && /^[\w-]{11}$/.test(id)) return { kind: "embed", src: `https://www.youtube-nocookie.com/embed/${id}?rel=0`, host };
  }
  if (host === "vimeo.com") {
    const id = /^\/(\d+)/.exec(url.pathname)?.[1];
    if (id) return { kind: "embed", src: `https://player.vimeo.com/video/${id}`, host };
  }
  if (host === "facebook.com" || host === "fb.watch") {
    const video = facebookVideo(url, host);
    const portrait = /^\/(reel|share\/r)\//.test(url.pathname);
    if (video) return { kind: "embed", src: `https://www.facebook.com/plugins/video.php?href=${encodeURIComponent(video)}&show_text=false${portrait ? "&width=270" : ""}`, host, portrait };
  }
  return { kind: /\.(mp4|webm)$/i.test(url.pathname) ? "file" : "page", src: url.href, host };
}

export default function LinkPreview({ url, label }: { url: string; label: string }) {
  const p = previewOf(url);
  if (!p) return <p className="lp-empty"><i className="bi bi-play-btn" aria-hidden="true" /> The preview appears here once the link is filled.</p>;
  return (
    <div className="lp">
      {p.kind === "embed" && (
        <div className={`lp-video${p.portrait ? " is-portrait" : ""}`}><iframe src={p.src} title={`${label} preview`} loading="lazy" referrerPolicy="strict-origin-when-cross-origin" allow="encrypted-media; picture-in-picture; fullscreen" allowFullScreen /></div>
      )}
      {p.kind === "file" && <div className="lp-video"><video src={p.src} controls preload="metadata" aria-label={`${label} preview`} /></div>}
      <a href={url.trim()} target="_blank" rel="noopener noreferrer" className="lp-open">
        <i className={`bi ${p.kind === "page" ? "bi-globe2" : "bi-play-btn-fill"}`} aria-hidden="true" />
        <span><b>{p.host}</b><small>{url.trim()}</small></span>
        <em>Open <i className="bi bi-box-arrow-up-right" aria-hidden="true" /><span className="visually-hidden"> {label} in a new tab</span></em>
      </a>
    </div>
  );
}
