ad_library {
    Regression tests for subsite administration request methods and CSRF.
}

aa_register_case -cats {api smoke production_safe} -procs {
    subsite::admin::require_post
    subsite::admin::protect_form
    subsite::admin::confirm_get
} subsite_admin_http_methods {
    Allow display and confirmation by GET. Enforce POST and a single valid
    CSRF token before changing subsite administrative state.
} {
    set root [acs_package_root_dir acs-subsite]
    set child [interp create]
    try {
        interp eval $child {
            foreach ns {template security::csrf subsite::admin site_node acs_user} {
                namespace eval $ns {}
            }
            proc ad_page_contract args {}
            proc ns_conn key {
                if {$key eq "isconnected"} {return 1}
                return $::method
            }
            proc ns_return {status args} {set ::status $status}
            proc ns_set args {}
            proc ad_conn args {return /admin/site-map/unmount}
            proc ad_return_forbidden args {set ::status 403}
            proc ad_script_abort {} {error TEST_ABORT}
            proc ad_return_warning {title body} {set ::confirmation $body}
            proc security::csrf::new {} {return expected}
            proc acs_user::site_wide_admin_p {} {return 1}
            proc ns_querygetall key {
                if {[dict exists $::query $key]} {return [dict get $::query $key]}
                return {}
            }
            proc ns_queryget key {return [lindex [ns_querygetall $key] 0]}
            proc ns_quotehtml value {return $value}
            proc export_vars args {return {<input name="node_id" value="10">}}
            proc site_node::unmount args {incr ::writes; error TEST_MUTATION}
            proc run {script method query} {
                set ::method $method
                set ::query $query
                set ::status 200
                set ::confirmation ""
                set ::writes 0
                set node_id 10
                set code [catch {eval $script} result]
                if {$code && $result ni {TEST_ABORT TEST_MUTATION}} {error $result}
                return [list $::status $::writes $::confirmation]
            }
        }
        foreach name {
            ::template::require_post ::subsite::admin::require_post
            ::subsite::admin::validate_csrf ::subsite::admin::protect_form
            ::subsite::admin::confirm_get ::subsite::admin::csrf_field
        } {
            interp eval $child [list proc $name [info args $name] [info body $name]]
        }
        set fd [open $root/www/admin/site-map/unmount.tcl]
        set endpoint [read $fd]
        close $fd

        foreach method {GET HEAD} {
            lassign [interp eval $child [list run $endpoint $method {}]] status writes confirmation
            aa_equals "$method shows confirmation without unmounting" [list $status $writes] {200 0}
            aa_true "$method confirmation submits a token by POST" [expr {
                [string first {method="post"} $confirmation] >= 0 &&
                [string first {name="__csrf_token" value="expected"} $confirmation] >= 0
            }]
        }
        foreach tokens {{} {wrong} {expected expected}} {
            set query [dict create __csrf_token $tokens]
            aa_equals "POST rejects absent, invalid or repeated tokens for an administrator" \
                [interp eval $child [list run $endpoint POST $query]] {403 0 {}}
        }
        aa_equals "A valid POST reaches unmount" \
            [interp eval $child [list run $endpoint POST {__csrf_token expected}]] {200 1 {}}
        set fd [open $root/www/admin/themes/save-new.tcl]
        set endpoint [read $fd]
        close $fd
        aa_equals "A submit-only endpoint rejects GET even with a valid token" \
            [interp eval $child [list run $endpoint GET {__csrf_token expected}]] {405 0 {}}
        aa_equals "A submit-only endpoint rejects tokenless POST" \
            [interp eval $child [list run $endpoint POST {}]] {403 0 {}}

        aa_equals "Mixed form opens by GET" \
            [interp eval $child {run {subsite::admin::protect_form application} GET {}}] {200 0 {}}
        aa_equals "Mixed form rejects submission via GET" \
            [interp eval $child {run {subsite::admin::protect_form application} GET {form:id application}}] {405 0 {}}
    } finally {
        interp delete $child
    }
}
