# Limits

What a program meets, with the statuses, is in the README. This page gives the reason for each number that stands in the code.

## fixed-by-the-standard
- Value: 255, 63, 65535, 16384, 49152, 271, 1003, 192, 127, 32, 14, 12, 11, 9, 7, 4, 3, 2, 2147483648
- Why: these are the numbers of the standards themselves. RFC 1035: a name of at most 255 bytes, in parts of at most 63, and so at most 127
  parts, which is also the most pointers that a name can need, and a pointer has 14 bits, so that it reaches the first 16,384 bytes
  (three notes are kept for each of them, 49,152 in all); a head of 12 bytes, records of at least 11, three sections, and 65,535 bytes in a message, with a length of 2 bytes
  before it over TCP. A name as text needs at most 1,003 characters, with every byte written as \DDD, and a query at most 271 bytes. RFC 2181: a time to
  live above 2,147,483,647 counts as 0. Ports and record types have 16 bits. The bytes of ::1 and of 127.0.0.0/8 come from RFC 4291 and RFC 1122, and an
  address in brackets from RFC 3986.
- At the limit: a name or a number of yours gives `InvalidName`, `NotASCII` or `InvalidRange`, and nothing is sent. A message that breaks these rules gives `Corrupt`.

## addresses-of-a-lookup
- Value: 128
- Why: the addresses stand in the result itself, without memory of their own, so their number must be fixed. Hosts have a few, large services some
  tens. An answer in one packet of 512 bytes holds fewer than thirty.
- At the limit: the call gives `TooLarge`, and no address. Nothing is dropped in silence. `Query` takes 256 records of one family.

## records-of-an-answer
- Value: 256
- Why: as for the addresses, the records stand in the result itself. Few names have more than ten records of one type.
- At the limit: the call gives `TooLarge`, and no record. `DNS.Message` reads messages with any number of records.

## servers-to-ask
- Value: 8
- Why: the C library takes three from the system. Eight leaves room for a list of your own. With the usual times five silent servers use up a whole
  call, so more would hardly ever be asked.
- At the limit: `LookupWith` and `QueryWith` give `InvalidRange`, and nothing is asked.

## servers-of-the-system
- Value: 3
- Why: the C library takes the first three name servers of `/etc/resolv.conf` and passes over the others. A program should ask the same ones as the
  rest of the system.
- At the limit: the others are passed over. To ask them too, name them in `Settings.servers`.

## size-of-resolv-conf
- Value: 65536
- Why: a file with three servers has some hundred bytes. The limit keeps a wrong path, or a file that grows without end, from filling the memory.
- At the limit: the file counts as one that names no server, and the call gives `NoServers`.

## text-of-an-address
- Value: 64
- Why: the longest text of an IPv6 address has 45 characters. A word that is longer cannot be an address, so no more of it is kept.
- At the limit: the address is left out, as every one that cannot be used. If the name has no other one in the file, the lookup gives `NoRecord`.

## piece-of-the-hosts-file
- Value: 16384
- Why: the file is read in pieces of this size, so that a large file needs no more memory than a small one. The size of the file, and of its
  lines, has no limit.
- At the limit: the next piece is read.

## aliases
- Value: 16
- Why: a name can be an alias of an alias, and servers can lead in a circle, by mistake or on purpose. Real chains have fewer than ten. Every step can cost a question,
  or another pass over the message, since its records may stand in any order.
- At the limit: the call gives `AliasLoop`.

## two-families
- Value: 2
- Why: there are two kinds of address, IPv4 and IPv6. Both are asked for at the same time.
- At the limit: there is none to meet: `Settings.family` allows no third.

## time-for-one-address
- Value: 500 ms
- Why: a connection to the other side of the world needs about 300 ms. With many addresses and little time, an equal share would be too short for any of them.
- At the limit: every address gets at least this long, as far as there is time at all. The last ones may then not be tried, and the status is `TimedOut`.

## pause-between-looks
- Value: 10
- Why: these are milliseconds. The standard library cannot yet wait for a datagram, so this library looks again and again, first after 1 ms and then more rarely. An
  answer is noticed at most 10 ms late, and a hundred looks in a second cost next to nothing.
- At the limit: the pauses stay at 10 ms.
