ad_library {
    Application API for the My First Package notes tutorial.
}

namespace eval mfp::note {}

ad_proc -public mfp::note::get {
    -item_id:required
    -array:required
    {-package_id ""}
} {
    Retrieve the live revision of a note in this application instance.
} {
    if {$package_id eq ""} { set package_id [ad_conn package_id] }
    upvar 1 $array row
    db_1row note_select {
        select ci.item_id, n.title
          from cr_items ci
          join acs_objects o on o.object_id = ci.item_id
          join mfp_notesx n on n.revision_id = ci.live_revision
         where ci.item_id = :item_id
           and ci.content_type = 'mfp_note'
           and o.package_id = :package_id
    } -column_array row
}

ad_proc -public mfp::note::require_permission {
    -item_id:required
    -privilege:required
} {
    Reject foreign-instance or wrong-type items, then check permission.
} {
    set package_id [ad_conn package_id]
    if {![db_string note_in_instance {
        select exists (select 1 from cr_items ci
                         join acs_objects o on o.object_id = ci.item_id
                        where ci.item_id = :item_id
                          and ci.content_type = 'mfp_note'
                          and o.package_id = :package_id)
    }]} {
        ad_return_forbidden "Permission Denied" "This note does not belong to this application."
        ad_script_abort
    }
    permission::require_permission -object_id $item_id -privilege $privilege
}

ad_proc -public mfp::note::add {
    -title:required
    {-package_id ""}
} {
    Create a content item and exactly one live revision. Return its item ID.
    Callers are responsible for checking create permission.
} {
    if {$package_id eq ""} { set package_id [ad_conn package_id] }
    return [content::item::new \
        -name [ns_uuid] \
        -parent_id -100 \
        -context_id $package_id \
        -package_id $package_id \
        -content_type mfp_note \
        -title $title \
        -mime_type text/plain \
        -storage_type text \
        -is_live t]
}

ad_proc -public mfp::note::edit {
    -item_id:required
    -title:required
    {-package_id ""}
} {
    Create a new live revision, preserving previous revisions.
    Callers are responsible for checking write permission.
} {
    if {$package_id eq ""} { set package_id [ad_conn package_id] }
    mfp::note::get -item_id $item_id -package_id $package_id -array note
    return [content::revision::new \
        -item_id $item_id \
        -content_type mfp_note \
        -title $title \
        -package_id $package_id \
        -mime_type text/plain \
        -storage_type text \
        -is_live t]
}

ad_proc -public mfp::note::delete {
    -item_id:required
    {-package_id ""}
} {
    Delete a note and its revisions. Callers must check delete permission.
} {
    if {$package_id eq ""} { set package_id [ad_conn package_id] }
    mfp::note::get -item_id $item_id -package_id $package_id -array note
    content::item::delete -item_id $item_id
}
