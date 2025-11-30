  # MikroTik::API (Patched Fork)

  Perl client for the MikroTik RouterOS API.

  This is a patched fork of the original [MikroTik::API](https://metacpan.org/pod/MikroTik::API) from CPAN (v2.0.1, last updated 2019).

  ## Patches Applied

  ### Fix SO_RCVTIMEO/SO_SNDTIMEO socket options (2024)

  The original code passed a plain integer to these socket options, but they require a packed `struct timeval`. Without this fix, socket timeouts are
  silently ignored and blocking operations can hang indefinitely.

  ## Installation

  From this repo:
  ```bash
  git clone https://github.com/YOUR_USERNAME/MikroTik-API.git
  cd MikroTik-API
  perl Makefile.PL
  make
  make test
  make install

  Or just copy lib/MikroTik/API.pm to your project's lib directory.

  Original

  - CPAN: https://metacpan.org/pod/MikroTik::API
  - Original Author: Martin Gojowsky

  License

  MIT License (same as original)
