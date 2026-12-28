# DNS: what remains

## Needs a change in the standard library

- [ ] Net.UDP in @oberon/stdlib cannot wait for a datagram. It has nothing like TCP.Watch, although Host.Events takes
      UDP handles. DNS.Internal.Exchange therefore looks for the answer again and again, with pauses of 1 to 10 ms. Once
      stdlib has UDP.Watch, only Arrange changes.
- [ ] Net.TCP cannot read from a connection that was reset before TCP.Finish has looked at it: Finish fails, and then the stream can only
      be closed. So DNS.Dial.Connect still loses what a server said before such an early reset, and asks the next address.

## Checks not done

- [ ] Try real DNS servers. None has been tried.
- [ ] No test notices when DNS.Dial never calls TCP.SetNoDelay. The scripted Net.TCP in tests/timed could count the calls.
- [ ] Windows. It has no /etc/resolv.conf.
- [ ] Compare lookups with getaddrinfo for a name that /etc/hosts has with one family only.

## With the next change of the library

- [ ] Dial.Describe(Ok) says "The connection stands.", which need not be true any more when it is read. "An address of the host took the
      connection." always is. Dial.Describe(NoConnection) does not name a system that could not try, as its comment does.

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
