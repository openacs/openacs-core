ad_page_contract {
    Control page for an individual server.
} {
    path:notnull
}

# Report links contain absolute paths, but may outlive the report files.
# Only accept ordinary installation reports directly in XMLReportDir, as
# listed by index.tcl. Normalize the parent path to reject traversal and
# directory symlinks, and reject final-component symlinks as well.
set report_dir [aa_test::xml_report_dir]
set valid_report_p 0
if {$report_dir ne "" && [file pathtype $path] eq "absolute"} {
    if {![catch {
        set report_dir [file dirname [file normalize [file join $report_dir .report-root]]]
        set report_path [file normalize $path]
        set valid_report_p [expr {
            [file dirname $report_path] eq $report_dir
            && [string match "*-installreport.xml" [file tail $report_path]]
            && [file isfile $report_path]
            && [file type $path] eq "file"
            && [file readable $report_path]
        }]
    }]} {
        if {$valid_report_p} {set path $report_path}
    } else {
        set valid_report_p 0
    }
}
if {!$valid_report_p} {
    ns_returnnotfound
    ad_script_abort
}

aa_test::parse_install_file -path $path -array service

set admin_p [permission::permission_p -object_id [ad_conn package_id] -privilege admin]

set test_path [aa_test::test_file_path -install_file_path $path]
# A related test report must not redirect reads through a symlink either.
set has_test_report_p [expr {[file isfile $test_path] && [file type $test_path] eq "file"}]

multirow create testcase_failures testcase_id count

if { $has_test_report_p } {
    aa_test::parse_test_file -path $test_path -array test

    array set testcase_failure $test(testcase_failure)
    foreach testcase_id [array names testcase_failure] {
        multirow append testcase_failures $testcase_id $testcase_failure($testcase_id)
    }
}

set page_title "Control Page for Server $service(name)"
set context [list $page_title]

set admin_login_url [export_vars -base "$service(url)/register/auto-login" {
    {email {$service(adminemail)}} {password {$service(adminpassword)}}
}]

set rebuild_url [export_vars -base rebuild-server { { server $service(name) } }]
set rebuild_log_url "/rebuild-$service(name).log"

template::add_confirm_handler \
    -id "action-rebuild" \
    -message "Are you sure you want to wipe and rebuild this server?"


# Local variables:
#    mode: tcl
#    tcl-indent-level: 4
#    indent-tabs-mode: nil
# End:
