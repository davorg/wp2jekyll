use v5.36;
use Test::More;
use File::Temp qw(tempdir);
use FindBin qw($Bin);
use Path::Tiny;
use YAML::XS qw(Load LoadFile);
use IPC::Run qw(run);

my $temporary = path(tempdir(CLEANUP => 1));
my $fixture_lib = $temporary->child('lib');
$fixture_lib->mkpath;

# Exercise the real CLI with an empty WordPress fixture, without connecting to
# a database or formatting any post content through PHP.
$fixture_lib->child('DBI.pm')->spew_utf8(<<'FIXTURE');
package DBI;
use v5.36;
sub connect { bless {}, 'ScaffoldFixtureDB' }
package ScaffoldFixtureDB;
sub selectall_hashref {
    return {
        home => { option_value => $ENV{WP2JEKYLL_TEST_HOME} },
        blogname => { option_value => 'Fixture &amp; blog' },
        blogdescription => { option_value => 'A migrated blog' },
        timezone_string => { option_value => 'Europe/London' },
    };
}
sub selectall_arrayref { [] }
sub disconnect { 1 }
1;
FIXTURE

sub scaffold ($destination, $home) {
    local $ENV{WP2JEKYLL_TEST_HOME} = $home;
    my ($stdout, $stderr);
    my @command = ($^X, "-I$fixture_lib", "$Bin/../bin/wp2jekyll",
        '--database', 'fixture', '--prefix', 'wp_', '--output', "$destination", '--scaffold');
    ok(run(\@command, \my $stdin, \$stdout, \$stderr), 'scaffold CLI succeeds')
        or diag($stdout // '', $stderr // '');
}

sub front_matter ($file) {
    my ($yaml) = $file->slurp_utf8 =~ /\A---\n(.*?)\n---/s;
    return Load($yaml);
}

my $site = $temporary->child('site');
scaffold($site, 'https://example.test');
my $config = LoadFile($site->child('_config.yml'));
is($config->{remote_theme}, 'davorg/minimal-improvements@v1.0.0', 'new scaffold pins stable theme');
is($config->{title}, 'Fixture & blog', 'WordPress metadata is preserved');
is($config->{timezone}, 'Europe/London', 'WordPress timezone is retained');
is($config->{minimal_improvements_skin}, 'default', 'canonical skin setting is available');
ok($config->{list_teasers}, 'featured-image thumbnails are enabled');
is($config->{paginate}, 10, 'numbered homepage pagination keeps its page size');
is($config->{comments}{provider}, 'wordpress', 'historical comments stay configured');
my ($posts) = grep { $_->{scope}{type} eq 'posts' } $config->{defaults}->@*;
my ($pages) = grep { $_->{scope}{type} eq 'pages' } $config->{defaults}->@*;
ok($posts->{values}{author_profile}, 'posts display the configured author');
ok(exists $pages->{values}{post_pagination} && !$pages->{values}{post_pagination},
   'standalone pages opt out of document navigation');
ok(front_matter($site->child('index.html'))->{author_profile}, 'homepage also displays the configured author');
ok(!exists $config->{home} && !exists $config->{head} && !exists $config->{analytics},
   'optional presentation, assets and analytics are not silently enabled');
is($site->child('CNAME')->slurp_utf8, "example.test\n", 'root site gets a CNAME');

# Re-running must not replace an existing site's settings, homepage or links.
$site->child('_config.yml')->spew_utf8("custom: retained\n");
$site->child('index.html')->spew_utf8("Existing homepage\n");
$site->child('_data/navigation.yml')->spew_utf8("main: []\n");
scaffold($site, 'https://example.test');
is($site->child('_config.yml')->slurp_utf8, "custom: retained\n", 'existing configuration is retained');
is($site->child('index.html')->slurp_utf8, "Existing homepage\n", 'existing homepage is retained');
is($site->child('_data/navigation.yml')->slurp_utf8, "main: []\n", 'existing navigation is retained');

my $subpath = $temporary->child('subpath');
scaffold($subpath, 'https://example.test/blog/');
my $sub_config = LoadFile($subpath->child('_config.yml'));
is($sub_config->{url}, 'https://example.test', 'subpath site retains its origin');
is($sub_config->{baseurl}, '/blog', 'subpath site retains its base URL');
ok(!$subpath->child('CNAME')->exists, 'subpath site does not receive a root domain CNAME');
done_testing;
