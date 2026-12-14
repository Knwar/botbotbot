# Setting up Botbotbot on your Hermes device

A checklist for the computer where your Hermes already runs. When you are done,
your phone can reach Botbotbot over Tailscale and the team can run the live
checks. It takes about 30 minutes.

Steps marked **[depends on your device]** change with your answers to the
questions below. The team will tell you which variant to follow before you start.

Never paste a key, password or the contents of a `.env` file into a chat, a card
or an email. The checklist only ever asks you to hand back an address and a
status screen.

---

## Questions for you first (the PM asks these)

1. **Which operating system does the device run?** macOS, Linux (which one), or
   Windows. On a Mac: Apple chip or Intel?
2. **How is Hermes installed today?**
   - (a) in Docker (a container), or
   - (b) directly on the computer (installer, `pip` or `uv`).

   Either way: which Hermes version, and where its data folder is (usually
   `~/.hermes` for a direct install; for Docker, the folder or volume mounted at
   `/opt/data`).
3. **How should Botbotbot attach to your Hermes?**
   - **Take over (recommended, works today):** Botbotbot's stack runs Hermes
     itself, at the version the team has tested, using a copy of your current
     Hermes data. Your old Hermes is stopped so two don't run at once. You can
     go back by stopping the stack and starting your old Hermes again; its data
     is untouched.
   - **Keep yours running:** Botbotbot connects to the Hermes you already run.
     Not possible yet: the stack needs a change from the team first, and your
     Hermes must be a version with the approval fix the team needs.
4. **Which port does oMLX use on the Mac Studio?** It is shown in oMLX's
   settings. (We already know the model runs in oMLX on the Mac Studio; the
   exact model name is read from oMLX itself in step 1b.)
5. **Is this device always on, and is it already on the Tailscale network your
   phone uses?**
6. **What access will you give the team?** Only the Botbotbot address (enough
   to check it from the outside), or also a remote login to the device over
   Tailscale (needed to read logs and run the live checks there)?

---

## 1. Install what the stack needs  [depends on your device]

| Device | Install | Success looks like |
|---|---|---|
| macOS | Docker Desktop (docker.com) or OrbStack (orbstack.dev). Open it once so it finishes setting up. | In Terminal, `docker compose version` prints a version (2.24 or newer). |
| Linux | Docker Engine and the Compose plugin, from Docker's install guide for your distribution. Add yourself to the `docker` group, then log out and in. | `docker compose version` prints a version, without `sudo`. |
| Windows | Docker Desktop with WSL 2. Run every command below in the WSL (Ubuntu) terminal. | `docker compose version` prints a version inside WSL. |

Also needed on every device:

- **git**: `git --version` prints a version (on a Mac, the first run offers to
  install it; say yes).
- **Tailscale, on the device itself**, signed in to the same account as your
  phone and the Mac Studio. Hermes reaches your model on the Mac Studio through
  it. (The stack also brings its own Tailscale connection for your phone; that
  one is separate and comes in step 5.) If the device and the Mac Studio are
  on the same home network you could use the Mac Studio's local address
  instead, but Tailscale is the setup the team tests.
  Success: `tailscale status` on the device lists the Mac Studio.

## 1b. Let the device reach your model (on the Mac Studio)

Your model runs in oMLX on the Mac Studio, a different machine, so oMLX must
accept connections from other machines, not only from the Mac Studio itself.

1. On the Mac Studio, open oMLX's server settings and set the address it
   listens on to `0.0.0.0` (all networks) instead of `127.0.0.1` / `localhost`.
   Restart the oMLX server.
2. Find the Mac Studio's Tailscale name: Tailscale admin console › **Machines**,
   the Mac Studio's row (for example `mac-studio.tail1234.ts.net`).
