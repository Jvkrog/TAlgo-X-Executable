# Compiled binaries

The files below are compiled, standalone executables (Node Single
Executable Applications). Each embeds a copy of the Node runtime plus the
bundled, minified code of the listed entrypoint — there is no `.js` source
for these in this repo, and none of the shared library code they pull in
(`strategies/`, `hedge/`, `core/`, `gates/`, `riskObserver/`, `scanner/`,
`ai/`, `data/`, `indicators/`, `utils/`) ships as loose `.js` either —
every entrypoint that imports it, including the `talgox` CLI itself, is
compiled, so none of them need it on disk.

| Binary (Linux)                | Binary (Windows)              | Replaces                   |
|--------------------------------|--------------------------------|-----------------------------|
| `bin/server`                   | `bin/server.exe`               | `webdash/server.js`         |
| `bin/dualHedgeEngine`           | `bin/dualHedgeEngine.exe`       | `dualHedgeEngine.js`        |
| `bin/dualBiasHedgeEngine`       | `bin/dualBiasHedgeEngine.exe`   | `dualBiasHedgeEngine.js`    |
| `bin/gapCaptureEngine`          | `bin/gapCaptureEngine.exe`      | `gapCaptureEngine.js`       |
| `bin/engine`                   | `bin/engine.exe`               | `engine.js`                 |
| `bin/scannerService`           | `bin/scannerService.exe`       | `scannerService.js`         |
| `bin/talgox`                   | `bin/talgox.exe`               | `toolbox.js` (the CLI)      |
| `bin/node`                     | `bin/node.exe`                 | *(not a TAlgo-X file — see below)* |

