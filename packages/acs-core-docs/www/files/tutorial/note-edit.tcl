ad_page_contract {
    Add or edit a note in the current application instance.
} {
    item_id:naturalnum,optional
}

auth::require_login
set package_id [ad_conn package_id]
set page_title "Add a Note"
set context [list $page_title]

ad_form -name note -csrf_protection_p 1 -form {
    {item_id:key}
    {title:text {label Title}}
} -on_request {
    if {[ad_form_new_p -key item_id]} {
        permission::require_permission -object_id $package_id -privilege create
    } else {
        mfp::note::require_permission -item_id $item_id -privilege write
    }
} -new_request {
    set page_title "Add a Note"
    set context [list $page_title]
} -edit_request {
    mfp::note::get -item_id $item_id -array note_array
    set title $note_array(title)
    set page_title "Edit a Note"
    set context [list $page_title]
} -on_submit {
    if {[ns_conn method] ne "POST"} {
        ad_return_forbidden "Invalid request" "Submit the form using POST."
        ad_script_abort
    }
} -new_data {
    # ad_form allocates a key for a new form as well. The CR API creates
    # the actual item ID; do not use that form key as a content item ID.
    permission::require_permission -object_id $package_id -privilege create
    mfp::note::add -title $title
} -edit_data {
    mfp::note::require_permission -item_id $item_id -privilege write
    mfp::note::edit -item_id $item_id -title $title
} -after_submit {
    ad_returnredirect "."
    ad_script_abort
}
