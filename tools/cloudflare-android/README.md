# Homedroid on rooted Android with Cloudflare

This captures the phone deployment used to check HTTPS, wildcard certificate renewal
configuration, Jellyfin host routing and automatic IPv6 DNS updates. The APK branch
also adds HTTPS for LAN clients through Homedroid's own dashboard listener on 8843
and its IPv4 Standard ports mapping from 443 to 8843. The public deployment uses
root-managed Caddy on 80 and 443 because the test phone lacked IPv6 NAT support.

## Build and stage

Build the app and bundled Caddy from this branch using the repository's Android build
instructions. The Cloudflare module comes from the native build patch. Check for
`dns.providers.cloudflare` in `caddy list-modules` before staging the binary.

On the rooted phone, create `/data/adb/homedroid-caddy` with mode `0700`. Copy the
bundled Caddy executable and [run-caddy.sh](run-caddy.sh) there with mode `0700`.
Copy [Caddyfile.example](Caddyfile.example) as `Caddyfile` and replace the three
example hosts with your wildcard, dashboard and Jellyfin hostnames. Put the scoped
Cloudflare token in `cloudflare-token` with mode `0600`. Caddy reads it at launch.
Keep the `data/` directory across upgrades so Caddy can reuse its ACME account and certificates.

Allow inbound TCP 80 and 443 over IPv6 to the phone and give Caddy those listen ports
on the phone. In Cloudflare, create a DNS-only AAAA record for the dashboard name and
a DNS-only CNAME for Jellyfin pointing at the dashboard name. Caddy routes the dashboard
to 8800 and Jellyfin to 8096 by hostname. The HTTP redirects are scoped to those two
hosts in the example.

## Start Caddy and keep the address current

On Magisk, copy [homedroid-web.sh](homedroid-web.sh) to
`/data/adb/service.d/homedroid-web.sh` with mode `0700`. The hook runs at boot and launches
the Caddy supervisor. The supervisor restarts a stopped Caddy and writes its output to
`/data/adb/homedroid-caddy/caddy.log`. Start the hook once as root to test without rebooting.

The phone deployment used a process on the origin to check its public IPv6 and the
Cloudflare AAAA record every 120 seconds. The repository includes a portable equivalent,
[cloudflare-aaaa.py](../cloudflare-aaaa.py). Start it under a supervisor on the origin
or in an Alpine environment that uses the origin's public IPv6. It needs Python 3.9
or later and curl. Add `--once` before scheduling it to test record access.

```sh
python3 tools/cloudflare-aaaa.py \
  --zone-id YOUR_ZONE_ID --record-id YOUR_AAAA_RECORD_ID \
  --token-file /path/to/cloudflare-token
```

The target ID must identify an existing AAAA record. The updater compares the addresses
and patches only the record content when they differ. The Magisk example supervises
Caddy. The updater uses the supervisor of the environment where Python runs.

## Verify the routes

```sh
curl -fsS -o /dev/null -w '%{http_code}\n' https://home.example.com/
curl -fsS https://media.example.com/System/Info/Public
curl -sSI http://media.example.com/
```

The deployment returned 200 on the dashboard and Jellyfin's public metadata endpoint.
Plain HTTP for Jellyfin redirected with 301. Caddy obtained a wildcard certificate using
Cloudflare DNS-01. The phone-side DDNS job corrected a mismatched AAAA record in testing.

See the [Cloudflare DNS-01 and IPv6 DDNS guide](../../docs/cloudflare-dns01.md) for token
permissions and the generic configuration. See [upstream PR #333](https://github.com/sudiptacmd/homedroid/pull/333)
for the APK changes.
