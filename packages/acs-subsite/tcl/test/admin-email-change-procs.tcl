ad_library {
    Regression coverage for administrator and self-service email changes.
}

aa_register_case -cats {api smoke production_safe} -procs {
    auth::update_local_account
    subsite::request_email_change
} administrator_email_changes {
    Exercise production profile submission handling in an isolated interpreter.
    No account is modified and no confirmation email is sent.
} {
    set ch [open [file join [acs_package_root_dir acs-subsite] lib user-info.tcl]]
    try {set source [read $ch]} finally {close $ch}
    set start [string first {    set user_info(authority_id)} $source]
    set end [string first {    # Handle authentication problems} $source $start]
    if {$start < 0 || $end < 0} {error "Missing profile update handling"}
    set body [string range $source $start $end-1]
    set child [interp create]
    try {
        interp eval $child {
            namespace eval acs_user {}
            namespace eval auth {}
            proc acs_user::site_wide_admin_p {} {return $::swa}
            proc ad_conn {element} {return $::actor}
            proc db_string {name sql} {
                lappend ::events lock
                return $::stored_email
            }
            proc db_dml {name sql} {
                lappend ::events clear
                if {$::fail_clear} {error CLEAR_FAILED}
                set ::pending 0
            }
            proc db_transaction {body} {
                set before [list $::stored_email $::pending]
                try {uplevel 1 $body} on error {message options} {
                    lassign $before ::stored_email ::pending
                    return -options $options $message
                }
            }
            proc auth::update_local_account args {
                upvar 1 user_info values
                lappend ::events update
                set ::submitted [array get values]
                if {$::status eq "ok" && [info exists values(email)]} {
                    set ::stored_email $values(email)
                }
                return [list update_status $::status user_id $::result_id]
            }
            proc run {body swa actor target sync status {fail_clear 0} {result_id 2}} {
                set ::swa $swa; set ::actor $actor; set ::status $status
                set ::fail_clear $fail_clear; set ::result_id $result_id
                set ::stored_email old@example.invalid; set ::pending 1
                set ::events {}; set ::submitted {}
                set user_id $target
                array set user {authority_id 1 username original email old@example.invalid}
                set form_elms {email first_names}
                set read_only_elements {}
                array set elm_mode {email {} first_names {}}
                if {$sync} {set read_only_elements email; set elm_mode(email) display}
                set email new@example.invalid
                set first_names Example
                set code [catch {eval $body} message]
                return [dict create code $code message $message email $::stored_email pending $::pending \
                    events $::events submitted $::submitted confirmation $pending_email]
            }
        }
        set result [interp eval $child [list run $body 1 1 2 0 ok]]
        aa_equals "SWA editing another account applies email immediately" [dict get $result email] new@example.invalid
        aa_equals "Successful admin change clears pending requests" [dict get $result pending] 0
        aa_equals "Admin path does not request confirmation" [dict get $result confirmation] {}
        aa_equals "Lock, update and pending cleanup occur in order" [dict get $result events] {lock update clear}
        aa_equals "Other profile fields are still submitted" [dict get $result submitted first_names] Example
        foreach {swa actor target label} {
            1 2 2 {SWA editing self}
            0 2 2 {Ordinary self-service}
            0 1 2 {Non-SWA editing another account}
        } {
            set result [interp eval $child [list run $body $swa $actor $target 0 ok]]
            aa_equals "$label retains the active email" [dict get $result email] old@example.invalid
            aa_equals "$label requests confirmation" [dict get $result confirmation] new@example.invalid
            aa_equals "$label does not clear pending requests directly" [dict get $result pending] 1
            aa_equals "$label excludes email from immediate update" [dict exists $result submitted email] 0
        }
        set result [interp eval $child [list run $body 1 1 2 1 ok]]
        aa_equals "Synchronized email is not submitted despite forged input" [dict exists $result submitted email] 0
        aa_equals "Synchronized email remains unchanged" [dict get $result email] old@example.invalid
        aa_equals "Synchronized email does not request confirmation" [dict get $result confirmation] {}
        aa_equals "Synchronized email retains pending state" [dict get $result pending] 1
        foreach status {data_error failed_to_connect} {
            set result [interp eval $child [list run $body 1 1 2 0 $status]]
            aa_equals "$status preserves pending requests" [dict get $result pending] 1
            aa_equals "$status does not change active email" [dict get $result email] old@example.invalid
        }
        set result [interp eval $child [list run $body 1 1 2 0 ok 1]]
        aa_equals "Cleanup failure propagates" [dict get $result code] 1
        aa_equals "Cleanup failure rolls back email" [dict get $result email] old@example.invalid
        aa_equals "Cleanup failure preserves pending request" [dict get $result pending] 1
        set result [interp eval $child [list run $body 1 1 2 0 ok 0 99]]
        aa_equals "Wrong-account result is rejected" [dict get $result code] 1
        aa_equals "Wrong-account update rolls back" [dict get $result email] old@example.invalid
        aa_equals "Wrong-account result preserves pending request" [dict get $result pending] 1
    } finally {
        interp delete $child
    }
}
