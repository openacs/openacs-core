ad_include_contract {
    ADP include for listing logins of external registries

    @param return_url - optional
} {
    {return_url:localurl,trim ""}
}

set subsite_id [dict get [security::get_register_subsite] subsite_id]
set can_remember_p [security::session_policy::remember_allowed_p $subsite_id]
set show_remember_form_p 0
set remember_url [subsite::get_element -subsite_id $subsite_id -element url]register/remember-external-login
template::multirow create registries name login_url registry remember_p

foreach auth_obj [ad_get_external_registries] {
    set remember_p [expr {$can_remember_p
                          && "session_policy_remember_supported_p" in [$auth_obj info lookup methods]
                          && [$auth_obj session_policy_remember_supported_p]}]
    if {$remember_p} {
        set show_remember_form_p 1
        set login_url ""
    } else {
        set login_url [$auth_obj login_url -return_url $return_url]
    }
    template::multirow append registries [$auth_obj name] $login_url $auth_obj $remember_p
}
if {$show_remember_form_p} {
    security::csrf::new
}

# Local variables:
#    mode: tcl
#    tcl-indent-level: 4
#    indent-tabs-mode: nil
# End:
