# Setting up Botbotbot on your Hermes device

A checklist for the computer where your Hermes already runs (most likely your
Raspberry Pi). When you are done, your phone can reach Botbotbot over Tailscale
and the team can run the live checks. It takes about 30 minutes.

Every step says what to type or which screen to open, and what you should see
when it worked. If you see something else, stop and send the team what you
saw. Steps marked **[depends on step 1]** or **[depends on step 2]** have a
variant for each answer you find there.

**What you will have at the end:** Botbotbot running on that computer, an
address your phone can open (only while your phone is on your Tailscale
network), and a notification login for your phone. You hand the team the
address and a Tailscale share (step 12); you never hand over a password.

**You need:** about 30 minutes (plus waiting for downloads), the Tailscale
admin console open in a browser, and a way to type commands on the device
(sitting at it, or `ssh`).

Never paste a key, password or the contents of a `.env` file into a chat, a card
or an email. The checklist only ever asks you to hand back an address and a
status screen.

---

## Answered

What you told us, and the defaults this checklist follows:

1. **Operating system:** Linux, probably the Raspberry Pi. Step 1 confirms it,
   and checks whether the Pi is 64-bit.
2. **How Hermes is installed:** not sure yet. Step 2 shows you how to tell.
3. **Take over or keep yours:** we go with **take over**. Botbotbot's stack
   runs Hermes itself, at the version the team has tested, using a copy of your
   current Hermes data. Your old Hermes is stopped so two don't run at once.
   It can be undone: stop the stack and start your old Hermes again; its data
   is untouched.
   (*Keep yours running*, where Botbotbot connects to the Hermes you already
   run, needs work from the team first, so it isn't in this checklist.)
4. **Always on and on your Tailscale network:** yes.
5. **Access for the team:** only Botbotbot's address. A remote login to the
   device can be added later if the live checks need to read its logs.
6. **oMLX port on the Mac Studio:** not known yet. Step 3 finds it.

---

## 1. Check which device and system this is

On the device, in a terminal:

```sh
uname -m
cat /etc/os-release
```

The Pi must run a **64-bit** system: Hermes and the other parts are only made
for 64-bit. `uname -m` tells you which one you have:

- It prints **`aarch64`**: 64-bit. This is what you want. Carry on.
- It prints **`armv7l`** (or `armv6l`): 32-bit. **Stop here and tell the
  team.** Nothing in this checklist will work on it. The Pi needs the 64-bit
  Raspberry Pi OS instead. Installing it erases the Pi's memory card, your
  Hermes data included, so don't do it on your own: the team will plan it with
  you, saving your Hermes data first.
- It prints **`x86_64`**: not a Pi but a regular PC. Fine too, carry on.
- `cat /etc/os-release` shows the system's name on the `PRETTY_NAME` line, for
  example `Debian GNU/Linux 12 (bookworm)`. Send the team that line and the
  `uname -m` answer.

## 2. Find out how your Hermes is installed

Run these on the device, one at a time:

| Command | If you see… | It means |
|---|---|---|
| `docker ps` | a line whose name or image mentions `hermes` | **Docker install (a).** Note the name in the last column. |
| `which hermes` | a path like `/home/you/.local/bin/hermes` | **Direct install (b).** |
| `systemctl list-units --all \| grep -i hermes` (also try `systemctl --user list-units --all \| grep -i hermes`) | a line like `hermes-gateway.service … running` | **Direct install (b), running as a background service.** Note the name. |
| `ls ~/.hermes` | `config.yaml`, `.env` and other files | Hermes's data folder for a direct install. |

If `docker ps` says "command not found" or "permission denied", Docker isn't
set up yet: that's fine, step 4 installs it. Answer with the other commands.

If more than one line matches, or none does, send the team the outputs (they
contain no keys) and wait.

For a Docker install, also find where its data lives:

```sh
docker inspect <the name from docker ps> --format '{{range .Mounts}}{{.Source}} -> {{.Destination}}{{"\n"}}{{end}}'
```

The line ending in `-> /opt/data` shows the folder (or volume) with your Hermes
data. Note it for step 7.

## 3. Let the device reach your model (on the Mac Studio)

Your model runs in oMLX on the Mac Studio, a different machine, so oMLX must
accept connections from other machines, not only from the Mac Studio itself.

1. **On the Mac Studio**, open oMLX's server settings and set the address it
   listens on to `0.0.0.0` (all networks) instead of `127.0.0.1` / `localhost`.
   Restart the oMLX server.
2. **Find oMLX's port**, on the Mac Studio. It's shown in the same settings.
   If not, run in Terminal on the Mac Studio:

   ```sh
   lsof -iTCP -sTCP:LISTEN -n -P | grep -i mlx
   ```

   Success: a line ending in something like `*:8000 (LISTEN)`. The number
   after the colon is the port, and `*` means it now listens on all networks.
   If it shows `127.0.0.1:8000` instead, step 1 hasn't taken effect yet.
3. **Find the Mac Studio's Tailscale name:** Tailscale admin console ›
   **Machines**, the Mac Studio's row (for example
   `mac-studio.tail1234.ts.net`). On the device, `tailscale status` lists it
   too. Success: the Mac Studio shows in that list.
