ad_library {
    HTTP method and CSRF protection for administration actions.
}

namespace eval acs_admin::security {}

ad_proc -public acs_admin::security::validate_csrf {} {
    Validate the session's CSRF token, including for site-wide administrators.

    The general CSRF failure handler exempts site-wide administrators. These
    administration actions must reject invalid tokens for every user.
} {
    set token [security::csrf::new]
    if {$token eq "" || [ns_queryget __csrf_token] ne $token} {
        ad_return_forbidden
        ad_script_abort
    }
}

ad_proc -public acs_admin::security::require_post {} {
    Require POST and a valid CSRF token before executing an administration action.
    Existing authorization and parameter validation remain the caller's responsibility.
} {
    template::require_post
    acs_admin::security::validate_csrf
}

ad_proc -public acs_admin::security::protect_form {form_id} {
    Protect a submitted form before form processing, while allowing its initial
    display by GET. Initialize the token for rendering the form as well.
} {
    if {[ns_queryget form:id] eq $form_id} {
        acs_admin::security::require_post
    }
    security::csrf::new
}

ad_proc -public acs_admin::security::csrf_field {} {
    Return a hidden session CSRF token for a manually constructed POST form.
} {
    return "<input type=\"hidden\" name=\"__csrf_token\" value=\"[ns_quotehtml [security::csrf::new]]\">"
}

ad_proc -public acs_admin::post_form {
    -url:required
    -label:required
    {-id ""}
} {
    Render a POST action with a CSRF token. Move URL query parameters to hidden
    fields, preserving repeated names, signed values, and return URLs. The label
    is plain text. An optional button ID supports existing confirmation handlers.
} {
    set parts [split $url ?]
    set action [lindex $parts 0]
    set fields ""
    if {[llength $parts] > 1} {
        set query [ns_parsequery [join [lrange $parts 1 end] ?]]
        for {set i 0} {$i < [ns_set size $query]} {incr i} {
            set name [ns_set key $query $i]
            if {$name ne "__csrf_token"} {
                append fields "<input type=\"hidden\" name=\"[ns_quotehtml $name]\" value=\"[ns_quotehtml [ns_set value $query $i]]\">"
            }
        }
        ns_set free $query
    }
    set button_id [expr {$id eq "" ? "" : " id=\"[ns_quotehtml $id]\""}]
    return "<form method=\"post\" action=\"[ns_quotehtml $action]\" style=\"display:inline; margin:0\">$fields[acs_admin::security::csrf_field]<button type=\"submit\"$button_id>[ns_quotehtml $label]</button></form>"
}

ad_proc -public acs_admin::security::confirm_get {label} {
    Display a confirmation for legacy GET action URLs. No action is executed.
    Other methods must pass the normal POST and CSRF checks.
} {
    if {[ns_conn method] in {GET HEAD}} {
        set fields [export_vars -form -entire_form -exclude {__csrf_token}]
        set body "<form method=\"post\" action=\"[ns_quotehtml [ad_conn url]]\">$fields[acs_admin::security::csrf_field]<button type=\"submit\">[ns_quotehtml $label]</button></form>"
        ad_return_warning "Confirm action" $body
        ad_script_abort
    }
    acs_admin::security::require_post
}

ad_proc -public acs_admin::member_state_actions {
    member_state email_verified_p user_id {return_url ""}
} {
    Return protected POST actions for the user's membership state machine.
} {
    set actions {}
    foreach action [ad_registration_finite_state_machine_admin_links -nohtml -- \
                        $member_state $email_verified_p $user_id $return_url] {
        lassign $action url label
        lappend actions [acs_admin::post_form -url $url -label $label]
    }
    return $actions
}
