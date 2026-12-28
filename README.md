# @oberon/dns

Turn a host name into IPv4 and IPv6 addresses with one call, connect to it with another, or ask DNS
for other records. For Oberon-07z. Below it lies a message core that works in your own arrays, without a heap or a socket.

```oberon
MODULE Main;
(* Print the addresses of a host: the first argument, or else localhost, which needs no network. *)
IMPORT DNS, IO, IO.Console, IP := Net.IP, Process;

PROCEDURE Say(line: STRING);
BEGIN ASSERT(Console.PrintLine(line) = IO.Ok)
END Say;

PROCEDURE main(): INTEGER;
VAR host: STRING; addresses: DNS.Addresses; status, i: INTEGER;
BEGIN
  IF Process.Argument(0, host) # Process.Ok THEN host := "localhost" END;
  status := DNS.Lookup(host, addresses);
  IF status = DNS.Ok THEN
    FOR i := 0 TO addresses.count - 1 DO Say(IP.Format(addresses.items[i])) END
  ELSE Say(host + ": " + DNS.Describe(status))
  END
RETURN ORD(status # DNS.Ok)
END main;
END Main.
```

Without an argument it prints:

```text
127.0.0.1
::1
```

**Plain DNS can be forged.** Someone on the network path between you and the DNS server can read every
question and send any answer. Do not take an address, or a TXT record, as proof of who you are talking
to: check that separately, for example with TLS. This library has no DNSSEC, no DNS over TLS or HTTPS,
and no cache.

## Install

