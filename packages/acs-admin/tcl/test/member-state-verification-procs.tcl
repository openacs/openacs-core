ad_library {
    Regression tests for administrator email verification (#1566).
}

aa_register_case -cats {api smoke production_safe} -procs {
    auth::send_email_verification_email
} admin_member_state_verification {
    Run the production administrator endpoint in an isolated interpreter;
    no account changes or email delivery occur.
} {
    set ch [open [file join [acs_package_root_dir acs-admin] www users member-state-change.tcl]]
    try {set source [read $ch]} finally {close $ch}
    set child [interp create]
    try {
        interp eval $child {
            namespace eval acs_user {}
            namespace eval acs_admin::security {}
            # Transport validation is covered by acs_admin_http_mutations.
            proc acs_admin::security::confirm_get args {}
            namespace eval auth {}
            namespace eval lang::util {}
            namespace eval group {}
            proc ad_page_contract args {}
            proc db_0or1row {name sql} {
                uplevel 1 {set member_state_old $::old_state; set email_verified_p_old t}
                return 1
            }
            proc acs_user::get args {return {name Example email user@example.invalid rel_id 123}}
            proc acs_user::change_state args {lappend ::events state}
            proc acs_user::update args {lappend ::events [list verify [lindex $args end]]}
            proc acs_user::get_element args {return admin@example.invalid}
            proc auth::send_email_verification_email args {
                lappend ::events [list send {*}$args]
                if {$::fail_mail} {error MAIL_FAILED}
            }
            proc ad_url {} {return https://example.invalid}
            proc ad_system_name {} {return Example}
            proc lang::util::localize {key} {return $key}
            proc group::get_member_state_pretty args {return state-notification}
            proc ad_conn {element} {
                if {$element eq "user_id"} {return 1}
                return /
            }
            proc ad_try {body on error binding handler} {
                try {uplevel 1 $body} on error {message options} {
                    uplevel 1 [list set [lindex $binding 0] $message]
                    uplevel 1 $handler
                }
            }
            proc callback args {lappend ::events callback}
            proc acs_community_member_admin_url args {return /acs-admin/users/one?user_id=2}
            proc ad_returnredirect {url} {set ::redirect $url}
            proc ad_script_abort {} {error TEST_ABORT}
            proc ad_return_error {title message} {set ::error_title $title}
            proc ns_log args {}
            proc export_vars args {return generic-mail-fields}
            proc ad_return_template args {set ::generic_prompt 1}
            proc run {source old new verify pass fail return} {
                set ::old_state $old; set ::fail_mail $fail
                set ::events {}; set ::redirect {}; set ::error_title {}; set ::generic_prompt 0
                set user_id 2; set member_state $new; set email_verified_p $verify
                set pass_through $pass; set return_url $return
                set code [catch {eval $source} message]
                if {$code && $message ne "TEST_ABORT"} {error $message}
                return [dict create events $::events redirect $::redirect error $::error_title prompt $::generic_prompt]
            }
        }
        foreach {old new pass label} {
            approved approved 0 unchanged
            banned approved 0 changed
            approved approved 1 pass-through
        } {
            set result [interp eval $child [list run $source $old $new f $pass 0 {}]]
            aa_equals "$label sends exactly one standard verification" \
                [dict get $result events] {state {verify f} callback {send -user_id 2}}
            aa_equals "$label returns to the user page" [dict get $result redirect] /acs-admin/users/one?user_id=2
            aa_equals "$label bypasses generic mail prompt" [dict get $result prompt] 0
        }
        set result [interp eval $child [list run $source approved approved false 0 0 /custom-return]]
        aa_equals "Boolean false also requests verification" [lindex [dict get $result events] end] {send -user_id 2}
        aa_equals "Explicit return URL preserved" [dict get $result redirect] /custom-return
        set result [interp eval $child [list run $source approved approved f 0 1 {}]]
        aa_equals "Mail failure is shown" [dict get $result error] {Mail failed}
        aa_equals "Mail failure does not redirect as success" [dict get $result redirect] {}
        aa_equals "Mail failure does not offer malformed generic mail" [dict get $result prompt] 0
        foreach verify {t {}} {
            set result [interp eval $child [list run $source approved banned $verify 0 0 {}]]
            aa_equals "Other state changes retain generic notification prompt ($verify)" [dict get $result prompt] 1
            aa_equals "Other state changes do not send verification ($verify)" \
                [lsearch -glob [dict get $result events] {send *}] -1
        }
        set result [interp eval $child [list run $source approved approved {} 0 0 {}]]
        aa_equals "Unchanged ordinary state still skips prompt" [dict get $result prompt] 0
        aa_equals "Unchanged ordinary state redirects" [dict get $result redirect] /acs-admin/users/one?user_id=2
    } finally {
        interp delete $child
    }
}
