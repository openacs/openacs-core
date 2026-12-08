ad_library {

    Search Test Procs

}

#
# This test could be used to make sure binaries in use in the code are
# actually available to the system.
#
# aa_register_case -cats {
#     smoke production_safe
# } -procs {
#     util::which
#     apm_tar_cmd
#     apm_gzip_cmd
# } search_exec_dependencies {
#     Test external command dependencies for this package.
# } {
#     foreach cmd [list \
#                      [::util::which unzip] \
#                      [::util::which file] \
#                      [::util::which catdoc] \
#                      [::util::which xls2csv] \
#                      [::util::which catppt] \
#                      [::util::which pdftotext] \
#                     ] {
#         aa_true "'$cmd' is executable" [file executable $cmd]
#     }
# }

aa_register_case \
    -cats {api smoke} \
    -procs {
        search::convert::binary_to_text
    } \
    convert_binary_to_text {

        Test the conversion of various file types to plain text for
        indexing.

        The test files all contain the word "OpenACS". We test if this
        is correctly extracted. Missing external converters are reported
        as warnings; conversions performed by available tools must succeed.

    } {
        #
        # .ppt conversion is currently only best-effort, as the
        # underlying tool catppt seems to be unreliable even for a
        # trivial document as the one we test here.
        #
        # We comment this test until a better solution is found,
        # e.g. one based on LibreOffice, unoconv or other similar
        # tools.
        #
        # ppt application/mspowerpoint
        #
        foreach {extension mime_type} {
            txt text/plain
            html text/html
            doc application/msword
            xls application/msexcel
            pdf application/pdf
            odt application/vnd.oasis.opendocument.text
            ott application/vnd.oasis.opendocument.text-template
            odp application/vnd.oasis.opendocument.presentation
            otp application/vnd.oasis.opendocument.presentation-template
            ods application/vnd.oasis.opendocument.spreadsheet
            ots application/vnd.oasis.opendocument.spreadsheet-template
            docx application/vnd.openxmlformats-officedocument.wordprocessingml.document
            xlsx application/vnd.openxmlformats-officedocument.spreadsheetml.sheet
            pptx application/vnd.openxmlformats-officedocument.presentationml.presentation
        } {
            set converter ""
            switch -- $extension {
                doc { set converter catdoc }
                xls { set converter xls2csv }
                pdf { set converter pdftotext }
                odt - ott - odp - otp - ods - ots - docx - xlsx - pptx {
                    set converter unzip
                }
            }
            if {$converter ne "" && [util::which $converter] eq ""} {
                # Restrict the warning level to this missing dependency.
                set saved_error_level $::aa_error_level
                try {
                    set ::aa_error_level warning
                    aa_true "Skipping '.$extension': converter '$converter' is unavailable" 0
                } finally {
                    set ::aa_error_level $saved_error_level
                }
                continue
            }
            set filename [acs_root_dir]/packages/search/tcl/test/data/test.$extension
            set text [search::convert::binary_to_text \
                          -filename $filename \
                          -mime_type $mime_type]
            set ok_p [expr {[string first "OpenACS" $text] >= 0}]
            aa_true "Text was extracted correctly for '.$extension'/'$mime_type'" $ok_p
            if {!$ok_p} {
                aa_log "Extracted text: [ns_quotehtml $text]"
            }
        }
    }

aa_register_case \
    -cats {api smoke production_safe} \
    -procs {
        search::extra_args
        search::extra_args_names
        search::extra_args_page_contract
    } \
    extra_args {

        Test the API dealing with extra args introduced by the
        full-text engine in use.

    } {
        set expected_names [list]
        foreach procname [info procs ::callback::search::extra_arg::impl::*] {
            lappend expected_names [namespace tail $procname]
        }

        aa_equals "Extra arg names are expected" \
            [search::extra_args_names] $expected_names

        foreach arg $expected_names {
            unset -nocomplain $arg
        }
        aa_equals "Extra args returns empty when no var is defined" \
            [search::extra_args] ""

        set expected_values [list]
        set i 0
        foreach arg $expected_names {
            set $arg $i
            lappend expected_values $arg $i
            incr i
        }
        aa_equals "Extra args returns the values defined in the caller scope" \
            [lsort [search::extra_args]] [lsort $expected_values]


        set expected_contract ""
        foreach name $expected_names {
            append expected_contract "\{$name \{\}\}\n"
        }
        aa_equals "Extra args contract returns expected" \
            [search::extra_args_page_contract] $expected_contract
    }

