ad_library {
    Regression tests for user-review action presentation and spam lookups.
}

aa_register_case -cats {api smoke production_safe} -procs {
    acs_admin::member_state_actions acs_admin::post_form
} admin_user_review_actions {
    Membership actions can use themed buttons while retaining POST and CSRF
    protection. Existing callers retain the default link presentation.
} {
    foreach state {approved deleted {needs approval} rejected banned} {
        foreach presentation {link button} {
            if {$presentation eq "link"} {
                set actions [acs_admin::member_state_actions $state t 123]
            } else {
                set actions [acs_admin::member_state_actions $state t 123 "" button]
            }
            aa_true "$state/$presentation: actions are available" {[llength $actions] > 0}
            foreach html $actions {
                aa_true "$state/$presentation: action is a POST" {
                    [string first {method="post"} $html] >= 0
                }
                aa_equals "$state/$presentation: action retains a CSRF token" \
                    [regexp -all {name="__csrf_token"} $html] 1
                if {$presentation eq "button"} {
                    aa_true "$state: theme button styling" {[string first {class="button"} $html] >= 0}
                    aa_equals "$state: no link styling" [string first btn-link $html] -1
                } else {
                    aa_true "$state: default link styling preserved" {[string first btn-link $html] >= 0}
                }
            }
        }
    }
}

aa_register_case -cats {api smoke production_safe} admin_user_spam_lookup_urls {
    StopForumSpam lookup URLs encode the selected user's email and registration
    IP without making any external request.
} {
    set channel [open [file join [acs_package_root_dir acs-admin] www users one.tcl]]
    try {set source [read $channel]} finally {close $channel}
    array set user_info {email {test+alias&value@example.invalid} creation_ip 192.0.2.17}
    foreach {variable expected} {
        stopforumspam_email_url {test+alias&value@example.invalid}
        stopforumspam_ip_url 192.0.2.17
    } {
        set start [string first "set $variable " $source]
        if {$start < 0} {error "Missing lookup URL definition: $variable"}
        set declaration {}
        foreach line [split [string range $source $start end] \n] {
            append declaration $line \n
            if {[info complete $declaration]} break
        }
        eval $declaration
        set url [set $variable]
        aa_true "$variable: uses the verified HTTPS search endpoint" {
            [string first https://www.stopforumspam.com/search? $url] == 0
        }
        set query [ns_parsequery [lindex [split $url ?] 1]]
        try {
            aa_equals "$variable: exactly one query field" [ns_set size $query] 1
            aa_equals "$variable: lookup value is preserved" [ns_set get $query q] $expected
        } finally {
            ns_set free $query
        }
    }
}