`bin/node`/`bin/node.exe` is different from the rest of this table: it's a
plain, unmodified copy of the official Node.js runtime used as the SEA
"donor" to build everything else here — not a compiled TAlgo-X entrypoint,
no bundled code, nothing proprietary (Node.js is MIT-licensed and
freely redistributable). It ships because PM2's own background daemon
(`node_modules/pm2/lib/Client.js`'s `launchDaemon`) spawns itself with
`which('node') || process.execPath`; inside any of the *compiled* binaries
above, `process.execPath` is that binary itself, not a general-purpose
Node you can hand an arbitrary script path to run — so without a real
`node`/`node.exe` resolvable on `PATH`, PM2 can never actually launch its
daemon, and anything that calls `pm2.connect()` (`talgox`, `webdash`) hangs
forever at "Connecting to PM2...". `utils/pm2Target.js` (in the private
TAlgo-X repo) prepends `bin/`'s folder to `PATH` at startup specifically so
PM2's own `which('node')` check finds this file. If you fetch/copy the
binaries manually rather than via `fetch-binaries.sh`/`.ps1` or the
installers, make sure this file comes along too, in the same `bin/` folder.

`engine`, `dualHedgeEngine`, `dualBiasHedgeEngine`, `gapCaptureEngine` and
`scannerService` are picked up automatically by `utils/pm2Target.js` — the
`talgox` CLI (and `webdash`'s own restart/deploy routes) prefer the
compiled binary over the `.js` source whenever one exists, so PM2 launches
work identically whether you're running from this distribution or from a
full source checkout. `hedgePairEngine.js`/`priceMaHedgeEngine.js` and a
few other private-core-only files are a separate case: they're not part
of this distribution at all (nor of the plain TAlgo-X source repo) — the
features they back report "Under development" when missing, by design.

Each platform's binaries are published as assets on their **own** GitHub
Release — a `-linux`-tagged release for the Linux binaries, a `-win`-tagged
one for Windows — so fetching one platform never pulls down the other's
~85-125MB files too. `fetch-binaries.sh` only ever looks at `-linux` tags;
`fetch-binaries.ps1` only ever looks at `-win` ones.

## Getting the binaries

They are **not** committed to this repo — they're published as assets on
[GitHub Releases](https://github.com/Jvkrog/TAlgo-X-Executable/releases)
instead, to avoid Git LFS (which needs an S3-backed upload some networks
block) and GitHub's 100MB plain-file limit.

- To just **run** them: `bash scripts/fetch-binaries.sh` (Linux) or
  `.\scripts\fetch-binaries.ps1` (Windows) — downloads the latest release's
  assets for your platform into `bin/`; pass a tag (`v1.0.2`, with or
  without its `-linux`/`-win` suffix) for a specific release. With no tag
  given, each script asks the public releases API for the newest release
  carrying its own platform's suffix (GitHub's own "latest release" can't be
  used directly here, since it tracks one single latest release overall,
  Linux or Windows, whichever was published most recently). These use plain
  HTTPS against GitHub's direct release-asset URLs and need no GitHub
  account, login, or `gh` CLI — unlike `gh release download`, which calls
  the GraphQL API and requires an authenticated `gh` even for a public
  repo's public releases.
- To **rebuild** them (e.g. after changing the engines): `bash
  scripts/build-binaries.sh` (or `.\scripts\build-binaries.ps1` on Windows)
  — this wipes `bin/` first, so a leftover binary from the other platform's
  build can never ride along — then `bash scripts/publish-release.sh
  vX.Y.Z` (or the `.ps1` equivalent) to publish a new tagged release
  (`vX.Y.Z-linux` / `vX.Y.Z-win` respectively). Publishing is a write
  operation and does need the `gh` CLI, authenticated (`gh auth login`,
  once) — that part is for maintainers only, not installers.

## Running them

1. `bash scripts/setup.sh` once, to install the npm packages these binaries
   load at runtime (express, ws, axios, dotenv, sqlite3, pm2) — these are
   ordinary open-source packages, not embedded, and must sit in `node_modules`
   next to the binary.
2. Run a binary exactly like you'd run its `.js` counterpart, e.g.
   `./bin/dualHedgeEngine` (same env vars, same PM2 `script:`/`interpreter: "none"`
   entry) instead of `node dualHedgeEngine.js`.

## Platform

Built on x86_64 Linux using an official nodejs.org Node build as the donor
(see `scripts/build-binaries.sh`'s `NODE_BIN`). Official nodejs.org builds
target a broad/old glibc baseline, so the resulting binaries run across
Linux distros and glibc versions on a matching **CPU architecture** — the
OS/distro itself does not need to match the build machine. A different
CPU architecture (e.g. ARM64) or a Windows target needs its own build with
a matching donor, via `scripts/build-binaries.sh`.

## What this does and doesn't hide

Every entrypoint that imports the shared strategy/hedge/core/etc. library
is now compiled — including `talgox` itself, which is why none of that
library ships as plain `.js` here anymore. What's still genuinely absent
from this distribution, by design, is anything behind
`hedgePairEngine.js`/`priceMaHedgeEngine.js` and the handful of other
private-core-only files `TAlgo-X`'s own `.gitignore` keeps out of even the
plain source repo (they live in a separate, more-restricted private repo,
synced in only for maintainers who have access) — those features report
"Under development" rather than running, here or in a plain source
checkout without them.

One deliberate, narrow exception: `indicators/rangeBars.js` ships here as
plain `.js`, unlike the rest of `indicators/` (which is compiled into
`bin/server` like everything else). WebDash's `/rangeBars.js` route reads
this one file fresh off disk on every request and sends its *source* to
the browser as-is (`webdash/server.js`'s `app.get("/rangeBars.js", ...)`)
— range-bar charting runs client-side, in the user's own browser, so this
was always effectively public the moment anyone loads the chart panel,
compiled distribution or not. Dropping the whole `indicators/` folder
earlier broke this route (`ENOENT: ... indicators/rangeBars.js`) since it's
read dynamically rather than `require()`'d, so esbuild never bundles it in
— if you ever see that same ENOENT pattern for some other file, it means
something else reads it the same way and needs the same treatment.
