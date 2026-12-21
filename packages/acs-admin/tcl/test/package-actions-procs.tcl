ad_library {
    Regression tests for the package administration action panels.
}

aa_register_case -cats {api smoke production_safe} -procs {
    acs_admin::post_form
} acs_admin_package_action_panels {
    Render the actual panel markup for different package states, preserving
    conditional actions, navigation URLs, repeated fields and CSRF tokens.
} {
    set root [acs_package_root_dir acs-admin]
    set f [open $root/www/apm/version-view.adp]
    try {set adp [read $f]} finally {close $f}
    set start [string first {<div class="apm-package-actions">} $adp]
    if {$start < 0} {error "Missing package action panels"}
    set code [template::adp_compile -string [string range $adp $start end]]
    set package_key {panel-test<&>}
    set edit_package_info_href {version-edit?version_id=31}
    set version_files_href {version-files?version_id=31}
    set version_dependency_href {version-dependencies?version_id=31}
    set version_parameters_href {version-parameters?version_id=31}
    set version_callbacks_href {version-callbacks?version_id=31}
    set i18_href {version-i18n-index?version_id=31}
    set version_generate_href {version-generate-info?version_id=31}
    set instances_href {package-instances?package_key=panel-test}
    set reload_href {test-action?kind=reload&version_id=31&return_url=%2Facs-admin%2Fapm%2F}
    set watch_href {test-action?kind=watch&package_key=panel-test&paths=one&paths=two}
    foreach {scenario nr_instances create write archive state admin expected_forms} {
        singleton 1 0 1 1 disable 1 5
        multiple  4 1 1 1 disable 0 6
        inactive  0 1 1 0 enable  0 5
        archived  1 0 0 0 none    0 2
    } {
        set instance_create_href [expr {$create ? "test-action?kind=create&package_key=panel-test" : ""}]
        set version_write_href [expr {$write ? "test-action?kind=write&version_id=31" : ""}]
        set generate_tarball_href [expr {$archive ? "test-action?kind=archive&version_id=31" : ""}]
        set version_disable_href [expr {$state eq "disable" ? "test-action?kind=disable&version_id=31" : ""}]
        set version_enable_href [expr {$state eq "enable" ? "test-action?kind=enable&version_id=31" : ""}]
        set package_delete_href [expr {$state eq "none" ? "" : "package-delete?version_id=31"}]
        set sitewide_admin_href [expr {$admin ? "/acs-admin/package/panel-test/" : ""}]
        set html [template::adp_eval code]
        aa_equals "$scenario has four panels" [regexp -all {<section class="apm-package-panel} $html] 4
        foreach heading {Manage Development {Package files} {Disable / uninstall}} {
            aa_true "$scenario retains heading $heading" {[string first $heading $html] >= 0}
        }
        aa_equals "$scenario has labeled panel regions" [regexp -all {aria-labelledby="apm-} $html] 4
        aa_equals "$scenario retains all POST forms" [regexp -all {<form method="post"} $html] $expected_forms
        aa_equals "$scenario retains one token per POST form" [regexp -all {name="__csrf_token"} $html] $expected_forms
        aa_equals "$scenario introduces no other forms" [regexp -all {<form } $html] $expected_forms
        aa_equals "$scenario preserves repeated watch paths" [regexp -all {name="paths"} $html] 2
        aa_true "$scenario preserves the return URL" {
            [string first {name="return_url" value="/acs-admin/apm/"} $html] >= 0
        }
        aa_true "$scenario edit action opens the form by GET and retains its help" {
            [string first {href="version-edit?version_id=31" aria-describedby="apm-package-edit-help"} $html] >= 0 &&
            [string first {Edit package information} $html] >= 0 &&
            [string first {Also use this form to create a new version.} $html] >= 0
        }
        aa_true "$scenario keeps GET navigation" {
            [string first {href="version-files?version_id=31"} $html] >= 0 &&
            [string first {href="version-generate-info?version_id=31"} $html] >= 0
        }
        aa_equals "$scenario create-instance visibility preserved" \
            [expr {[string first {aria-label="Create instance"} $html] >= 0}] $create
        aa_equals "$scenario write visibility preserved" \
            [expr {[string first {aria-label="Write specification"} $html] >= 0}] $write
        aa_equals "$scenario archive visibility preserved" \
            [expr {[string first {aria-label="Generate distribution archive"} $html] >= 0}] $archive
        aa_equals "$scenario sitewide administration visibility preserved" \
            [expr {[string first {Sitewide administration} $html] >= 0}] $admin
        aa_equals "$scenario disable visibility preserved" \
            [expr {[string first {aria-label="Disable package"} $html] >= 0}] [expr {$state eq "disable"}]
        aa_equals "$scenario enable visibility preserved" \
            [expr {[string first {aria-label="Enable package"} $html] >= 0}] [expr {$state eq "enable"}]
        aa_true "$scenario escapes the displayed specification path" {
            [string first [ns_quotehtml "packages/$package_key/$package_key.info"] $html] >= 0
        }
        if {$state ne "none"} {
            aa_true "$scenario uninstall still opens its GET confirmation" {
                [string first {href="package-delete?version_id=31"} $html] >= 0
            }
        } else {
            aa_true "archived version explains unavailable status actions" {
                [string first {No status changes are available} $html] >= 0
            }
        }
        if {$nr_instances == 0} {
            aa_true "empty instance list is explained" {[string first {No installed instances.} $html] >= 0}
        } else {
            aa_true "$scenario displays the instance count" {
                [string first "class=\"apm-package-count\">$nr_instances</span>" $html] >= 0
            }
        }
    }
    # Exercise the production controller's instance-action preparation in isolation.
    set f [open $root/www/apm/version-view.tcl]
    try {set source [read $f]} finally {close $f}
    set start [string first {set nr_instances [apm_num_instances} $source]
    set end [string first {set edit_package_info_href} $source $start]
    set block [string range $source $start $end-1]
    set child [interp create]
    try {
        interp eval $child {
            proc apm_num_instances args {return $::count}
            proc export_vars args {return [lindex $args 1]}
            proc ad_return_url {} {return /acs-admin/apm/}
            set package_key panel-test
        }
        foreach {count singleton expected} {0 1 1 1 1 0 4 0 1 4 1 0} {
            interp eval $child [list set count $count]
            interp eval $child [list set singleton_p $singleton]
            interp eval $child $block
            aa_equals "instance creation remains conditional: count=$count singleton=$singleton" \
                [interp eval $child {expr {$instance_create_href ne ""}}] $expected
            aa_equals "instance list URL remains available" \
                [interp eval $child {set instances_href}] package-instances
        }
    } finally {
        interp delete $child
    }
}
