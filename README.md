# MikroTik::API (patched fork)

Perl client for the MikroTik RouterOS API.

A patched fork of [MikroTik::API](https://metacpan.org/pod/MikroTik::API) v2.0.1 from CPAN
(last upstream release 2019). The module name and interface are unchanged, so it is a drop-in
replacement.

## Changes from upstream 2.0.1

- **Socket timeouts work.** `SO_RCVTIMEO`/`SO_SNDTIMEO` need a packed `struct timeval`;
  upstream passed a plain integer, so the timeouts were silently ignored and a blocking read
  could hang forever.
- **Partial TCP reads no longer corrupt replies.** When a word arrived in more than one
  segment, the read loop asked for the full word length again instead of the bytes still
  missing, and consumed the start of the next word.
- **Connect retries.** New attributes `connect_retries` (extra attempts after the first;
  default 0, so behaviour is unchanged unless set) and `retry_delay` (seconds between attempts;
  default 2). A failed reconnect never falls back to a stale socket.

## Requirements

Perl 5.10 or later and: Moo, MooX::Types::MooseLike, Time::Out, Try::Tiny, Type::Tiny,
IO::Socket::IP, IO::Socket::SSL, namespace::autoclean.

Debian/Ubuntu:

```bash
sudo apt install libmoo-perl libmoox-types-mooselike-perl libtime-out-perl \
    libtry-tiny-perl libtype-tiny-perl libio-socket-ssl-perl libnamespace-autoclean-perl
```

## Installation

There is no build step. Clone the repository and put `lib/` on your library path, or copy
`lib/MikroTik/API.pm` into your project's `lib/MikroTik/`:

```bash
git clone https://github.com/sirqix/perl-mikrotik-api.git
export PERL5LIB=$PWD/perl-mikrotik-api/lib${PERL5LIB:+:$PERL5LIB}
```

## Usage

```perl
use MikroTik::API;

my $api = MikroTik::API->new({
    host            => 'router.example.net',
    username        => 'api-user',
    password        => 'secret',
    use_ssl         => 1,
    timeout         => 5,
    connect_retries => 2,     # optional: up to 3 attempts in total
});

my ( $ret, @identity ) = $api->query( '/system/identity/print', {}, {} );
print "Router: $identity[0]{name}\n";
$api->logout();
```

Full documentation: `perldoc lib/MikroTik/API.pm`.

## Tests

The tests run offline against a mock API server on 127.0.0.1; no router is needed.

```bash
prove -v t/
```

## Upstream and licence

- CPAN: https://metacpan.org/pod/MikroTik::API
- Original author: Martin Gojowsky, with the contributors listed in the POD.

MIT licence, same as upstream. The copyright and licence notice is kept in the POD of
`lib/MikroTik/API.pm`.
