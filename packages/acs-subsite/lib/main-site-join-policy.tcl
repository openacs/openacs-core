ad_include_contract {
    Explain the main-site membership group's join policy without changing
    registration or membership behavior.
} {
    group_id:integer,notnull
}

set main_site_id [subsite::main_site_id]
set main_group_id [application_group::group_id_from_package_id -package_id $main_site_id]
set main_site_group_p [expr {$group_id == $main_group_id}]
set closed_registration_warning_p 0
set self_registration_settings_url ""
set registration_approval_settings_url ""

if {$main_site_group_p} {
    set join_policy [group::join_policy -group_id $group_id]
    set allow_self_register [parameter::get_from_package_key \
                                 -package_key acs-authentication \
                                 -parameter AllowSelfRegister \
                                 -default 1]
    # Match auth::self_registration: only an explicit false disables it.
    set closed_registration_warning_p \
        [expr {$join_policy eq "closed" && ![string is false $allow_self_register]}]

    set parameters_url "[subsite::get_url -node_id [site_node::get_node_id_from_object_id \
                                                      -object_id $main_site_id]]shared/parameters"
    set return_url [ad_return_url]
    set authentication_id [apm_package_id_from_key acs-authentication]
    if {[permission::permission_p -object_id $authentication_id -privilege admin]} {
        set self_registration_settings_url [export_vars -base $parameters_url {
            {package_id $authentication_id} {scroll_to AllowSelfRegister} return_url
        }]
    }
    if {[permission::permission_p -object_id $main_site_id -privilege admin]} {
        set registration_approval_settings_url [export_vars -base $parameters_url {
            {package_id $main_site_id} {section user-login}
            {scroll_to RegistrationRequiresApprovalP} return_url
        }]
    }
}
