#!/usr/bin/env perl
# connect(): retry count and delay, and no false success when a stale
# socket from an earlier connection is still set.

use strict;
use warnings;
use FindBin qw($RealBin);
use lib "$RealBin/../lib", "$RealBin/lib";
use Test::More;
use Time::HiRes qw(time);
use MikroTik::API;
use MockRouterOS;

my $closed = MockRouterOS::closed_port();

sub new_api {
    my (%extra) = @_;
    return MikroTik::API->new( {
        host        => '127.0.0.1',
        port        => $closed,
        timeout     => 1,
        autoconnect => 0,
        %extra,
    } );
}

subtest 'no retries by default' => sub {
    my $api = new_api();
    my $t0  = time;
    eval { $api->connect() };
    like( $@, qr/failed connect 127\.0\.0\.1:$closed/, 'croaks with connect error' );
    cmp_ok( time - $t0, '<', 1, 'fails fast without retries' );
};

subtest 'connect_retries makes extra attempts' => sub {
    my $api = new_api( connect_retries => 2, retry_delay => 0, debug => 1 );
    my $stderr = '';
    {
        local *STDERR;
        open( STDERR, '>', \$stderr ) or die;
        eval { $api->connect() };
    }
    like( $@, qr/failed connect/, 'croaks after last attempt' );
    my @failed = $stderr =~ /connect attempt (\d)\/3 failed/g;
    is_deeply( \@failed, [ 1, 2 ], 'attempts 1 and 2 reported, 3 total' );
};

subtest 'retry_delay 0 means no delay' => sub {
    my $api = new_api( connect_retries => 2, retry_delay => 0 );
    my $t0  = time;
    eval { $api->connect() };
    cmp_ok( time - $t0, '<', 1, 'three attempts with retry_delay 0 take under 1 s' );
};

subtest 'failed reconnect does not reuse a stale socket' => sub {
    # First connection succeeds against a live mock, then the target
    # goes away; a later connect() must fail, not report success.
    my ( $port, $pid ) = MockRouterOS::start( replies => [], linger => 0.2 );
    my $api = new_api( port => $port );
    $api->connect();
    ok( $api->get_socket, 'initial connect succeeds' );
    waitpid( $pid, 0 );

    $api->set_port($closed);
    my $ok = eval { $api->connect(); 1 };
    ok( !$ok, 'connect() to a dead target croaks' );
    like( $@ // '', qr/failed connect/, 'with the connect error' );
};

done_testing();
