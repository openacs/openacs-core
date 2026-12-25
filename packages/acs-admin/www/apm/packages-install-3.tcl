ad_page_contract {

    Offer user a chance to confirm or deny package creation scripts.

    @author Bryan Quinn (bquinn@arsdigita.com)
    @creation-date Mon Oct  9 00:15:52 2000
    @cvs-id $Id$
} {

}
set title "Package Installation"
set context [list [list "/acs-admin/apm/" "Package Manager"] $title]
set body {
    <h2>Select Data Model Scripts to Run</h2>
    <p>
    Check all the files you want to be loaded into the database.<p>
    <form action="packages-install-4" method="post">
}

set sql_file_list [list]
set file_count 0
set list_count 0
foreach pkg_info [ad_get_client_property apm pkg_install_list] {

    set package_key [pkg_info_key $pkg_info]
    set package_path [pkg_info_path $pkg_info]

    array set version [apm_read_package_info_file [pkg_info_spec $pkg_info]]
    set final_version_name $version(name)

    # Determine if we are upgrading or installing.
    if { [apm_package_upgrade_p $package_key $final_version_name] == 1} {
        ns_log Debug "Upgrading package [string totitle $version(package-name)] to $final_version_name."
        set upgrade_p 1
        set initial_version_name [db_string apm_package_upgrade_from {} -default ""]
    } else {
        set upgrade_p 0
        set initial_version_name ""
    }

    # Find out which script is appropriate to be run.
    set data_model_in_package 0
    set data_model_files [apm_data_model_scripts_find \
                              -upgrade_from_version_name $initial_version_name \
                              -upgrade_to_version_name $final_version_name \
                              -package_path $package_path \
                              $package_key]

    lappend sql_file_list {*}$data_model_files

    if {$data_model_files ne ""} {
        # Keep the global file indices used by packages-install-4, while
        # giving each package its own themed list within the existing form.
        set list_name sql_files_[incr list_count]
        template::multirow create $list_name sql_file path file_type
        foreach file $data_model_files {
            lassign $file path file_type
            template::multirow append $list_name $file_count $path \
                [apm_pretty_name_for_file_type $file_type]
            incr file_count
        }
        template::list::create -name $list_name -multirow $list_name \
            -elements [subst {
                load {
                    label "Load"
                    display_template {
                        <input type="checkbox" checked="checked" name="sql_file"
                               id="$list_name.@$list_name.sql_file@" value="@$list_name.sql_file@">
                        <label for="$list_name.@$list_name.sql_file@">Load @$list_name.path@</label>
                    }
                }
                path {label "File Name"}
                file_type {label "File Type"}
            }]
        set file_list_html [template::list::render -name $list_name]

        if { $version(auto-mount) eq ""
             && $version(package.type) eq "apm_application"
         } {
            set mount_html [subst {
                <div>
                <input type="checkbox" name="mount_packages" value="$version(package.key)" checked>
                Mount package under the main site at path
                <input type="text" name="mount_path.$version(package.key)" value="$version(package.key)">
                </div>
            }]
        } else {
            set mount_html ""
        }
        append body [subst {
            <p>Select what data files to load for $version(package-name) $final_version_name
            <blockquote>
            $file_list_html
            $mount_html
            </blockquote> <p>
        }]
    }
}

ad_set_client_property -clob t apm sql_file_paths $sql_file_list

if {$sql_file_list eq ""} {
    if {[ns_conn method] eq "POST"} {
        # The installer validates the POST and its CSRF token before installing.
        rp_internal_redirect packages-install-4
        ad_script_abort
    }

    set body {
        <p>No data model scripts are required.</p>
        <form action="packages-install-4" method="post">
    }
}

append body {
    <button type="submit" class="btn btn-default btn-outline-secondary">Install Packages</button>
    </form>
}

set body [string map [list </form> "[acs_admin::security::csrf_field]</form>"] $body]
ad_return_template apm
#
# Local variables:
#    mode: tcl
#    tcl-indent-level: 4
#    indent-tabs-mode: nil
# End:

