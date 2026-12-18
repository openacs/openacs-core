set package_id [ad_conn package_id]
set user_id [ad_conn user_id]
set actions [list]
if {[permission::permission_p -object_id $package_id -privilege create]} {
    set actions [list "Add a Note" note-edit "Create a note"]
}

template::list::create \
    -name notes \
    -multirow notes \
    -actions $actions \
    -elements {
	edit {
	    link_url_col edit_url
	    display_template {
		<img src="/resources/acs-subsite/Edit16.gif" width="16" height="16" border="0">
	    }
	    sub_class narrow
	}
	title {
	    label "Title"
	}
	delete {
	    link_url_col delete_url 
	    display_template {<adp:icon name="trash">}
	    sub_class narrow
	}
    }

db_multirow \
    -extend {
	edit_url
	delete_url
    } notes notes_select {
	select ci.item_id,
	       n.title
        from cr_items ci
          join acs_objects o on o.object_id = ci.item_id
          join mfp_notesx n on n.revision_id = ci.live_revision
         where ci.content_type = 'mfp_note'
           and o.package_id = :package_id
           and acs_permission__permission_p(ci.item_id, :user_id, 'read')
         order by ci.item_id
    } {
	set edit_url ""
        if {[permission::permission_p -object_id $item_id -privilege write]} {
            set edit_url [export_vars -base "note-edit" {item_id}]
        }
	set delete_url ""
        if {[permission::permission_p -object_id $item_id -privilege delete]} {
            set delete_url [export_vars -base "note-delete" {item_id}]
        }
    }
# Local variables:
#    mode: tcl
#    tcl-indent-level: 4
#    indent-tabs-mode: nil
# End:
