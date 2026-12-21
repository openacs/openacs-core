ad_library {
    Regression tests for bounded administrator user-search results (#987).
}

aa_register_case -cats {api smoke production_safe} user_search_pagination {
    Exercise the production results controller without querying user accounts.
} {
    set path [file join [acs_package_root_dir acs-admin] www users]
    set ch [open [file join $path complex-search.tcl]]
    try {set source [read $ch]} finally {close $ch}
    set ch [open [file join $path complex-search-postgresql.xql]]
    try {set xql [read $ch]} finally {close $ch}
    if {![regexp {<querytext>(.*?)</querytext>} $xql all pagination_sql]} {error "Missing pagination SQL"}
    set child [interp create]
    try {
        interp eval $child {
            namespace eval auth::authority {}
            namespace eval acs_admin {}
            proc ad_page_contract {documentation specs args} {
                foreach spec $specs {
                    set name [lindex [split [lindex $spec 0] :] 0]
                    if {[dict exists $::request $name]} {
                        uplevel 1 [list set $name [dict get $::request $name]]
                    } elseif {[llength $spec] > 1} {
                        uplevel 1 [list set $name [lindex $spec 1]]
                    }
                }
                foreach spec $specs {
                    set field [lindex $spec 0]
                    set name [lindex [split $field :] 0]
                    if {[string match *:integer,* $field]
                        && ![string is integer -strict [uplevel 1 [list set $name]]]} {
                        error "Invalid integer for $name"
                    }
                }
                set idx [lsearch -exact $args -validate]
                if {$idx >= 0} {
                    foreach {validator flag dependencies validation_body} [lindex $args [expr {$idx+1}]] {
                        uplevel 1 $validation_body
                    }
                }
            }
            proc ad_complain {message} {error $message}
            proc export_vars args {
                set values $::request
                set idx [lsearch -exact $args -override]
                if {$idx >= 0} {
                    foreach pair [lindex $args [expr {$idx+1}]] {dict set values [lindex $pair 0] [lindex $pair 1]}
                }
                set idx [lsearch -exact $args -exclude]
                if {$idx >= 0} {
                    foreach name [lindex $args [expr {$idx+1}]] {dict unset values $name}
                }
                return $values
            }
            proc db_map {name} {
                if {$name eq "paginated_user_search"} {return [uplevel 1 [list subst -nobackslashes $::pagination_sql]]}
                return "$name-condition"
            }
            proc db_string args {return ExampleGroup}
            proc auth::authority::get_element args {return ExampleAuthority}
            proc acs_admin::member_state_actions args {
                lappend ::action_returns [lindex $args end]
                return {}
            }
            proc db_foreach {name query body} {
                set ::executed_query $query
                set offset [uplevel 1 {set page_offset}]
                set limit [uplevel 1 {set fetch_limit}]
                foreach row [lrange $::rows $offset [expr {$offset+$limit-1}]] {
                    foreach {key value} $row {uplevel 1 [list set $key $value]}
                    set code [catch {uplevel 1 $body} message options]
                    if {$code == 3} break
                    if {$code != 0} {return -options $options $message}
                }
            }
            proc run {source page total extra} {
                set ::request [dict merge {target one only_authorized_p 0 email filter@example.invalid first_names Original passthrough context_id context_id 77} $extra [list page $page]]
                set ::rows {}
                set ::action_returns {}
                for {set id 1} {$id <= $total} {incr id} {
                    lappend ::rows [list user_id $id email row$id@example.invalid first_names Same last_name Name member_state banned email_verified_p t]
                }
                eval $source
                set ids {}
                for {set n 1} {$n <= [set user_search:rowcount]} {incr n} {lappend ids [set user_search:${n}(user_id)]}
                return [dict create ids $ids next $has_next_p previous $previous_page_url \
                    next_url $next_page_url toggle $export_authorize first $first_result last $last_result \
                    query $::executed_query returns $::action_returns size $page_size \
                    size_fields $page_size_form_fields offset $page_offset limit $fetch_limit]
            }
        }
        interp eval $child [list set pagination_sql $pagination_sql]
        set first [interp eval $child [list run $source 1 123 {}]]
        aa_equals "First page is bounded to 50 users" [llength [dict get $first ids]] 50
        aa_equals "First page starts at first user" [lindex [dict get $first ids] 0] 1
        aa_equals "First page ends at user 50" [lindex [dict get $first ids] end] 50
        aa_equals "Extra row enables next link" [dict get $first next] 1
        aa_equals "First page has no previous link" [dict get $first previous] {}
        set second [interp eval $child [list run $source 2 123 {}]]
        aa_equals "Second page begins after first" [lindex [dict get $second ids] 0] 51
        aa_equals "Second page ends at user 100" [lindex [dict get $second ids] end] 100
        aa_equals "Previous link decrements page" [dict get $second previous page] 1
        aa_equals "Next link increments page" [dict get $second next_url page] 3
        foreach key {email first_names passthrough context_id target only_authorized_p} {
            aa_equals "Navigation retains original $key" [dict get $second next_url $key] [dict get [interp eval $child {set request}] $key]
        }
        aa_equals "Row actions return to original search page" [dict get [lindex [dict get $second returns] 0] page] 2
        aa_equals "Row actions preserve filter rather than row email" [dict get [lindex [dict get $second returns] 0] email] filter@example.invalid
        aa_equals "Authorization toggle resets page" [dict exists $second toggle page] 0
        aa_equals "Authorization toggle removes previous authorization setting" [dict exists $second toggle only_authorized_p] 0
        aa_equals "Query includes stable unique ordering" [string match {*order by first_names, last_name, user_id*} [dict get $second query]] 1
        aa_equals "Query includes database limit and offset" [string match {*limit :fetch_limit offset :page_offset*} [dict get $second query]] 1
        set last [interp eval $child [list run $source 3 123 {}]]
        aa_equals "Last page has remaining users" [llength [dict get $last ids]] 23
        aa_equals "Last page has no next link" [dict get $last next] 0
        aa_equals "Displayed range begins at 101" [dict get $last first] 101
        aa_equals "Displayed range ends at 123" [dict get $last last] 123
        set exact [interp eval $child [list run $source 1 50 {}]]
        aa_equals "Exactly full page has no spurious next link" [dict get $exact next] 0
        set empty [interp eval $child [list run $source 1 0 {}]]
        aa_equals "Empty results remain empty" [dict get $empty ids] {}
        aa_equals "Empty results have no next link" [dict get $empty next] 0
        set past [interp eval $child [list run $source 4 123 {}]]
        aa_equals "Past-last-page results are empty" [dict get $past ids] {}
        aa_equals "Past-last-page retains previous navigation" [dict get $past previous page] 3
        set grouped [interp eval $child [list run $source 2 123 {limit_to_users_in_group_id 42 combine_method any}]]
        aa_equals "Group predicate retained" [string match {*gm.group_id = :limit_to_users_in_group_id*} [dict get $grouped query]] 1
        aa_equals "Group parameter retained in navigation" [dict get $grouped next_url limit_to_users_in_group_id] 42
        aa_equals "Omitted page size defaults to 50" [dict get $first size] 50
        foreach size {1 25 50 51 100 500 1000 1001} {
            set result [interp eval $child [list run $source 2 [expr {$size * 2 + 7}] [list page_size $size]]]
            aa_equals "$size limits displayed rows" [llength [dict get $result ids]] $size
            aa_equals "$size computes page offset" [dict get $result offset] $size
            aa_equals "$size fetches one extra row" [dict get $result limit] [expr {$size+1}]
            aa_equals "$size starts second page correctly" [lindex [dict get $result ids] 0] [expr {$size+1}]
            aa_equals "$size preserved in next link" [dict get $result next_url page_size] $size
            aa_equals "$size preserved in previous link" [dict get $result previous page_size] $size
            aa_equals "$size selector excludes old page" [dict exists $result size_fields page] 0
            aa_equals "$size selector excludes old size" [dict exists $result size_fields page_size] 0
            foreach key {email first_names passthrough context_id target only_authorized_p} {
                aa_equals "$size selector preserves $key" [dict get $result size_fields $key] \
                    [dict get [interp eval $child {set request}] $key]
            }
            set reset [interp eval $child [list run $source 1 [expr {$size+7}] [list page_size $size]]]
            aa_equals "$size reset starts at first user" [lindex [dict get $reset ids] 0] 1
        }
        foreach size {0 -1 -100 bogus 1.5 {}} {
            aa_equals "Invalid page size '$size' rejected" \
                [catch {interp eval $child [list run $source 1 1 [list page_size $size]]}] 1
        }
        set large [interp eval $child [list run $source 1 1 {page_size 1000000}]]
        aa_equals "Positive page size has no arbitrary cap" [dict get $large size] 1000000
        set ch [open [file join $path complex-search.adp]]
        try {set template [read $ch]} finally {close $ch}
        aa_equals "Size form explicitly resets page to 1" \
            [string match {*<input type="hidden" name="page" value="1">*} $template] 1
    } finally {
        interp delete $child
    }
}