4. **On the Hermes device**, run (with that name and port):

   ```sh
   curl http://<mac-studio name>:<oMLX port>/v1/models
   ```

   Success: it prints a list that includes your Qwen model. Copy the model's
   `id` exactly as shown: it goes into `.env` in step 8. If it says
   "connection refused", oMLX is still listening on localhost only (redo 1);
   if it can't find the name, Tailscale is off on one of the two machines.

## 4. Install Docker and git  [depends on step 1]

On Raspberry Pi OS or Debian, Docker's own install script is the supported way:

```sh
curl -fsSL https://get.docker.com | sh
sudo usermod -aG docker $USER
sudo apt-get install -y git
```

Then log out and back in (or restart the Pi), so the second line takes effect.
If step 1 showed a system that isn't Raspberry Pi OS, Debian or Ubuntu, ask the
team before running these: the last line differs (Fedora uses `dnf`).

Success:

- `docker compose version` prints a version (2.24 or newer), without `sudo`.
- `git --version` prints a version.

If Docker was already installed (your Hermes runs in it), the first line just
updates it. Tailscale is already on the device, so nothing to add there.

## 5. Get the code

```sh
git clone https://github.com/Knwar/botbotbot.git
cd botbotbot/deploy
```

Success: `ls` shows `compose.yaml` and `.env.example`.

## 6. Stop your current Hermes  [depends on step 2]

So its data stops changing while you copy it:

- **Docker install:** `docker stop <the name from step 2>`.
  Success: `docker ps` no longer lists it.
- **Direct install, as a service:** `sudo systemctl stop <the name from step 2>`
  (or `systemctl --user stop <name>` if you found it with `--user`).
  Success: `systemctl status <name>` says `inactive (dead)`.
- **Direct install, started by hand:** close its terminal window, or press
  Ctrl+C in it. Success: Hermes no longer answers in its chat apps.

Also stop it from starting again on its own, or two Hermes will run after the
next restart: `docker update --restart=no <name>` for Docker, or
`sudo systemctl disable <name>` for a service.

## 7. Copy your Hermes data into the stack  [depends on step 2]

In `botbotbot/deploy`, first make the `data` folder (a fresh copy of the code
doesn't have it):

```sh
mkdir -p data
```

Don't create `data/hermes` yourself: the copy below makes it. Then:

- **Direct install:** `cp -a ~/.hermes data/hermes`
- **Docker install:** use the path step 2 showed before `-> /opt/data`. It is
  either a folder like `/home/you/hermes-data`, or a volume path like
  `/var/lib/docker/volumes/hermes_data/_data`. Either way:
  `sudo cp -a <that path> data/hermes`

Success: `ls -a data/hermes` shows your `config.yaml` and `.env` (and sessions
and so on) directly, not inside another folder.

Then **tell the team you've copied an existing `config.yaml` and `.env`**. The
stack only fills these in when they are missing, so your files need two things
added before the first start: the settings that let Botbotbot talk to Hermes,
and the approval settings Botbotbot relies on. The team sends exactly which
lines to add. No keys travel in that message: the one key needed is made on
your device.

Your original data folder stays as it was. To go back at any time:
`docker compose down` in `botbotbot/deploy`, then start your old Hermes as
before (and re-enable it: `docker update --restart=unless-stopped <name>` or
`sudo systemctl enable --now <name>`).

## 8. Fill in `.env`

```sh
cp .env.example .env
nano .env
```

Set:

| Value | What to put | Where it comes from |
|---|---|---|
| `MODEL_BASE_URL` | `http://<mac-studio name>:<oMLX port>/v1`, e.g. `http://mac-studio.tail1234.ts.net:8000/v1` | The address that worked with `curl` in step 3, ending in `/v1` (not `/v1/models`) |
| `MODEL_NAME` | The model's exact `id` | The list `curl …/v1/models` printed in step 3 (your Qwen model), copied character for character |
| `MODEL_API_KEY` | Leave empty unless oMLX asks for a key | oMLX's server settings |
| `TS_AUTHKEY` | The Tailscale auth key | Step 9 |
| `COMPOSE_PROFILES=tailscale` | Already set in the template: leave it | The Tailscale connection is on by default. To use Caddy instead (unsupported), change it to `caddy`, fill in the `CADDY_…` lines and set `PUBLIC_URL=https://<CADDY_DOMAIN>` (see the Caddy section of `deploy/README.md`) |
| `NTFY_COMPANION_PASSWORD` | A password you make up: 32 letters and digits | Run `LC_ALL=C tr -dc 'A-Za-z0-9' </dev/urandom \| head -c 32; echo`, copy what it prints. This is the one account allowed to send you notifications. You never type it anywhere else |
| `TS_HOSTNAME` | Botbotbot's name on your tailnet; `botbotbot` is fine | Your choice; must not clash with another machine in your Tailscale admin (so not the Pi's own name) |
| `TS_TAILNET` | Your tailnet's name, like `tail1234.ts.net` | Tailscale admin console › **DNS** › "Tailnet name" |

Leave the `CADDY_…` lines commented out (unless you switch to Caddy). There is no Hermes key to fill in:
the stack makes one on first start and keeps it in `data/hermes/.env`.

Save with Ctrl+O, Enter, then Ctrl+X.

Success: `.env` has no empty value except `MODEL_API_KEY`, and
`git status` does **not** list `.env` (it is ignored, so it can never be
uploaded).

## 9. Make the Tailscale auth key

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
that, the stack remembers its connection and the key can expire.

## 10. Start the stack

```sh
docker compose up -d --wait
```

The first start downloads and builds for a while (on a Pi, up to 15 minutes).

Success:

- The command ends without an error (it waits until everything is healthy).
- `docker compose ps -a` shows `hermes`, `companion`, `ntfy` and `tailscale` as
  **running (healthy)**, and `hermes-init` and `ntfy-init` as **exited (0)**.
  (`exited (0)` is right for those two: they do their one job and stop.)
- In the Tailscale admin console › **Machines**, a machine named your
  `TS_HOSTNAME` appears as connected (next to the Pi, which stays listed under
  its own name).
- On your phone, with Tailscale on, open
  `https://<TS_HOSTNAME>.<TS_TAILNET>/healthz` in the browser. It shows
  `{"status":"ok"}` with a padlock (no certificate warning). The very first
  visit can take up to a minute while the certificate is issued.

