# TAlgo-X — Trading Execution & Research Workstation

[![Release](https://img.shields.io/github/v/release/Jvkrog/TAlgo-X-Executable?label=release&color=22c55e)](https://github.com/Jvkrog/TAlgo-X-Executable/releases/latest)
[![Platform](https://img.shields.io/badge/platform-linux--x64%20%7C%20win--x64-22c55e)](#install)
[![Node](https://img.shields.io/badge/node-%E2%89%A518-22c55e)](#install)
[![License](https://img.shields.io/badge/license-proprietary-444)](#)

TAlgo-X is a Node.js trading platform for strategy execution, market-data handling, risk controls, persistence/recovery, backtesting, and operator tooling.

**This repository (`TAlgo-X-Executable`) is the compiled distribution.** Everything that runs — the CLI toolbox, the web dashboard, and every engine process — ships as a standalone binary (see [`MANIFEST-BIN.md`](MANIFEST-BIN.md)); there is no readable strategy/runtime source in this repo. The full, all-source `TAlgo-X` repository is private.

> **Important:** This is a research and engineering project, not financial advice. Trading can result in losses. Backtests and historical results do not guarantee future performance. Live execution depends on broker availability, network conditions, liquidity, and order handling.

## Requirements

If you're using `TAlgoX-Setup.exe`/`TAlgoX-Setup.run` (see below), none of this applies — it's fully self-contained, including its own Node runtime. These are only for the manual/scripted install path:

- Node.js 18 or later
- npm
- Git
- PM2 (installed as a project dependency)
- Kite Connect credentials for broker-backed data and live execution
- Optional Gemini API key for AI review/narration
- Telegram bot configuration if Telegram alerts are wanted

## Install

Linux and Windows binaries are published as **separate** [GitHub Releases](https://github.com/Jvkrog/TAlgo-X-Executable/releases) (tags ending `-linux` and `-win`), so fetching never pulls down the other platform's ~85-125MB files alongside your own. `fetch-binaries.sh`/`fetch-binaries.ps1` download only your platform's release, over plain HTTPS — no GitHub account, login, or `gh` CLI required (unlike `gh release download`, which calls GitHub's GraphQL API under the hood and needs an authenticated `gh` even for a public repo's public releases). Pick your OS below.

### Linux

**No command line at all?** Download `TAlgoX-Setup.run` from the [latest Linux release](https://github.com/Jvkrog/TAlgo-X-Executable/releases) instead, make it executable (`chmod +x TAlgoX-Setup.run`), and run it (`./TAlgoX-Setup.run`) — a normal self-extracting installer (pick a folder, it installs, symlinks `talgox`/`webdash` into `~/.local/bin`). Everything below is the manual/scripted path; skip to [Credentials and security](#credentials-and-security) if you used the installer.

```bash
git clone https://github.com/Jvkrog/TAlgo-X-Executable.git
cd TAlgo-X-Executable
bash scripts/fetch-binaries.sh      # downloads the latest release's compiled binaries into bin/
bash scripts/setup.sh               # installs the npm packages those binaries load at runtime (this also covers the talgox CLI's own dependencies)
```

`fetch-binaries.sh` grabs the newest Linux release by default; pass a tag (e.g. `bash scripts/fetch-binaries.sh v1.0.2`, with or without the `-linux` suffix) to pin a specific one. It only needs `curl`, which ships on virtually every Linux system — no GitHub login or `gh` CLI needed.

Then link the CLI/WebDash commands globally, once:

```bash
npm link
```

This makes `talgox` (the CLI toolbox) and `webdash` (the compiled WebDash binary) available as plain commands from anywhere, instead of `node toolbox.js` / `./bin/server`:

```bash
talgox      # interactive CLI toolbox
webdash     # starts the WebDash
```

The default WebDash port is `4790`; open `http://localhost:4790` on the same machine. The server also supports a `WEBDASH_PORT` environment override.

Didn't run `npm link`, or don't want it global? Run the binaries directly instead — `./bin/talgox` for the CLI, `./bin/server` for the WebDash, `./bin/engine`/`./bin/dualHedgeEngine` etc. for the other compiled engines, with the same environment variables their `.js` counterparts used.

**Building the Linux binaries yourself** — `bin/` is not committed to this repo (see [`MANIFEST-BIN.md`](MANIFEST-BIN.md) for why). This is a maintainer step, not part of installing — it needs a separate, private checkout of the all-source `TAlgo-X` repo as input:

```bash
NODE_BIN=/path/to/official/node bash scripts/build-binaries.sh /path/to/TAlgo-X
bash scripts/publish-release.sh vX.Y.Z   # publishes as tag vX.Y.Z-linux (Linux binaries only)
```

`NODE_BIN` must point at an official [nodejs.org](https://nodejs.org/dist/) Node build (not a distro/apt package — see the script's own comments) matching the target machine's CPU architecture; an official build's own binary is portable across Linux distros/glibc versions on that architecture, so the OS doesn't need to match exactly. `NODE_BIN` is used both to generate the SEA blob and as the donor binary injected with it — those two must be the exact same binary, or the resulting executable crashes instantly with no output.

**Building `TAlgoX-Setup.run` yourself** — also a maintainer step, run after `build-binaries.sh` above:

```bash
./installer/prepare-stage.sh    # assembles installer/stage/ from bin/, node_modules/, etc.
./installer/build-installer.sh  # packages it into installer/Output/TAlgoX-Setup.run
```

`publish-release.sh` picks it up automatically if present.

### Windows

Works on Windows 10 and 11, in PowerShell (5.1+, the version both ship with — no need to install PowerShell 7).

**No command line at all?** Download `TAlgoX-Setup.exe` from the [latest Windows release](https://github.com/Jvkrog/TAlgo-X-Executable/releases) instead — a normal installer (pick a folder, it installs, Start Menu shortcuts for the CLI and WebDash). Everything below is the manual/scripted path; skip to [Credentials and security](#credentials-and-security) if you used the installer.

```powershell
git clone https://github.com/Jvkrog/TAlgo-X-Executable.git
cd TAlgo-X-Executable
.\scripts\fetch-binaries.ps1    # add -Tag v1.0.2 to pin a specific release (Windows-only); no GitHub login needed
.\scripts\setup.ps1
```

Then link the CLI/WebDash commands globally, once:

```powershell
npm link
```

This makes `talgox` (the CLI toolbox) and `webdash` (the compiled WebDash binary) available as plain commands from anywhere, instead of `node toolbox.js` / `.\bin\server.exe`:

```powershell
talgox      # interactive CLI toolbox
webdash     # starts the WebDash
```

The default WebDash port is `4790`; open `http://localhost:4790` on the same machine. The server also supports a `WEBDASH_PORT` environment override.

Didn't run `npm link`, or don't want it global? Run the binaries directly instead — `.\bin\talgox.exe` for the CLI, `.\bin\server.exe` for the WebDash, `.\bin\engine.exe`/`.\bin\dualHedgeEngine.exe` etc. for the other compiled engines, with the same environment variables their `.js` counterparts used.

The `.exe` files are unsigned, so Windows SmartScreen will warn on first run — click "More info" → "Run anyway".

**Building the Windows binaries yourself** — maintainer step, needs a sibling `TAlgo-X` checkout, same idea as the Linux build:

```powershell
$env:NODE_BIN = "C:\path\to\node-v22.22.1-win-x64\node.exe"   # an official nodejs.org Windows build
.\scripts\build-binaries.ps1 -SrcRepo "C:\path\to\TAlgo-X"
.\scripts\publish-release.ps1 -Tag vX.Y.Z   # publishes as tag vX.Y.Z-win (Windows binaries only)
```

SEA binaries aren't cross-compilable — a working `.exe` must be built on an actual Windows machine, the same way a Linux binary must be built on Linux. Code-sign the `.exe` files separately if the unsigned SmartScreen warning isn't acceptable for your distribution.

## Credentials and security

Configure credentials through the supported CLI/WebDash credential workflows or environment configuration. Secrets and runtime tokens must remain outside version control.

- Do not commit `.env`, Kite API secrets/access tokens, Gemini API keys, or account credentials.
- WebDash uses a server-side PIN/session lock when `WEBDASH_PIN` is configured. On startup, it can prompt to set a PIN if one is missing; choosing a blank PIN explicitly leaves authentication disabled.
- **Set a WebDash PIN before exposing the dashboard to any network.** A PIN is an operator-access safeguard, not a substitute for network isolation.
- Keep the dashboard bound/reachable only where intended. Restrict cloud firewall/security-group rules; prefer localhost, an SSH tunnel, or a properly secured private network over direct public exposure.
- Never expose broker credentials to browser-side JavaScript or logs.
- Keep live and paper configuration clearly separated and verify the selected mode before starting an engine.

## Safe development workflow

1. Review the instrument, strategy, candle type, timeframe, and risk configuration.
2. Run the relevant backtest over more than one market regime; include realistic costs/slippage where available.
3. Validate in paper mode.
4. Exercise failure paths: WebSocket disconnect/reconnect, process restart, stale/missing data, rejected orders, and position recovery.
5. Inspect logs and compare persisted state with broker-side positions.
6. Enable live execution only after verifying the exact configuration and account.

Do not use a chart display, market-state profile, or AI narration as the sole basis for a live order. Changes to strategy, risk, order handling, or recovery should be tested independently of UI changes.

## Operational notes

- Hedge engines place real orders only in LIVE mode; PAPER mode simulates fills with the same flow. Restarting or deploying engines is always an operator action.
- **Coloured logs on every login (one-time setup per server)**, from the repository folder:
  ```bash
  echo "source $(pwd)/talgo-shell.sh" >> ~/.bashrc                          # makes `pm2 logs` the coloured viewer
  echo 'case $- in *i*) [ -z "$TMUX" ] && pm2 logs ;; esac' >> ~/.bashrc   # optional: show the logs automatically when you SSH in
  ```
  Open a new terminal afterwards. Ctrl+C leaves the log view and gives you the prompt; the second line only runs for interactive logins (not scripts or `scp`) and skips tmux. Remove that line from `~/.bashrc` to stop the auto-start. A second server needs the same setup on that server.
- Use `pm2 list` to inspect managed processes, `npm run logs` for coloured live logs, or `source talgo-shell.sh` from ~/.bashrc so plain `pm2 logs` shows them (`npm run logs -- zinc` to filter, `-n 40` for more history; `pm2 logs` shows the same logs without colour because PM2's .log files are kept plain), and the CLI/WebDash controls to manage engines.
- Each engine's trade/position journal is separate from the Market State Engine's database; this is an intentional failure boundary.
- The WebDash event bridge is optional for engine operation. A dashboard outage should not be interpreted as proof that an engine stopped; inspect PM2 and broker state.
- Kite access tokens expire and need to be refreshed according to Kite Connect's authentication lifecycle.
- Current support is centered on Kite Connect; do not assume another broker is supported without a separate adapter.

## Development principles

- **Deterministic execution:** trading decisions should be reproducible from the relevant market inputs, strategy configuration, and state.
- **Isolated runtime context:** instruments and hedge legs retain their own configuration/state.
- **Explicit risk handling:** entries, exits, limits, and recovery are runtime concerns, not dashboard presentation logic.
- **Observable behavior:** logs and persisted events should make decisions and failures inspectable.
- **Failure boundaries:** optional analytics, market profiling, and the dashboard should not become dependencies of order execution.
- **AI as an observer:** AI reviews describe evidence; they do not control live trading.

## Disclaimer

TAlgo-X is provided for research and educational purposes. It is not financial advice, does not guarantee profitability, and may contain defects. Live trading involves market, execution, liquidity, connectivity, and operational risks. You are responsible for reviewing code, validating configurations, and understanding the consequences before enabling live orders.
