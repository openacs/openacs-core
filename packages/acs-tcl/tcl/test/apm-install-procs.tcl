ad_library {

    Tests for api in /tcl/apm-install-procs.tcl

}

aa_register_case \
    -cats {api smoke} \
    -procs {
        apm_get_repository_channels
    } \
    apm_respositories_api {
        Check the API to retrieve upstream repositories
    } {
        set repos failed

        aa_false "Fetching the repos succeeds" \
            [catch {set repos [apm_get_repository_channels]} errmsg]

        foreach repo $repos {
            aa_equals "Repo entry '$repo' is made by 2 elements" \
                [llength $repo] 2
        }
    }

aa_register_case \
    -cats {api smoke} \
    -procs {apm_load_catalog_files} \
    apm_catalog_import_errors {
        Installation and upgrade cannot silently ignore catalog import errors.
} {
    aa_run_with_teardown -test_code {
        set ::apm_catalog_import_test_result \
            [dict create processed 1 added 1 updated 0 deleted 0 errors {}]
        aa_stub lang::catalog::import {return $::apm_catalog_import_test_result}
        aa_equals "Successful import retains its result" \
            [apm_load_catalog_files acs-lang] $::apm_catalog_import_test_result

        dict set ::apm_catalog_import_test_result errors {{First catalog failed} {Second catalog failed}}
        foreach upgrade_p {0 1} {
            set failed_p [catch {apm_load_catalog_files -upgrade=$upgrade_p acs-lang} message options]
            aa_true "Catalog errors fail the load (upgrade=$upgrade_p)" $failed_p
            aa_equals "Catalog failure has an identifiable error code" \
                [dict get $options -errorcode] {ACS APM CATALOG_IMPORT_FAILED}
            aa_true "First catalog error is preserved" {[string first {First catalog failed} $message] >= 0}
            aa_true "Second catalog error is preserved" {[string first {Second catalog failed} $message] >= 0}
        }
    } -teardown_code {
        if {[info commands ::lang::catalog::import_unstubbed] ne ""} {aa_unstub lang::catalog::import}
        unset -nocomplain ::apm_catalog_import_test_result
    }
}
