ad_library {
    Regression tests for the shared login session policy.
}

namespace eval ::acs::test::session_policy {}

ad_proc -private ::acs::test::session_policy::with_fixture {body} {
    Run a session test with a disposable user and request-local settings and clock.
} {
    variable settings
    variable now_ms
    set now_ms [clock milliseconds]
    set settings {
        SessionPolicyEnabledP 1 AllowPersistentLoginP 1
        LoginIdleTimeout 60 LoginMaximumAge 300
        RememberedLoginIdleTimeout 120 RememberedLoginMaximumAge 600
    }
    set user_id [dict get [acs::test::user::create] user_id]
    set saved_headers {}
    foreach header_set [list [ns_conn headers] [ns_conn outputheaders] [ns_conn auth]] {
        dict set saved_headers $header_set [ns_set array $header_set]
    }
    foreach field {user_id session_id untrusted_user_id auth_level account_status} {
        dict set saved_connection $field [ad_conn $field]
    }
    set had_csrf_token_p [info exists ::__csrf_token]
    if {$had_csrf_token_p} {
        set saved_csrf_token $::__csrf_token
    }
    rename ::ns_time ::acs::test::session_policy::real_time
    proc ::ns_time {args} {
        if {[llength $args] == 0} {
            return [expr {$::acs::test::session_policy::now_ms / 1000}]
        }
        tailcall ::acs::test::session_policy::real_time {*}$args
    }
    try {
        aa_stub parameter::get {
            if {[info exists ::acs::test::session_policy::settings]
                && [dict exists $::acs::test::session_policy::settings $parameter]} {
                return [dict get $::acs::test::session_policy::settings $parameter]
            }
            return [::parameter::get_unstubbed -localize=$localize_p -boolean=$boolean_p \
                        -package_id $package_id -parameter $parameter -default $default]
        }
        aa_stub security::request_https_p {return 1}
        aa_stub security::session_policy::now_ms {return $::acs::test::session_policy::now_ms}
        uplevel 1 [list set user_id $user_id]
        uplevel 1 $body
    } finally {
        rename ::ns_time {}
        rename ::acs::test::session_policy::real_time ::ns_time
        unset settings now_ms
        if {[info commands ::security::session_policy::now_ms_unstubbed] ne ""} {
            aa_unstub security::session_policy::now_ms
        }
        if {[info commands ::security::request_https_p_unstubbed] ne ""} {
            aa_unstub security::request_https_p
        }
        if {[info commands ::parameter::get_unstubbed] ne ""} {
            aa_unstub parameter::get
        }
        dict for {field value} $saved_connection {
            ad_conn -set $field $value
        }
        dict for {header_set values} $saved_headers {
            ns_set truncate $header_set 0
            foreach {name value} $values {
                ns_set put $header_set $name $value
            }
        }
        if {$had_csrf_token_p} {
            set ::__csrf_token $saved_csrf_token
        } else {
            unset -nocomplain ::__csrf_token
        }
        acs::test::user::delete -user_id $user_id
    }
}

ad_proc -private ::acs::test::session_policy::request {cookies mode} {
    Replay the cookies from a previous response as a separate simulated request.
} {
    set headers [ns_conn headers]
    ns_set idelkey $headers Cookie
    ns_set idelkey $headers Sec-Fetch-Mode
    if {[dict size $cookies]} {
        set pairs {}
        dict for {name header} $cookies {
            lappend pairs [lindex [split $header ";"] 0]
        }
        ns_set put $headers Cookie [join $pairs "; "]
    }
    if {$mode ne ""} {
        ns_set put $headers Sec-Fetch-Mode $mode
    }
    ns_set truncate [ns_conn outputheaders] 0
    security::set_user_id 0
    ad_conn -set session_id ""
    ad_conn -set untrusted_user_id 0
    ad_conn -set auth_level none
    ad_conn -set account_status closed
    unset -nocomplain ::__csrf_token
}

ad_proc -private ::acs::test::session_policy::response_cookies {} {
    Read the cookie headers emitted by NaviServer without decoding their values.
} {
    set cookies {}
    foreach {name value} [ns_set array [ns_conn outputheaders]] {
        if {[string equal -nocase $name Set-Cookie] && [regexp {^([^=]+)=} $value . cookie_name]} {
            dict set cookies $cookie_name $value
        }
    }
    return $cookies
}