aa_register_case \
    -cats {api smoke} \
    -procs {
        search::queue
        search::dequeue
    } \
    queue_dequeue {

        Test basic queuing, dequeuing of document indexing.

    } {
        set object_id [db_string get_object {select max(object_id) from acs_objects}]

        foreach event {INSERT UPDATE DELETE} {
            db_transaction {
                search::queue -object_id $object_id -event $event
                aa_true "Event '$event' was queued for '$object_id'" [db_0or1row check {
                    select event_date from search_observer_queue
                    where object_id = :object_id and event = :event and event_date = current_timestamp
                }]
                search::dequeue -object_id $object_id -event $event -event_date $event_date
                aa_false "Event '$event' at '$event_date' was dequeued for '$object_id'" [db_0or1row check {
                    select event_date from search_observer_queue
                    where object_id = :object_id and event = :event and event_date = :event_date
                }]
            }
        }

        aa_silence_log_entries -severities {error notice} {
            aa_true "Invalid event throws an error" [catch {
                search::queue -object_id $object_id -event BOGUS
            }]
        }
    }

aa_register_case \
    -cats {api smoke} \
    -procs {
        search::driver_name
        search::dotlrn::get_community_id
    } \
    misc {
        Test miscellaneous api
    } {
        aa_section search::dotlrn::get_community_id

        #
        # This is the package we will test when no dotlrn is
        # there. Basically, any package will do.
        #
        set package_id [db_string get_applet_package {
            select max(package_id) from apm_packages
        }]

        if {[apm_package_installed_p dotlrn]} {
            #
            # We try testing a package coming from a community_applet
            # and fall back to any package in case we find none.
            #
            set package_id [db_string get_applet_package {
                select coalesce((select max(package_id) from dotlrn_community_applets),
                                :package_id)
                from dual
            }]

            set site_node [site_node::get_node_id_from_object_id -object_id $package_id]
            set dotlrn_package_id [site_node::closest_ancestor_package \
                                       -node_id $site_node \
                                       -package_key dotlrn \
                                       -include_self]
            set expected_community_id [db_string get_community_id {
                select community_id from dotlrn_communities_all
                where package_id = :dotlrn_package_id
            } -default ""]
        } else {
            set expected_community_id ""
        }

        aa_equals "dotlrn community_id is returned as expected for package '$package_id'" \
            [search::dotlrn::get_community_id -package_id $package_id] \
            $expected_community_id


        aa_section search::driver_name

        aa_equals "Driver name is returned as expected" \
            [search::driver_name] \
            [parameter::get \
                 -package_id [apm_package_id_from_key search] \
                 -parameter FtsEngineDriver]
    }

aa_register_case -cats {api smoke production_safe} -procs {
    search::content_get
    search::content_filter
} content_get_storage_types {
    Unsupported storage types warn and produce empty index text without
    invoking a converter. Supported text storage still extracts content.
} {
    search::content_get txt "OpenACS plain text" text/plain text 0
    aa_equals "Plain text is preserved" $txt "OpenACS plain text"
    search::content_get txt "<p>OpenACS HTML</p>" text/html text 0
    aa_equals "HTML markup is stripped" $txt "OpenACS HTML"

    aa_stub search::content_filter {
        error "Unsupported storage must not invoke a content filter"
    }
    foreach storage_type {gridfs unknown ""} {
        set txt "Previous content"
        aa_false "Unsupported storage '[ns_quotehtml $storage_type]' does not raise an error" \
            [catch {search::content_get txt "storage identifier" application/zip $storage_type 0}]
        aa_equals "Unsupported storage '[ns_quotehtml $storage_type]' clears index text" $txt ""
    }
}

