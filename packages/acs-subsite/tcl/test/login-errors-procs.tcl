ad_library {
    Regression tests for consistent public login errors (#1232).
}

aa_register_case -cats {api smoke production_safe} -procs {
    auth::UseEmailForLoginP
    auth::authenticate
} login_credential_errors {
    Exercise the login form's production error handling in an isolated
    interpreter. No login attempts or account changes are performed.
} {
    set channel [open [file join [acs_package_root_dir acs-subsite] lib login.tcl]]
    try {set source [read $channel]} finally {close $channel}
    set marker "    switch -- \$auth_info(auth_status) "
    set start [string first $marker $source]
    if {$start < 0} {error "Missing login error handling"}
    set block {}
    foreach line [split [string range $source $start end] \n] {
        append block $line \n
        if {[info complete $block]} break
    }

    set child [interp create]
    try {
        interp eval $child {
            namespace eval auth {}
            proc auth::UseEmailForLoginP {} {return $::email_mode}
            proc _ {key} {return $key}
            proc form {operation form_id field message} {
                set ::displayed [list $operation $form_id $field $message]
            }
            proc check_result {status mode body} {
                set ::email_mode $mode
                set ::displayed {}
                array set auth_info [list auth_status $status auth_message driver-message]
                set original [array get auth_info]
                set user_id_widget_name [expr {$mode ? "email" : "username"}]
                set code [catch {eval $body} result options]
                if {$code ni {0 3}} {return -options $options $result}
                return [list $::displayed [expr {[array get auth_info] eq $original}]]
            }
        }
        foreach mode {0 1} {
            set field [expr {$mode ? "email" : "username"}]
            set key [expr {$mode
                ? "acs-authentication.Invalid_email_or_password"
                : "acs-authentication.Invalid_username_or_password"}]
            foreach status {no_account bad_password} {
                lassign [interp eval $child [list check_result $status $mode $block]] displayed unchanged
                aa_equals "Same public message and placement for $status in $field mode" \
                    $displayed [list set_error login $field $key]
                aa_true "Internal status and driver message unchanged for $status" $unchanged
            }
            foreach status {failed_to_connect auth_error} {
                lassign [interp eval $child [list check_result $status $mode $block]] displayed unchanged
                aa_equals "Other error messages retained for $status" \
                    $displayed [list set_error login $field driver-message]
                aa_true "Other internal status unchanged for $status" $unchanged
            }
            lassign [interp eval $child [list check_result ok $mode $block]] displayed unchanged
            aa_equals "Successful authentication displays no error" $displayed {}
            aa_true "Successful authentication result unchanged" $unchanged
        }
    } finally {
        interp delete $child
    }
}
