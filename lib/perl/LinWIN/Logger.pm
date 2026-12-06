package LinWIN::Logger;
use strict;
use warnings;
use JSON::PP qw(encode_json);
use Exporter 'import';
our @EXPORT_OK = qw(log_event);
sub log_event {
    my ($level, $message) = @_;
    print STDERR encode_json({ level => $level, message => $message, timestamp => time }), "\n";
}
1;
