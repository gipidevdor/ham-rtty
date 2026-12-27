#!/bin/sh
set -eu

# Only the disposable security job may replace its active module. Pass the
# downloaded patch as a file so the same checks can run offline.
if [ "$#" -ne 1 ]; then
    echo 'Usage: sh maint/patch-security-ssl.sh UPSTREAM_PATCH' >&2
    exit 2
fi
: "${RUNNER_TEMP:?Missing security runner directory}"
: "${GITHUB_WORKSPACE:?Missing security workspace}"

suffix=IO/Socket/SSL/PublicSuffix.pm
installed_module() {
    perl -MIO::Socket::SSL -MCwd=abs_path -e '
        die "Review the upstream fix for IO::Socket::SSL $IO::Socket::SSL::VERSION\n"
            unless $IO::Socket::SSL::VERSION eq "2.099";
        my $file = $INC{"IO/Socket/SSL/PublicSuffix.pm"} or die "PublicSuffix not loaded\n";
        print abs_path($file) // die "Cannot resolve $file: $!\n";
    '
}
installed=$(installed_module)
runner=$(cd "$RUNNER_TEMP" && pwd -P)
workspace=$(cd "$GITHUB_WORKSPACE" && pwd -P)
case "$installed" in
    "$runner/security-perl/install/"*|"$workspace/local/"*) ;;
    *) echo "Refusing to patch outside the isolated Perl installation: $installed" >&2; exit 1 ;;
esac
verify() {
    printf '%s  %s\n' "$1" "$2" | shasum -a 256 -c -
    printf '%s  %s\n' "$1" "$2"
}

verify b5547c9fdbfefc9ce26bbb83bdef1ae390ac55f14f8721bdf1d925c46ada1eb6 "$1"
verify 2ebb05d1aa15648f93e4f52f0a6a8a8e2a7d453be4b772b6194ef6d2125536a9 "$installed"
fixed=4bd65d6d14c0ed4925e0c34447428191be978712f117a3fca1f62cb3d481c884
stage=$(mktemp -d "$RUNNER_TEMP/ssl-check.XXXXXXXX")
trap 'rm -rf "$stage"' EXIT
mkdir -p "$stage/lib/IO/Socket/SSL"
# CPAN installs read-only modules. The updater checks writability before fetching.
install -m 0600 "$installed" "$stage/lib/$suffix"
patch --batch --forward --fuzz=0 -d "$stage" -p1 < "$1"
verify "$fixed" "$stage/lib/$suffix"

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
verify "$fixed" "$stage/lib/$suffix"

# Replace just the active file. A fresh process must load those exact bytes.
chmod 0444 "$stage/lib/$suffix"
mv "$stage/lib/$suffix" "$installed"
active=$(installed_module)
test "$active" = "$installed" || { echo "Loaded a different module: $active" >&2; exit 1; }
verify "$fixed" "$active"
