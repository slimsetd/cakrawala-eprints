package EPrints::Plugin::Screen::EPMC::Cakrawala;

use strict;
use warnings;

use EPrints::Plugin::Screen::EPMC::Theme;
use File::Copy qw(copy);
use File::Path qw(make_path);
use File::Compare qw(compare);
use File::Basename qw(dirname);

our @ISA = ('EPrints::Plugin::Screen::EPMC::Theme');

sub new
{
    my ($class, %params) = @_;
    my $self = $class->SUPER::new(%params);

    $self->{disable} = 0;

    return $self;
}

sub _package
{
    my ($self) = @_;

    return $self->{repository}
        ->dataset("epm")
        ->dataobj("cakrawala_theme");
}

sub _paths
{
    my ($self) = @_;

    my $repo = $self->{repository};
    my $root = $repo->config("archiveroot");
    my $base = $repo->config("base_path");

    return (
        "$base/lib/themes/cakrawala/lang/en/static/index.xpage",
        "$root/cfg/lang/en/static/index.xpage",
        "$root/cfg/cakrawala-state"
    );
}

sub _message
{
    my ($self, $type, $message) = @_;

    $self->{processor}->add_message(
        $type,
        $self->{repository}->xml->create_text_node($message)
    );
}

sub _invalidate_homepage
{
    my ($self) = @_;

    my $root = $self->{repository}->config("archiveroot");

    foreach my $suffix (
        qw(html head page title title.textonly)
    )
    {
        my $file = "$root/html/en/index.$suffix";

        unlink($file) if -f $file;
    }
}

use File::Temp qw(tempfile);

sub _exists
{
    my ($path) = @_;
    return -e $path || -l $path;
}

sub _dir
{
    my ($path) = @_;
    make_path($path) unless -d $path;
    die "Directory not writable: $path\n"
        unless -d $path && -w $path && -x $path;
}

sub _same
{
    my ($a,$b) = @_;
    return -f $a && !-l $a && -f $b && !-l $b
        && compare($a,$b) == 0;
}

sub _cfg_paths
{
    my ($self) = @_;
    my $repo = $self->{repository};
    my $root = $repo->config("archiveroot");
    my $base = $repo->config("base_path");
    return (
        "$base/lib/epm/cakrawala_theme/cfg/cfg.d/zz_cakrawala.pl",
        "$root/cfg/cfg.d/zz_cakrawala.pl",
        "$root/cfg/epm/cakrawala_theme"
    );
}

sub _run
{
    my ($self,$method) = @_;
    my $result = eval { $self->$method() };
    return $result unless $@;
    my $error = $@;
    chomp $error;
    if ($ENV{MOD_PERL} || $ENV{GATEWAY_INTERFACE} ||
        eval { $self->{processor}->isa("EPrints::ScreenProcessor") })
    {
        $self->_message("error", $error);
        return 0;
    }
    die "$error\n";
}

sub _refresh
{
    my ($self) = @_;
    eval {
        $self->_static;
        $self->_invalidate_homepage;
        $self->reload_config;
    };
    if ($@)
    {
        my $error = $@;
        $self->_message("warning",
            "Package state saved; static refresh needs attention: $error");
    }
}

sub action_enable
{
    my ($self) = @_;
    return $self->_run("_enable_checked");
}

sub _enable_checked
{
    my ($self) = @_;
    my $epm = $self->_package
        or die "CAKRAWALA package not found\n";
    local $self->{processor}->{dataobj} = $epm;

    my ($source,$target,$state) = $self->_paths;
    my ($cfg_source,$cfg,$marker) = $self->_cfg_paths;
    my $home_snapshot = "$state/installed.xpage";
    my $cfg_snapshot = "$state/installed.pl";

    if (_exists($marker))
    {
        die "Incomplete CAKRAWALA activation; review required\n"
            unless -f $marker && !-l $marker &&
            _same($target,$home_snapshot) && _same($cfg,$cfg_snapshot);
        $self->_message("warning","CAKRAWALA is already enabled.");
        return 1;
    }

    # A single archive can have only one active theme.
    my $repo = $self->{repository};
    my $root = $repo->config("archiveroot");
    my $active_theme = $repo->config("theme");
    die "Disable NUSANTARA first using its native controller; configuration preserved\n"
        if _exists("$root/cfg/epm/nusantara_theme") ||
           _exists("$root/cfg/nusantara-state") ||
           _exists("$root/cfg/cfg.d/zz_nusantara.pl");
    die "Another theme is configured; disable or review it first\n"
        if defined($active_theme) && $active_theme ne "" &&
           $active_theme ne "default" && $active_theme ne "cakrawala";

    die "Existing CAKRAWALA state requires review\n" if _exists($state);
    die "Custom homepage detected; existing homepage preserved\n"
        if _exists($target);
    die "Existing configuration preserved; manual review required\n"
        if _exists($cfg) || _exists("$cfg.epmsave") || _exists("$cfg.epmnew");
    die "CAKRAWALA package source missing\n"
        unless -f $source && -r $source && -f $cfg_source && -r $cfg_source;

    # Check write access as the actual EPrints service user.
    _dir(dirname($state));
    _dir(dirname($target));
    _dir(dirname($cfg));
    _dir(dirname($marker));

    my ($created,$published,$native_attempted,$tmp) = (0,0,0,undef);
    my $ok = eval {
        mkdir($state,0770) or die "Cannot create state: $!\n";
        $created = 1;
        chmod(02770,$state) or die "Cannot set state permissions: $!\n";
        copy($source,$home_snapshot) or die "Cannot save homepage: $!\n";
        copy($cfg_source,$cfg_snapshot) or die "Cannot save configuration: $!\n";
        die "Snapshot verification failed\n"
            unless _same($source,$home_snapshot) &&
                   _same($cfg_source,$cfg_snapshot);

        my $fh;
        ($fh,$tmp) = tempfile(".cakrawala-XXXXXX",
            DIR => dirname($target), UNLINK => 0);
        close($fh) or die "Cannot close temporary file: $!\n";
        copy($home_snapshot,$tmp) or die "Cannot stage homepage: $!\n";
        chmod(0644,$tmp) or die "Cannot set homepage permissions: $!\n";

        $native_attempted = 1;
        die "Native activation failed\n" unless $epm->enable($self->{processor});
        die "Native activation verification failed\n"
            unless -f $marker && !-l $marker && _same($cfg,$cfg_snapshot);

        # Atomic installation: link refuses to overwrite any existing file.
        link($tmp,$target) or die "Homepage installation failed: $!\n";
        $published = 1;
        unlink($tmp) or die "Cannot remove temporary file: $!\n";
        undef $tmp;
        die "Homepage verification failed\n" unless _same($target,$home_snapshot);
        1;
    };

    if (!$ok)
    {
        my $error = $@ || "Unknown activation error";
        chomp $error;
        my $clean = 1;
        if (defined $tmp && _exists($tmp))
        {
            $clean = 0 unless unlink($tmp);
        }
        if ($published && _exists($target))
        {
            $clean = 0 unless _same($target,$home_snapshot) && unlink($target);
        }
        if ($native_attempted && (_exists($cfg) || _exists($marker)))
        {
            if ((_exists($cfg) && !_same($cfg,$cfg_snapshot)) ||
                -l $marker || _exists("$cfg.epmsave") || _exists("$cfg.epmnew"))
            {
                $clean = 0; # Never delete unexpected administrator files.
            }
            else
            {
                my $rolled = eval { $epm->disable($self->{processor}) };
                $clean = 0 unless $rolled && !_exists($cfg) && !_exists($marker);
            }
        }
        if ($created && $clean)
        {
            foreach my $file ($home_snapshot,$cfg_snapshot)
            {
                $clean = 0 if _exists($file) && !unlink($file);
            }
            $clean = 0 unless rmdir($state);
        }
        die "$error; " . ($clean ? "rollback completed" :
            "manual recovery required; state retained where possible") . "\n";
    }

    $self->_refresh;
    $self->_message("message","CAKRAWALA enabled. Regenerate static pages.");
    return 1;
}

sub action_disable
{
    my ($self) = @_;
    return $self->_run("_disable_checked");
}

sub _disable_checked
{
    my ($self) = @_;
    my $epm = $self->_package
        or die "CAKRAWALA package not found\n";
    local $self->{processor}->{dataobj} = $epm;

    my ($source,$target,$state) = $self->_paths;
    my ($cfg_source,$cfg,$marker) = $self->_cfg_paths;
    my $home_snapshot = "$state/installed.xpage";
    my $cfg_snapshot = "$state/installed.pl";

    if (!_exists($marker) && !_exists($state) && !_exists($cfg))
    {
        $self->_message("warning","CAKRAWALA is already disabled.");
        return 1;
    }

    die "Incomplete CAKRAWALA state; review required\n"
        unless -d $state && !-l $state && -f $marker && !-l $marker;
    die "Homepage modified or missing; existing file preserved\n"
        if !_same($target,$home_snapshot);
    die "Configuration modified or missing; existing file preserved\n"
        if !_same($cfg,$cfg_snapshot) ||
           _exists("$cfg.epmsave") || _exists("$cfg.epmnew");

    _dir($state);
    _dir(dirname($state));
    _dir(dirname($target));
    _dir(dirname($cfg));
    _dir(dirname($marker));

    opendir(my $dh,$state) or die "Cannot inspect state: $!\n";
    my @extra = grep { $_ ne "." && $_ ne ".." &&
        $_ ne "installed.xpage" && $_ ne "installed.pl" } readdir($dh);
    closedir($dh);
    die "Unexpected state files; review required\n" if @extra;

    die "Native deactivation failed; state retained\n"
        unless $epm->disable($self->{processor});
    die "Native deactivation incomplete; state retained\n"
        if _exists($cfg) || _exists($marker);

    die "Homepage changed during deactivation; state retained\n"
        unless _same($target,$home_snapshot);
    unlink($target) or die "Cannot remove homepage; state retained: $!\n";

    unlink($home_snapshot) or die "Cannot remove homepage snapshot: $!\n";
    unlink($cfg_snapshot) or die "Cannot remove configuration snapshot: $!\n";
    rmdir($state) or die "Cannot remove CAKRAWALA state: $!\n";

    $self->_refresh;
    $self->_message("message","CAKRAWALA disabled. Regenerate static pages.");
    return 1;
}

1;
