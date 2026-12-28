# Changelog

## 1.0.1

- A server can take a connection, say something such as "too many connections", and reset it at once. `DNS.Dial.Connect` could then give
  `NoConnection`: what the server had said was lost, and if the host had another address, that one was asked too. Now the status is `Ok`,
  and you can read those words. Seen on macOS. If the reset comes so early that `Connect` has not yet seen the connection, it is still
  `NoConnection` or the next address, and the words are lost. A server that hangs up in the usual way was always heard.
- The texts say what `NoConnection` covers: also a system that cannot try, for example because it has no free port.

## 1.0.0

The first release.

- `DNS.Lookup` gives the IPv4 and IPv6 addresses of a host in one call with one deadline, over UDP and TCP. Both families are asked at the
  same time, and one that is silent is waited for only shortly.
- `DNS.Dial` connects to a host name.
- `DNS.Query` asks for A, AAAA, CNAME, NS, PTR, MX, TXT and SRV records, and for any other type as bytes.
- `/etc/hosts` of any size and the name servers in `/etc/resolv.conf` are read. A hosts file that exists but cannot be read makes a lookup
  fail with `HostsUnreadable`, instead of asking the network.
- `DNS.Message` builds queries and reads responses in your own arrays, without a heap.