If something is not healthy: `docker compose logs <service name>` shows why.
Send the team the last lines of that output after checking they contain no key
(they shouldn't). A message with `exec format error` or `no matching manifest`
means a part isn't available for the Pi's chip yet: send it to the team.

Then ask Botbotbot to check itself:

```sh
docker compose exec companion companion doctor
```

Success: every line starts with `OK`. A line starting with `SKIP` or `WARN` is
fine to send along; a line starting with `FAIL` is not: copy the whole output to
the team (it contains no keys).

## 11. Give your phone its notification login

Notifications reach your phone through the **ntfy** app (from F-Droid or Google
Play), which waits for messages from your server. Each phone gets its own
login, and that login can only *receive*: it cannot send anything to your
server.

1. On the phone, install **ntfy** and open it once.
2. On the device, in `botbotbot/deploy`, pick a short name for the phone
   (small letters, digits and dashes, for example `pixel`):

   ```sh
   ./ntfy-add-phone.sh pixel
   ```

   Success: it prints a **Server** address, a **User name** (`phone-pixel`) and
   a **Password**. The password is shown only this once.
3. In the ntfy app: **Settings › Manage users › Add**, and type the three
   values exactly as printed. (The server address is your Botbotbot address
   with `:8443` at the end.)

If you lose the password, or the phone is lost or replaced:
`./ntfy-remove-phone.sh pixel`, then add it again (or add the new phone) with
`./ntfy-add-phone.sh`, as in sub-step 2 above. For a lost phone also stop its access to Botbotbot itself:
`docker compose exec companion companion devices` lists the paired phones and
`docker compose exec companion companion revoke <id>` stops one.

## 12. Hand back Botbotbot's address and access

1. Tailscale admin console › **Machines** › the Botbotbot machine (your
   `TS_HOSTNAME`, not the Pi) › **⋯ › Share…**, and invite the email the team
   gives you. This shares only Botbotbot, not the Pi or your other machines.
   To undo: remove the share on the same screen.
2. Send the team:
   - **The address**: `https://<TS_HOSTNAME>.<TS_TAILNET>/`
     (for example `https://botbotbot.tail1234.ts.net/`).
   - **A screenshot or copy of `docker compose ps -a`.**
   - **The output of `docker compose exec companion companion doctor`.**
   - The **device type** from step 1 (`aarch64` or `x86_64`) and how much memory
     it has (`free -h`, the "Mem: total" figure).

That is all the team needs: the address (reachable only over your Tailscale
network), the Tailscale share (revocable by you any time) and those printouts.
Nothing else leaves your device.

Success: the team confirms they can open `/healthz`.

**Later, when the phone app is ready:** make a one-time code with
`docker compose exec companion companion pair`. It shows a QR code (valid
10 minutes, works once) that the app scans. You don't need this to finish the
checklist.

A remote login to the device can be added later if the live checks need its
logs; the team will ask then.

Do not send: `.env`, anything from `data/`, the auth key, or any key from your
model or Hermes.

---

## For the team

- Built against Compose v1 (card D1): the real companion image, the
  `ntfy-init` service (makes the `companion` ntfy user, write-only on `up*`,
  from `NTFY_COMPANION_PASSWORD`), `ntfy-add-phone.sh` / `ntfy-remove-phone.sh`
  (phone users **read-only** on `up*`; the spec §7 text says `rw`, the card
  tightened it: a phone only subscribes), limits and healthchecks on every
  service. Image digests are multi-arch index pins.
- **Not proven until the first GitHub run and the live boot:** the CI jobs
  (`stack`, `companion-image-arm64`) have not run yet; CI tests the front with
  Caddy (the Tailscale front needs a real key), so SSE and X-Forwarded-For
  through `tailscale serve` are checked only at the live boot (step 12:
  open `/healthz` on the phone while handing back the address). Add a
  streamed-run check from the phone then.
- **Observed, not changed:** the companion re-resolves the front's address
  every 30 s (`TrustedProxies`), so for up to 30 s after the Tailscale front
  starts, clients share one rate-limit bucket. Harmless on a tailnet.
- **arm64 (Raspberry Pi).** The device is most likely a Pi, so step 1 checks
  `uname -m`. On `aarch64`, every image must have a linux/arm64 variant:
  - `nousresearch/hermes-agent:<tag>`: check the tag publishes linux/arm64
    (`docker buildx imagetools inspect <image>`). If it doesn't, the
    take-over path is blocked on the Pi.
  - `binwiederhier/ntfy`, `tailscale/tailscale`, `caddy`: multi-arch upstream,
    but P0-8 must pin the **index (manifest list) digest**, not the amd64
    image digest, or arm64 pulls fail with "no matching manifest".
  - `companion` is built on the device from `node:24-alpine` (multi-arch), so
    it builds natively. CI should also build it for linux/arm64
    (`docker buildx build --platform linux/arm64`), so the user doesn't find
    breakage first.
  - A 32-bit OS (`armv7l`) isn't supported: Hermes and Node publish no 32-bit
    ARM images. Step 1 tells the user to stop; reinstalling 64-bit Pi OS wipes
    the SD card, so back up the Hermes data folder first.
  - Resource limits: `hermes` is capped at 2 GB. Check the Pi's RAM (`free -h`)
    at live boot; on a 4 GB Pi the whole stack is tight.
- **Take over** needs the existing `data/hermes/config.yaml` and `.env` merged
  by hand: `hermes-init` skips both when present, so `API_SERVER_ENABLED/HOST/PORT/KEY`
  and the baseline `approvals` block are not added. A merge step (or seed.sh
  appending missing API_SERVER_* lines) would remove that hand-off. Also check
  file ownership after the `sudo cp` in step 7: `hermes-init` only chowns the
  files it creates (Hermes's stage2 hook is expected to fix the rest).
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
  - whether the container resolves the MagicDNS name (on Linux, Docker copies
    the host's resolv.conf; with Tailscale managing DNS that is 100.100.100.100,
    which should be reachable through the host, but this is unverified).
    Fallback: the Mac Studio's 100.x IP (`tailscale ip -4 <mac-studio>`) in
    `MODEL_BASE_URL`.
  - in-container reachability: `docker compose exec hermes python3 -c
    "import os,urllib.request as u; print(u.urlopen(os.environ['MODEL_BASE_URL']+'/models').status)"`
    → `200`.
- **`deploy/.env.example`** is added on this branch with only the model lines
  changed from the Compose v0 version (792af6a / ad7b306, identical on all
  Compose branches). Whichever branch merges second gets an add/add conflict
  there; keep this branch's `MODEL_BASE_URL` / `MODEL_NAME` lines.
