# CNSA 2.0 Post-Quantum 802.1X Lab (Kathará)

Wired 802.1X network access control with FreeRADIUS, a MariaDB backend and post-quantum TLS 1.3, built in a Kathará network emulation lab.

## Goal
Allow a client onto the network only after it authenticates through RADIUS, and protect the authentication with CNSA 2.0 post-quantum cryptography.

## Topology
| Machine | Role |
|---|---|
| nacclient | 802.1X supplicant (wpa_supplicant) |
| switch | Open vSwitch + hostapd, 802.1X authenticator, VLAN trunk |
| radius | FreeRADIUS 3 with SQL module |
| MariaDB (Docker) | User database (radcheck) |
| firewall | OpenWrt router, DHCP server for VLANs 10/20/30/40 |

## What was implemented
1. **SQL authentication**: FreeRADIUS checks users in MariaDB; `radtest` returns Access-Accept.
2. **Post-quantum PKI**: CA and server certificate signed with **ML-DSA-87**.
3. **EAP-TTLS over TLS 1.3 only**, inner method PAP via the inner-tunnel (sql + pap).
4. **CNSA 2.0 OpenSSL policy** on server and client: key exchange **ML-KEM-1024**, signatures **ML-DSA-87**, cipher **TLS_AES_256_GCM_SHA384**.
5. **Client image upgrade**: nacclient moved to `kathara-post-quantum-crypto` (OpenSSL 3.5), because OpenSSL 3.0 has no post-quantum support.
6. **DHCP after authorization**: the switch opens the port after 802.1X success, and the client gets an IP from OpenWrt in VLAN 40.

## Result
`wpa_cli status` on nacclient:
- Supplicant PAE state = AUTHENTICATED, suppPortStatus = Authorized
- EAP state = SUCCESS, method = EAP-TTLS, Phase 2 = PAP
- TLS version = TLSv1.3, cipher = TLS_AES_256_GCM_SHA384
- ip_address = 10.19.40.x (DHCP from OpenWrt)

## Troubleshooting notes
- Client stuck with Reject: the old client image used OpenSSL 3.0, so the post-quantum handshake failed.
- No DHCP: the firewall was running the wrong image, and it was attached to a different collision domain than the switch trunk port. Fixed in `lab.conf`.

## Security note
All passwords, the RADIUS shared secret and private keys were removed from this repository. Values are replaced with `CHANGE_ME`, and the test user is anonymized as `labuser`. Set your own values before running the lab.

## How to run
1. Start the MariaDB Docker stack and import the FreeRADIUS schema.
2. Replace every `CHANGE_ME` with your own values.
3. `kathara lstart`
4. On nacclient: run wpa_supplicant with `/etc/wpa_supplicant-cnsa2.conf` and `OPENSSL_CONF=/etc/cnsa2-openssl.cnf`, then `dhclient eth0`.
