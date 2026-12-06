package LinWIN::Safety;
use strict;
use warnings;
use Exporter 'import';
our @EXPORT_OK = qw(inventory_warnings);
sub inventory_warnings {
    my ($device) = @_;
    die "Invalid device record\n" unless ref($device) eq 'HASH';
    my @warnings;
    push @warnings, 'Not a disk' unless ($device->{type} // '') eq 'disk';
    push @warnings, 'Read-only or unknown status' unless defined($device->{ro}) && !$device->{ro};
    push @warnings, 'Mount status unknown' unless ref($device->{mountpoints}) eq 'ARRAY';
    push @warnings, 'Mounted filesystem' if ref($device->{mountpoints}) eq 'ARRAY' && grep { defined($_) && length($_) } @{$device->{mountpoints}};
    if (ref($device->{children}) eq 'ARRAY') {
        push @warnings, inventory_warnings($_) for @{$device->{children}};
    }
    return @warnings;
}
1;