The commands below use a Unix shell. Gritpack shows you the [Oberon](https://oberonlang.org) compiler licence and asks you to accept it.

```sh
curl -fsSL https://get.gritpack.org/install/gritpack | sh
export PATH="$HOME/.frogfish/gritpack/bin:$PATH"
gritpack install oberon
oberon new demo
cd demo
gritpack add @oberon/dns 1.0.1
gritpack add @oberon/stdlib 1.0.0
```

Then put the program above in `src/main.ob` and run it with `oberon run`.

On Linux add `--crt -l c` to `oberon build`, since the random numbers come from the C library there. macOS needs no such flag.

## Addresses

```oberon
PROCEDURE Lookup*(host: STRING; VAR addresses: Addresses): INTEGER;
PROCEDURE LookupWith*(host: STRING; settings: Settings; VAR addresses: Addresses): INTEGER;
```

After `DNS.Ok`, `addresses.items[0]` to `items[count - 1]` are values of `Net.IP`. IPv4 addresses come
first, then IPv6, each in the order of the server. Those from `/etc/hosts` keep the order of the file. Not every address need work from where you are, so
try them in turn. Aliases (CNAME) are followed. One that leads to a name that is not for DNS, such as `localhost` or a name ending in
`.invalid`, gives `NoName`, unless the same answer has the address with it.

Both families are asked at the same time, each from a socket and with an ID of its own. As soon as one has
answered with addresses, the other has `graceMillis` left. Without any address yet, the whole time may pass.

If a server says for IPv4 that the name does not exist, the lookup ends with `NoName`, even if one would have given IPv6 addresses for it. Good servers say
the same for both.

`addresses.complete` is FALSE if the servers gave the addresses of one family and no usable answer about
the other, or not in time. More addresses may exist then. Any failure leaves `addresses` as it was. All results are plain values, with nothing to close.

These never use the network:

| Host | Result |
|---|---|
| `192.0.2.1`, `2001:db8::1`, `[2001:db8::1]` | That address |
| `localhost` and every name ending in `.localhost` | `127.0.0.1` and `::1`, whatever `/etc/hosts` says |
| Names in `/etc/hosts`, unless you name the servers yourself | The addresses there |
| Names ending in `.invalid` or `.onion` | `NoName` |
| Names ending in `.local` | `LocalOnly`. They are asked for only if you name the servers yourself |

A host name has letters, digits, hyphens, underscores and dots. Names are complete: `www` is asked for
as `www`, and the search list of the system is not used. International names give `NotASCII`. Write
them in their ASCII form, such as `xn--mnchen-3ya.de`.

## Settings

`LookupWith` and `QueryWith` take a `Settings` record. Fill it with `Defaults`, then change what you need:

```oberon
DNS.Defaults(settings); settings.millis := 3000;
status := DNS.LookupWith("example.org", settings, addresses)
```

| Field | Default | Meaning |
|---|---|---|
| servers | empty: the system's | Up to 8, separated by spaces: `"192.0.2.53 2001:db8::53 127.0.0.1:5353"`. The port is 53 if you give none |
| family | 0: both | For lookups: `IP.IPv4` or `IP.IPv6` |
| millis | 10000 | For the whole call. Nothing is waited for and no server asked after it. See below |
| tryMillis | 2000 | For one server to answer once over UDP, and once more over TCP if the answer is long |
| graceMillis | 250 | For lookups of both families: once one has addresses, for the other to answer. 0 does not wait |

Waiting ends with `millis`, whatever the servers do. Two pieces of work are not cut short, and can end a little later:

- **A message that has arrived is read to its end**, one for each family. That work is bounded by the size of the message, at most
  65,535 bytes, however its names, pointers and aliases are laid out. The worst messages that we could make cost 10 ms of processor time each in
  an optimized program and 50 ms in a debug build, which is what `oberon run` makes, on an Apple M1. A usual answer costs far less than one.
- **The hosts file is read to its end** before any server is asked, and the time for it counts. A file of 18 MB with 400,000 lines took 0.11 s
  optimized and 0.4 s in a debug build.

0 in `millis` or `tryMillis` is no time: no server is asked, and the status is `TimedOut`. What needs no
server is still found.

Servers are asked in order. A silent one gets another turn as long as there is time. One that fails, or
sends a malformed answer, does not.

`0.0.0.0` in `servers` stands for no machine and gives `Unreachable`. Write `127.0.0.1` for this one. An IPv4 address written as IPv6, such as
`::ffff:192.0.2.53`, is asked, but its answers are not recognized, so it counts as silent. Write `192.0.2.53`.

### The hosts file

If you name no servers, a lookup reads `/etc/hosts` first. It takes every line that has the name, in order,
without regard to the case of letters. A name found there is not asked for in DNS. If the file has it with
IPv4 only, you get IPv4 only, and `NoRecord` if you asked for IPv6 alone. An address that cannot be used, such as `fe80::1%en0` or the slip
`192.0.2.300`, is left out. If the name has no other one, the lookup gives `NoRecord` as well: whoever wrote the line wanted this name to lead somewhere
else than DNS says, and a slip must not undo that in silence. `DNS.Describe` says only that the
name has no such record, so look into `/etc/hosts` as well when you did not expect `NoRecord`. For a name that the file has with one family only,
the C library of some systems may ask DNS for the other. This was not compared.

The file and its lines may have any length. It is read again for each lookup, in small pieces, and nothing of it is
kept. A missing file counts as empty. If there is one that cannot be read, or not to its end, the lookup fails with
`HostsUnreadable` and asks no server: the file may block or redirect just this name. A program that has no right to
read the file, but may use DNS, names its servers itself: `DNS.System.Servers(settings.servers)`.

`Query` never reads the file. `DNS.Hosts.Find` searches other files of this format.

### The servers of the system

`DNS.System.Servers(servers)` reads the first three usable `nameserver` lines of `/etc/resolv.conf`.
`ServersIn(path, servers)` reads another file of that format.

**macOS may use other servers than this file shows**, for example those of a VPN or those set for single
domains. This library does not see them, so it can give another answer than the rest of the system.
It does not speak multicast DNS either. Addresses with a zone, such as
`fe80::1%en0`, are passed over.

## Connecting

`DNS.Dial` goes from a name to an open `Net.TCP` stream. It is a module of its own: a program that only
looks names up does not contain it.

```oberon
Dial.Defaults(options); options.millis := 5000;
status := Dial.Connect(stream, "example.org", 443, options, report);
IF status # Dial.Ok THEN Say(Dial.Describe(status, report)) END
```

```oberon
PROCEDURE Connect*(VAR stream: TCP.Stream; host: STRING; port: INTEGER; options: Options; VAR report: Report): INTEGER;
PROCEDURE Defaults*(VAR options: Options);
PROCEDURE IsLoopback*(address: IP.Address): BOOLEAN;
PROCEDURE Describe*(status: INTEGER; report: Report): STRING;
```

The addresses are tried in turn until one takes the connection. After that nobody else is tried, so what
you send goes to one server only. You close the stream. After any status but `Ok` it is closed already.

`Ok` says that the server took the connection, not that it is still there. It may have said something and hung up already. Then you read its
words first, and after them the end or a failure.

| Option | Default | Meaning |
|---|---|---|
| millis | 10000 | One deadline for the lookup and all attempts |
| loopbackOnly | FALSE | Pass over addresses outside `127.0.0.0/8` and `::1`, whatever the name was |
| lookup | as `DNS.Defaults` | The settings of the lookup. It gets at most half of `millis` |

An address that does not answer has an equal share of the time that is left, but at least half a second.

The settings in `lookup` are checked for every host but a plain address such as `127.0.0.1` or `::1`. So `localhost` and `[::1]` give `NoHost` if `lookup.servers`
has something that is no server, although they need none.

| Status | Meaning |
|---|---|
| Ok | `report.address` took the connection, and `report.loopback` says whether it is on this machine |
| NoHost | The lookup failed, and `report.lookup` is its status |
| NotAllowed | `loopbackOnly` is set, and the host has no such address. Nothing was connected |
| NoConnection | No address took the connection, or the system could not try, for example without a free port |
| TimedOut | No address took the connection, and the time is over |
| InvalidRange | The port or `millis` is not allowed |

`report.found` counts the addresses, and `report.skipped` those that `loopbackOnly` left out. `0.0.0.0` and
`::` are no loopback addresses, although they may lead to this machine.

## Other records

```oberon
PROCEDURE Query*(name: STRING; type: INTEGER; VAR answer: Answer): INTEGER;
PROCEDURE QueryWith*(name: STRING; type: INTEGER; settings: Settings; VAR answer: Answer): INTEGER;
```

```oberon
status := DNS.Query("example.org", DNS.MX, answer);
IF status = DNS.Ok THEN
  FOR i := 0 TO answer.count - 1 DO Say(answer.records[i].host) END
END
```

`DNS.Ok` means at least one record. `answer.name` is the name that has them, after any aliases.
Every record has a `type` and a `ttl` in seconds.

| Type | Fields |
|---|---|
| `A`, `AAAA` | `address` |
| `CNAME`, `NS`, `PTR` | `host` |
| `MX` | `priority`, `host`, lowest priority first. A host of `.` means that the domain takes no mail |
| `SRV` | `priority`, `weight`, `port`, `host`, lowest priority first. The choice by weight is yours |
| `TXT` | `data`. `DNS.AsText(record, text)` joins the pieces, or gives `NotText` if they are not UTF-8 |
| any other number | `data`, the bytes as they came. Names inside an SOA (6) are written out in full |

The types 41 and 128 to 255 are not types of records and give `InvalidRange`.

`DNS.ReverseName(address)` is the name to ask for the `PTR` record of an address.

Here a name may hold any byte. `\.` is a dot inside a label and `\DDD` a byte by its decimal value. Names
in answers are written the same way, so they are always printable ASCII. **They still come from the
network**: check them before they reach a shell, a page or a path.

## Statuses

| Status | Meaning |
|---|---|
| Ok | Done |
| NoName | The name does not exist |
| NoRecord | The name exists, but has no address of the family you want, no record of this type, or no address in `/etc/hosts` that can be used |
| ServerFailure | The servers reported an error, refused, or only pointed to other servers |
| TimedOut | No server answered in time |
| Corrupt | The answer was malformed |
| Unreachable | The system could not send to any server, or the TCP connection failed |
| HostsUnreadable | `/etc/hosts` exists but cannot be read, or not to its end. No server was asked |
| NoServers | `/etc/resolv.conf` cannot be read, or names no usable server |
| InvalidName, NotASCII, LocalOnly | The name cannot be asked for, see above |
| InvalidRange | A setting, a server or the record type is not allowed |
| AliasLoop | More than 16 aliases |
| TooLarge | More than 128 addresses or 256 records. Nothing is dropped in silence |
| NoRandom | The system's random source failed. Nothing was sent |
| Failed | The system refused a socket |
| NotText | Only from `AsText` |

If several servers fail in different ways, you get the first of these that occurred: ServerFailure,
Corrupt, TimedOut, Unreachable, Failed. `DNS.Describe(status)` gives a short sentence for each status.

## Against forged answers

- Each question has an ID from `Crypto.Random`, which is the random source of the operating system, and
  goes out from a new socket on a port that the system picks. That makes guessing hard for someone who
  cannot see the question. It does not stop someone who can.
- The questions for IPv4 and IPv6 are on their way together. Each accepts only the answer to its own
  question, with its own ID, on its own socket.
- An answer from another address or port, with another ID, or to another question is ignored, and the
  deadline stays where it was.
- Some servers report an error without repeating the question. That is accepted if address, port and ID are right, since it gives no
  address and does not say that the name does not exist: the next server is asked, or the call ends with `ServerFailure`.
- Records about other names than the one asked for and its aliases are ignored.
- A server may still give a name an address of your own machine or network. If your program must not
  connect to those, check the address.

## The message core

`DNS.Message` builds queries and reads responses in arrays of yours. It works with `--heap none`.

```oberon
PROCEDURE ParseName*(text: ARRAY OF BYTE; part: Bytes.Range; VAR name: Name; VAR at: INTEGER): INTEGER;
PROCEDURE FormatName*(name: Name; VAR text: ARRAY OF BYTE; VAR used: INTEGER): INTEGER;
PROCEDURE SameName*(a, b: Name): BOOLEAN;
PROCEDURE EndsIn*(name, suffix: Name): BOOLEAN;
PROCEDURE BuildQuery*(question: Question; VAR wire: ARRAY OF BYTE; VAR used: INTEGER): INTEGER;
PROCEDURE Open*(VAR reader: Reader; wire: ARRAY OF BYTE; used: INTEGER; question: Question): INTEGER;
PROCEDURE ResponseCode*(reader: Reader): INTEGER;
PROCEDURE Next*(VAR reader: Reader; wire: ARRAY OF BYTE; VAR record: Record): INTEGER;
PROCEDURE NextAnswer*(VAR reader: Reader; wire: ARRAY OF BYTE; final: Name; VAR record: Record): INTEGER;
PROCEDURE CopyContent*(wire: ARRAY OF BYTE; record: Record; VAR data: ARRAY OF BYTE; VAR used: INTEGER): INTEGER;
PROCEDURE Follow*(wire: ARRAY OF BYTE; used: INTEGER; question: Question; VAR final: Name; VAR aliases: INTEGER): INTEGER;
```

`Open` accepts a message only if it answers your question, and otherwise says `Mismatch`. `Next` gives
one record after the other. `Follow` judges a whole response, aliases included. After its `Ok`, `Open` a reader and take the records
it has found with `NextAnswer`: it passes over those of other names, types and classes. Give `Next` and `NextAnswer` the same
bytes as `Open`. A `Reader` takes 50 KB, and `Follow` uses one of its own. The ID must be one that nobody can predict: `Crypto.Core.Random` has a source for it.

Compression pointers may only lead backwards, at most 127 for one name. Bytes after the last record are
ignored.

## Not supported

DNSSEC, DNS over TLS or HTTPS, caching, multicast DNS, search lists, punycode, and EDNS.
Without EDNS an answer over 512 bytes takes a TCP connection. Calls block until they are done.

## What was checked

On macOS arm64 and Linux x86-64 with Oberon 1.2.0 and 1.3.1. **It was not tried against any real DNS server.** The tests use:

- a second decoder, written from the RFCs and apart from the library: 160 messages made by chance, each
  also cut at every byte and changed in 100 seeded ways, with every field and verdict compared;
- scripted name servers on loopback, over UDP and TCP, IPv4 and IPv6: silence, forgeries, late, malformed
  and truncated answers, streams that stall, drip or break off, and families that answer crosswise, late or
  not at all;
- the most work that one answer can ask for: thousands of names that each climb a ladder of pointers, with 16 aliases stored backwards. Judging it must
  take few steps for each byte of the message. The steps are counted, in a copy of the library, so that this holds on any computer;
- listeners on loopback for `DNS.Dial`, and a port there that refuses. 127.0.0.2 stood for an address that hangs: macOS does not answer there, and on Linux a listener with a full queue holds it;
- scripted connections and a clock that the test moves, for the time limits: the call, each try over UDP and over TCP, the grace,
  and the share of each address in `DNS.Dial`. These times are exact, whatever the computer does meanwhile. The test also counts
  that no socket and no events stay open, and how often a call looks for a datagram. One of the scripted servers says a line and resets the
  connection at once: the line is heard, and the next address is not asked. A TCP stream that drips is measured only
  coarsely, on real sockets: the call ends, but the test does not say how soon;
- a scripted `Net.UDP` for answers from other addresses, which loopback cannot produce;
- made-up hosts files, among them one of 20 MB, lines of 1 MB, every place of a line at the edge of a piece, and files
  that cannot be read. The real `/etc/hosts` was not used.

That IDs do not repeat or count up was checked over 40 queries. Their quality is that of the system.

## Running the tests

```sh
git clone https://github.com/frogfishio/oberon-dns.git
cd oberon-dns
gritpack sync
sh tests/run.sh core
sh tests/run.sh oracle
sh tests/run.sh resolver
sh tests/run.sh scripted
sh tests/run.sh timed
```

Exit status 0 means that every test passed. A failure names the line that failed. `tests/run.sh` builds one test and runs it, and with `debug` after the
name it builds without optimization. No test needs a network. `scripted` puts its own modules in the place of UDP and of the random source, and
reads files of its own in place of those in `/etc`. `timed` replaces UDP, TCP and the clock.

The reason for every limit is in [LIMITS.md](LIMITS.md).
