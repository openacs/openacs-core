ad_library {
    Regression tests for PostgreSQL script loading via proxy::exec.
}

aa_register_case -cats {api smoke production_safe} -procs {
    db_source_sql_file
} db_source_sql_file_proxy {
    Check successful proxy output, SQL diagnostics and execution failures.
} {
    set child [interp create]
    try {
        interp eval $child {
            namespace eval proxy {}
            proc db_driverkey args {return postgresql}
            foreach name {username port password dbhost} {
                proc db_get_$name {} {return {}}
            }
            proc db_get_pgbin {} {return /fixture/bin}
            proc db_get_database {} {return fixture}
            proc ad_file {args} {file {*}$args}
            proc ns_log args {}
            proc ns_quotehtml value {return $value}
            proc apm_callback_and_log {callback message} {append ::displayed $message}
            proc proxy::exec args {
                set ::proxy_args $args
                if {$::failure} {
                    return -code error -errorcode $::failure_code $::output
                }
                return $::output
            }
            set failure 0
            set displayed {}
            set errorCode NONE
        }
        interp eval $child [list proc load_sql {file} \
                               "set dbn {}\nset callback ignored\n[info body db_source_sql_file]"]
        foreach output {{} {CREATE TABLE
CREATE INDEX} {NOTICE: harmless diagnostic
CREATE TABLE}} {
            interp eval $child [list set ::output $output]
            set result [interp eval $child {catch {load_sql /fixture/upgrade.sql} message}]
            aa_equals "Successful proxy output is accepted: '$output'" $result 0
        }
        aa_equals "Proxy runs in the script directory" \
            [interp eval $child {lrange $::proxy_args end-1 end}] {-cd /fixture}
        foreach output {{ERROR: SQL failed} {FATAL: database unavailable}} {
            interp eval $child [list set ::output $output]
            set result [interp eval $child {catch {load_sql /fixture/upgrade.sql} message}]
            aa_equals "SQL diagnostics from proxy output reject installation" $result 1
        }
        foreach {failure_code output} {
            {POSIX ENOENT} {psql executable missing}
            {CHILDSTATUS 42 1} {psql exited unsuccessfully}
        } {
            interp eval $child [list set ::failure_code $failure_code]
            interp eval $child [list set ::output $output]
            set result [interp eval $child {
                set failure 1
                catch {load_sql /fixture/upgrade.sql} message options
                list $message [dict get $options -errorcode]
            }]
            aa_equals "Proxy execution errors retain their message and code" \
                $result [list $output $failure_code]
        }
    } finally {interp delete $child}
}
