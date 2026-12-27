ad_include_contract {
    Include for listing site-wide services
} {
    {nr_subsites:integer 0}
}

template::head::add_css -href /resources/acs-admin/package-actions.css

set acs_admin_url      [apm_package_url_from_key "acs-admin"]
set acs_lang_admin_url [apm_package_url_from_key "acs-lang"]admin/
set acs_core_docs_url  [apm_package_url_from_key "acs-core-docs"]

# Use the current subsite, including host-node mappings, as in its admin menu.
set current_subsite_url [subsite::get_url]
set current_subsite_admin_url ${current_subsite_url}admin/
set current_subsite_permissions_url ${current_subsite_admin_url}permissions

set cluster_enabled_p  [parameter::get -parameter ClusterEnabledP -package_id $::acs::kernel_id]

set nsstats_url ""
if {[file exists [acs_package_root_dir acs-subsite]/www/admin/nsstats.tcl]} {
    set nsstats_url /admin/nsstats
}
set acs_api_browser_url       [site_node::get_package_url -package_key "acs-api-browser"]
set request_monitor_url       [site_node::get_package_url -package_key "xotcl-request-monitor"]
set acs_developer_support_url [site_node::get_package_url -package_key "acs-developer-support"]
set acs_automated_testing_url  [site_node::get_package_url -package_key "acs-automated-testing"]
set acs_service_contract_url   [site_node::get_package_url -package_key "acs-service-contract"]


# Local variables:
#    mode: tcl
#    tcl-indent-level: 4
#    indent-tabs-mode: nil
# End:
