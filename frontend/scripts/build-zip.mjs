// npm run build:zip
// Builds the site and packs it into ohp-frontend.zip: a server needs only
// Node.js to run it (no npm install, no internet). On the server:
//   unzip, then:  node server.js        (PORT=3000 by default)
import { spawnSync } from "node:child_process";
import { cpSync, existsSync, rmSync, writeFileSync } from "node:fs";
import path from "node:path";

const root = process.cwd();
const out = path.join(root, ".next", "standalone");
const zip = path.join(root, "ohp-frontend.zip");

function run(cmd, args) {
  const r = spawnSync(cmd, args, { stdio: "inherit" });
  if (r.status !== 0) process.exit(r.status ?? 1);
}

rmSync(out, { recursive: true, force: true });
run(process.execPath, [path.join(root, "node_modules", "next", "dist", "bin", "next"), "build"]);
if (!existsSync(path.join(out, "server.js"))) {
  console.error('No .next/standalone/server.js: check output: "standalone" in next.config.ts.');
  process.exit(1);
}

// Files next build leaves out of the standalone folder.
cpSync(path.join(root, "public"), path.join(out, "public"), { recursive: true });
cpSync(path.join(root, ".next", "static"), path.join(out, ".next", "static"), { recursive: true });
if (existsSync(path.join(root, ".env.production.local"))) {
  cpSync(path.join(root, ".env.production.local"), path.join(out, ".env.production.local"));
} else {
  console.warn("Warning: .env.production.local not found; set OHP_API_URL on the server.");
}
writeFileSync(path.join(out, "start.cmd"), "@echo off\r\nif \"%PORT%\"==\"\" set PORT=3000\r\nnode server.js\r\n");
writeFileSync(path.join(out, "start.sh"), "#!/bin/sh\ncd \"$(dirname \"$0\")\"\nPORT=${PORT:-3000} exec node server.js\n");

rmSync(zip, { force: true });
// tar ships with Windows 10+ and every Linux; -a picks zip from the file name.
const tar = process.platform === "win32" ? path.join(process.env.SystemRoot || "C:\\Windows", "System32", "tar.exe") : "tar";
run(tar, ["-a", "-c", "-f", zip, "-C", out, "."]);
console.log(`\nReady: ${zip}\nOn the server: unzip, then run "node server.js" (or start.cmd / start.sh).`);
