# DNS for Oberon

DNS builds A and AAAA wire questions and parses bounded responses. Callers own
transport, peer validation, deadlines and transaction ID selection. This package
does not provide network I/O, entropy, a resolver, or a cache.

## Getting started

```sh
curl -fsSL https://get.gritpack.org/install/gritpack | sh
export PATH="$HOME/.frogfish/gritpack/bin:$PATH"
gritpack install oberon
oberon new demo
cd demo
gritpack add @oberon/dns '=0.1.0'
gritpack add @oberon/stdlib '=1.0.0'
```

Put this in `src/main.ob`:

```oberon
(* SPDX-FileCopyrightText: Copyright (C) Alexander R. Croft *)
(* SPDX-License-Identifier: MIT *)
MODULE Main;
IMPORT D := DNS, IP := Net.IP, IO, C := IO.Console;
PROCEDURE main(): INTEGER;
VAR q: D.Query; wire: ARRAY 512 OF BYTE; records: ARRAY 1 OF D.Record;
    addresses: ARRAY 1 OF IP.Address; ttls: ARRAY 1 OF INTEGER;
    used, p, count: INTEGER;
BEGIN
  ASSERT(D.Build(q, "example.org", D.A, 4660, wire, used) = D.Ok);
  (* A local response fixture; transport and peer validation belong to the caller. *)
  wire[2] := 129; wire[3] := 128; wire[7] := 1; p := used;
  wire[p] := 192; wire[p + 1] := 12; wire[p + 2] := 0; wire[p + 3] := 1;
  wire[p + 4] := 0; wire[p + 5] := 1; wire[p + 6] := 0; wire[p + 7] := 0;
  wire[p + 8] := 0; wire[p + 9] := 30; wire[p + 10] := 0; wire[p + 11] := 4;
  wire[p + 12] := 192; wire[p + 13] := 0; wire[p + 14] := 2; wire[p + 15] := 1; INC(used, 16);
  ASSERT(D.ParseWith(q, wire, used, records, addresses, ttls, count) = D.Ok);
  ASSERT((count = 1) & (ttls[0] = 30));
  ASSERT(C.PrintLine(IP.Format(addresses[0])) = IO.Ok)
RETURN 0 END main;
END Main.
```

`oberon run` prints:

```text
192.0.2.1
```

## Reference

`Build` writes an IN `A` or `AAAA` query and stores its question in `Query`;
invalid names, IDs, types and short buffers leave outputs unchanged. `Parse`
checks the ID, response flags, question, record bounds and matching answer
owners, follows aliases, and only replaces `Answer` on `Ok`. `Count`,
`Address`, and `TTL` inspect copied addresses and TTLs in seconds. TTL includes
the minimum along the alias chain. Failed lookups leave output unchanged.

`ParseWith(q, wire, used, records, addresses, ttls, count)` performs the same
validation with caller-owned arrays of `Record`, `Net.IP.Address`, and INTEGER.
Size record scratch for relevant IN A, AAAA and CNAME answers, and size both
result arrays for the addresses expected. `TooLarge` means a supplied array is
short. Record slots are private scratch and may change on failure; addresses,
TTLs and count are committed only on `Ok`. All arrays must be disjoint, `count` must not alias an array element, and
wire must remain unchanged during the call. No array is retained. A query must
be built before parsing its response.

`InvalidInput`, `TooLarge`, `Malformed`, `NameMissing`, `NoData`, `RetryLater`,
`RetryTCP`, and `Mismatch` distinguish outcomes. The caller must validate the
source endpoint and handle timeout and TCP retry. No response buffer is retained.

## Limits

DNS names and packets follow the 255-byte and 65535-byte wire limits. Legacy
`Parse` retains its compatibility capacities of 64 total records and eight
addresses; `ParseWith` uses the caller's record and output array capacities.
Both bound compressed-name traversal by packet length and alias traversal by
the number of relevant records, so cycles are rejected without a fixed hop
limit. Alias search can take quadratic time in the number of relevant records;
choose scratch capacity according to the caller's work budget. The benchmark
measures question construction; its throughput and memory figures remain
provisional until measured.

## Running the tests

```sh
git clone https://github.com/frogfishio/oberon-dns
cd oberon-dns
gritpack sync
oberon run --member tests
```

Success exits zero without output.

## Learn more

See [RFC 1035](https://www.rfc-editor.org/rfc/rfc1035) and
[oberonlang.org](https://oberonlang.org).

## Licence

MIT, copyright Alexander R. Croft, published by Frogfish LLC; see [LICENSE](LICENSE).
