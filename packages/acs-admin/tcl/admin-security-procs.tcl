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
    {-icon ""}
    -icon_only:boolean
    {-presentation link}
    {-title ""}
    {-label_parts {}}
    {-icon_position before}
} {
    Render a POST action with a CSRF token. Move URL query parameters to hidden
    fields, preserving repeated names, signed values, and return URLs. The label
    is plain text. An optional button ID supports existing confirmation handlers.
    An icon uses the current theme's standard template::icon rendering. Set
    icon_only to hide the visible label while keeping its accessible name.
    Presentation is link (the default) or button for a prominent action. Title
    supplies a separate tooltip. Label_parts is a list of {text value},
    {strong value}, {tt value} or {code value} pairs; values are always escaped.
    Icon_position is before or after the label.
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
    if {$presentation ni {link button} || $icon_position ni {before after}} {
        error "Invalid administration action presentation"
    }
    set tooltip [expr {$title eq "" ? $label : $title}]
    set button_id [expr {$id eq "" ? "" : " id=\"[ns_quotehtml $id]\""}]
    set content [ns_quotehtml $label]
    if {[llength $label_parts] > 0} {
        set content ""
        foreach part $label_parts {
            if {[llength $part] != 2 || [lindex $part 0] ni {text strong tt code}} {
                error "Invalid administration action label part"
            }
            lassign $part tag value
            set value [ns_quotehtml $value]
            append content [expr {$tag eq "text" ? $value : "<$tag>$value</$tag>"}]
        }
    }
    set class "button"
    set style "white-space:normal; overflow-wrap:anywhere; max-width:100%"
    if {$presentation eq "link"} {
        set class [expr {$icon eq "" ? "acs-admin-link-action btn btn-link" : "acs-admin-icon-action btn btn-link"}]
        append style "; border:0; padding:0; font:inherit; cursor:pointer; vertical-align:top; text-align:inherit"
    }
    if {$icon ne ""} {
        set rendering [template::icon -name $icon -title $tooltip -alt [ns_quotehtml $label]]
        set command [dict get $rendering cmd]
        if {$command ne ""} {{*}$command}
        set icon_html [dict get $rendering HTML]
        if {$icon_only_p} {
            set content $icon_html
        } elseif {$icon_position eq "after"} {
            append content " $icon_html"
        } else {
            set content "$icon_html $content"
        }
    }
    set button_attributes " class=\"$class\" style=\"$style\" title=\"[ns_quotehtml $tooltip]\" aria-label=\"[ns_quotehtml $label]\""
    return "<form method=\"post\" action=\"[ns_quotehtml $action]\" style=\"display:inline; margin:0\">$fields[acs_admin::security::csrf_field]<button type=\"submit\"$button_id$button_attributes>$content</button></form>"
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
    member_state email_verified_p user_id {return_url ""} {presentation link}
} {
    Return protected POST actions for the user's membership state machine.

    @param presentation Use button for prominent actions, or link (the default).
} {
    set actions {}
    foreach action [ad_registration_finite_state_machine_admin_links -nohtml -- \
                        $member_state $email_verified_p $user_id $return_url] {
        lassign $action url label
        lappend actions [acs_admin::post_form -url $url -label $label -presentation $presentation]
    }
    return $actions
}
