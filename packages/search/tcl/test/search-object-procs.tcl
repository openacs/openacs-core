ad_library {
    Isolated search object API tests and an opt-in installation audit.
}

namespace eval search::test {}

ad_proc -private search::test::read_only {script} {
    Evaluate a provider lookup in a read-only transaction and roll back its
    transactional caches as well. Test-result logging happens outside it.
} {
    set code 0
    db_transaction {
        db_dml read_only {set transaction read only}
        set code [catch {uplevel 1 $script} result options]
        if {!$code} {
            # Providers may catch a database exception internally. Do not
            # mistake their fallback value for a validated datasource.
            set code [catch {db_string transaction_probe {select 1 from dual}} probe probe_options]
            if {$code} {
                set result "Provider left a failed read-only transaction: $probe"
                set options $probe_options
            }
        }
        # Use the automated-testing rollback sentinel, including after a
        # SQL error, so the next lookup receives a usable transaction.
        error "rollback tests"
    } on_error {
        if {$errmsg ne "rollback tests"} {
            error $errmsg
        }
    }
    return -options $options $result
}

ad_proc -private search::test::lookup_problem {operation message} {
    Distinguish providers that cannot be inspected read-only from failed
    lookups. A blocked write is an audit limitation, not evidence of bad data.
} {
    if {[regexp -nocase {read.only transaction|ORA-01456|ORA-16000} $message]} {
        return [list warn "$operation could not be validated read-only: $message"]
    }
    return [list fail "$operation failed: $message"]
}

