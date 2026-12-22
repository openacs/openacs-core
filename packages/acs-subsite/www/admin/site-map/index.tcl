ad_page_contract {

    @author rhs@mit.edu
    @author bquinn@arsidigta.com
    @creation-date 2000-09-09
    @cvs-id $Id$

} {
    {expand:integer,multiple ""}
    {new_parent:integer ""}
    {new_type ""}
    {root_id:naturalnum ""}
    {new_application:integer ""}
    {rename_application:integer {}}
}

set __csrf_token [security::csrf::new]
template::head::add_css -href /resources/acs-subsite/site-map-tree.css

if {$root_id eq ""} {
    set root_id [ad_conn node_id]
}

# We do a check for the admin privilege because a user could have
# admin privilege on a site_node that has other site_nodes beneath it
# that the user does not have admin privilege on.  If we don't do this
# check, the user could end up making changes on site_nodes that he
# does not have the admin privilege for.

array set node [site_node::get -node_id $root_id]
set parent_id $node(parent_id)
set object_id $node(object_id)

if {$object_id ne ""} {
    permission::require_permission -object_id $object_id -privilege admin
}

# if {$new_parent ne ""} {
#     set onload "document.new_parent.name.focus();document.new_parent.name.select();"
# } elseif {$new_application ne ""} {
#     set onload "document.new_application.instance_name.focus();document.new_application.instance_name.select();"
# } elseif {$rename_application ne ""} {
#     set onload "document.rename_application.instance_name.focus();document.rename_application.instance_name.select();"
# } else {
#     set onload ""
# }
#
# if {$onload ne ""} {
#     template::add_body_handler -event onload -script $onload
# }
#
#template::add_body_script -script {
#    function check_checkbox () {
#        window.document.nodes.node_id.checked = 'true';
#    }
#}


set parent_link [export_vars -base . {expand:multiple {root_id $parent_id}}]

set doc(title) [_ acs-subsite.Site_Map]
set context [list $doc(title)]

set user_id [ad_conn user_id]

set subsite_number [db_string count_subsites {
    select count(*) from apm_packages where package_key = 'acs-subsite'
}]

# The selected root always shows its immediate children. Other branches
# are traversed only when explicitly expanded.
set expand [lsort -integer -unique [linsert $expand 0 $root_id]]

