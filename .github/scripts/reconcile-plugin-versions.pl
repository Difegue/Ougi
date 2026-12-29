#!/usr/bin/env perl
#
# Usage: reconcile-plugin-versions.pl <plugin-path>
use strict;
use warnings;
use File::Basename qw(basename);
use File::Copy qw(copy move);
use File::Path qw(make_path);
use File::Temp qw(tempdir);
use feature qw(say);

my @PLUGIN_INFO_FIELDS = qw(name type namespace author version description);

# Get updated plugin path
my $plugin_path = shift @ARGV or die "usage: $0 <plugin-path>\n";
die "Expected an artifact path, got '$plugin_path'\n"
  unless $plugin_path =~ m{\Aartifacts/([^/]+)/[^/]+/([^/]+\.pm)\z};
my ( $plugin_dir, $filename ) = ( $1, $2 );

die "Plugin file not found: $plugin_path\n" unless -f $plugin_path;

# Copy updated plugin to a temp directory
my $temp_dir  = tempdir( 'ougi-plugin-XXXXXX', TMPDIR => 1, CLEANUP => 1 );
my $temp_path = "$temp_dir/" . basename($plugin_path);
copy( $plugin_path, $temp_path ) or die "Cannot copy $plugin_path: $!\n";

# Revert the last commit, so the plugin at version N-1 is restored
system( 'git', 'revert', '--no-commit', 'HEAD' ) == 0
  or die "Could not non-committingly revert the merged commit\n";

# Parse version of the updated plugin
my $content = read_file_raw($temp_path);
my $info    = parse_plugin_artifact_content( $temp_path, $content );
my $version = $info->{version};

my $new_dir  = "artifacts/$plugin_dir/$version";
my $new_path = "$new_dir/$filename";
die "Target already exists: $new_path\n" if -e $new_path || -l $new_path;

# Move from temp folder to new folder for version N
make_path($new_dir);
move( $temp_path, $new_path ) or die "Cannot move plugin to $new_path: $!\n";

say "Reverted HEAD without committing.";
say "Moved updated plugin to $new_path";

# Copypasted from generate_registry.pl

sub read_file_raw {
    my ($path) = @_;
    open( my $fh, '<:raw', $path ) or die "Cannot read $path: $!\n";

    # local $/ temporarily undefines the input record separator (usually \n) to read the whole file at once
    my $content = do { local $/; <$fh> };
    close $fh or die "Cannot close $path: $!\n";
    return $content;
}

sub parse_plugin_artifact_content {
    my ( $path, $content ) = @_;
    my ($info_body) = $content =~ /sub\s+plugin_info\s*\{(.*?)^\}/ms;
    die "No plugin_info found in $path\n" unless defined $info_body;

    my %info;
    for my $field (@PLUGIN_INFO_FIELDS) {
        if ( $info_body =~ /\b$field\s*=>\s*"((?:[^"\\]|\\.)*)"/s ) {
            $info{$field} = $1;
        } elsif ( $info_body =~ /\b$field\s*=>\s*'((?:[^'\\]|\\.)*)'/s ) {
            $info{$field} = $1;
        } else {
            die "Missing '$field' in plugin_info for $path\n";
        }
    }

    $info{description} =~ s/\s*\n\s*/ /g;
    return \%info;
}