ad_proc -private search::test::object_problems {object_id object_type} {
    Return all datasource and URL problems for one object. Do not convert
    content or call index, unindex, or action hooks.
} {
    set problems {}
    set temporary_objects [info commands ::nsf::__#*]
    if {[catch {
        search::test::read_only [list search::object_datasource -object_id $object_id]
    } datasource]} {
        lappend problems [search::test::lookup_problem "Datasource lookup" $datasource]
    } elseif {[catch {dict size $datasource} size] || $size == 0} {
        lappend problems [list fail "Datasource is not a nonempty dictionary"]
    } else {
        foreach field {object_id content title mime storage_type keywords} {
            if {![dict exists $datasource $field]} {
                lappend problems [list fail "Datasource is missing '$field'"]
            }
        }
        if {[dict exists $datasource object_id]
            && [dict get $datasource object_id] ne $object_id} {
            lappend problems [list fail "Datasource object_id does not match the requested object"]
        }
        if {[dict exists $datasource mime] && [dict get $datasource mime] eq ""} {
            lappend problems [list fail "Datasource MIME type is empty"]
        }
        if {[dict exists $datasource storage_type]} {
            set storage_type [dict get $datasource storage_type]
            if {$storage_type ni {text file lob}} {
                lappend problems [list warn "Unsupported storage type '$storage_type'; content extraction would be skipped"]
            } elseif {$storage_type eq "file"} {
                if {[catch {
                    search::test::read_only [list content::revision::get_cr_file_path -revision_id $object_id]
                } filename]} {
                    lappend problems [search::test::lookup_problem "File lookup" $filename]
                } elseif {![file isfile $filename] || ![file readable $filename]} {
                    lappend problems [list fail "Content file is missing or unreadable"]
                }
            }
        }
    }

    # A bad datasource must not prevent checking this object's URL, nor
    # leave a failed SQL transaction for the following object.
    if {[catch {
        search::test::read_only [list search::object_url -object_id $object_id]
    } url]} {
        lappend problems [search::test::lookup_problem "URL lookup" $url]
    } else {
        # Callback results are lists; service-contract URLs are strings.
        if {[catch {
            if {[callback::impl_exists -callback search::url -impl $object_type]} {
                set url [lindex $url 0]
            }
            if {[string trim $url] eq ""} {error "Empty URL"}
            ns_parseurl $url
        }]} {
            lappend problems [list fail "URL is empty or cannot be parsed"]
        }
    }
    # Some providers create per-request objects even when a lookup fails.
    # Keep a full installation audit bounded, just as request cleanup does.
    if {[namespace which ::xo::at_cleanup] ne ""
        && [catch {search::test::read_only ::xo::at_cleanup} cleanup_error]} {
        lappend problems [search::test::lookup_problem "Provider cleanup" $cleanup_error]
    }
    foreach object [info commands ::nsf::__#*] {
        if {$object ni $temporary_objects} {
            if {[catch {search::test::read_only [list $object destroy]} cleanup_error]} {
                lappend problems [search::test::lookup_problem "Temporary object cleanup" $cleanup_error]
            } else {
                lappend problems [list warn "Provider left temporary object $object; it was cleaned up"]
            }
        }
    }
    return $problems
}

aa_register_case -cats {api smoke production_safe} -procs {
    search::test::object_problems
    search::test::read_only
} object_consistency_checks {
    Check audit error accumulation, unsupported storage warnings, rejection
    of provider writes, and recovery after SQL errors using isolated providers.
} {
    set ::search_consistency_datasource [dict create object_id -1 content fixture \
        title Fixture mime text/plain storage_type text keywords {}]
    set ::search_consistency_url /search-test/fixture
    set ::search_consistency_error 0
    try {
        aa_stub callback::impl_exists {return 0}
        aa_stub search::object_datasource {
            switch -- $::search_consistency_error {
                1 {error "Fixture datasource failed"}
                2 {db_dml provider_write {update acs_objects set title = title where object_id = 0}}
                3 {db_string provider_sql_error {select * from search_test_missing_table}}
                4 {catch {db_dml provider_caught_write {update acs_objects set title = title where object_id = 0}}}
                5 {::nx::Object new}
            }
            return $::search_consistency_datasource
        }
        aa_stub search::object_url {return $::search_consistency_url}
        aa_stub search::object_index {error "Audit must not index objects"}
        aa_stub search::object_unindex {error "Audit must not unindex objects"}
        aa_equals "Healthy object has no problems" [search::test::object_problems -1 search_test_object] {}

        set ::search_consistency_error 1
        set ::search_consistency_url ""
        set problems [search::test::object_problems -1 search_test_object]
        aa_equals "Datasource and URL failures are both reported" [llength $problems] 2
        aa_equals "Datasource failure is reported first" [lindex [lindex $problems 0] 0] fail
        set ::search_consistency_error 0
        set ::search_consistency_url /search-test/fixture
        aa_equals "A subsequent healthy object is still checked" [search::test::object_problems -1 search_test_object] {}

        dict set ::search_consistency_datasource storage_type unknown
        set problems [search::test::object_problems -1 search_test_object]
        aa_equals "Unsupported storage is a warning" [lindex [lindex $problems 0] 0] warn
        dict set ::search_consistency_datasource storage_type text
        dict unset ::search_consistency_datasource content
        dict unset ::search_consistency_datasource keywords
        aa_equals "All missing fields are reported" [llength [search::test::object_problems -1 search_test_object]] 2
        dict set ::search_consistency_datasource content fixture
        dict set ::search_consistency_datasource keywords {}

        set ::search_consistency_error 2
        set problems [search::test::object_problems -1 search_test_object]
        aa_equals "Provider write is rejected" [llength $problems] 1
        aa_equals "Blocked write is an audit warning" [lindex [lindex $problems 0] 0] warn
        aa_true "Write failure identifies the read-only transaction" \
            [regexp -nocase {read.only|ORA-01456} [lindex [lindex $problems 0] 1]]
        set ::search_consistency_error 4
        aa_equals "Internally caught database errors do not pass validation" \
            [llength [search::test::object_problems -1 search_test_object]] 1
        set ::search_consistency_error 3
        aa_equals "Provider SQL error is collected" [llength [search::test::object_problems -1 search_test_object]] 1
        set ::search_consistency_error 0
        aa_equals "Read-only transactions recover after SQL errors" [search::test::object_problems -1 search_test_object] {}

        set kept_object [::nx::Object new]
        set temporary_objects [lsort [info commands ::nsf::__#*]]
        set ::search_consistency_error 5
        set problems [search::test::object_problems -1 search_test_object]
        aa_equals "Provider's leaked temporary object is reported" [llength $problems] 1
        aa_true "Preexisting temporary object is preserved" [nsf::is object $kept_object]
        aa_equals "Only provider-created temporary objects are cleaned up" \
            [lsort [info commands ::nsf::__#*]] $temporary_objects
    } finally {
        if {[info exists kept_object] && [nsf::is object $kept_object]} {
            $kept_object destroy
        }
        foreach proc_name {callback::impl_exists search::object_datasource search::object_url search::object_index search::object_unindex} {
            aa_unstub $proc_name
        }
        unset -nocomplain ::search_consistency_datasource ::search_consistency_url ::search_consistency_error
    }
}

aa_register_case -cats {config stress production_safe} -procs {
    search::searchable_type_p
    search::object_datasource
    search::object_url
} object_consistency {
    Opt-in read-only audit of every existing searchable object, not just
    the oldest per type. Report all datasource, storage, and URL problems.
    Provider lookups run in read-only transactions; no conversion, index,
    unindex, or action hooks are invoked by the audit. Providers attempting
    writes cannot be fully inspected and are reported as warnings. Only
    test-result logging writes.
} {
    # XoWiki exposes an inspection flag without changing the historical
    # FtsContentProvider signature. Force it only in this test interpreter,
    # keeping normal provider dispatch and the read-only transaction guard.
    set xowiki_inspection_p 0
    if {[nsv_exists api_proc_doc xowiki::datasource]
        && "read_only" in [dict get [nsv_get api_proc_doc xowiki::datasource] switches0]} {
        aa_stub ::xowiki::datasource {
            return [::xowiki::datasource_unstubbed -read_only \
                        -nocleanup=$nocleanup_p $revision_id]
        }
        set xowiki_inspection_p 1
    }
    try {
        set searchable_types {}
        foreach object_type [db_list get_object_types {select object_type from acs_object_types order by object_type}] {
            if {[catch {search::searchable_type_p -object_type $object_type} searchable]} {
                aa_log_result fail "Searchability lookup failed for '$object_type': [ns_quotehtml $searchable]"
            } elseif {$searchable} {
                lappend searchable_types $object_type
            }
        }
        set checked 0
        set failures 0
        set warnings 0
        if {[llength $searchable_types] > 0} {
            # Bound the audit and use keyset batches so memory use does not
            # grow with the total number of objects on a large installation.
            set upper_id [db_string max_object {select coalesce(max(object_id), -1) from acs_objects}]
            set last_id -1
            set sql [subst {
                select object_id, object_type from acs_objects
                where object_type in ([ns_dbquotelist $searchable_types])
                  and object_id > :last_id and object_id <= :upper_id
                order by object_id
            }]
            if {[db_type] eq "oracle"} {
                set sql "select * from ($sql) where rownum <= 500"
            } else {
                append sql " limit 500"
            }
            while {1} {
                set objects [db_list_of_lists get_objects $sql]
                if {[llength $objects] == 0} {break}
                foreach sample $objects {
                    lassign $sample object_id object_type
                    set last_id $object_id
                    incr checked
                    if {[catch {search::test::object_problems $object_id $object_type} problems]} {
                        set problems [list [list fail "Object check failed: $problems"]]
                    }
                    foreach problem $problems {
                        lassign $problem severity message
                        set notes "Object $object_id ($object_type): [ns_quotehtml $message]"
                        if {$severity eq "warn"} {
                            incr warnings
                            set saved_error_level $::aa_error_level
                            try {
                                set ::aa_error_level warning
                                aa_log_result fail $notes
                            } finally {
                                set ::aa_error_level $saved_error_level
                            }
                        } else {
                            incr failures
                            aa_log_result fail $notes
                        }
                    }
                }
                aa_log "Audited $checked objects so far; $failures problems and $warnings warnings."
            }
        }
        aa_log "Audited $checked objects; $failures problems and $warnings warnings. Existing search entries were not indexed or unindexed."
        aa_true "Read-only audit completed for $checked objects; $failures problems and $warnings warnings" 1
    } finally {
        if {$xowiki_inspection_p} {
            aa_unstub ::xowiki::datasource
        }
    }
}
