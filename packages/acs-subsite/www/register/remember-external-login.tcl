ad_page_contract {
    Start an external login with the browser's requested session policy.
} {
    registry:notnull
    {return_url:localurl ""}
    {remember_p:boolean,notnull 0}
}

template::require_post
set csrf_token [security::csrf::new]
if {$csrf_token eq "" || [ns_queryget __csrf_token] ne $csrf_token
    || $registry ni [ad_get_external_registries]
    || "session_policy_remember_supported_p" ni [$registry info lookup methods]} {
    ad_return_forbidden
    ad_script_abort
}

set subsite_id [dict get [security::get_register_subsite] subsite_id]
if {$remember_p && [security::session_policy::remember_allowed_p $subsite_id]} {
    set login_url [$registry remembered_login_url -return_url $return_url -subsite_id $subsite_id]
} else {
    set login_url [$registry login_url -return_url $return_url]
}
ad_returnredirect -allow_complete_url $login_url
ad_script_abort
