ad_library {
    Regression tests for installation report URL validation.
}

aa_register_case -cats {api smoke production_safe} -procs {
    aa_test::xml_report_dir aa_test::parse_install_file
} aa_test_server_report_paths {
    Missing or out-of-directory reports return 404 before parsing. Existing
    reports in XMLReportDir remain accessible. Exercise the production page
    with real filesystem paths and isolated request/template services.
} {
    set channel [open [file join [acs_package_root_dir acs-automated-testing] www server.tcl]]
    try {set source [read $channel]} finally {close $channel}
    set directory [ad_tmpnam]
    set child [interp create]
    try {
        file mkdir $directory/reports $directory/reports-other
        foreach relative {reports/host-main-installreport.xml reports/host-main-testreport.xml
                          reports-other/outside-installreport.xml reports/unrelated.xml} {
            set channel [open $directory/$relative w]
            puts $channel fixture
            close $channel
        }
        file mkdir $directory/reports/directory-installreport.xml
        file link -symbolic $directory/reports/link-installreport.xml \
            $directory/reports-other/outside-installreport.xml
        file link -symbolic $directory/reports/escape $directory/reports-other
        file link -symbolic $directory/report-alias $directory/reports
        interp eval $child {
            proc ad_page_contract {args} {}
            proc ns_returnnotfound {} {incr ::notfound}
            proc ad_script_abort {} {
                return -code error -errorcode {AD EXCEPTION ad_script_abort} {}
            }
            proc ad_conn {args} {return 1}
            proc multirow {args} {}
            proc export_vars {args} {return {}}
            namespace eval permission {proc permission_p {args} {return 0}}
            namespace eval template {proc add_confirm_handler {args} {}}
            namespace eval aa_test {
                proc xml_report_dir {} {return $::configured_directory}
                proc parse_install_file {args} {
                    lappend ::parsed [dict get $args -path]
                    upvar 1 [dict get $args -array] service
                    array set service {name fixture url https://fixture.example/}
                }
                proc test_file_path {args} {
                    return [file dirname [dict get $args -install_file_path]]/host-main-testreport.xml
                }
                proc parse_test_file {args} {
                    lappend ::parsed_tests [dict get $args -path]
                    upvar 1 [dict get $args -array] test
                    set test(testcase_failure) {}
                }
            }
        }
        interp eval $child [list set source $source]
        foreach {name relative expected} {
            existing reports/host-main-installreport.xml 0
            normalized reports/../reports/host-main-installreport.xml 0
            missing reports/missing-installreport.xml 1
            sibling-prefix reports-other/outside-installreport.xml 1
            traversal reports/../reports-other/outside-installreport.xml 1
            symlink reports/link-installreport.xml 1
            symlink-directory reports/escape/outside-installreport.xml 1
            directory reports/directory-installreport.xml 1
            unrelated reports/unrelated.xml 1
        } {
            interp eval $child [list set configured_directory $directory/reports]
            interp eval $child [list set path $directory/$relative]
            interp eval $child {
                set notfound 0
                set parsed {}
                set parsed_tests {}
                set code [catch {eval $source} result options]
            }
            aa_equals "$name: expected 404 count" [interp eval $child {set notfound}] $expected
            if {$expected} {
                aa_equals "$name: page stops after 404" \
                    [interp eval $child {dict get $options -errorcode}] {AD EXCEPTION ad_script_abort}
                aa_equals "$name: no report is parsed" [interp eval $child {set parsed}] {}
            } else {
                aa_equals "$name: existing report renders without exception" \
                    [interp eval $child {set code}] 0
                aa_equals "$name: parser receives the normalized report path" \
                    [interp eval $child {set parsed}] [list [file normalize $directory/reports/host-main-installreport.xml]]
            }
        }
        # A symlink used as XMLReportDir itself is a valid configuration.
        foreach configured [list "" $directory/report-alias] {
            interp eval $child [list set configured_directory $configured]
            interp eval $child [list set path $directory/reports/host-main-installreport.xml]
            interp eval $child {set notfound 0; set code [catch {eval $source}]}
            aa_equals "Configured directory '$configured': expected 404" \
                [interp eval $child {set notfound}] [expr {$configured eq ""}]
        }
        file delete $directory/reports/host-main-testreport.xml
        file link -symbolic $directory/reports/host-main-testreport.xml \
            $directory/reports-other/outside-installreport.xml
        interp eval $child [list set configured_directory $directory/reports]
        interp eval $child {set parsed_tests {}; set code [catch {eval $source}]}
        aa_equals "Symlinked companion report is not parsed" \
            [interp eval $child {set parsed_tests}] {}
        aa_equals "Installation report renders without the symlinked companion" \
            [interp eval $child {set code}] 0
    } finally {
        interp delete $child
        file delete -force $directory
    }
}
