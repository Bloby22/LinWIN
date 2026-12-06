package LinWIN::ISO;
use strict;
use warnings;
use Exporter 'import';
our @EXPORT_OK = qw(inspect_iso);
sub inspect_iso {
    my ($path) = @_;
    die "Unreadable ISO file\n" unless defined($path) && -f $path && -r $path;
    my $size = -s $path;
    die "Empty ISO file\n" unless $size;
    return { bytes => $size, content_verified => 0 };
}
1;
