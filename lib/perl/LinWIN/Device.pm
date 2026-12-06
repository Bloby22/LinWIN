package LinWIN::Device;
use strict;
use warnings;
use JSON::PP qw(decode_json);
use Exporter 'import';
our @EXPORT_OK = qw(parse_devices);
sub parse_devices {
    my ($json) = @_;
    my $data = decode_json($json);
    die "Invalid device inventory\n" unless ref($data) eq 'HASH' && ref($data->{blockdevices}) eq 'ARRAY';
    return $data->{blockdevices};
}
1;
