# DNS · bounded numeric address resolution

Phase 5 · @oberon/dns has a bounded transport-independent byte codec using Net.IP; qualification is pending. Keep the caller responsible for server selection and timing. Real Net.UDP has passed [Linux loopback checks](../oberon-ecosystem/specifications/NET-UDP.md#native-evidence). Net.TCP is available for truncated replies. Use injected IDs for fixtures. A production resolver needs reviewed entropy for IDs and source-port selection. Random is unsuitable.

## Proposed first client

```oberon
IMPORT D := DNS, IP := Net.IP;
VAR q: D.Query; wire: ARRAY 1232 OF BYTE; n, rc: INTEGER;
    result: D.Answer; addr: IP.Address;
BEGIN
  rc := D.Build(q, "example.org", D.A, 4660, wire, n);
  IF rc = D.Ok THEN
    (* Send once, then receive a validated peer's reply into wire. *)
    rc := D.Parse(q, wire, n, result);
    IF rc = D.Ok THEN ASSERT(D.Address(result, 0, addr)) END
  END
```

```oberon
PROCEDURE Build*(VAR q: Query; name: STRING; kind, id: INTEGER;
                 VAR wire: ARRAY OF BYTE; VAR used: INTEGER): INTEGER;
PROCEDURE Parse*(q: Query; wire: ARRAY OF BYTE; used: INTEGER; VAR a: Answer): INTEGER;
PROCEDURE Address*(a: Answer; index: INTEGER; VAR value: IP.Address): BOOLEAN;
```

Query owns its normalized wire name, class, type and 16-bit ID. Legacy Answer owns eight addresses; ParseWith uses caller-selected record scratch and separate address and TTL arrays. Neither retains input buffers. Pointer traversal is bounded by the packet and alias traversal by relevant records. Return TooLarge rather than dropping answers. Build rejects invalid names or short buffers without publishing either output; parsing publishes results only on Ok.

## Delivery and checks

- [ ] Encode exactly one IN A or AAAA question. Check [DNS wire limits](https://www.rfc-editor.org/rfc/rfc1035#section-2.3.4) of 63 octets per label and 255 including the root. Parse ID 1234 hex, flags 8180 hex and a compressed answer owner C00C hex with an A value C0000201 hex as 192.0.2.1. Reject out-of-range and self-referential pointers. Bound traversal and total records independently.
- [ ] Validate response source address and port, QR, opcode, transaction ID and question before accepting data. Ignore unrelated packets without resetting the absolute deadline. Accept only answers linked to the requested owner. Distinguish NameMissing, NoData, RetryLater, Malformed, Timeout and RetryTCP. Never cache a timeout as a negative reply.
- [ ] Exercise scripted wrong-source then valid, NXDOMAIN versus deadline expiry, zero TTL, an alias cycle and a TC reply. On RetryTCP write the length-prefixed query and split both response length bytes across reads. Enforce the original deadline and a maximum response size before reading the body.
- [ ] Add an optional bounded cache with monotonic expiry, explicit eviction and no global resolver state. Run local UDP/TCP tests against the checked platform. No external resolver is required for acceptance.

## Residiuum · P8

- [ ] Provide ordered system resolution to bounded IPv4 and IPv6 endpoint arrays. Bypass lookup for literals including bracketed IPv6. Accept the port from the caller. Preserve system order, report missing name separately from expiration and refuse overflow explicitly. Allow a supervised resolver worker initially. Include worker startup in the absolute timeout and reap on cancellation. Test first endpoint refusal and second endpoint success.

See the [dependency gates](../oberon-ecosystem/specifications/RESIDIUUM.md).

## Oberon Patterns review

The codec follows the handbook’s live-prefix and preflight-and-commit patterns: it validates the supplied packet span and stages record metadata before publishing addresses, TTLs and count. The `Storage` client checks short caller arrays and malformed compression after a successful parse without changing committed output. No input is retained, and no new handbook entry is proposed.
