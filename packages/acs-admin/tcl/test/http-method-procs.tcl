ad_library {
    Regression tests for administration HTTP methods and enforced CSRF validation.
}

aa_register_case -cats {api smoke production_safe} -procs {
    acs_admin::security::require_post
    acs_admin::security::validate_csrf
    acs_admin::security::protect_form
    acs_admin::post_form
} acs_admin_http_mutations {
    Reject unsafe methods and invalid tokens before administration side effects,
    including for site-wide administrators; retain GET display and confirmation.
} {
    set root [acs_package_root_dir acs-admin]
    set child [interp create]
    try {
        interp eval $child {
            foreach ns {nsf template security::csrf acs_admin::security acs_user
                auth::authority auth::password auth::local::password auth::login_attempts
                permission parameter party acs_mail_lite acs::cluster} {namespace eval $ns {}}
            proc ::nsf::__unset_unknown_args args {}
            proc ns_conn key {if {$key eq "isconnected"} {return 1}; return $::method}
            proc ns_return {status args} {set ::status $status}
            proc ad_return_forbidden args {set ::status 403}
            proc ad_script_abort {} {error TEST_ABORT}
            proc security::csrf::new {} {set ::__csrf_token $::session_token; return $::__csrf_token}
            proc ns_queryget {key args} {
                if {[dict exists $::query $key]} {return [dict get $::query $key]}
                return [lindex $args 0]
            }
            proc ad_page_contract {doc args} {
                foreach {key value} $::request {uplevel 1 [list set $key $value]}
                set i [lsearch -exact $args -validate]
                if {$i >= 0} {
                    set validations [lindex $args [expr {$i+1}]]
                    for {set j 0} {$j < [llength $validations]} {} {
                        set name [lindex $validations $j]; incr j
                        if {[lindex $validations $j] eq "-requires"} {incr j 2}
                        set body [lindex $validations $j]; incr j
                        if {$name in {method csrf}} {uplevel 1 $body}
                    }
                }
            }
            proc ad_include_contract {doc args} {uplevel 1 [list ad_page_contract $doc {*}$args]}
            proc require_post {} {template::require_post}
            proc acs_user::site_wide_admin_p args {return $::admin_p}
            proc auth::require_login args {}
            proc ad_conn key {return /acs-admin/test-action}
            proc ad_return_warning args {set ::display 1}
            proc export_vars args {return {<input type="hidden" name="user_id" value="31">}}
            proc ad_returnredirect args {error TEST_REDIRECT}
            proc ns_log args {}
            proc ns_quotehtml s {return [string map {& &amp; < &lt; > &gt; \" &quot;} $s]}
            proc permission::require_permission args {}
            proc acs_magic_object args {return 0}
            proc mutation args {incr ::writes; error TEST_WRITE}
            proc ns_cache args {mutation}
            proc ad_schedule_proc args {mutation}
            proc apm_version_enable args {mutation}
            proc apm_version_disable args {mutation}
            proc apm_file_watch_cancel args {mutation}
            proc acs_user::delete args {mutation}
            proc permission::grant args {mutation}
            proc permission::revoke args {mutation}
            proc auth::authority::local {} {return 1}
            proc auth::authority::get args {
                upvar 1 [lindex $args end] authority
                array set authority {authority_id 2 pretty_name Test}
            }
            proc ad_try {body args} {uplevel 1 $body}
            proc acs_user::get_user_info args {return [dict create authority_id $::authority_id username test]}
            proc party::get args {return test@example.invalid}
            proc acs_community_member_admin_url args {return /acs-admin/users/one}
            proc ad_system_name {} {return Test}
            proc db_string args {return 1}
            proc ns_info key {return NaviServer}
            proc ad_acs_kernel_id {} {return 1}
            proc parameter::get args {return 1}
            proc auth::password::reset args {mutation}
            proc auth::local::password::send_reset_link args {mutation}
            proc auth::authority::batch_sync args {mutation}
            proc acs_mail_lite::send args {mutation}
            proc auth::login_attempts::reset_all args {mutation}
            proc auth::login_attempts::reset args {lappend ::reset_keys [lindex $args end]}
            proc unknown args {incr ::unexpected; error "UNEXPECTED: $args"}
            proc run {source method token {submitted ""} {extra {}}} {
                set ::method $method
                set ::query [dict create __csrf_token $token]
                if {$submitted ne ""} {dict set ::query form:id $submitted}
                set ::request [dict merge [dict create user_id 31 permanent f return_url . \
                    send_invitation 1 member_state approved confirmed_p 1 action grant \
                    attempt_key {a b} single_attempt_key "" authority_id 2 \
                    disconnect_node "" flush_node "" write_p 1 \
                    to_user_id 32 from_user_id 31 merge_p 1 version_id 12 watch_file {} \
                    email test@example.invalid email_from admin@example.invalid subject Test message Test] $extra]
                set ::writes 0
                set ::unexpected 0
                set ::status ""
                set ::display 0
                set ::reset_keys {}
                set code [catch {eval $source} test_result options]
                return [list $::status $::writes $test_result $code $::unexpected $::display $::reset_keys]
            }
        }
        foreach name {::template::require_post ::acs_admin::security::validate_csrf
            ::acs_admin::security::require_post ::acs_admin::security::protect_form
            ::acs_admin::security::confirm_get ::acs_admin::security::csrf_field} {
            interp eval $child [list proc $name [info args $name] [info body $name]]
        }
        interp eval $child {set session_token expected; set authority_id 1}
        set direct {
            users/delete-user users/user-batch-add-2 users/user-add-3 users/merge-final
            auth/authority-delete auth/authority-set-enabled-p auth/authority-set-sort-order
            auth/authority-registration-select auth/batch-job-run auth/login-attempts-reset
            cache/flush cache/flush-cache
            apm/file-watch apm/file-watch-cancel apm/package-watch apm/package-watch-cancel
            apm/package-add-2 apm/package-deinstall apm/package-delete-2 apm/package-instance-create
            apm/package-load-2 apm/packages-install-2 apm/packages-install-4
            apm/parameter-add-2 apm/parameter-edit-2 apm/version-dependency-add-2
            apm/version-dependency-remove apm/version-callback-delete apm/version-callback-invoke
            apm/version-enable apm/version-disable apm/version-edit-2 apm/version-generate-tarball
            apm/version-reload apm/version-upgrade apm/write-all-specs
            apm/version-i18n-import apm/version-i18n-export apm/version-i18n-process-2
            install/install-3 send-email
        }
        # Execute each complete production controller. Contract parsing is isolated;
        # no database, filesystem, mail or scheduler implementation is available.
        foreach path $direct {
            set f [open [file join $root www $path.tcl]];set source [read $f];close $f
            foreach admin_p {0 1} {
                interp eval $child [list set admin_p $admin_p]
                foreach {method token expected} {GET expected 405 HEAD expected 405 PUT expected 405 POST {} 403 POST wrong 403} {
                    set result [interp eval $child [list run $source $method $token]]
                    aa_equals "$path $method admin=$admin_p status" [lindex $result 0] $expected
                    aa_equals "$path $method has no side effects" [lindex $result 1] 0
                    aa_equals "$path $method stops before unmocked calls" [lindex $result 4] 0
                }
            }
        }
        interp eval $child {set admin_p 1}
        # Valid requests must reach the real action call, rather than always rejecting.
        foreach path {users/delete-user auth/batch-job-run apm/file-watch-cancel
            apm/version-enable apm/version-disable send-email} {
            set f [open [file join $root www $path.tcl]];set source [read $f];close $f
            set result [interp eval $child [list run $source POST expected]]
            aa_equals "$path valid POST reaches action" [lindex $result 1] 1
            aa_equals "$path valid POST does not fail CSRF" [lindex $result 0] ""
        }
        # Check the branches which retain GET form/confirmation display.
        foreach {path submitted extra display_kind} {
            www/users/modify-admin-privileges.tcl {} {confirmed_p 1} mutation
            www/apm/version-generate-info.tcl {} {write_p 1} mutation
            www/cluster.tcl {} {flush_node test-node} mutation
            lib/password-update.tcl update {} form
            www/users/user-add.tcl register {} form
            www/auth/authority.tcl authority {} form
            www/auth/authority-parameters.tcl parameters {} form
            www/apm/parameter-delete.tcl del {} form
            www/apm/version-callback-add-edit.tcl callback {} form
        } {
            set f [open [file join $root $path]];set source [read $f];close $f
            foreach {method token expected} {GET expected 405 POST {} 403 POST wrong 403} {
                set result [interp eval $child [list run $source $method $token $submitted $extra]]
                aa_equals "$path submitted $method status" [lindex $result 0] $expected
                aa_equals "$path submitted $method no side effects" [lindex $result 1] 0
                aa_equals "$path submitted $method stops early" [lindex $result 4] 0
            }
        }
        foreach method {GET HEAD} {
            set result [interp eval $child [list run {acs_admin::security::protect_form sample} $method {}]]
            aa_equals "$method displays unsubmitted form" [lindex $result 3] 0
            aa_equals "$method form display has no action" [lindex $result 1] 0
        }
        foreach path {lib/become.tcl www/users/member-state-change.tcl} {
            set f [open [file join $root $path]];set source [read $f];close $f
            foreach method {GET HEAD} {
                set result [interp eval $child [list run $source $method {}]]
                aa_equals "$path $method displays confirmation" [lindex $result 5] 1
                aa_equals "$path $method has no action" [lindex $result 1] 0
                aa_equals "$path $method has no unmocked call" [lindex $result 4] 0
            }
            set result [interp eval $child [list run $source POST wrong]]
            aa_equals "$path POST rejects bad token" [lindex $result 0] 403
        }
        set f [open [file join $root www server-restart.tcl]];set source [read $f];close $f
        foreach method {GET HEAD} {
            set result [interp eval $child [list run $source $method {}]]
            aa_equals "restart $method displays without scheduling" [lindex $result 1] 0
            aa_equals "restart $method returns normally" [lindex $result 3] 2
        }
        set result [interp eval $child [list run $source POST wrong]]
        aa_equals "restart POST rejects bad token" [lindex $result 0] 403
        set result [interp eval $child [list run $source POST expected]]
        aa_equals "restart valid POST schedules restart" [lindex $result 1] 1
        # Both password authority types display on GET and execute only protected POST.
        set f [open [file join $root www users password-reset.tcl]];set source [read $f];close $f
        foreach authority {1 2} {
            interp eval $child [list set authority_id $authority]
            foreach method {GET HEAD} {
                set result [interp eval $child [list run $source $method {}]]
                aa_equals "password authority=$authority $method no reset" [lindex $result 1] 0
                aa_equals "password authority=$authority $method displays" [lindex $result 3] 0
            }
            set result [interp eval $child [list run $source POST wrong]]
            aa_equals "password authority=$authority bad token rejected" [lindex $result 0] 403
            set result [interp eval $child [list run $source POST expected]]
            aa_equals "password authority=$authority valid POST resets" [lindex $result 1] 1
        }
        # GET prepares a confirmation without installing software. The execution
        # form carries the complete selection, including added dependencies.
        interp eval $child {
            proc apm_get_package_repository args {
                upvar 1 [lindex $args end] repository
                array set repository {
                    alpha {name 1.0 package-name Alpha install {}}
                    beta {name 1.0 package-name Beta install {}}
                }
            }
            proc apm_dependency_check_new args {return {status ok failed {} packages {alpha beta}}}
            proc ad_set_client_property args {set ::client_selection [lindex $args end]}
            proc ad_get_client_property args {return $::client_selection}
            proc ad_progress_bar_begin args {mutation}
            proc ad_return_complaint args {set ::complaint [lindex $args end]}
            proc multirow args {}
            namespace eval template::list {}
            proc template::list::create args {}
            proc export_vars args {
                if {[lindex $args 1] eq "install-3"} {
                    set ::confirmed_packages [uplevel 1 {set install_pkgs}]
                }
                return /confirmation
            }
        }
        set f [open [file join $root www install install-2.tcl]];set source [read $f];close $f
        foreach method {GET HEAD} {
            set result [interp eval $child [list run $source $method {} {} \
                                                {package_key alpha single_package_key {} repository_url {}}]]
            aa_equals "dependency confirmation $method completes" [lindex $result 3] 0
            aa_equals "dependency confirmation $method does not install software" [lindex $result 1] 0
            aa_equals "dependency confirmation $method carries added dependencies" \
                [interp eval $child {set confirmed_packages}] {alpha beta}
        }
        set result [interp eval $child [list run $source POST wrong]]
        aa_equals "dependency confirmation POST rejects bad token" [lindex $result 0] 403
        set f [open [file join $root www install install-3.tcl]];set source [read $f];close $f
        interp eval $child {set client_selection {alpha beta}}
        set result [interp eval $child [list run $source POST expected {} {package_key {alpha beta}}]]
        aa_equals "matching installation confirmation starts execution" [lindex $result 1] 1
        aa_equals "confirmation consumed before installation" [interp eval $child {set client_selection}] ""
        set result [interp eval $child [list run $source POST expected {} {package_key {alpha beta}}]]
        aa_equals "duplicate installation POST does not execute" [lindex $result 1] 0
        interp eval $child {set client_selection different-package}
        set result [interp eval $child [list run $source POST expected {} {package_key {alpha beta}}]]
        aa_equals "another confirmation cannot change the submitted selection" [lindex $result 1] 0
        aa_equals "mismatching confirmation is not consumed" [interp eval $child {set client_selection}] different-package
        # Missing expected session token must never accept an empty request token.
        interp eval $child {set session_token ""}
        set result [interp eval $child [list run {acs_admin::security::require_post} POST {}]]
        aa_equals "empty session token rejected" [lindex $result 0] 403
        interp eval $child {set session_token expected}
        set f [open [file join $root www auth login-attempts-reset.tcl]];set source [read $f];close $f
        set result [interp eval $child [list run $source POST expected]]
        aa_equals "bulk reset processes each selected key" [lindex $result 6] {a b}
        set result [interp eval $child [list run $source POST expected {} {single_attempt_key c}]]
        aa_equals "row reset ignores bulk selections" [lindex $result 6] c
    } finally {
        interp delete $child
    }
}

aa_register_case -cats {api smoke production_safe} -procs {
    acs_admin::post_form
} acs_admin_post_forms {
    Preserve repeated parameters, signatures and return URLs in POST fields;
    escape HTML and replace any URL-supplied CSRF token with the session token.
} {
    set token [security::csrf::new]
    set html [acs_admin::post_form \
                  -url {action?item_id=1&item_id=2&user_id%3Asig=signed%2Bvalue&return_url=%2Fusers%3Fx%3D1%26y%3D2&__csrf_token=stale} \
                  -label {Save <changes> & continue} -id {save-action}]
    aa_true "action uses POST without query parameters" \
        {[string first {method="post" action="action"} $html] >= 0}
    aa_equals "repeated IDs remain separate hidden fields" \
        [regexp -all {name="item_id"} $html] 2
    aa_true "first ID preserved" {[string first {name="item_id" value="1"} $html] >= 0}
    aa_true "second ID preserved" {[string first {name="item_id" value="2"} $html] >= 0}
    aa_true "signature field and value preserved" \
        {[string first {name="user_id:sig" value="signed+value"} $html] >= 0}
    aa_true "return URL preserved and escaped" \
        {[string first {name="return_url" value="/users?x=1&amp;y=2"} $html] >= 0}
    aa_equals "exactly one CSRF field" [regexp -all {name="__csrf_token"} $html] 1
    aa_true "CSRF field contains session token" \
        {[string first "name=\"__csrf_token\" value=\"[ns_quotehtml $token]\"" $html] >= 0}
    aa_true "button text is escaped" \
        {[string first {Save &lt;changes&gt; &amp; continue} $html] >= 0}
    aa_true "button ID preserved for confirmation handler" \
        {[string first {id="save-action"} $html] >= 0}
    set action_url {authority-set-enabled-p?authority_id=31&enabled_p=0}
    set rendered [ad_parse_template -params [list [list action_url $action_url] \
                       [list action_label {Disable <authority>}]] \
                      /[ad_make_relative_path [acs_package_root_dir acs-admin]]/tcl/test/post-action-render]
    aa_true "ADP include preserves the second query parameter name" \
        {[string first {name="enabled_p" value="0"} $rendered] >= 0}
    aa_equals "ADP include does not HTML-escape parameter names" \
        [string first {name="amp;enabled_p"} $rendered] -1
    aa_true "ADP button label escaped exactly once" \
        {[string first {Disable &lt;authority&gt;} $rendered] >= 0}

    foreach icon {watch reload trash checkbox-checked checkbox-unchecked arrow-up arrow-down radio-unchecked bandaid} {
        set expected [dict get [template::icon -name $icon -title {Run action} -alt {Run action}] HTML]
        set html [acs_admin::post_form -url {action?item_id=1&item_id=2} \
                      -label {Run action} -icon $icon -icon_only]
        aa_true "$icon uses the current theme's standard icon" {[string first $expected $html] >= 0}
        aa_true "$icon uses the theme's link button styling" {
            [string first {class="acs-admin-icon-action btn btn-link"} $html] >= 0
        }
        aa_equals "$icon does not override the theme's link color" [string first {color:} $html] -1
        aa_true "$icon retains an accessible button name" {[string first {aria-label="Run action"} $html] >= 0}
        aa_true "$icon remains a protected POST" {
            [string first {method="post"} $html] >= 0 && [string first {name="__csrf_token"} $html] >= 0
        }
        aa_equals "$icon preserves repeated parameters" [regexp -all {name="item_id"} $html] 2
    }
    set html [acs_admin::post_form -url action -label {Watch files} -icon watch]
    aa_true "icon plus text keeps its visible label" {[string first { Watch files</button>} $html] >= 0}
    set icon_rendered [ad_parse_template -params {
        {action_url {action?item_id=1&item_id=2}} {action_label {Watch <files>}}
    } /[ad_make_relative_path [acs_package_root_dir acs-admin]]/tcl/test/post-icon-render]
    aa_true "ADP include forwards icon options" {[string first {class="acs-admin-icon-action btn btn-link"} $icon_rendered] >= 0}
    aa_true "ADP icon button keeps escaped accessible label" {
        [string first {aria-label="Watch &lt;files&gt;"} $icon_rendered] >= 0
    }
    aa_equals "ADP icon form preserves repeated IDs" [regexp -all {name="item_id"} $icon_rendered] 2

}

aa_register_case -cats {api smoke production_safe} -procs {
    acs_admin::post_form
} acs_admin_action_presentation {
    Preserve link/button presentation, safe formatting, tooltips and installation
    labels independently of POST fields and CSRF validation.
} {
    set html [acs_admin::post_form -url {action?item_id=1&item_id=2} -label {Remove dependency}]
    aa_true "ordinary actions retain link styling" {
        [string first {class="acs-admin-link-action btn btn-link"} $html] >= 0
    }
    foreach declaration {white-space:normal overflow-wrap:anywhere max-width:100% border:0 padding:0 vertical-align:top} {
        aa_true "link action has $declaration" {[string first $declaration $html] >= 0}
    }
    aa_equals "link action remains POST" [regexp -all {method="post"} $html] 1
    aa_equals "link action preserves repeated hidden values" [regexp -all {name="item_id"} $html] 2
    aa_equals "link action has one CSRF token" [regexp -all {name="__csrf_token"} $html] 1
    set html [acs_admin::post_form -url action -label Install -presentation button]
    aa_true "prominent action keeps button styling" {[string first {class="button"} $html] >= 0}
    aa_equals "prominent action is not styled as a link" [string first {btn-link} $html] -1
    aa_true "prominent action also allows wrapping" {[string first {white-space:normal} $html] >= 0}
    set html [acs_admin::post_form -url action -label {Write specification} \
                  -title {Write "file" <safely>} \
                  -label_parts {{text {Write }} {tt {packages/a<&/a.info}} {strong { now}}}]
    aa_true "file name retains escaped monospace formatting" {
        [string first {<tt>packages/a&lt;&amp;/a.info</tt>} $html] >= 0
    }
    aa_true "emphasis retained" {[string first {<strong> now</strong>} $html] >= 0}
    aa_true "tooltip is escaped" {
        [string first "title=\"[ns_quotehtml {Write "file" <safely>}]\"" $html] >= 0
    }
    aa_true "formatted button retains plain accessible name" {
        [string first {aria-label="Write specification"} $html] >= 0
    }
    foreach parts {{{script unsafe}} {{text too many values}}} {
        aa_equals "unsupported label formatting is rejected" \
            [catch {acs_admin::post_form -url action -label Test -label_parts $parts}] 1
    }
    aa_equals "unknown presentation rejected" \
        [catch {acs_admin::post_form -url action -label Test -presentation invalid}] 1
    set html [acs_admin::post_form -url action -label Watch -icon watch -icon_position after]
    aa_true "trailing icon retains original order" {
        [string first {>Watch } $html] >= 0
    }
    set action_parts [list [list text "Write "] [list tt "packages/a/a.info"]]
    set html [ad_parse_template -params [list \
                  [list action_url {action?item_id=1&item_id=2}] \
                  [list action_label {Write specification}] \
                  [list action_title {Do this carefully}] [list action_parts $action_parts]] \
                  /[ad_make_relative_path [acs_package_root_dir acs-admin]]/tcl/test/post-action-visual]
    foreach expected {{title="Do this carefully"} {<tt>packages/a/a.info</tt>} {class="button"} {class="acs-admin-icon-action btn btn-link"}} {
        aa_true "ADP forwards $expected" {[string first $expected $html] >= 0}
    }
    aa_equals "both ADP actions retain their tokens" [regexp -all {name="__csrf_token"} $html] 2
    # Compile the actual confirmation markup without executing its Tcl controller.
    set f [open [file join [acs_package_root_dir acs-admin] www install install-2.adp]]
    try {set adp [read $f]} finally {close $f}
    if {![regexp {(<if @continue_url@ not nil>.*?)<if @problems_p;literal@ true>} $adp unused chunk]} {
        error "Missing installation confirmation markup"
    }
    set code [template::adp_compile -string $chunk]
    set continue_url {install-3?package_key=alpha&package_key=beta}
    foreach {count expected} {1 {Install above package} 2 {Install above packages}} {
        set install:rowcount $count
        set html [template::adp_eval code]
        aa_true "$count packages has the correct installation label" {
            [string first ">$expected</button>" $html] >= 0
        }
        aa_equals "malformed combined label is absent" [string first {packagepackages} $html] -1
        aa_equals "confirmation retains both package IDs" [regexp -all {name="package_key"} $html] 2
        aa_equals "confirmation remains protected POST" [regexp -all {name="__csrf_token"} $html] 1
    }
    set f [open [file join [acs_package_root_dir acs-admin] www apm version-callbacks.tcl]]
    try {set source [read $f]} finally {close $f}
    aa_true "callback warning tooltip restored" {
        [string first {title="\#acs-admin.Invoke_this_callback_proc_now_Be_careful\#"} $source] >= 0
    }
    set f [open [file join [acs_package_root_dir acs-admin] www cluster.tcl]]
    try {set source [read $f]} finally {close $f}
    aa_true "cluster disconnection explanation restored" {
        [string first {trigger rejoin and flush in a few seconds when server is alive} $source] >= 0
    }
}
