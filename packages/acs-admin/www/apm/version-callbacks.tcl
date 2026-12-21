ad_page_contract {

    @author Peter Marklund
    @creation-date 28 January 2003
    @cvs-id $Id$  
} {
    version_id:naturalnum,notnull    
}

db_1row package_version_info {
    select pretty_name, version_name
    from apm_package_version_info
    where version_id = :version_id
}

set page_title "\#acs-admin.Tcl_Callbacks\#"
set context [list [list "." "\#acs-admin.Package_Manager\#"] \
                 [list [export_vars -base version-view { version_id }] "$pretty_name $version_name"] \
                 $page_title]

set unused_callback_types [apm_unused_callback_types -version_id $version_id]

if { [llength $unused_callback_types] > 0  } {
    set actions [list "\#acs-admin.Add_callback\#" [export_vars -base "version-callback-add-edit" { version_id }]]
} else {
    set actions [list]
}


template::list::create \
    -name callbacks \
    -multirow callbacks \
    -actions $actions \
    -elements {
        edit {
            label {}
            sub_class narrow
            display_template { <adp:icon name="edit" title="\#acs-admin.Edit_callback\#" } 
            link_url_eval {[export_vars -base "version-callback-add-edit" { version_id type }]}
            link_html { title "\#acs-admin.Edit_callback\#" }
        }
        type {
            label "\#acs-admin.Type\#"
        }
        proc {
            label "\#acs-admin.Tcl_Proc\#"
        }
        invoke {
            label "\#acs-admin.Invoke\#"
            display_template {
                <if @callbacks.type@ in "before-install" "after-install" "before-uninstall" "after-uninstall">
                    <include src="/packages/acs-admin/lib/post-action" url="@callbacks.invoke_url;literal@" label="\#acs-admin.Invoke\#" title="\#acs-admin.Invoke_this_callback_proc_now_Be_careful\#">
                </if>
                <else><i style="color: gray;">N/A</i></else>
            }
            html { align center }
        }
        delete {
            label {}
            sub_class narrow
            display_template {
                <include src="/packages/acs-admin/lib/post-action" url="@callbacks.delete_url;literal@" label="\#acs-admin.Delete_callback\#" icon="trash" icon_only_p="1">
            }
        }
    }

db_multirow -extend {invoke_url delete_url} callbacks get_all_callbacks {
    select version_id,
           type,
           proc
    from apm_package_callbacks
    where version_id = :version_id
    order by type
} {
    set invoke_url [export_vars -base version-callback-invoke {version_id type}]
    set delete_url [export_vars -base version-callback-delete {version_id type}]
}

ad_return_template

# Local variables:
#    mode: tcl
#    tcl-indent-level: 4
#    indent-tabs-mode: nil
# End:
