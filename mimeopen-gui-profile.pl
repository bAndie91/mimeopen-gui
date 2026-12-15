#!/usr/bin/perl
# Profiles mimeopen-gui without changing anything: how long the window takes to come up, and how long ticking and unticking
# the MIME type checkboxes at the top takes, with the time of the subs which take it. Core Perl modules only (plus what the
# program needs itself). It reads the settings and the desktop files, it writes none.
#
# usage:  perl mimeopen-gui-profile.pl /path/to/mimeopen-gui FILE...        (the arguments are the ones of mimeopen-gui)
# The report is printed and saved in mimeopen-gui-profile-report.txt of the current directory: send that file.
# It needs the display (run it with xvfb-run -a perl ... on a machine without one).
#
# No "use strict" or "use warnings" here: the program is evaluated below, and it would inherit them.
use Time::HiRes ();
use B ();
use Config;
use File::Find ();
BEGIN { $Prof::T_START = Time::HiRes::time(); }

package Prof;

my ($app, @args) = @ARGV;
die "usage: perl $0 /path/to/mimeopen-gui FILE...\n" if not defined $app or not -f $app;
my @report;
my @warnings;
sub say_report { my $line = join '', @_; push @report, $line; print STDERR $line; }
sub now { return Time::HiRes::time(); }

# the places the program looks at (the same rules as its own, in short), before it starts: how many files, on what kind of file system
sub environment
{
	say_report("== environment\n");
	say_report(sprintf("perl %s on %s, %s\n", $main::Config{version}, $main::Config{archname}, scalar(`uname -sr 2>&1`) =~ s/\s+$//r));
	for my $module (qw(Gtk2 Glib File::MimeInfo File::MimeInfo::Applications File::DesktopEntry File::BaseDir))
	{
		my $v = eval "require $module; \$${module}::VERSION";
		say_report("  $module " . ($v // 'not found') . "\n");
	}
	say_report("  $_=" . ($ENV{$_} // '(not set)') . "\n") for qw(XDG_DATA_HOME XDG_DATA_DIRS XDG_CONFIG_HOME XDG_CONFIG_DIRS LANG);
	my $home = $ENV{HOME};
	my @dirs = ($ENV{XDG_DATA_HOME} || "$home/.local/share", split(/:/, $ENV{XDG_DATA_DIRS} || '/usr/local/share:/usr/share'));
	my %seen;
	for my $dir (grep { length and !$seen{$_}++ } map { "$_/applications" } @dirs)
	{
		if(not -d $dir) { say_report("  $dir: does not exist\n"); next; }
		my $count = 0;
		File::Find::find({no_chdir => 1, wanted => sub { $count++ if /\.desktop$/ }}, $dir);
		my $fs = `stat -f -c %T '$dir' 2>&1`; $fs =~ s/\s+$//;
		my $cache = -f "$dir/mimeinfo.cache" ? sprintf('mimeinfo.cache %s', scalar localtime((stat "$dir/mimeinfo.cache")[9])) : 'NO mimeinfo.cache';
		say_report("  $dir: $count desktop files, file system $fs, $cache\n");
	}
	my $commands = 0;
	for my $dir (split /:/, $ENV{PATH}) { my $fs = `stat -f -c %T '$dir' 2>&1`; $fs =~ s/\s+$//; my @f = glob "$dir/*"; $commands += @f; say_report("  PATH $dir: " . scalar(@f) . " files, file system $fs\n") if @f > 500 or $fs !~ /ext|btrfs|xfs|tmpfs|overlay|zfs/; }
	say_report("  commands in PATH: $commands\n");
	say_report("  arguments: @args\n");
}

# the time of the subs, summed up for the outermost calls of each
my (%time, %calls, %depth);
sub wrap
{
	my ($name) = @_;
	no strict 'refs'; no warnings 'redefine';
	my $orig = \&{$name};
	*{$name} = sub {
		my $outer = !$depth{$name}++;
		my $t = Prof::now();
		my @r; my $want = wantarray;
		if($want) { @r = $orig->(@_); } elsif(defined $want) { $r[0] = $orig->(@_); } else { $orig->(@_); }
		$time{$name} += Prof::now() - $t if $outer;
		$calls{$name}++;
		$depth{$name}--;
		return $want ? @r : $r[0];
	};
}

# called by the program before it does anything: all the subs of the program, and the ones of the libraries which do the work
sub install
{
	my @packages = ('main', $Prof::source =~ /^package\s+([\w:]+)\s*;/mg);
	my @names;
	for my $package (@packages)
	{
		no strict 'refs';
		for my $symbol (keys %{"${package}::"})
		{
			my $cv = *{"${package}::$symbol"}{CODE} or next;
			my $b = B::svref_2object($cv);
			next if not $b->isa('B::CV') or $b->XSUB or ($b->FILE // '') ne $app;
			push @names, "${package}::$symbol";
		}
	}
	push @names, qw(File::MimeInfo::Magic::magic File::MimeInfo::mimetype File::MimeInfo::default File::MimeInfo::globs
		File::MimeInfo::Applications::_default File::MimeInfo::Applications::_others File::MimeInfo::Applications::_read_list
		File::MimeInfo::Applications::mime_applications_all File::MimeInfo::Applications::mime_applications
		File::DesktopEntry::read File::Find::find File::MimeInfo::mimetype_canon);
	wrap($_) for grep { defined &{$_} } @names;
	$main::MIMEOPEN_COMMAND_PROFILED = 1;
}

sub top
{
	my ($title, $count) = @_;
	say_report("-- $title\n");
	say_report(sprintf("   %9s %8s %9s  %s\n", 'ms', 'calls', 'ms/call', 'sub (time including what it calls; the subs of the program, and of the libraries which do the work)'));
	my @names = sort { $time{$b} <=> $time{$a} } keys %time;
	for my $name (@names[0 .. ($#names < $count - 1 ? $#names : $count - 1)])
	{
		say_report(sprintf("   %9.1f %8d %9.3f  %s\n", $time{$name} * 1000, $calls{$name}, $time{$name} * 1000 / $calls{$name}, $name =~ s/^main:://r));
	}
	%time = (); %calls = ();
}

sub busy_events
{
	# the time the window takes to handle its pending events (the drawing of the rows, the layout)
	my $busy = 0;
	my $idle_since = now();
	while(now() - $idle_since < 0.3)
	{
		if(Gtk2->events_pending)
		{
			my $t = now();
			Gtk2->main_iteration_do(0) while Gtk2->events_pending;
			$busy += now() - $t;
			$idle_since = now();
		}
		else
		{
			Time::HiRes::sleep(0.01);
		}
	}
	return $busy;
}

# replaces the main loop of the program
sub scenario
{
	$SIG{CHLD} = 'DEFAULT';
	my $startup = now() - $Prof::T_START;
	say_report("\n== startup\n");
	say_report(sprintf("window built, until the main loop would start: %.0f ms (all of it: the modules, the files, the settings, the window)\n", $startup * 1000));
	top('startup', 30);
	say_report(sprintf("first drawing of the window and its rows: %.0f ms\n", busy_events() * 1000));
	top('first drawing', 8);

	my @types = sort keys %main::Mime_Type_Button;
	say_report("\n== ticking and unticking the MIME type checkboxes at the top (" . (@types ? scalar(@types) . " MIME types: @types" : "there is one MIME type only, so there are none") . ")\n");
	if(@types < 2)
	{
		say_report("only one MIME type: refreshing the list of the applications 6 times instead\n");
		for my $i (1 .. 6)
		{
			my $t = now(); main::refresh_app_list(); my $handler = now() - $t;
			$t = now(); Gtk2->main_iteration_do(0) while Gtk2->events_pending; my $draw = now() - $t;
			say_report(sprintf("  refresh %d: %.0f ms, drawing %.0f ms\n", $i, $handler * 1000, $draw * 1000));
			top('the last refresh', 30) if $i == 5;
			%time = (); %calls = ();
		}
	}
	else
	{
		my ($sum, $n) = (0, 0);
		for my $round (1 .. 2)
		{
			for my $type (@types[0 .. ($#types < 3 ? $#types : 3)])
			{
				for my $state (0, 1)
				{
					my $t = now(); $main::Mime_Type_Button{$type}->set_active($state); my $handler = now() - $t;
					$t = now(); Gtk2->main_iteration_do(0) while Gtk2->events_pending; my $draw = now() - $t;
					say_report(sprintf("  round %d: %-30s %-4s: list rebuilt in %4.0f ms, drawn in %4.0f ms\n", $round, $type, $state ? 'on' : 'off', $handler * 1000, $draw * 1000));
					($sum, $n) = ($sum + $handler, $n + 1) if $round == 2;
					top("the last of these (round 2, $type " . ($state ? 'on' : 'off') . ')', 30) if $round == 2 and $type eq $types[0] and $state == 0;
					%time = (); %calls = ();
				}
			}
		}
		say_report(sprintf("average of round 2: %.0f ms\n", $sum / $n * 1000));
	}

	say_report("\n== what the program said on stderr (warnings about the applications directories, the stale caches, the shadowed files)\n");
	say_report("  $_") for @warnings;
	say_report("  (nothing)\n") if not @warnings;
	open my $fh, '>', 'mimeopen-gui-profile-report.txt' or die "cannot write the report: $!";
	print $fh @report;
	close $fh;
	print STDERR "\nreport saved in " . Cwd::getcwd() . "/mimeopen-gui-profile-report.txt\n";
	exit 0;
}

require Cwd;
environment();
$SIG{__WARN__} = sub { push @warnings, @_; print STDERR @_; };
open my $fh, '<', $app or die "$app: $!";
$Prof::source = do { local $/; <$fh> };
close $fh;
my $src = $Prof::source;
$src =~ s/^Gtk2->main\(\);\s*\nexit\(\$EXIT_STATUS\);/Prof::scenario();\nexit(\$EXIT_STATUS);/m or die "this version of the program has no main loop call which can be replaced\n";
$src =~ s/^\#!.*\n//;
$src =~ s/^(\$MIMEOPEN_COMMAND = \$0;)/Prof::install();\n$1/m or die "this version of the program has no place to start the profiling at\n";
@ARGV = @args;
eval "package main;\n#line 1 \"$app\"\n$src";
die $@ if $@;
