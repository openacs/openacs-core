ad_page_contract {
    Show package instances
    @author Gustaf Neumann
    @creation-date 3 Sept 2014
    @cvs-id $Id$
} {
    {package_key:token,notnull}
}

set version_id [apm_highest_version $package_key]
set apm_version_info [apm::version_info -version_id $version_id]
dict with apm_version_info {}

set title "Instances of Package $pretty_name $version_name ($package_key)"
set context [list \
                 [list [ad_conn package_url] "Site-Wide Administration"] \
                 [list [ad_conn package_url]apm/ "Package Manager"] \
                 [list [ad_conn package_url]apm/version-view?version_id=$version_id "Package $pretty_name"] \
                 $title]
set return_url [export_vars -base [ad_conn url] { package_key }]

template::multirow create instances package_id instance_name url delete_url sitemap_url permissions_url

db_foreach get_version_info {
    select package_id, instance_name from apm_packages where package_key = :package_key
    order by package_id
} {
    set urls [site_node::get_url_from_object_id -object_id $package_id]
    set permissions_url [export_vars -base /permissions/one {{object_id $package_id}}]
    if {[llength $urls] == 0} {
        set delete_url [export_vars -base /admin/applications/application-delete {package_id return_url}]
        template::multirow append instances $package_id $instance_name {} $delete_url {} {}
    } else {
        foreach url $urls {
            set node_id [dict get [site_node::get -url $url] node_id]
            set delete_url [export_vars -base /admin/applications/application-delete {node_id return_url}]
            set sitemap_url [export_vars -base /admin/site-map {{root_id $node_id} return_url}]
            template::multirow append instances $package_id $instance_name $url \
                $delete_url $sitemap_url $permissions_url
        }
    }
}

template::list::create -name instances -multirow instances \
    -elements {
        package_id {label "Package ID"}
        instance_name {label "Instance Name"}
        url {
            label "Mount Point"
            display_template {
                <if @instances.url@ not nil><a href="@instances.url@">@instances.url@</a></if>
                <else>(unmounted)</else>
            }
        }
        actions {
            label "Actions"
            display_template {
                <a href="@instances.delete_url@"><adp:icon name="trash" title="Delete Instance"></a>
                <if @instances.url@ not nil>
                    <a href="@instances.sitemap_url@"><adp:icon name="sitemap" title="Site Map"></a>
                    <a href="@instances.permissions_url@"><adp:icon name="permissions" title="Permissions"></a>
                </if>
            }
        }
    }

set body [template::list::render -name instances]

ad_return_template apm

#
# Local variables:
#    mode: tcl
#    tcl-indent-level: 4
#    indent-tabs-mode: nil
# End:
