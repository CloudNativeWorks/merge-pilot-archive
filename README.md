# Merge Pilot on Docker

Merge Pilot on one Linux host with Docker Compose: the web interface over HTTPS,
the backend and, unless you use your own, MongoDB with a password.

For more than one host, use the Helm chart
(`oci://ghcr.io/cloudnativeworks/charts/merge-pilot`): on one host, Merge Pilot is
unavailable while the host, or an upgrade, is down.

## What you need

- A 64-bit Intel/AMD (amd64) Linux host: 2 CPUs, 4 GB of memory, 30 GB of free disk.
  The bundled MongoDB 7 needs a CPU with AVX (on a virtual machine, CPU type "host").
- Docker Engine with the Compose plugin 2.24 or newer, and `openssl`.
- A name or IP address your people and your GitLab, GitHub or Jira reach the host at,
  on port 443 (or another you choose).
- Outbound HTTPS to Docker Hub, to your GitLab/GitHub and Jira, and to
  `license-api.cloudnativeworks.com` (not needed with an offline license file).
- A Merge Pilot license.

## Install

```bash
curl -fsSL https://archive.merge-pilot.com/get.sh | bash
cd merge-pilot
./install.sh --host merge-pilot.example.com
```

`get.sh` downloads the newest version, checks its SHA-256 and unpacks it into
`./merge-pilot`. The installer writes the secrets to `.env`, makes a self-signed
certificate, starts everything and prints the address.

With your own certificate, on another port, or with your own MongoDB 7+ (its
address is asked for; the user needs `readWrite` on the database `merge_pilot`):

```bash
./install.sh --host merge-pilot.example.com --cert fullchain.pem --key privkey.pem
./install.sh --host merge-pilot.example.com --port 8443
./install.sh --host merge-pilot.example.com --external-mongodb
```

Then:

1. Sign in as `admin`. The first password: `grep INITIAL_ADMIN_PASSWORD .env`; you
   change it at the first sign-in.
2. **Settings > License**: activate your license. Without one, merge requests are not
   processed.
3. **Settings > General > Application URL**: the address above.
4. **Copy `.env` somewhere safe.** It holds the encryption key: without it neither the
   database nor a backup can be read.

## Everyday commands

Run them in the `merge-pilot` folder.

| | |
|---|---|
| State | `docker compose ps` |
| Logs | `docker compose logs -f backend` |
| Stop, start | `docker compose stop`, `docker compose start` |
| New certificate | `./install.sh --cert fullchain.pem --key privkey.pem` |
| Another name or port | `./install.sh --host new.example.com --port 443` |
| Backup | `./backup.sh` (writes to `backups/`; copy it to another host) |
| Restore | `./restore.sh --yes backups/<file>` (replaces the current data) |

Every day at 02:00, in root's crontab: `0 2 * * * /opt/merge-pilot/backup.sh`. Old
backups are not deleted by themselves.

## Upgrade

Take a backup, then unpack the new version over the folder and run the installer
again. It keeps `.env`, `extra.env`, `tls/`, `ca-certs/` and the data. From the folder
that holds `merge-pilot`:

```bash
(cd merge-pilot && ./backup.sh)
curl -fsSL https://archive.merge-pilot.com/get.sh | bash
(cd merge-pilot && ./install.sh)
```

A given version: `curl -fsSL https://archive.merge-pilot.com/get.sh | bash -s -- <version>`.

## Settings

- **Outbound proxy**: `OUTBOUND_HTTPS_PROXY`, `OUTBOUND_HTTP_PROXY` and
  `OUTBOUND_NO_PROXY` in `.env`.
- **Your own certificate authority** (GitLab, Jira or a proxy signed by it): put its PEM
  file into `ca-certs/`.
- **Any other backend setting**: `extra.env`, one `MP_<SECTION>_<SETTING>=value` a line,
  e.g. `MP_LOGGING_LEVEL=debug`.

Then `./install.sh` (after a change in `ca-certs/`: `docker compose restart backend`).

**A host without internet**: on one that has it, `docker pull --platform linux/amd64` the
images named in `docker-compose.yml`, `docker save` them into a file, `docker load` it on
the host, and install with `./install.sh --offline --host <name>`.

## Remove

`docker compose down` removes the containers and keeps the data. `docker compose down -v`
**also deletes the database**, for good.
