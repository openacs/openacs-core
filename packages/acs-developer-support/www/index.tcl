ad_page_contract {
    Index page for developer support.

    @author  jsalz@mit.edu
    @creation-date        22 June 2000
    @cvs-id $Id$
} {
    {request_limit:integer 25}
}

ds_require_permission [ad_conn package_id] "admin"

template::head::add_css -href /resources/acs-admin/package-actions.css
template::head::add_css -href /resources/acs-developer-support/acs-developer-support.css

set page_title "Developer Support"
set context {}
set core_docs_url [site_node::get_package_url -package_key acs-core-docs]
set nsshell_p [expr {[ns_config ns/server/[ns_info server]/module/nsshell url {}] ne ""}]
set package_id [ad_conn package_id]
set parameters_url [export_vars -base /shared/parameters {package_id {return_url {[ad_return_url]}}}]

template::multirow create diagnostics label enabled_p toggle_url
foreach {field label enabled_p} [list \
    ds "Developer Support toolbar" [ds_enabled_p] \
    db "Database statistics" [ds_database_enabled_p] \
    prof "Template profiling" [ds_profiling_enabled_p] \
    adp "ADP reveal" [ds_adp_reveal_enabled_p] \
    user "User switching" [ds_user_switching_enabled_p] \
] {
    set next_enabled_p [expr {!$enabled_p}]
    set toggle_url [export_vars -base set {field {enabled_p $next_enabled_p}}]
    template::multirow append diagnostics $label $enabled_p $toggle_url
}

set peeraddr [ad_conn peeraddr]
set enabled_ips [nsv_get ds_properties enabled_ips]
set includes_this_ip_p 0
foreach ip $enabled_ips {
    if {[string match $ip $peeraddr]} {
        set includes_this_ip_p 1
        break
    }
}
set sweep_interval [parameter::get -parameter DataSweepInterval -default 900]
set data_lifetime [parameter::get -parameter DataLifetime -default 900]

template::multirow create recent_requests start duration peeraddr description details_url error_url
set counter 0
set show_more 0
foreach request [lsort -decreasing -dictionary [nsv_array names ds_request]] {
    if {![regexp {^([0-9]+)\.conn$} $request {} id]} {
        continue
    }
    if {$request_limit > 0 && $counter > $request_limit} {
        incr show_more
        continue
    }

    unset -nocomplain conn
    array set conn [nsv_get ds_request $request]
    if {[catch {ns_fmttime [lindex [nsv_get ds_request "$id.start"] 0] "%T"} start]} {
        set start "?"
    }
    set duration ""
    if {[info exists conn(startclicks)] && [info exists conn(endclicks)]} {
        set duration "[expr {($conn(endclicks) - $conn(startclicks)) / 1000.0}] ms"
    }
    set request_ip [expr {[info exists conn(peeraddr)] ? $conn(peeraddr) : ""}]
    set method [expr {[info exists conn(method)] ? $conn(method) : "?"}]
    set url [expr {[info exists conn(url)] ? $conn(url) : ""}]
    if {[string length $url] > 50} {
        set url "[string range $url 0 46]..."
    }
    set query ""
    if {[info exists conn(query)] && $conn(query) ne ""} {
        set query $conn(query)
        if {[string length $query] > 50} {
            set query "[string range $query 0 46]..."
        }
        set query "?$query"
    }
    set details_url [export_vars -base request-info {{request $id}}]
    set error_url ""
    if {[ns_cache get ds_page_bits $id:error dummy]} {
        set error_url [export_vars -base send {{output $id:error}}]
    }
    template::multirow append recent_requests $start $duration $request_ip "$method $url$query" $details_url $error_url
    incr counter
}

# Local variables:
#    mode: tcl
#    tcl-indent-level: 4
#    indent-tabs-mode: nil
# End:
