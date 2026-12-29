#!/bin/sh
set -eu

suffix=IO/Socket/SSL/PublicSuffix.pm
installed=$(perl -e '
    use IO::Socket::SSL ();
    IO::Socket::SSL->VERSION("2.100");
    my $file = $INC{"IO/Socket/SSL/PublicSuffix.pm"} or die "PublicSuffix not loaded\n";
    warn "IO::Socket::SSL $IO::Socket::SSL::VERSION ($file)\n";
    print $file;
')
stage=$(mktemp -d "${RUNNER_TEMP:?Missing security runner directory}/ssl-check.XXXXXXXX")
trap 'rm -rf "$stage"' EXIT
mkdir -p "$stage/lib/IO/Socket/SSL"
# CPAN installs read-only modules. The updater checks writability before fetching.
install -m 0600 "$installed" "$stage/lib/$suffix"

# Run the real updater on a disposable copy. The stand-in transport makes no
# network requests, including when a regression allows the update to proceed.
perl -I"$stage/lib" - "$stage/lib/$suffix" <<'PERL'
use strict;
use warnings;
use IO::Socket::SSL::PublicSuffix;
use Test::More;

BAIL_OUT('unexpected module path') unless $INC{'IO/Socket/SSL/PublicSuffix.pm'} eq $ARGV[0];
my $requested;
{
    package LWP::UserAgent;
    sub new { return bless {}, shift }
    sub get { $requested = $_[1]; return $_[0] }
    sub is_success { return 1 }
    sub decoded_content { return "example\nEND_BUILTIN_DATA\n" }
}
$INC{'LWP/UserAgent.pm'} = __FILE__;
eval { IO::Socket::SSL::PublicSuffix::update_self_from_url() };
my $failure = $@;
like($requested, qr{\Ahttps://publicsuffix[.]org/}, 'default update uses HTTPS');
like($failure, qr/Attempt to break out of data section/, 'reject premature terminator');
done_testing;
PERL
cmp "$installed" "$stage/lib/$suffix"
