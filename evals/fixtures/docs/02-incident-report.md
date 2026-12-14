# Incident report: API outage, 8 December 2026

**Impact:** From 06:12 to 06:59 UTC (47 minutes) every request to api.shop.example
failed with a TLS handshake error. Mobile and web checkouts were unavailable;
an estimated 310 orders were not placed.

**Timeline**
- 06:12 First alerts: synthetic checks fail on every region.
- 06:20 On-call engineer (Mo) acknowledges; suspects the load balancer.
- 06:41 Root cause found: the TLS certificate on the load balancer expired at 06:12.
  The renewal job had been failing silently since October because its DNS API token
  had been rotated and never updated.
- 06:59 A new certificate is installed manually; traffic recovers.

**Root cause:** expired TLS certificate after the automatic renewal broke.

**Follow-ups**
1. Fix automatic renewal and alert when it fails (owner: Mo, due 15 December).
2. Add a check that pages on-call 14 days before any certificate expires.
3. Store the DNS API token in the secrets manager with rotation hooks.
