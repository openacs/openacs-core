ad_library {
    Regression tests for opt-in single-result search confirmation (#2696).
}

aa_register_case -cats {api smoke production_safe} -procs {
    template::data::transform::search
} search_single_result_confirmation {
    Exercise the production search transformation in an isolated interpreter,
    without database queries or membership changes.
} {
    set channel [open [file join [acs_package_root_dir acs-templating] tcl widget-procs.tcl]]
    try {set source [read $channel]} finally {close $channel}
    set start [string first {ad_proc -public template::data::transform::search } $source]
    if {$start < 0} {error "Missing search transformation"}
    set definition {}
    foreach line [split [string range $source $start end] \n] {
        append definition $line \n
        if {[info complete $definition]} break
    }
    set child [interp create]
    try {
        interp eval $child {
            namespace eval template::data::transform {}
            namespace eval template::element {}
            proc ad_proc {visibility name arguments documentation body} {
                proc ::$name $arguments $body
            }
            proc ns_queryget {name} {return $::value}
            proc ns_queryexists {name} {return $::selected}
            proc ns_quotehtml {value} {return $value}
            proc db_list_of_lists {name query} {
                incr ::queries
                return $::results
            }
            proc template::element::set_error {form id message} {
                set ::error_message $message
            }
            proc run_search {setting results value selected} {
                set ::results $results
                set ::value $value
                set ::selected $selected
                set ::queries 0
                set ::error_message {}
                array set element {id user_id form_id invite search_query query result_datatype integer datatype search}
                if {$setting ne "unset"} {set element(confirm_single_p) $setting}
                set result [template::data::transform::search element]
                set options {}
                if {[info exists element(options)]} {set options $element(options)}
                return [list $result $options $::error_message $::queries $element(datatype)]
            }
        }
        interp eval $child $definition
        set single {{Elizabeth 42}}
        foreach setting {unset 0 false} {
            lassign [interp eval $child [list run_search $setting $single Liz 0]] value options message queries datatype
            aa_equals "Legacy single match accepted with setting $setting" $value 42
            aa_equals "Legacy single match has no confirmation error ($setting)" $message {}
            aa_equals "Legacy single match has no selection list ($setting)" $options {}
        }
        foreach setting {1 true} {
            lassign [interp eval $child [list run_search $setting $single Liz 0]] value options message queries datatype
            aa_equals "Single match offered for confirmation ($setting)" [lindex $options 0] {Elizabeth 42}
            aa_equals "Search again available ($setting)" [lindex $options 1 1] :search:
            aa_true "Confirmation blocks form submission ($setting)" {$message ne ""}
        }
        lassign [interp eval $child [list run_search 1 $single 42 1]] value options message queries datatype
        aa_equals "Confirmed selection accepted" $value 42
        aa_equals "Confirmed selection has no error" $message {}
        aa_equals "Confirmation does not repeat search" $queries 0
        aa_equals "Confirmed value uses result datatype" $datatype integer
        foreach setting {unset 1} {
            lassign [interp eval $child [list run_search $setting {{Elizabeth 42} {Liz 43}} Liz 0]] value options message queries datatype
            aa_equals "Multiple matches still require selection ($setting)" [llength $options] 3
            aa_true "Multiple matches still block submission ($setting)" {$message ne ""}
            lassign [interp eval $child [list run_search $setting {} Liz 0]] value options message queries datatype
            aa_equals "No matches retain search input ($setting)" $options {}
            aa_true "No matches report error ($setting)" {$message ne ""}
        }
        lassign [interp eval $child [list run_search 1 $single :search: 1]] value options message queries datatype
        aa_equals "Search again clears selection" $value {}
        aa_true "Search again requests input" {$message ne ""}
        lassign [interp eval $child [list run_search 1 $single {} 0]] value options message queries datatype
        aa_equals "Empty input remains empty" $value {}
        aa_equals "Empty input does not query" $queries 0
    } finally {
        interp delete $child
    }
}
