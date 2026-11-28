#!/usr/bin/env perl
use strict;
use warnings;
use FindBin;
use lib "$FindBin::Bin/../lib/perl";
use LinWIN::ISO qw(inspect_iso);
use JSON::PP qw(encode_json);
die "Usage: perl validate.pl ISO_PATH\n" unless @ARGV == 1;
print encode_json(inspect_iso($ARGV[0])), "\n";
