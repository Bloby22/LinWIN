use strict;
use warnings;
use Test::More;
use LinWIN::Safety qw(inventory_warnings);
my @warnings = inventory_warnings({type=>'disk', ro=>1, mountpoints=>['/']});
ok(grep(/Read-only/, @warnings), 'read-only warning');
ok(grep(/Mounted/, @warnings), 'mount warning');
ok(grep(/unknown/, inventory_warnings({type=>'disk'})), 'unknown status warning');
done_testing;
