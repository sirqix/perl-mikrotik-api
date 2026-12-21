package MockRouterOS;

# Minimal RouterOS API stand-in for offline tests. Listens on 127.0.0.1,
# reads one sentence per request and answers with a scripted reply.
# A reply is a list of chunks; each chunk is written with syswrite and
# may be followed by a pause, so tests can force words to arrive split
# across TCP segments and across read timeouts.

use strict;
use warnings;
use IO::Socket::IP;
use Time::HiRes qw(sleep);
use POSIX qw(_exit);

# Encode one API word (length prefix + bytes), per the RouterOS API spec.
sub encode_word {
    my ($word) = @_;
    my $len = length $word;
    my $prefix;
    if    ( $len < 0x80 )     { $prefix = chr($len) }
    elsif ( $len < 0x4000 )   { $prefix = pack( 'n', $len | 0x8000 ) }
    elsif ( $len < 0x200000 ) { $prefix = substr( pack( 'N', $len | 0xC00000 ), 1 ) }
    else                      { die "test word too long: $len\n" }
    return $prefix . $word;
}

sub encode_sentence {
    my (@words) = @_;
    return join( '', map { encode_word($_) } @words ) . chr(0);
}

# Start a server in a child process.
#   replies => [ [ chunk, pause_seconds, chunk, pause_seconds, ... ], ... ]
#     one entry per request sentence received, in order.
# Returns ($port, $pid).
sub start {
    my (%args) = @_;
    my $listen = IO::Socket::IP->new(
        LocalHost => '127.0.0.1',
        LocalPort => 0,
        Listen    => 1,
        ReuseAddr => 1,
    ) or die "mock listen failed: $@\n";
    my $port = $listen->sockport;

    my $pid = fork() // die "fork failed: $!\n";
    if ( $pid == 0 ) {
        my $conn = $listen->accept or _exit(1);
        for my $reply ( @{ $args{replies} } ) {
            _read_sentence($conn) or last;
            my @parts = @$reply;
            while (@parts) {
                my $chunk = shift @parts;
                my $pause = shift @parts // 0;
                syswrite( $conn, $chunk );
                sleep $pause if $pause;
            }
        }
        sleep( $args{linger} // 0.5 );
        _exit(0);
    }
    close $listen;
    return ( $port, $pid );
}

# Read and discard one request sentence; false on EOF.
sub _read_sentence {
    my ($conn) = @_;
    while (1) {
        my $len = _read_len($conn);
        return 0 if !defined $len;
        return 1 if $len == 0;
        my $buf = '';
        while ( length $buf < $len ) {
            my $n = sysread( $conn, $buf, $len - length $buf, length $buf );
            return 0 if !$n;
        }
    }
}

sub _read_len {
    my ($conn) = @_;
    my $c;
    sysread( $conn, $c, 1 ) == 1 or return undef;
    my $b = ord $c;
    return $b if ( $b & 0x80 ) == 0;
    my $extra = ( $b & 0xC0 ) == 0x80 ? 1 : ( $b & 0xE0 ) == 0xC0 ? 2 : 3;
    my $len   = $b & ( $extra == 1 ? 0x3F : $extra == 2 ? 0x1F : 0x0F );
    for ( 1 .. $extra ) {
        sysread( $conn, $c, 1 ) == 1 or return undef;
        $len = ( $len << 8 ) | ord $c;
    }
    return $len;
}

# A port on 127.0.0.1 that nothing listens on (bind, note, close).
sub closed_port {
    my $s = IO::Socket::IP->new( LocalHost => '127.0.0.1', LocalPort => 0, Listen => 1 )
        or die "probe listen failed: $@\n";
    my $port = $s->sockport;
    close $s;
    return $port;
}

1;