template::list::create \
    -name nodes \
    -multirow nodes \
    -key node_id \
    -elements {
        name {
            label "URL"
            html "align left"
            display_template {
                <if @nodes.node_id@ ne -99999>
                  <div class="site-map-node" id="@nodes.node_id@">
                    @nodes.tree_indent;noquote@
                    <if @nodes.expand_mode@ eq 1>
                      <a class="site-map-disclosure" href=".?@nodes.expand_url@#@nodes.node_id@" aria-expanded="false" aria-label="Expand @nodes.name@" title="Expand @nodes.name@"><span aria-hidden="true">&#9656;</span></a>
                    </if>
                    <elseif @nodes.expand_mode@ eq 2>
                      <a class="site-map-disclosure" href=".?@nodes.expand_url@#@nodes.node_id@" aria-expanded="true" aria-label="Collapse @nodes.name@" title="Collapse @nodes.name@"><span aria-hidden="true">&#9662;</span></a>
                    </elseif>
                    <else>
                      <span class="site-map-disclosure site-map-disclosure-placeholder" aria-hidden="true"></span>
                    </else>
                    <span class="site-map-node-name">
                    <if @nodes.instance_url@ ne none>
                      <a href="@nodes.name_url@">@nodes.name@</a>
                    </if>
                    <else>@nodes.name@</else>
                    </span>
                  </div>
                <if @nodes.action_type@ eq "new_folder">
                <form name="new_parent" method="post" action="new">
                <input type="hidden" name="__csrf_token" value="@::__csrf_token@">
                <div>
                @nodes.action_form_part;noquote@
                <input name="name" type="text" size="8" value="Untitled">
                <input type="submit" value="New"></div>
                </form>
                </if>
                </if>
                <else>
                  @nodes.name;noquote@
                </else>
            }
        } instance {
            label "Instance"
            html "align left"
            display_template {
                <if @nodes.action_type@ eq "new_app">
                <form name="new_application" method="post" action="package-new">
                <input type="hidden" name="__csrf_token" value="@::__csrf_token@">
                <div><input name="instance_name" type="text" size="8" value="">
                @nodes.action_form_part;noquote@
                <input type="submit" value="New"></div>
                </form>
                </if>
                <if @nodes.action_type@ eq "rename_app">
                <form name="rename_application" method="post" action="rename">
                <input type="hidden" name="__csrf_token" value="@::__csrf_token@">
                <div><input name="instance_name" type="text" value="@nodes.instance@">
                @nodes.action_form_part;noquote@
                <input type="submit" value="Rename"></div>
                </form>
                </if>
                <else>
                <a href="@nodes.instance_url@">@nodes.instance;noquote@</a>
                </else>
            }
        } type {
            label "Package Type"
            html "align left"
            display_template {
                @nodes.type;noquote@
            }
        } actions {
            label "Actions"
            html "align left"
            display_template {
                <if @nodes.add_folder_url@ ne "">
                  <a href="@nodes.add_folder_url@#add"><adp:icon name='folder-add' title='[_ acs-subsite.add_folder]'></a>
                </if>
                <else><adp:icon name='folder-add' invisible='true'></else>
                <if @nodes.unmount_url@ ne "">
                  <include src="/packages/acs-subsite/lib/admin-post-action" url="@nodes.unmount_url;literal@" label="#acs-subsite.unmount#" icon="unmount" icon_only_p="1">
                </if>
                <else><adp:icon name='unmount' invisible='true'></else>
                <if @nodes.rename_url@ ne "">
                  <a href="@nodes.rename_url@#rename"><adp:icon name='edit' title='[_ acs-subsite.rename]'></a>
                </if>
                <else><adp:icon name='edit' invisible='true'></else>
                <if @nodes.delete_url@ ne "">
                <include src="/packages/acs-subsite/lib/admin-post-action" url="@nodes.delete_url;literal@" label="#acs-subsite.delete#" icon="trash" icon_only_p="1" button_id="@nodes.delete_id;literal@">
                </if>
                <else><adp:icon name='trash' invisible='true'></else>
                <if @nodes.parameters_url@ ne "">
                  <a href="@nodes.parameters_url@"><adp:icon name='cog' title='[_ acs-subsite.parameters]'></a>
                </if>
                <else><adp:icon name='trash' invisible='true'></else>
                <if @nodes.permissions_url@ ne "">
                  <a href="@nodes.permissions_url@"><adp:icon name='permissions' title='[_ acs-subsite.permissions]'></a>
                </if>
                <else><adp:icon name='permissions' invisible='true'></else>
                <if @nodes.new_app_url@ ne "">
                  <a href="@nodes.new_app_url@#new"><adp:icon name='add-new-item' title='[_ acs-subsite.new_application]'></a>
                </if>
                <else><adp:icon name='add-new-item' invisible='true'></else>
                <if @nodes.mount_url@ ne "">
                  <a href="@nodes.mount_url@"><adp:icon name='mount' title='[_ acs-subsite.mount]'></a>
                </if>
                <else><adp:icon name='search' invisible='true'></else>
                <if @nodes.extra_form_part@ ne "">
                  @nodes.extra_form_part;noquote@
                </if>
            }
        }
    }

multirow create nodes \
    node_id expand_mode expand_url tree_indent name name_url instance instance_url type \
    action_type action_form_part add_folder_url new_app_url unmount_url mount_url \
    rename_url delete_url parameters_url permissions_url extra_form_part delete_id

