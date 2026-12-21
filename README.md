# Linux Ops Lab — Hardened Server, Nginx Reverse Proxy & Self-Healing Automation

Production-style Ubuntu Server infrastructure lab built from scratch using **Multipass**, **systemd**, **Nginx**, **UFW**, and **Bash automation**.

## Architecture

```text
Client (HTTPS :443 / HTTP :80)
   │
   ▼
UFW Firewall (Allow only 22, 80, 443; default deny incoming)
   │
   ▼
Nginx Reverse Proxy (80 -> 301 HTTPS | TLS termination)
   ├── /      ──▶ 127.0.0.1:3000  (web.service  — Static Portal, User=ops)
   └── /api/  ──▶ 127.0.0.1:8000/ (app.service  — Python Status API, User=ops)

Background Automation (every 1 minute):
   portal-monitor.timer ──▶ portal-monitor.service ──▶ portal-monitor.sh
      ├── Checks http://127.0.0.1:8000/health (auto-restarts app.service on failure)
      ├── Checks root disk usage (logs [WARN] if > 85%)
      └── Writes timestamped logs to /var/log/portal-monitor.log
```

## Repository Structure

```text
linux-ops-lab/
├── README.md
├── app/
│   └── app.py                     # Python HTTP Status API (/health, /info) bound to 127.0.0.1:8000
├── web/
│   └── index.html                 # Static portal page served on 127.0.0.1:3000
├── systemd/
│   ├── app.service                # Self-healing systemd unit for API (User=ops, Restart=always)
│   ├── web.service                # Systemd unit for static web server (User=ops, Restart=always)
│   ├── portal-monitor.service     # Oneshot unit running the health/disk monitor script
│   └── portal-monitor.timer       # Systemd timer triggering portal-monitor every 1 minute
├── nginx/
│   └── portal.conf                # HTTP->HTTPS 301 redirect, TLS, and / + /api/ reverse proxy
├── ssh/
│   └── 99-hardening.conf          # SSH hardening (PermitRootLogin no, PasswordAuthentication no)
└── scripts/
    └── portal-monitor.sh          # Health-check, auto-heal, and disk threshold alerting script
```

## Key Features Implemented

1. **Access & Server Hardening**
   - Dedicated `ops` user with `sudo` privileges and `ed25519` key-based SSH authentication (`~/.ssh` `700`, `authorized_keys` `600`).
   - Disabled root login and password authentication via `ssh/99-hardening.conf`.
   - Enabled `ufw` with `default deny incoming` and explicit allow rules only for `22/tcp`, `80/tcp`, and `443/tcp`.

2. **Service Isolation & Self-Healing (`systemd`)**
   - Both `app.service` and `web.service` run as non-root (`User=ops`) and bind strictly to `127.0.0.1`, preventing direct external access.
   - Configured with `Restart=always` and `WantedBy=multi-user.target` so services recover automatically on crash or reboot.
   - All unit files are owned by `root:root` to prevent privilege escalation.

3. **Nginx Reverse Proxy & HTTPS**
   - Redirects all HTTP (`80`) traffic to HTTPS (`443`) with `301 Moved Permanently`.
   - Terminates TLS using a self-signed certificate and routes `/` to port `3000` and `/api/` to port `8000`.

4. **Monitoring & Auto-Heal Automation**
   - `portal-monitor.timer` executes `scripts/portal-monitor.sh` every minute.
   - Verifies `/health` returns `200`; on failure, restarts `app.service` and logs `[ALERT]` to `/var/log/portal-monitor.log`.
   - Monitors `/` disk usage and logs `[WARN]` when usage exceeds `85%`.

## Verification & Test Outputs

### Endpoints (via Nginx HTTPS)
```bash
$ curl -sk --resolve portal.sirket.local:443:192.168.252.4 https://portal.sirket.local/
<h1>Bakımdayız</h1>

$ curl -sk --resolve portal.sirket.local:443:192.168.252.4 https://portal.sirket.local/api/health
{"status": "ok"}

$ curl -sk --resolve portal.sirket.local:443:192.168.252.4 https://portal.sirket.local/api/info
{"service_name": "new-user-portal", "service_version": "1.0.0"}
```

### Security & Firewall Checks
- `ssh root@<VM_IP>` → `Permission denied (publickey)`
- `ssh -o PubkeyAuthentication=no ops@<VM_IP>` → `Permission denied (publickey)`
- `nc -zv <VM_IP> 8000` & `3000` → `Connection refused` (loopback-only + UFW active)

### Monitor Logs (`/var/log/portal-monitor.log`)
```text
2026-12-21T20:22:46Z [INFO] api=OK(200) disk=OK(65%)
2026-12-21T20:23:56Z [INFO] api=OK(200) disk=OK(65%)
2026-12-21T20:25:06Z [INFO] api=OK(200) disk=OK(65%)
2026-12-21T20:26:12Z [INFO] api=OK(200) disk=OK(65%)
2026-12-21T20:27:16Z [INFO] api=OK(200) disk=OK(65%)
```
