#!/usr/bin/env perl
# Word framing: a reply word split across TCP segments, including a
# pause longer than the socket read timeout, must be reassembled
# without consuming bytes of the following word.

use strict;
use warnings;
use FindBin qw($RealBin);
use lib "$RealBin/../lib", "$RealBin/lib";
use Test::More;
use MikroTik::API;
use MockRouterOS;

my $big   = '=comment=' . ( 'x' x 300 );    # 2-byte length prefix
my $reply = MockRouterOS::encode_sentence( '!re', $big, '=name=after' )
          . MockRouterOS::encode_sentence('!done');

# Cut inside the long word; pause past the 1 s socket timeout.
my $cut = 60;
my ( $port, $pid ) = MockRouterOS::start(
    replies => [
        [ MockRouterOS::encode_sentence('!done') ],    # /login (new-style auth)
        [ substr( $reply, 0, $cut ), 1.5, substr( $reply, $cut ) ],
    ],
);

my $api = MikroTik::API->new( {
    host        => '127.0.0.1',
    port        => $port,
    username    => 'test',
    password    => '',
    timeout     => 1,
    autoconnect => 1,
} );

my ( $ret, @rows ) = eval { $api->query( '/system/resource/print', {}, {} ) };
is( $@, '', 'split word does not raise a protocol error' );
is( $ret, 1, 'query succeeds' );
is( scalar @rows, 1, 'one row returned' );
is( length( $rows[0]{comment} // '' ), 300, 'long word reassembled to full length' );
is( $rows[0]{name}, 'after', 'following word intact' );

waitpid( $pid, 0 );
done_testing();
