# Network acceptance

User-supplied Packet Tracer screenshots; final file included unchanged, not independently replayed. Static portal is separate from FastAPI.

| Test | Observed result | Evidence |
|---|---|---|
| VLAN and trunks | 7 active VLANs; two core trunks forwarding | 01_vlans, 02_trunks, 03_interfaces |
| DHCP | 6 pools; 17 observed leases; admin release/renew successful | 05_dhcp_bindings, 07_dhcp_pools, 43_admin_dhcp |
| Internal routing | PC1 gateway, PC2 and DNS reachable; final tests 0% loss | 08_gateway, 10_same_vlan, 11_inter_vlan |
| DNS and HTTP | Both A records resolve; custom portal opened from six clients | 13_dns_records, 14_dns_resolution, 18_portal_call, 19_portal_hospital, 20_portal_data, 33_wireless1_portal, 35_wireless2_portal, 41_admin_portal |
| FTP roles | 431-byte upload/rename/download; staff write denied; default account rejected | 24_ftp_upload, 25_ftp_download, 26_ftp_denied, 27_ftp_report, 28_ftp_accounts, 29_ftp_old_rejected |
| Wireless | WPA2-PSK/AES configured; 16/16 ICMP replies; both laptops opened portal | 30_wireless_ap, 31_wireless1_dhcp, 32_wireless1_ping, 34_wireless2_dhcp, 35_wireless2_ping |
| Printer | PC14 to 192.168.60.20: 4/4 replies; printing not tested | 36_printer_ip, 38_printer_ping |
| ACL | PC1 to PC14 blocked 4/4; reverse allowed 4/4; admin HTTP and DHCP work | 39_acl_denied, 40_acl_allowed, 41_admin_portal, 42_acl_rules, 43_admin_dhcp |
| Routing and NAT | PC1 to simulated 8.8.8.8 final 4/4; translation to 203.0.113.2 observed | 44_isp_ping, 45_edge_interfaces, 46_edge_routes, 47_nat_translations, 48_nat_statistics |
| Simulation | PC1 to WEB-SRV ICMP PDU Successful | 49_simulation |

Credentials are masked in exported screenshots; the original PKT retains its lab configuration. FTP and HTTP are teaching protocols, not production medical security. HTTPS and actual printing were not tested. Reopen the final file locally to confirm persistence after layout changes.
