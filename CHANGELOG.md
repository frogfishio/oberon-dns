# Changelog

## 1.0.0

The first release.

- `DNS.Lookup` gives the IPv4 and IPv6 addresses of a host in one call with one deadline, over UDP and TCP. Both families are asked at the
  same time, and one that is silent is waited for only shortly.
- `DNS.Dial` connects to a host name.
- `DNS.Query` asks for A, AAAA, CNAME, NS, PTR, MX, TXT and SRV records, and for any other type as bytes.
- `/etc/hosts` of any size and the name servers in `/etc/resolv.conf` are read. A hosts file that exists but cannot be read makes a lookup
  fail with `HostsUnreadable`, instead of asking the network.
- `DNS.Message` builds queries and reads responses in your own arrays, without a heap.
