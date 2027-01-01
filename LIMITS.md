# Limits

## dns-names
- Value: 2, 11, 12, 63, 192, 253, 255, 267, 271, 65535
- Why: [RFC 1035 sections 2.3.4, 4.1.1 and 4.1.4](https://www.rfc-editor.org/rfc/rfc1035#section-4.1) specify the 12-byte header, 63-octet label maximum, 255-octet expanded wire-name maximum and compression pointer tag. An unrooted textual name cannot exceed 253 characters within that wire bound. A compression pointer occupies two bytes; the header covers offsets 0 through 11. The transaction ID is an unsigned 16-bit wire value. The query scratch holds the 12-byte header, at most 255 bytes of name and four bytes of type and class; index 267 is the corresponding pre-root boundary.
- At the limit: A name that exceeds its label or encoded-name limit is refused. Compression pointers must point backward into the message; a packet-derived traversal bound rejects cycles. The caller chooses output buffer sizes.

## dns-packet
- Value: 65535, 12, 4, 16
- Why: DNS over TCP uses a two-byte message length, limiting a DNS message to 65535 bytes ([RFC 1035 section 4.2.2](https://www.rfc-editor.org/rfc/rfc1035#section-4.2.2)); the DNS header has 12 bytes and IN A and AAAA RDATA contain four and sixteen octets respectively.
- At the limit: Oversized or truncated packets and invalid A/AAAA lengths return Malformed. A TTL with its most significant bit set is treated as zero, as specified by [RFC 2181 section 8](https://www.rfc-editor.org/rfc/rfc2181#section-8); alias chains use the minimum TTL across the chain and final address. `ParseWith` requires enough record and output slots and returns TooLarge if they are short.

## legacy-storage
- Value: 8, 64
- Why: The legacy `Answer` and `Parse` interface historically reserved eight addresses and 64 records. Preserving those capacities keeps the existing fixed-storage interface and its TooLarge behavior. `ParseWith` uses arrays chosen by the caller instead.
- At the limit: Legacy parsing returns TooLarge when more than 64 total records or eight selected addresses would be needed. Neither parser has a fixed pointer or alias hop limit.

