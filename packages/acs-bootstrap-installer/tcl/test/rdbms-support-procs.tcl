ad_library {
    Regression tests for database-independent package SQL layouts (#3363).
}

aa_register_case -cats {api smoke production_safe} -procs {
    apm_package_supports_rdbms_p
} apm_package_supports_rdbms_layouts {
    Check database support with absent, common and database-specific SQL directories.
} {
    set channel [file tempfile fixture [file join [ad_tmpdir] apm-rdbms-XXXXXX]]
    close $channel
    file delete -- $fixture
    file mkdir $fixture
    set child [interp create]
    try {
        interp eval $child {
            namespace eval acs {}
            proc db_type {} {return $::system_db_type}
            proc acs_package_root_dir {package_key} {return $::package_path}
        }
        interp alias $child ad_file {} ad_file
        interp eval $child [list set ::acs::known_database_types $::acs::known_database_types]
        interp eval $child [list proc check_support {package_key} [info body apm_package_supports_rdbms_p]]
        foreach {layout directories files postgres_expected oracle_expected} {
            no_sql          {}                         {}                      1 1
            empty_sql       {sql}                      {}                      1 1
            common_sql      {sql/common}               {sql/common/create.sql} 1 1
            top_level_sql   {sql}                      {sql/create.sql}        1 1
            unrelated_dir   {sql/documentation}        {}                      1 1
            database_file   {sql}                      {sql/postgresql}        1 1
            postgres_only   {sql/postgresql}           {}                      1 0
            oracle_only     {sql/oracle}               {}                      0 1
            both_databases  {sql/postgresql sql/oracle} {}                      1 1
            common_postgres {sql/common sql/postgresql} {sql/common/create.sql} 1 0
        } {
            set package_path [file join $fixture $layout]
            file mkdir $package_path
            foreach directory $directories {file mkdir [file join $package_path $directory]}
            foreach filename $files {
                set channel [open [file join $package_path $filename] w]
                puts $channel {-- Database support regression fixture}
                close $channel
            }
            interp eval $child [list set ::package_path $package_path]
            foreach db_type {postgresql oracle} expected [list $postgres_expected $oracle_expected] {
                interp eval $child [list set ::system_db_type $db_type]
                aa_equals "$layout supports $db_type as expected" \
                    [interp eval $child {check_support fixture}] $expected
            }
        }
    } finally {
        interp delete $child
        file delete -force -- $fixture
    }
}
