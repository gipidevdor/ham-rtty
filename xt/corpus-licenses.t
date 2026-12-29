use strict;
use warnings;
use Test::More;
use JSON::PP;
use Digest::SHA qw(sha256_hex);
use File::Find  qw(find);

sub bytes {
    my ($path) = @_;
    open my $in, '<:raw', $path or die $!;
    my $data = do { local $/; <$in> };
    close $in or die $!;
    return $data;
}
my $cases = JSON::PP->new->decode(bytes('corpus/real.json'));
is(scalar @{$cases}, 4, 'four required real recording slots');
my $free    = JSON::PP->new->decode(bytes('corpus/free.json'));
my %sources = map { $_->{id} => $_ } @{$free};
my %blocks  = (
    'weather-1' => ['dwd-france-day',       32714, 192000, 0],
    'weather-2' => ['dwd-france-afternoon', 1500,  192000, 5],
    'weather-3' => ['dwd-uk-morning',       22402, 192000, 1],
    'amateur-1' => ['amateur-contest',      63570, 58080,  0],
);
my %inventory;
for my $case (@{$cases}) {
    $inventory{$case->{file}} = 1;
    is($case->{quality_target_cer}, 0.25,       'quality target unchanged');
    is($case->{status},             'reviewed', 'recording was reviewed');
    for my $field (qw(source_url license sha256 reference max_regression_cer)) {
        ok(defined($case->{$field}), "recording has $field");
    }
    my $block = delete $blocks{$case->{id}} or die 'Unexpected or duplicate reviewed fixture';
    my ($source_id, $start, $count, $errors) = @{$block};
    my $source = $sources{$source_id} or die 'Missing licensed parent';
    is($case->{source_id},     $source_id,        'expected parent capture');
    is($case->{source_sha256}, $source->{sha256}, 'parent hash');
    for my $field (
        qw(author source_url license license_url download_url download_sha256 capture_utc baud shift mark)
        )
    {
        is($case->{$field}, $source->{$field}, "parent agrees on $field");
    }
    if (defined $source->{capture_utc}) {
        is(
            $case->{published_source_wav_sha256},
            $source->{published_source_wav_sha256},
            'original WAV hash'
        );
    }
    else {
        is($case->{upload_date}, $source->{upload_date}, 'amateur publication date');
        like($case->{capture_evidence}, qr/unknown/, 'uncertain capture date retained');
    }
    my $credits = bytes($case->{license_evidence});
    like($credits, qr/\Q$case->{author}\E/, 'recording author credited');
    is($case->{start_sample}, $start, 'reviewed first sample');
    is($case->{sample_count}, $count, 'complete message length');
    my $wav = bytes($case->{file});
    is(sha256_hex($wav), $case->{sha256}, 'recording hash');

    # Both files use the same canonical 44-byte PCM header apart from lengths.
    my $parent = bytes($source->{file});
    is(substr($wav, 8, 32), substr($parent, 8, 32), 'WAV format retained');
    is(
        sha256_hex(substr($wav,    44)),
        sha256_hex(substr($parent, 44 + 2 * $start, 2 * $count)),
        'exact parent PCM slice'
    );
    is($case->{baseline_errors}, $errors, 'reviewed edit count');
    is(int($case->{max_regression_cer} * length($case->{reference})),
        $errors, 'budget permits no additional edits');
}
is(scalar keys %blocks, 0, 'every reviewed message is present');
my %licenses = (
    'CC-BY-4.0'                => 'https://creativecommons.org/licenses/by/4.0/',
    'CC0-1.0'                  => 'https://creativecommons.org/publicdomain/zero/1.0/',
    'LicenseRef-Public-Domain' => 'https://commons.wikimedia.org/wiki/File:RTTY.ogg#Licensing'
);
for my $case (@{$free}) {
    $inventory{$case->{file}} = 1;
    for my $field (
        qw(author title source_url download_url download_sha256 sha256 license license_url license_evidence reference reference_method transformation_commands)
        )
    {
        ok(defined($case->{$field}), "$case->{id} has $field");
    }
    is($case->{license_url}, $licenses{$case->{license}}, 'recognised free recording licence');
    is(sha256_hex(bytes($case->{file})), $case->{sha256}, 'distributed free fixture hash');
    like($case->{download_sha256}, qr/\A[0-9a-f]{64}\z/, 'download hash retained');
    my $credits = bytes($case->{license_evidence});
    like($credits, qr/\Q$case->{source_url}\E/, 'source linked in distributed credits');
    for my $name (split /;\s*replacement\s+by\s+/x, $case->{author}) {
        like($credits, qr/\Q$name\E/, 'creator retained in distributed credits');
    }
    like($case->{reference_method}, qr/not an authoritative/, 'reference limits are explicit');
}
my @audio;
find(sub { push @audio, $File::Find::name if /\.wav\z/x }, 'corpus');
ok($inventory{$_}, "no unreviewed audio: $_") for @audio;
done_testing;
