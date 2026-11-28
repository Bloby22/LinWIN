use strict;
use warnings;
use Test::More;
use LinWIN::Device qw(parse_devices);
is_deeply(parse_devices('{"blockdevices":[]}'), [], 'empty inventory');
eval { parse_devices('{}') };
ok($@, 'reject missing inventory');
done_testing;