aa_register_case -cats {api db} -procs {
    security::session_policy::enabled_p sec_handler ad_user_login
} session_policy_opt_in {
    The package default preserves legacy logins. Opt-in requires a fresh
    sign-in and creates a managed session only after that sign-in.
} {
    set metadata [apm_read_package_info_file [file join [acs_package_root_dir acs-kernel] acs-kernel.info]]
    set specification [lsearch -inline -index 0 -exact [dict get $metadata parameters] SessionPolicyEnabledP]
    set default [lindex $specification end]
    aa_equals "Installed parameter defaults to off" $default 0

    acs::test::session_policy::with_fixture {
        dict set ::acs::test::session_policy::settings SessionPolicyEnabledP $default
        aa_false "Policy is disabled by default" [security::session_policy::enabled_p]
        acs::test::session_policy::request {} navigate
        ad_user_login -forever $user_id
        set legacy_cookies [acs::test::session_policy::response_cookies]
        aa_equals "Legacy login creates no managed session" [db_string managed_count {
            select count(*) from sec_login_sessions where user_id = :user_id
        }] 0

        acs::test::session_policy::request $legacy_cookies navigate
        sec_handler
        aa_equals "Existing cookie works while the policy is disabled" [ad_conn user_id] $user_id

        dict set ::acs::test::session_policy::settings SessionPolicyEnabledP 1
        acs::test::session_policy::request $legacy_cookies navigate
        sec_handler
        aa_equals "Opt-in does not silently authenticate an old cookie" [ad_conn user_id] 0
        aa_equals "Opt-in does not silently create a managed session" [db_string managed_count {
            select count(*) from sec_login_sessions where user_id = :user_id
        }] 0

        ad_user_login $user_id
        set new_session_id [ad_conn session_id]
        set new_cookies [acs::test::session_policy::response_cookies]
        acs::test::session_policy::request $new_cookies navigate
        sec_handler
        aa_equals "Fresh login authenticates under the shared policy" [ad_conn user_id] $user_id
        aa_equals "Fresh login retains its managed session ID" [ad_conn session_id] $new_session_id
        aa_equals "Fresh login creates one managed session" [db_string managed_count {
            select count(*) from sec_login_sessions where user_id = :user_id
        }] 1
    }
}

aa_register_case -cats {api db} -procs {
    security::session_policy::duration_ms
} session_policy_duration_units {
    Accept duration units and legacy seconds, and fall back for invalid values.
} {
    acs::test::session_policy::with_fixture {
        foreach {value expected} {
            60 60000 010 10000 08 8000 0x10 42000 5s 5000 3d 259200000
            30d 2592000000 1.5h 5400000 1000ms 1000 1.0 1000
            1ms 1 3500ms 3500 1.5 1500 1.001 1001 1500\u03bcs 1
            -1 42000 0 42000 500\u03bcs 42000 -2h 42000 3dx 42000
            {} 42000 invalid 42000 2147483648s 42000
        } {
            dict set ::acs::test::session_policy::settings LoginIdleTimeout $value
            aa_equals "Duration for '$value'" \
                [security::session_policy::duration_ms LoginIdleTimeout 42] $expected
        }
    }
}

aa_register_case -cats {api db} -procs {
    ad_user_login sec_handler security::session_policy::issue security::session_policy::resume
} session_policy_cookie_expiry {
    Exercise the cookie attributes and the idle and maximum deadlines in both
    login modes, advancing a request-local millisecond clock instead of waiting.
} {
    acs::test::session_policy::with_fixture {
        dict set ::acs::test::session_policy::settings LoginIdleTimeout 150ms
        dict set ::acs::test::session_policy::settings LoginMaximumAge 351ms
        dict set ::acs::test::session_policy::settings RememberedLoginIdleTimeout 250ms
        dict set ::acs::test::session_policy::settings RememberedLoginMaximumAge 551ms
        # Start partway into a second so testing the maximum deadline also
        # detects a cookie expiry rounded down to an earlier second.
        set start [expr {($::acs::test::session_policy::now_ms / 1000) * 1000 + 800}]
        foreach {remembered idle maximum} {0 150 351 1 250 551} {
            aa_section "Remembered session: $remembered"
            foreach deadline {idle maximum} {
                set ::acs::test::session_policy::now_ms $start
                acs::test::session_policy::request {} navigate
                ad_user_login -forever=$remembered $user_id
                set session_id [ad_conn session_id]
                set cookies [acs::test::session_policy::response_cookies]
                set absolute_deadline [expr {$start + $maximum}]
                foreach suffix {session_id user_login_secure} {
                    set header [dict get $cookies [security::cookie_name $suffix]]
                    aa_equals "$suffix has a browser expiry only when remembered" \
                        [regexp -nocase {;\s*(expires|max-age)=} $header] $remembered
                    if {$remembered} {
                        set minimum_age [expr {($absolute_deadline + 999) / 1000 - $start / 1000}]
                        aa_true "$suffix browser max-age covers the full deadline" \
                            [expr {[regexp -nocase {;\s*max-age=(\d+)} $header . max_age]
                                   && $max_age >= $minimum_age}]
                    }
                }

                db_1row initial_deadlines {
                    select last_activity_ms, idle_timeout_ms, expires_at_ms, remembered_p
                      from sec_login_sessions where session_id = :session_id
                }
                aa_equals "Stored cookie mode matches the request" \
                    [string is true -strict $remembered_p] $remembered
                aa_equals "The activity timestamp retains milliseconds" $last_activity_ms $start
                aa_equals "Idle duration matches the selected mode" $idle_timeout_ms $idle
                aa_equals "Maximum deadline matches the selected mode" $expires_at_ms $absolute_deadline

                if {$deadline eq "idle"} {
                    set ::acs::test::session_policy::now_ms [expr {$start + $idle - 1}]
                    acs::test::session_policy::request $cookies cors
                    sec_handler
                    aa_equals "Background request can use an active session" [ad_conn user_id] $user_id
                    aa_equals "Background request changes neither deadline" [db_list_of_lists deadlines {
                        select last_activity_ms, expires_at_ms from sec_login_sessions where session_id = :session_id
                    }] [list [list $start $absolute_deadline]]

                    acs::test::session_policy::request $cookies navigate
                    sec_handler
                    set renewed_at $::acs::test::session_policy::now_ms
                    aa_equals "Navigation can use an active session" [ad_conn user_id] $user_id
                    aa_equals "Navigation renews only idle activity" [db_list_of_lists deadlines {
                        select last_activity_ms, expires_at_ms from sec_login_sessions where session_id = :session_id
                    }] [list [list $renewed_at $absolute_deadline]]
                    incr ::acs::test::session_policy::now_ms
                    acs::test::session_policy::request $cookies ""
                    sec_handler
                    set renewed_at $::acs::test::session_policy::now_ms
                    aa_equals "Request without Fetch Metadata renews idle activity only" \
                        [db_list_of_lists deadlines {
                            select last_activity_ms, expires_at_ms from sec_login_sessions where session_id = :session_id
                        }] [list [list $renewed_at $absolute_deadline]]
                    set deadline_at [expr {$renewed_at + $idle}]
                } else {
                    # Keep navigating to stay within the idle budget until
                    # the original millisecond maximum deadline.
                    for {set elapsed [expr {$idle - 1}]} {$elapsed < $maximum} {incr elapsed [expr {$idle - 1}]} {
                        set ::acs::test::session_policy::now_ms [expr {$start + $elapsed}]
                        acs::test::session_policy::request $cookies navigate
                        sec_handler
                        aa_equals "Navigation keeps the session active" [ad_conn user_id] $user_id
                    }
                    set deadline_at $absolute_deadline
                }
                set ::acs::test::session_policy::now_ms [expr {$deadline_at - 1}]
                acs::test::session_policy::request $cookies [expr {$deadline eq "idle" ? "cors" : "navigate"}]
                sec_handler
                aa_equals "Session is valid one millisecond before the $deadline deadline" [ad_conn user_id] $user_id

                set ::acs::test::session_policy::now_ms $deadline_at
                acs::test::session_policy::request $cookies navigate
                sec_handler
                aa_equals "Session expires exactly at the $deadline deadline" [ad_conn user_id] 0
                aa_equals "Expired managed session is removed" [db_string managed_count {
                    select count(*) from sec_login_sessions where session_id = :session_id
                }] 0
            }
        }
    }
}

aa_register_case -cats {api db} -procs {
    ad_user_login security::session_policy::issue
} session_policy_upstream_auth_time {
    Preserve verified upstream authentication timestamps supplied in Unix seconds.
} {
    acs::test::session_policy::with_fixture {
        set authenticated_at [ns_time]
        set ::acs::test::session_policy::now_ms [expr {$authenticated_at * 1000 + 750}]
        dict set ::acs::test::session_policy::settings RememberedLoginMaximumAge 1.25s
        acs::test::session_policy::request {} navigate
        ad_user_login -forever -authenticated_at $authenticated_at $user_id
        set session_id [ad_conn session_id]
        aa_equals "Maximum age starts at the upstream authentication time" \
            [db_string upstream_deadline {
                select expires_at_ms from sec_login_sessions where session_id = :session_id
            }] [expr {$authenticated_at * 1000 + 1250}]
    }
}