db_foreach nodes_select {} {
    set add_folder_url ""
    set new_app_url ""
    set unmount_url ""
    set mount_url ""
    set rename_url ""
    set delete_url ""
    set parameters_url ""
    set permissions_url ""

    if {$name eq ""} {
        set name "/"
    }

    if {$directory_p == "t"} {
        set add_folder_url [export_vars -base . {expand:multiple root_id node_id {new_parent $node_id} {new_type folder}}]
        if {$object_id eq ""} {
            set mount_url [export_vars -base mount {expand:multiple root_id node_id}]
            set new_app_url [export_vars -base . {expand:multiple root_id {new_application $node_id}}]
        } else {
            # This makes sure you can't unmount the thing that is serving the page you're looking at.
            if {[ad_conn node_id] != $node_id} {
                set unmount_url [export_vars -base unmount {expand:multiple root_id node_id}]
            }

            # Add a link to control permissioning
            if {$object_admin_p} {
                set permissions_url [export_vars -base "../../permissions/one" {object_id}]
                set rename_url [export_vars -base . {expand:multiple root_id {rename_application $node_id}}]
                set delete_url [export_vars -base instance-delete {{package_id $object_id} root_id}]
            }
            # Is the object a package?
            if {$package_id ne ""} {
                if {$object_admin_p && ($parameter_count > 0)} {
                    set parameters_url [export_vars -base "/shared/parameters" { package_id {return_url {[ad_return_url]} } }]
                }
            }
        }
    }

    if {[ad_conn node_id] != $node_id && $n_children == 0 && $object_id eq ""} {
        set delete_url [export_vars -base delete {expand:multiple root_id node_id}]
    }

    set indent [string repeat {<span class="site-map-guide" aria-hidden="true"></span>} $mylevel]

    #
    # Values for expand_mode:
    #  0: no children
    #  1: has children, node is not open
    #  2: has children, node is open
    #
    set expand_mode 0
    if {$in_branch_p && $node_id != $root_id && $n_children > 0} {
        set expand_mode 1
        set urlvars [list]
        foreach n $expand {
            if {$n == $node_id} {
                set expand_mode 2
            } else {
                lappend urlvars "expand=$n"
            }
        }

        if { $expand_mode == 1} {
            lappend urlvars "expand=$node_id"
        }

        lappend urlvars "root_id=$root_id"

        set expand_url [join $urlvars "&"]
    } else {
        set expand_url ""
    }

    #set name_url [export_vars -base . {expand:multiple {root_id $node_id}}]
    set name_url [export_vars -base . {{root_id $node_id}}]

    set action_type 0
    set action_form_part ""

    if {$object_id eq ""} {
        if {$new_application == $node_id} {
            #Generate a package_id for double click protection
            set new_package_id [db_nextval acs_object_id_seq]
            set action_type "new_app"
            set action_form_part "[export_vars -form {expand:multiple root_id node_id new_package_id}] [apm_application_new_checkbox]"
        } else {
            set action_form_part "(none)"
        }
    } elseif {$rename_application == $node_id} {
        set action_type "rename_app"
        set action_form_part [export_vars -form {expand:multiple root_id node_id rename_package_id}]

    } else {}

    if {$node_id == $new_parent} {
        set parent_id $new_parent
        set node_type $new_type
        set action_type "new_folder"
        set action_form_part [export_vars -form {expand:multiple parent_id node_type root_id}]
    }
    set delete_id delete-$node_id

    multirow append nodes \
        $node_id $expand_mode $expand_url $indent $name $name_url $object_name $url $package_pretty_name \
        $action_type $action_form_part $add_folder_url $new_app_url $unmount_url $mount_url \
        $rename_url $delete_url $parameters_url $permissions_url "" $delete_id

    template::add_confirm_handler \
        -id $delete_id \
        -message "Are you sure you want to delete node $name and any package mounted there?"
}

set new_app_form_part_1 [subst {
    <form name="new_application" method="post" action="package-new">
                [subsite::admin::csrf_field]
    <div>
    <input type="hidden" name="node_id" value="$node(node_id)">
    <input type="hidden" name="root_id" value="$node(node_id)">
    <input type="hidden" name="new_node_p" value="t">[export_vars -form {expand:multiple}]
    <input name="node_name" type="text" size="8">
    </div>
}]

set new_app_form_part_2 <div>[apm_application_new_checkbox]</div>
set new_app_form_part_3 {
    <div><input type="submit" value="Mount Package"></div>
    </form>
}

append new_app_form  $new_app_form_part_1 $new_app_form_part_2 $new_app_form_part_3

#multirow append nodes -99999 \
    "" "" "" $new_app_form_part_1 \
    "" "" "" $new_app_form_part_2 \
    "" "" "" "" "" "" "" "" "" "" $new_app_form_part_3

multirow append nodes -99999 \
    "" "" "" "Mount an additional package at: $new_app_form"


set services ""

db_foreach services_select {} {
    if {$parameter_count > 0} {
        set href [export_vars -base /shared/parameters { package_id { return_url {[ad_return_url]} } }]
        append services [subst {
            <li><a href="[ns_quotehtml $href]" title="Manage [_ acs-subsite.parameters] of this service">
            <adp:icon name="cog"> [ns_quotehtml $instance_name]</a>
        }]
    }
} if_no_rows {
    append services "  <li>(none)\n"
}

# Local variables:
#    mode: tcl
#    tcl-indent-level: 4
#    indent-tabs-mode: nil
# End:
