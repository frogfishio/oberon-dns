# DNS: what remains

## Needs a change in the standard library

- [ ] Net.UDP in @oberon/stdlib cannot wait for a datagram. It has nothing like TCP.Watch, although Host.Events takes
      UDP handles. DNS.Internal.Exchange therefore looks for the answer again and again, with pauses of 1 to 10 ms. Once
      stdlib has UDP.Watch, only Arrange changes.

## Checks not done

- [ ] Try real DNS servers. None has been tried.
- [ ] Windows. It has no /etc/resolv.conf.
- [ ] Compare lookups with getaddrinfo for a name that /etc/hosts has with one family only.
- [ ] No test fails when a try over TCP that stalls after connecting lasts until the limit of the call instead of `tryMillis`.
- [ ] No test fails when TCP gets only the time that UDP left of its try, instead of a whole try of its own.
- [ ] No test counts open files, so none fails when `DNS.Dial` leaks one for each address.
- [ ] No test fails when waiting for UDP goes round without a pause and only costs processor time.
- [ ] A refused connection is tested with scripted connections only. On real sockets: connect to an own listener, close the listener and
  keep both streams. The port then stays taken, and nobody listens there.

## Later

- [ ] International names: convert them to punycode (RFC 5891 and UTS 46). Until then NotASCII refuses them.
- [ ] The servers that macOS really uses, from its SystemConfiguration framework: VPN and per-domain servers.
- [ ] Search lists, and IPv6 name servers with a zone, which Net.IP cannot express.
- [ ] EDNS (RFC 6891), so that answers over 512 bytes need no TCP connection.
- [ ] A bounded cache with monotonic expiry and explicit eviction, owned by the caller. Never keep a timeout as
      an answer.
- [ ] Ask several servers at the same time. Now they take turns.
- [ ] Addresses whose attempts overlap (RFC 8305). DNS.Dial tries one after the other.
- [ ] An adapter for the asynchronous libraries.