3. On the Hermes device, run (with your name and oMLX's port):

   ```sh
   curl http://<mac-studio name>:<oMLX port>/v1/models
   ```

   Success: it prints a list that includes your Qwen model. Copy the model's
   `id` exactly as shown: it goes into `.env` in step 4. If it says
   "connection refused", oMLX is still listening on localhost only (redo 1);
   if it can't find the name, Tailscale is off on one of the two machines.

## 2. Get the code

```sh
git clone https://github.com/Knwar/botbotbot.git
cd botbotbot/deploy
```

Success: `ls` shows `compose.yaml` and `.env.example`.

## 3. Bring your Hermes data across  [depends on your device]

Only for **Take over** (question 3). Skip for **Keep yours running**: the team
will send the steps for that variant.

1. Stop your current Hermes so its data stops changing:
   - (a) Docker: `docker stop <your hermes container>`
     (`docker ps` lists the names). Success: `docker ps` no longer lists it.
   - (b) Direct install: stop the Hermes gateway the way you start it (close
     its window, or stop the background service you set up for it).
     Success: Hermes no longer answers in its chat apps.
2. Copy its data folder into the stack:
   - (a) Docker, data in a folder: `cp -a <that folder> data/hermes`
   - (a) Docker, data in a named volume: ask the team for the one-line copy command.
   - (b) Direct install: `cp -a ~/.hermes data/hermes`

   Success: `ls data/hermes` shows your `config.yaml` (and `.env`, sessions
   and so on).
3. **Tell the team you have an existing `config.yaml` and `.env`.** The stack
   only fills these in when they are missing, so your files need two things
   added before the first start: the API server settings and the approval
   settings Botbotbot relies on. The team will send exactly which lines to add
   (no keys travel in that message; the API key is made on your device).

Your original data folder stays as it was. To go back: `docker compose down`
in `botbotbot/deploy`, then start your old Hermes as before.

## 4. Fill in `.env`

```sh
cp .env.example .env
```

Open `deploy/.env` in a text editor and set:

| Value | What to put | Where it comes from |
|---|---|---|
| `MODEL_BASE_URL` | `http://<mac-studio name>:<oMLX port>/v1`, e.g. `http://mac-studio.tail1234.ts.net:8000/v1` | The same address that worked with `curl` in step 1b, ending in `/v1` (not `/v1/models`). |
| `MODEL_NAME` | The model's exact `id` | The list `curl …/v1/models` printed in step 1b (your Qwen model), copied character for character |
| `MODEL_API_KEY` | Leave empty unless oMLX asks for a key | oMLX's server settings |
| `TS_AUTHKEY` | The Tailscale auth key | Step 5 below |
| `COMPOSE_PROFILES=tailscale` | Remove the `#` in front of this line | Turns the Tailscale connection on |
| `TS_HOSTNAME` | The device's name on your tailnet; `botbotbot` is fine | Your choice; must not clash with another machine in your Tailscale admin |
| `TS_TAILNET` | Your tailnet's name, like `tail1234.ts.net` | Tailscale admin console › **DNS** › "Tailnet name" |

Leave the `CADDY_…` lines commented out. There is no Hermes API key to fill
in: the stack makes one on first start and keeps it in `data/hermes/.env`.

Success: `.env` has no empty value except `MODEL_API_KEY`, and
`git status` does **not** list `.env` (it is ignored, so it can never be
uploaded).

## 5. Make the Tailscale auth key

In the Tailscale admin console (login.tailscale.com), on the account your phone
uses:

1. **DNS** page: check **MagicDNS** is on, and under **HTTPS Certificates**
   click **Enable**. Without this the address has no valid certificate and the
   app will refuse it.
2. **Settings › Keys › Generate auth key**: leave *Reusable* off, *Ephemeral*
   off, turn *Pre-approved* on if your tailnet asks to approve new devices.
   Click **Generate key**.
3. Copy the key (it starts with `tskey-auth-`) straight into `TS_AUTHKEY` in
   `.env`. It is shown once; don't save it anywhere else.

Success: the key is in `.env`. It is used only for the first login; after
that, the stack remembers the device and the key can expire.

## 6. Start the stack

```sh
docker compose up -d --wait
```

The first start downloads and builds for a few minutes.

Success:

- The command ends without an error (it waits until everything is healthy).
- `docker compose ps` shows `hermes`, `companion`, `ntfy` and `tailscale` as
  **running (healthy)**, and `hermes-init` as **exited (0)**.
- In the Tailscale admin console › **Machines**, a machine named your
  `TS_HOSTNAME` appears as connected.
- On your phone, with Tailscale on, open
  `https://<TS_HOSTNAME>.<TS_TAILNET>/healthz` in the browser. It shows
  `{"status":"ok"}` with a padlock (no certificate warning). The very first
  visit can take up to a minute while the certificate is issued.

If something is not healthy: `docker compose logs <service name>` shows why.
Send the team the last lines of that output after checking they contain no key
(they shouldn't).

## 7. Give the team access and hand back  [depends on your device]

Send the team:

1. **The address**: `https://<TS_HOSTNAME>.<TS_TAILNET>/`
   (for example `https://botbotbot.tail1234.ts.net/`).
2. **A screenshot or copy of `docker compose ps`.**
3. **Access**, per your answer to question 6:
   - *Address only:* Tailscale admin console › **Machines** › the Botbotbot
     machine › **⋯ › Share…**, and invite the email the team gives you.
     Success: the team confirms they can open `/healthz`.
     To undo: remove the share on the same screen.
   - *Remote login as well:* turn on Tailscale SSH (or your usual SSH) for
     the device itself, share that machine the same way, and allow the team's
     account in your tailnet's access rules. The team sends the exact rule to
     paste. To undo: remove the share and the rule.

Do not send: `.env`, anything from `data/`, the auth key, or any key from your
model or Hermes.

---

## For the team

- Built against `deploy/` from the "Compose v0 stack" card (commit 792af6a).
  Image digests in `compose.yaml` are still placeholders; the user can't
  start the stack until P0-8 pins them.
- **Take over** needs the existing `data/hermes/config.yaml` and `.env` merged
  by hand: `hermes-init` skips both when present, so `API_SERVER_ENABLED/HOST/PORT/KEY`
  and the baseline `approvals` block are not added. A merge step (or seed.sh
  appending missing API_SERVER_* lines) would remove that hand-off.
- **Keep yours running** is not supported by `compose.yaml`: `HERMES_URL`
  and the `./data/hermes` mount are fixed, and `hermes` always starts. It would
  need a profile that drops `hermes`/`hermes-init`, an overridable
  `HERMES_URL` (`host.docker.internal:8642` for a direct install, or a
  shared network for a Docker one) and an overridable data path, plus the
  user's Hermes at a version with #98728.
  (`host.docker.internal` on Linux would also need
  `extra_hosts: ["host.docker.internal:host-gateway"]`.)
- **Model on another machine.** The model is oMLX on the user's Mac Studio,
  reached over the tailnet (as in `evals/.env.example`). The `hermes`
  container must make provider calls to a MagicDNS name / 100.x (CGNAT)
  address through the host's tailscaled; the stack's own `tailscale` sidecar
  is userspace and does not route for other containers. To check on the live
  boot, and note on the Compose card if either blocks it:
  - whether `security.allow_private_urls: false` (spec §2) also guards the
    model provider's `base_url`, or only web tools. If it guards the provider,
    the 100.x address is refused.
  - whether the container resolves the MagicDNS name (Docker Desktop and
    OrbStack forward to the host resolver; Linux Docker with systemd-resolved
    may not). Fallback: the Mac Studio's 100.x IP in `MODEL_BASE_URL`.
  - in-container reachability: `docker compose exec hermes python3 -c
    "import os,urllib.request as u; print(u.urlopen(os.environ['MODEL_BASE_URL']+'/models').status)"`
    → `200`.