aa_register_case -cats {api smoke production_safe} -procs {
    search::searchable_type_p
    search::object_datasource
    search::object_url
    search::object_index
    search::object_unindex
} object_utilities {
    Exercise object APIs with disposable in-memory providers and index
    storage. No existing objects, search entries, or action hooks are used.
} {
    set ::search_object_fixture [dict create \
        object_id -1 title "Fixture title" content "<p>OpenACS fixture</p>" \
        mime text/html storage_type text keywords fixture \
        package_id {} community_id {} relevant_date {}]
    set ::search_object_entries [dict create -2 "Existing fixture entry"]
    set ::search_object_actions {}
    set ::search_object_enabled 1
    set ::search_object_driver search_test_driver
    try {
        aa_stub acs_object_type {return search_test_object}
        aa_stub search::driver_name {return $::search_object_driver}
        aa_stub callback::impl_exists {
            return [expr {$::search_object_enabled
                          && $::search_object_mode eq "callback"
                          && $callback in {search::datasource search::url search::index}}]
        }
        aa_stub acs_sc_binding_exists_p {
            return [expr {$::search_object_enabled
                          && $::search_object_mode eq "service_contract"
                          && $contract eq "FtsContentProvider" && $impl eq "search_test_object"}]
        }
        aa_stub callback {
            switch -- $callback {
                search::datasource {return [list $::search_object_fixture]}
                search::url {return [list /search-test/fixture]}
                search::index {
                    array set values $args
                    dict set ::search_object_entries $values(-object_id) \
                        [list $values(-content) $values(-title) $values(-keywords)]
                    return
                }
                search::action {
                    array set values $args
                    lappend ::search_object_actions $values(-action)
                    return
                }
                default {error "Unexpected callback $callback"}
            }
        }
        aa_stub acs_sc::invoke {
            switch -- $contract/$operation {
                FtsContentProvider/datasource {return $::search_object_fixture}
                FtsContentProvider/url {return /search-test/fixture}
                FtsEngineDriver/index - FtsEngineDriver/update_index {
                    dict set ::search_object_entries [lindex $call_args 0] [lrange $call_args 1 end]
                }
                FtsEngineDriver/unindex {
                    dict unset ::search_object_entries [lindex $call_args 0]
                }
                default {error "Unexpected service contract $contract/$operation"}
            }
        }
        foreach ::search_object_mode {callback service_contract} {
            aa_section "Provider: $::search_object_mode"
            set ::search_object_actions {}
            aa_true "Fixture type is searchable" [search::searchable_type_p -object_type search_test_object]
            aa_equals "Datasource is returned" \
                [dict get [search::object_datasource -object_id -1] content] \
                [dict get $::search_object_fixture content]
            aa_equals "URL is returned" [search::object_url -object_id -1] /search-test/fixture
            search::object_index -object_id -1 -event INSERT
            aa_equals "Insert extracts text and passes metadata" \
                [dict get $::search_object_entries -1] \
                [list "OpenACS fixture" "Fixture title" fixture]
            dict set ::search_object_fixture content "Updated fixture"
            search::object_index -object_id -1
            aa_equals "Update replaces fixture text" \
                [lindex [dict get $::search_object_entries -1] 0] "Updated fixture"
            search::object_unindex -object_id -1
            aa_false "Unindex removes only the fixture entry" [dict exists $::search_object_entries -1]
            aa_equals "Other fixture entries are preserved" [dict get $::search_object_entries -2] "Existing fixture entry"
            aa_equals "Action hooks receive the lifecycle" $::search_object_actions {INSERT UPDATE DELETE}
            dict set ::search_object_fixture content "<p>OpenACS fixture</p>"
        }
        set ::search_object_enabled 0
        aa_false "Unregistered type is not searchable" [search::searchable_type_p -object_type search_test_object]
        aa_equals "Unsearchable object has no datasource" [search::object_datasource -object_id -1] ""
        aa_equals "Unsearchable object is not indexed" [search::object_index -object_id -1] ""
        set ::search_object_enabled 1
        set ::search_object_driver ""
        aa_equals "No configured driver leaves the index untouched" [search::object_index -object_id -1] ""
        search::object_unindex -object_id -1
        aa_equals "No configured driver preserves existing entries" $::search_object_entries [dict create -2 "Existing fixture entry"]
    } finally {
        foreach proc_name {acs_object_type search::driver_name callback::impl_exists acs_sc_binding_exists_p callback acs_sc::invoke} {
            aa_unstub $proc_name
        }
        unset -nocomplain ::search_object_fixture ::search_object_entries \
            ::search_object_actions ::search_object_enabled ::search_object_driver ::search_object_mode
    }
}

