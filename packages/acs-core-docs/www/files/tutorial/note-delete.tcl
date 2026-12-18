ad_page_contract {
    Confirm deletion of a note; only a validated POST deletes it.
} {
    item_id:naturalnum,notnull
}

auth::require_login
mfp::note::require_permission -item_id $item_id -privilege delete
mfp::note::get -item_id $item_id -array note_array
set page_title "Delete a Note"
set context [list $page_title]
set title $note_array(title)

ad_form -name delete_note -csrf_protection_p 1 -cancel_url . -export {item_id} -form {
    {confirm:text(submit) {label "Delete note"}}
} -on_submit {
    if {[ns_conn method] ne "POST"} {
        ad_return_forbidden "Invalid request" "Use the confirmation form to delete a note."
        ad_script_abort
    }
    mfp::note::require_permission -item_id $item_id -privilege delete
    mfp::note::delete -item_id $item_id
    ad_returnredirect "."
    ad_script_abort
}
