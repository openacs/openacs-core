ad_page_contract {
    Index page for the package manager.

    @param orderyby The parameter to order everything in the page by.
    @param owned_by Display packages owned by whom.
    @author Jon Salz (jsalz@arsdigita.com)
    @cvs-id $Id$
} {
    { orderby:token,notnull "package_key" }
    { owned_by:word,notnull "everyone" }
    { supertype:notnull "all" }
    { reload_links_p:boolean,notnull 0 }
}

set page_title "Package Manager"
set context [list [list [ad_conn package_url] "Site-Wide Administration"] $page_title]

set user_id [ad_conn user_id]

# Determine the user's email address to filter packages belonging to 'me'
set my_email [party::get -party_id $user_id -element email]

set dimensional_list {
    {
        supertype "Package Type:" all {
	    { apm_application "Applications" { where {t.package_type = 'apm_application'} } }
	    { apm_service "Services" { where {t.package_type = 'apm_service'}} }
	    { all "All" {} }
	}
    }
    {
	owned_by "Owned by:" everyone {
	    { me "Me" {where {exists (select 1 from apm_package_owners o
                                      where o.version_id = v.version_id
                                      and owner_uri='mailto:' || :my_email)}} }
	    { everyone "Everyone" {where "1 = 1"} }
	}
    }
    {
	status "Status:" latest {
	    {latest "Latest" {where "[db_map latest]" } }
	    {all "All" {where "1 = 1"} }
	}
    }
}
# "latest" means that a version is installed or enabled, or there is no more latest version
# which is installed or enabled. Basically, any relevant package on the system.
set filter_where_clause [ad_dimensional_sql $dimensional_list where and]
set dimensional_list [ad_dimensional $dimensional_list]

set missing_text "No packages match criteria."
set use_watches_p [expr {![parameter::get -package_id [ad_acs_kernel_id] -parameter PerformanceModeP -default 1]}]

template::list::create -name package_list \
    -multirow packages \
    -no_data $missing_text \
    -key package_key \
    -elements {
        package_key {
            label "Key"
            link_url_col package_url
            orderby "package_key"
        }
        pretty_name {
            label "Name"
            link_url_col package_url
            orderby "pretty_name"
        }
        version_name {
            label "Ver."
            orderby "version_name"
        }
        release_date {
            label "Released"
            orderby "release_date"
        }
        status {
            label "Status"
        }
        maintained {
            label "Maintained"
        }
        action {
            label ""
            html {style {white-space:nowrap;}}
            display_template {@packages.action_html;noquote@}
        }
    } -filters {owned_by {} supertype {} status {}}

set performance_p [parameter::get -package_id [ad_acs_kernel_id] -parameter PerformanceModeP -default 1]

db_multirow -extend {package_url maintained status action_html} packages apm_table {} {
    set package_url [export_vars -base version-view {version_id}]
    set maintained [expr {$distribution_uri eq "" ? "Locally" : "Externally"}]

    if { $installed_p == "t" } {
        if { $enabled_p == "t" } {
            set status "Enabled"
        } else {
            set status "Disabled"
        }
    } elseif { $superseded_p } {
        set status "Superseded"
    } else {
        set status "Uninstalled"
    }

    set file_link_list [list]
    lappend file_link_list [subst {
        <a href="version-files?version_id=$version_id"><adp:icon name='list' title='view files'></a>
    }]
    if { $installed_p == "t" && $enabled_p == "t" } {
        if {!$performance_p} {
            lappend file_link_list [subst {
                [acs_admin::post_form -url [export_vars -base package-watch {package_key}] -label {Watch all files} -icon watch -icon_only]
            }]
        }
        if { !$reload_links_p || [apm_version_load_status $version_id] eq "needs_reload"} {
            lappend file_link_list [subst {
                [acs_admin::post_form -url [export_vars -base version-reload {version_id}] -label {Reload changed files} -icon reload -icon_only]
            }]
        }
    }
    set action_html [join $file_link_list " "]
}

# The reload links make the page slow, so make them optional
set page_url [export_vars -base [ad_conn url] {orderby owned_by supertype}]
set href     [export_vars -base [ad_conn url] {orderby owned_by supertype reload_links_p}]
if { $reload_links_p } {
    set reload_filter "<a href='[ns_quotehtml $href]'>Do not check for changed files</a>"
} else {
    set reload_filter "<a href='[ns_quotehtml $href]'>Check for changed files</a>"
}

# Build the list of files we're watching.
set watches_html ""
if { $use_watches_p } {
    set watch_files [nsv_array names apm_reload_watch]
    if { [llength $watch_files] > 0 } {
        append watches_html "<h3>Watches</h3><ul>
<li>[acs_admin::post_form -url file-watch-cancel -label {Stop watching all files}]</li><br>"
        foreach file [lsort $watch_files] {
            if {$file ne "."  } {
                append watches_html "<li>$file ([acs_admin::post_form -url [export_vars -base file-watch-cancel {{watch_file $file}}] -label {stop watching this file}])\n"
            }
        }
        append watches_html "</ul>\n"
    }
} else {
    set kernel_id [ad_acs_kernel_id]
    append watches_html "<h3>Watches</h3>
Watching of files is not enabled in performance mode (see the PerformanceModeP parameter on the <a href=\"/shared/parameters?package_id=$kernel_id&return_url=$page_url\">ACS Kernel parameter page</a>)"
}


# Local variables:
#    mode: tcl
#    tcl-indent-level: 4
#    indent-tabs-mode: nil
# End:
