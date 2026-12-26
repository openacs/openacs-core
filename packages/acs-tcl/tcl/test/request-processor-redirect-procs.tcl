ad_library {
    Regression tests for request processor redirects and error page parameters.
}

aa_register_case -cats {api smoke production_safe} -procs {
    rp_resources_filter rp_serve_resource_file rp_handler rp_handle_request ad_conn
    security::set_user_id permission::permission_p rp_report_error
} rp_resource_error_initialization {
    A resource-to-404 redirect must initialize the partial connection before
    serving and caching the error page. Exercise production procedure bodies
    in a child interpreter; simulate the file disappearing before ns_returnfile.
    Check permissions through the real permission API, including error reporting
    when the error-page master fails. Keep connection state isolated.
} {
    set channel [open [file join [acs_package_root_dir acs-tcl] tcl request-processor-procs.tcl]]
    try {set source [read $channel]} finally {close $channel}
    set child [interp create]
    try {
        interp alias $child ns_set {} ns_set
        interp eval $child [list set fixture_package_id $::acs::kernel_id]
        interp eval $child {namespace eval permission {}; namespace eval security {}}
        interp alias $child permission::cache_p {} permission::cache_p
        interp alias $child permission::cache_eval {} permission::cache_eval
        interp alias $child permission::permission_p_not_cached {} permission::permission_p_not_cached
        set channel [open [file join [acs_package_root_dir acs-tcl] tcl acs-permissions-procs.tcl]]
        try {set permission_source [read $channel]} finally {close $channel}
        set start [string first {ad_proc -public permission::permission_p } $permission_source]
        if {$start < 0} {error "Missing production permission::permission_p declaration"}
        set declaration {}
        foreach line [split [string range $permission_source $start end] \n] {
            append declaration $line \n
            if {[info complete $declaration]} break
        }
        if {![info complete $declaration]} {error "Incomplete permission::permission_p declaration"}
        # Only omit the argument parser; exercise the production permission body.
        interp eval $child [list proc permission::check_body {party_id object_id privilege} \
            "set no_cache_p 0\nset no_login_p 1\n[lindex $declaration end]"]
        interp eval $child [list proc security::set_user_id user_id [info body ::security::set_user_id]]
        foreach {prefix name arguments} {
            {ad_proc -public ad_conn} ad_conn args
            {ad_proc -private rp_resources_filter} rp_resources_filter why
            {ad_proc -private rp_serve_resource_file} rp_serve_resource_file path
            {ad_proc -private rp_handler} rp_handler {}
            {ad_proc -private rp_handle_request} rp_handle_request {}
            {ad_proc -private rp_report_error} rp_report_error {}
        } {
            set start [string first "$prefix " $source]
            if {$start < 0} {error "Missing production declaration: $prefix"}
            set declaration {}
            foreach line [split [string range $source $start end] \n] {
                append declaration $line \n
                if {[info complete $declaration]} break
            }
            if {![info complete $declaration]} {error "Incomplete declaration: $prefix"}
            interp eval $child [list proc $name $arguments [lindex $declaration end]]
        }
        interp eval $child {
            namespace eval acs {variable kernel_id 1; variable pageroot /fixture/www}
            namespace eval parameter {
                proc get {args} {
                    expr {[dict get $args -parameter] eq "RestrictErrorsToAdminsP"}
                }
            }
            namespace eval security::csp {proc add_static_resource_header {args} {}}
            namespace eval permission {
                proc permission_p {args} {
                    lappend ::permission_checks [list [ad_conn user_id] [dict get $args -privilege]]
                    check_body {} [dict get $args -object_id] [dict get $args -privilege]
                }
            }
            namespace eval util {proc get_referrer {args} {return {}}}
            proc acs_package_root_dir {key} {return /fixture/packages/$key}
            proc ad_file {args} {return 1}
            proc rp_file_can_be_public_p {path} {return 1}
            proc ns_guesstype {path} {return application/javascript}
            proc rp_debug {args} {}
            proc ns_log {args} {}
            proc ds_add {args} {}
            proc apm_package_url_resolution {key} {return {}}
            proc rp_performance_mode {} {return $::performance}
            proc ns_conn {key} {
                if {$key eq "path_info"} {incr ::invalid_fallbacks}
                if {$key eq "isconnected"} {return $::connected}
                if {$key eq "auth"} {return $::auth}
                return [dict get $::connection $key]
            }
            proc ad_try {args} {
                if {[lindex $args 0] eq "-auto_abort=false"} {set args [lrange $args 1 end]}
                tailcall try {*}$args
            }
            proc ad_log {severity message} {lappend ::errors [list $severity $message]}
            proc ad_url {} {return https://fixture.example}
            proc export_vars {args} {return {}}
            # Avoid allocating a real object ID while exercising error reporting.
            proc db_nextval {args} {return 42}
            proc ns_getform {} {return $::_ns_form}
            proc ad_parse_template {args} {
                set ::error_template_rendered 1
                return rendered-error
            }
            proc ns_return {status mime body} {
                set ::response [list $status $mime $body]
                set ::connected 0
            }
            proc render_error_master {} {
                ad_conn -set package_id $::fixture_package_id
                permission::permission_p -object_id [ad_conn package_id] -privilege write
                if {$::fail_master} {error "Error-page master fixture failure"}
            }
            proc rp_serve_abstract_file {path} {
                set ::served [file normalize $path]
                ad_conn -set file $path
                render_error_master
                set ::connected 0
            }
            proc rp_serve_concrete_file {path} {
                set ::served [file normalize $path]
                render_error_master
                set ::connected 0
            }
            proc ns_returnfile {status mime path} {
                # NaviServer dispatches its configured 404 URL when stat fails.
                set ::partial [array get ::ad_conn]
                dict set ::connection url /shared/404
                dict set ::connection status 404
                rp_handler
            }
        }
        foreach performance {0 1} {
            interp eval $child [list set performance $performance]
            interp eval $child {
                unset -nocomplain ::ad_conn ::tcl_url2file ::tcl_url2path_info
                set connection [dict create url /resources/xowiki/missing.js \
                                    urlv {resources xowiki missing.js} status 200 \
                                    method GET query {unexpected=1} id 42 \
                                    request {GET /resources/xowiki/missing.js HTTP/1.1}]
                set errors {}
                set permission_checks {}
                set fail_master 0
                set invalid_fallbacks 0
                set connected 1
                set auth [ns_set create username prior-http-auth-user]
                set dispatch_code [catch {rp_resources_filter preauth} result]
            }
            aa_equals "$performance: resource filter starts with a partial connection" \
                [interp eval $child {set partial}] {untrusted_user_id 0}
            aa_equals "$performance: resource dispatch has no secondary exception" \
                [interp eval $child {set dispatch_code}] 0
            aa_equals "$performance: resource filter stops processing" \
                [interp eval $child {set result}] filter_return
            aa_equals "$performance: error page is served" \
                [interp eval $child {set served}] /fixture/www/shared/404
            aa_equals "$performance: no exception after closing the response" \
                [interp eval $child {llength $errors}] 0
            aa_equals "$performance: master checks permissions as anonymous user" \
                [interp eval $child {set permission_checks}] {{0 write}}
            aa_equals "$performance: access-log identity is anonymous" \
                [interp eval $child {ns_set get $auth username}] 0
            aa_equals "$performance: path_info never falls back to ns_conn" \
                [interp eval $child {set invalid_fallbacks}] 0
            aa_equals "$performance: connection defaults are initialized" \
                [interp eval $child {
                    list [info exists ::ad_conn(request)] [info exists ::ad_conn(path_info)]
                }] {1 1}
            aa_equals "$performance: error page path info is cached as empty" \
                [interp eval $child {
                    expr {[info exists ::tcl_url2path_info(/shared/404)]
                          && $::tcl_url2path_info(/shared/404) eq ""}
                }] 1
            if {$performance} {
                interp eval $child {set errors {}; rp_handler}
                aa_equals "Cached error page remains usable" \
                    [interp eval $child {llength $errors}] 0
            }
            foreach identity {0 12345} {
                interp eval $child [list set identity $identity]
                interp eval $child {
                    # Preserve an initialized identity on subsequent redirects.
                    if {$::identity != 0} {ad_conn -set user_id $::identity}
                    dict set ::connection url /shared/500
                    set connected 1
                    set fail_master 1
                    set permission_checks {}
                    set errors {}
                    set error_template_rendered 0
                    set response {}
                    set code [catch {rp_handler} message]
                }
                aa_equals "$performance/$identity: reporter handles master failure without another exception" \
                    [interp eval $child {set code}] 0
                aa_equals "$performance/$identity: initialized identity is preserved for both permission checks" \
                    [interp eval $child {set permission_checks}] [list [list $identity write] [list $identity admin]]
                aa_equals "$performance/$identity: original master error is logged once" \
                    [interp eval $child {
                        expr {[llength $errors] == 1
                              && [string match {*Error-page master fixture failure*} [lindex $errors 0 1]]}
                    }] 1
                aa_equals "$performance/$identity: reporter renders its error template" \
                    [interp eval $child {set error_template_rendered}] 1
                aa_equals "$performance/$identity: reporter returns a 500 response" \
                    [interp eval $child {set response}] {500 text/html rendered-error}
            }
            interp eval $child {
                ns_set free $auth
                if {[info exists ::_ns_form] && $::_ns_form ne ""} {
                    ns_set free $::_ns_form
                    unset ::_ns_form
                }
            }
        }
    } finally {
        interp eval $child {
            if {[info exists ::_ns_form] && $::_ns_form ne ""} {ns_set free $::_ns_form}
        }
        interp delete $child
    }
}

aa_register_case -cats {api smoke production_safe} -procs {
    ad_conn rp_handler
} rp_unresolved_file_error {
    An exception before file resolution must reach the error reporter without
    trying the nonexistent ns_conn file subcommand or hiding the original error.
} {
    set channel [open [file join [acs_package_root_dir acs-tcl] tcl request-processor-procs.tcl]]
    try {set source [read $channel]} finally {close $channel}
    set child [interp create]
    try {
        foreach {prefix name arguments} {
            {ad_proc -public ad_conn} ad_conn args
            {ad_proc -private rp_handler} rp_handler {}
        } {
            set start [string first "$prefix " $source]
            if {$start < 0} {error "Missing production declaration: $prefix"}
            set declaration {}
            foreach line [split [string range $source $start end] \n] {
                append declaration $line \n
                if {[info complete $declaration]} break
            }
            if {![info complete $declaration]} {error "Incomplete declaration: $prefix"}
            interp eval $child [list proc $name $arguments [lindex $declaration end]]
        }
        interp eval $child {
            proc ns_conn {key} {
                switch -- $key {
                    url {return /shared/404}
                    status {return 200}
                    method {return GET}
                    query {return {}}
                    request {return {GET /shared/404 HTTP/1.1}}
                    file {incr ::file_calls; error "ns_conn file must not be called"}
                    default {error "Unexpected ns_conn $key"}
                }
            }
            proc ns_log {args} {}
            proc rp_debug {args} {}
            proc ad_try {option body args} {
                if {$option ne "-auto_abort=false"} {
                    error "Unexpected ad_try option: $option"
                }
                # rp_handler handles intentional aborts explicitly.
                tailcall try $body {*}$args
            }
            proc rp_handle_request {} {error "Original resource-handler exception"}
            proc rp_report_error {} {
                set ::reported $::errorInfo
                # The production reporter also reads this diagnostic field.
                set ::reported_file [ad_conn file]
                incr ::reports
            }
            set file_calls 0
            set reports 0
            array set ::ad_conn {recursion_count 0 url /shared/404}
        }
        aa_equals "Missing file has an empty fallback" [interp eval $child {ad_conn file}] ""
        aa_equals "Explicit -get uses the same fallback" [interp eval $child {ad_conn -get file}] ""
        aa_equals "Missing file is cached as empty" [interp eval $child {set ::ad_conn(file)}] ""
        interp eval $child {ad_conn -set file /fixture/resolved.tcl}
        aa_equals "Resolved file is preserved" [interp eval $child {ad_conn file}] /fixture/resolved.tcl
        interp eval $child {ad_conn -unset file; rp_handler}
        aa_equals "Exception reaches the error reporter once" [interp eval $child {set reports}] 1
        aa_true "Original exception is preserved" \
            [interp eval $child {string match {*Original resource-handler exception*} $reported}]
        aa_equals "Error reporter can read the unresolved file" [interp eval $child {set reported_file}] ""
        aa_equals "No ns_conn file fallback is attempted" [interp eval $child {set file_calls}] 0
    } finally {
        interp delete $child
    }
}

aa_register_case -cats {api smoke production_safe} -procs {
    rp_report_error
} rp_report_error_parameters {
    Error templates receive no original form parameters, while diagnostics
    retain the original request and exception. Check access to details in
    both rendered and fallback errors in a child interpreter.
} {
    set channel [open [file join [acs_package_root_dir acs-tcl] tcl request-processor-procs.tcl]]
    try {set source [read $channel]} finally {close $channel}
    set child [interp create]
    set form [ns_set create]
    try {
        interp alias $child ns_set {} ns_set
        interp alias $child ns_quotehtml {} ns_quotehtml
        interp eval $child [list set source $source]
        interp eval $child [list set test_form $form]
        interp eval $child {
            set start [string first {ad_proc -private rp_report_error } $source]
            if {$start < 0} {error "Missing rp_report_error declaration"}
            set declaration {}
            foreach line [split [string range $source $start end] \n] {
                append declaration $line \n
                if {[info complete $declaration]} break
            }
            if {![info complete $declaration]} {error "Incomplete rp_report_error declaration"}
            # Only the ad_proc option parser is omitted; use the production body.
            proc rp_report_error {} [lindex $declaration end]
            namespace eval acs {variable kernel_id 1}
            set restrict_errors 0
            set package_admin 0
            set render_fails 0
            namespace eval parameter {proc get {args} {return $::restrict_errors}}
            namespace eval permission {
                proc permission_p {args} {
                    if {$args ne {-object_id 1 -privilege admin}} {
                        error "Unexpected package permission check"
                    }
                    return $::package_admin
                }
            }
            namespace eval util {proc get_referrer {args} {return https://local.example/}}
            proc ns_conn {key} {
                switch -- $key {
                    isconnected {return $::connected}
                    query {return {@page=log.smtpsent&raw=1}}
                    default {error "Unexpected ns_conn $key"}
                }
            }
            proc ns_getform {} {return $::test_form}
            proc ad_conn {key} {
                return [dict get {url /broken file /fixture/broken.tcl user_id 7 package_id 1} $key]
            }
            proc ad_url {} {return https://local.example}
            proc ad_log {severity message} {lappend ::logs [list $severity $message]}
            proc ns_log {severity message} {lappend ::logs [list $severity $message]}
            proc db_nextval {args} {return 42}
            proc ds_add {args} {}
            proc export_vars {args} {
                if {$args eq "-entire_form"} {
                    set form [ns_getform]
                    set ::diagnostic_form_size [expr {$form eq "" ? 0 : [ns_set size $form]}]
                    return [ns_conn query]
                }
                return [list error_info [uplevel 1 {set error_info}]]
            }
            proc ad_try {args} {uplevel 1 [list try {*}[lrange $args 1 end]]}
            proc ad_parse_template {args} {
                set ::render_form_size [expr {$::test_form eq "" ? 0 : [ns_set size $::test_form]}]
                set ::render_params [dict create {*}[concat {*}[lindex $args 1]]]
                if {$::render_fails} {
                    error "Synthetic error rendering failure"
                }
                return rendered-error
            }
            proc ns_return {args} {set ::response $args}
        }

        foreach connected {1 0} {
            ns_set truncate $form 0
            ns_set put $form @page log.smtpsent
            ns_set put $form raw 1
            interp eval $child [list set connected $connected]
            interp eval $child {
                set logs {}
                unset -nocomplain render_form_size render_params response
                set ::errorInfo {original test exception}
                rp_report_error
            }
            if {$connected} {
                aa_equals "Diagnostics capture parameters before clearing" \
                    [interp eval $child {set diagnostic_form_size}] 2
                aa_equals "Error template receives an empty parsed form" \
                    [interp eval $child {set render_form_size}] 0
                aa_equals "Cached form remains empty after rendering" [ns_set size $form] 0
                aa_equals "Diagnostic URL retains the original query" \
                    [interp eval $child {dict get $render_params error_url}] \
                    {https://local.example/broken?@page=log.smtpsent&raw=1}
                aa_equals "Error template retains the original exception" \
                    [interp eval $child {dict get $render_params stacktrace}] {original test exception}
                aa_equals "Original exception is logged once" \
                    [interp eval $child {set logs}] {{error {original test exception}}}
                aa_equals "Response is still HTTP 500" \
                    [interp eval $child {set response}] {500 text/html rendered-error}
            } else {
                aa_equals "Disconnected request does not change its form" [ns_set size $form] 2
                aa_equals "Disconnected request does not render an error template" \
                    [interp eval $child {info exists render_form_size}] 0
            }
        }
        interp eval $child {
            set connected 1
            set test_form ""
            set ::errorInfo {original test exception}
            rp_report_error
        }
        aa_equals "Missing parsed form still permits rendering" \
            [interp eval $child {set response}] {500 text/html rendered-error}

        foreach {restrict admin expected_details} {1 0 0 1 1 1 0 0 1} {
            interp eval $child [list set restrict_errors $restrict]
            interp eval $child [list set package_admin $admin]
            foreach render_fails {0 1} {
                interp eval $child [list set render_fails $render_fails]
                lassign [interp eval $child {
                    set logs {}
                    set original "Original exception <fixture>"
                    set ::errorInfo $original
                    rp_report_error
                    list $original $render_params $response $logs
                }] original params response logs
                set context "restriction=$restrict admin=$admin fallback=$render_fails"
                aa_equals "$context returns HTTP 500" [lindex $response 0] 500
                aa_equals "$context original exception is logged" [lindex $logs 0] [list error $original]
                aa_equals "$context template details follow the restriction" \
                    [dict get $params stacktrace] [expr {$expected_details ? $original : ""}]
                aa_equals "$context exported details follow the restriction" \
                    [dict get [dict get $params vars_to_export] error_info] \
                    [expr {$expected_details ? $original : ""}]
                if {$render_fails} {
                    set body [lindex $response 2]
                    aa_equals "$context fallback response details follow the restriction" \
                        [string match "*[ns_quotehtml $original]*" $body] $expected_details
                    aa_equals "$context fallback does not show the render exception" \
                        [string match "*Synthetic error rendering failure*" $body] 0
                    aa_equals "$context render failure includes the stack in the log" \
                        [expr {[string match "*Synthetic error rendering failure*" [lindex $logs 1 1]]
                               && [string match "*while executing*" [lindex $logs 1 1]]}] 1
                    if {!$expected_details} {
                        aa_equals "$context fallback does not show the raw exception" \
                            [string match "*$original*" $body] 0
                        aa_equals "$context fallback shows a generic error" \
                            [string match "*Internal Server Error*" $body] 1
                    }
                }
            }
        }
    } finally {
        interp delete $child
        ns_set free $form
    }
}

aa_register_case -cats {api smoke production_safe} -procs {
    rp_filter rp_handler
} rp_internal_redirect_connection_url {
    Check full connection URL comparisons, including suffix collisions, empty
    extra_url, and host mappings. Exercise production handler code in an
    isolated interpreter without changing live connection commands or state.
} {
    set channel [open [file join [acs_package_root_dir acs-tcl] tcl request-processor-procs.tcl]]
    try {set source [read $channel]} finally {close $channel}
    set child [interp create]
    try {
        interp alias $child ns_set {} ns_set
        interp eval $child [list set source $source]
        interp eval $child {
            proc declaration_body {source name} {
                set start [string first "ad_proc -private $name " $source]
                if {$start < 0} {
                    error "Missing production procedure $name"
                }
                set declaration {}
                foreach line [split [string range $source $start end] \n] {
                    append declaration $line \n
                    if {[info complete $declaration]} {
                        return [lindex $declaration end]
                    }
                }
                error "Incomplete production procedure $name"
            }

            # Load the entire production handler and the filter's initialization prefix.
            # The rest of rp_filter needs site/database services unrelated to this check.
            set filterBody [declaration_body $source rp_filter]
            set boundary [string first {    security::set_user_id 0} $filterBody]
            if {$boundary < 0} {
                error "Missing filter initialization boundary"
            }
            proc initialize_request {} [string range $filterBody 0 $boundary-1]
            proc rp_handler {} [declaration_body $source rp_handler]

            proc sec_handler_reset {} {}
            proc ns_conn {key} {return [dict get $::connection $key]}
            proc ad_conn {operation args} {
                switch -- $operation {
                    -reset {
                        unset -nocomplain ::ad_conn
                        array set ::ad_conn {recursion_count 0}
                    }
                    -set {
                        lassign $args key value
                        if {$key eq "package_key"} {incr ::resets}
                        set ::ad_conn($key) $value
                    }
                    default {return $::ad_conn($operation)}
                }
            }
            proc rp_debug {args} {}
            proc ns_getform {} {
                if {[info exists ::_ns_form]} {return $::_ns_form}
                error "Unexpected attempt to parse the original body"
            }
            proc ad_try {option body args} {
                if {$option ne "-auto_abort=false"} {
                    error "Unexpected ad_try option: $option"
                }
                # rp_handler handles intentional aborts explicitly.
                tailcall try $body {*}$args
            }
            proc ns_return {args} {lappend ::responses $args}
            proc rp_handle_request {} {
                incr ::handled
                if {[info exists ::invalid_json]} {
                    throw NS_INVALID_JSON "Internal parser diagnostic"
                }
                if {[dict get $::connection status] >= 400
                    && [dict get $::connection status] < 600
                    && [ns_conn url] ne $::ad_conn(url)} {
                    set ::error_form [ns_set array [ns_getform]]
                }
            }
            namespace eval site_node {
                proc get {args} {error "Unexpected site-node lookup: $args"}
            }

            proc setup_request {url extra {mappedUrl {}}} {
                set ::connection [dict create url $url id 1 status 200 method GET query {}]
                set ::resets 0
                set ::handled 0
                initialize_request
                if {$mappedUrl eq ""} {
                    set mappedUrl $url
                }
                array set ::ad_conn [list url $mappedUrl extra_url $extra \
                                         package_key original-package package_url /original/]
            }
        }

        interp eval $child {
            setup_request /old old
            dict set ::connection url /new
            initialize_request
        }
        aa_equals "A new filter pass replaces the saved connection URL" \
            [interp eval $child {set ::ad_conn(rp_conn_url)}] /new

        foreach {name original extra mapped target} {
            suffix-collision /4 4 /4 /shared/404
            empty-extra / {} / /shared/404
            ordinary-missing /missing missing /missing /shared/404
            host-mapped /4 4 /tenant/4 /shared/404
            arbitrary-error-name /4 4 /4 /errors/not-found
        } {
            interp eval $child [list setup_request $original $extra $mapped]
            interp eval $child {rp_handler}
            aa_equals "$name: original URL does not reset routing" \
                [interp eval $child {set ::resets}] 0
            interp eval $child [list dict set ::connection url $target]
            interp eval $child {
                dict set ::connection status 404
                rp_handler
            }
            aa_equals "$name: redirect updates resource and package routing" \
                [interp eval $child {
                    list $::ad_conn(extra_url) $::ad_conn(package_key) $::ad_conn(package_url)
                }] [list $target acs-subsite /]
            aa_equals "$name: redirect records its complete connection URL" \
                [interp eval $child {set ::ad_conn(rp_conn_url)}] $target
            interp eval $child {rp_handler}
            aa_equals "$name: repeated handling of the same URL does not reset again" \
                [interp eval $child {set ::resets}] 1
            aa_equals "$name: all handler invocations dispatch the request" \
                [interp eval $child {set ::handled}] 3
        }

        interp eval $child {
            setup_request /4 4 /tenant/4
            dict set ::connection status 404
            rp_handler
        }
        aa_equals "Host mapping and error status alone do not reset routing" \
            [interp eval $child {
                list $::resets $::ad_conn(extra_url) $::ad_conn(package_key)
            }] {0 4 original-package}

        interp eval $child {
            setup_request {/a*} {a*}
            dict set ::connection url /abc
            dict set ::connection status 404
            rp_handler
        }
        aa_equals "Connection URLs containing glob characters are compared literally" \
            [interp eval $child {list $::resets $::ad_conn(extra_url)}] {1 /abc}

        foreach status {302 399 400 401 403 404 499 500 503 599 600} {
            set form [ns_set create]
            try {
                ns_set put $form @page log.smtpsent
                ns_set put $form raw 1
                interp eval $child [list set ::_ns_form $form]
                interp eval $child {
                    setup_request /wrong-nsstats wrong-nsstats
                    dict set ::connection query {@page=log.smtpsent&raw=1}
                    rp_handler
                }
                aa_equals "$status: original request retains its form parameters" \
                    [ns_set size $form] 2
                interp eval $child [list dict set ::connection status $status]
                interp eval $child {dict set ::connection url /shared/404; rp_handler}
                aa_equals "$status: only a 4xx or 5xx redirect clears the parsed form" \
                    [ns_set size $form] [expr {$status >= 400 && $status < 600 ? 0 : 2}]
                aa_equals "$status: raw query remains available for diagnostics" \
                    [interp eval $child {ns_conn query}] {@page=log.smtpsent&raw=1}
            } finally {
                interp eval $child {unset -nocomplain ::_ns_form}
                ns_set free $form
            }
        }
        aa_equals "Malformed JSON returns one generic 400" [interp eval $child {
            setup_request /telemetry telemetry
            set ::responses {}
            set ::invalid_json 1
            rp_handler
            unset ::invalid_json
            list $::handled $::responses
        }] {1 {{400 text/plain {Invalid JSON request body.}}}}

        aa_equals "Error redirect can use an empty form without parsing the body" [interp eval $child {
            setup_request /telemetry telemetry
            dict set ::connection url /shared/500
            dict set ::connection status 500
            rp_handler
            list $::handled $::error_form
        }] {1 {}}
    } finally {
        interp delete $child
    }
}
