#!/usr/bin/env perl
use strict;
use warnings;
use FindBin;
use lib "$FindBin::Bin/../lib/perl";
use LinWIN::Device qw(parse_devices);
use LinWIN::Safety qw(inventory_warnings);
use JSON::PP qw(encode_json);
open my $fh, '-|', 'lsblk', '--json', '--output', 'NAME,TYPE,RO,MOUNTPOINTS' or die "Cannot start lsblk: $!";
my $json = do { local $/; <$fh> };
close $fh or die "lsblk failed\n";
my @report = map { { name => $_->{name}, warnings => [inventory_warnings($_)] } } @{parse_devices($json)};
print encode_json({ diagnostic_only => 1, report => \@report }), "\n";
