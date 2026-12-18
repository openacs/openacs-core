ad_library {
    Test cases for my first package.
}

aa_register_case \
    -cats {smoke api} \
    -procs {mfp::note::add mfp::note::get mfp::note::delete} \
    mfp_basic_test \
    {
        A simple test that adds, retrieves, and deletes a record.
    } {
        aa_run_with_teardown \
            -rollback \
            -test_code  {
                set name [ad_generate_random_string]
                set new_id [mfp::note::add -title $name]
                aa_true "Note add succeeded" {$new_id ne ""}
                
                mfp::note::get -item_id $new_id -array note_array
                aa_equals "Note contains correct title" $note_array(title) $name
                
                mfp::note::delete -item_id $new_id
                
                set get_again [catch {mfp::note::get -item_id $new_id -array note_array}]
                aa_false "After deleting a note, retrieving it fails" {$get_again == 0}
            }
    }

aa_register_case \
    -cats {api} \
    -procs {mfp::note::add mfp::note::get mfp::note::delete} \
    mfp_bad_data_test \
    {
        A simple test that adds, retrieves, and deletes a record, using some tricky data.
    } {
        aa_run_with_teardown \
            -rollback \
            -test_code  {
                set name {-Bad [BAD] \077 { $Bad}} 
                append name [ad_generate_random_string]
                set new_id [mfp::note::add -title $name]
                aa_true "Note add succeeded" {$new_id ne ""}
                
                mfp::note::get -item_id $new_id -array note_array
                aa_equals "Note contains correct title" $note_array(title) $name
                aa_log "Title is $name"
                mfp::note::delete -item_id $new_id
                
                set get_again [catch {mfp::note::get -item_id $new_id -array note_array}]
                aa_false "After deleting a note, retrieving it fails" {$get_again == 0}
            }
    }


aa_register_case \
    -cats {web smoke} \
    -procs {mfp::note::add mfp::note::edit mfp::note::delete} \
    mfp_web_basic_test {
        An ordinary user creates, edits, and confirms deletion of a note.
        Requires a mounted myfirstpackage instance. HTTP requests must not
        run inside a rollback transaction: they use other connections.
    } {
        set package_id [db_string mounted_instance {
            select min(p.package_id) from apm_packages p
              join site_nodes n on n.object_id=p.package_id
             where p.package_key='myfirstpackage'
        }]
        if {$package_id eq ""} { error "Mount My First Package before running this web test" }
        set package_uri [lindex [site_node::get_url_from_object_id -object_id $package_id] 0]
        set user_info [acs::test::user::create]
        set user_id [dict get $user_info user_id]
        set item_id ""
        set note_title "Test note [ns_uuid]"
        aa_run_with_teardown -test_code {
            foreach privilege {read create write delete} {
                permission::grant -object_id $package_id -party_id $user_id -privilege $privilege
            }
            set edit_uri "${package_uri}note-edit"
            set d [acs::test::http -user_id $user_id $edit_uri]
            aa_equals "Add form loads" [dict get $d status] 200
            set form [acs::test::get_form [dict get $d body] {//form[@id='note']}]
            set d [acs::test::form_reply -last_request $d -form $form \
                       -url $edit_uri -update [list title $note_title]]
            aa_equals "Creation redirects" [dict get $d status] 302
            set item_id [db_string created_note {
                select ci.item_id from cr_items ci
                  join acs_objects o on o.object_id=ci.item_id
                  join cr_revisions r on r.revision_id=ci.live_revision
                 where o.package_id=:package_id and r.title=:note_title
                   and ci.content_type='mfp_note'
            }]
            aa_equals "One initial revision" [db_string initial_revisions {
                select count(*) from cr_revisions where item_id=:item_id
            }] 1
            set d [acs::test::http -last_request $d "${edit_uri}?item_id=$item_id"]
            set form [acs::test::get_form [dict get $d body] {//form[@id='note']}]
            set d [acs::test::form_reply -last_request $d -form $form \
                       -url $edit_uri -update [list title "Edited $note_title"]]
            aa_equals "Editing redirects" [dict get $d status] 302
            aa_equals "Editing preserves the previous revision" [db_string edited_revisions {
                select count(*) from cr_revisions where item_id=:item_id
            }] 2
            set delete_uri "${package_uri}note-delete?item_id=$item_id"
            set d [acs::test::http -last_request $d $delete_uri]
            aa_equals "Delete confirmation loads" [dict get $d status] 200
            aa_equals "GET did not delete the note" [db_string item_exists {
                select count(*) from cr_items where item_id=:item_id
            }] 1
            set form [acs::test::get_form [dict get $d body] {//form[@id='delete_note']}]
            set d [acs::test::form_reply -last_request $d -form $form -url $delete_uri]
            aa_equals "Deletion redirects" [dict get $d status] 302
            aa_equals "Note deleted" [db_string item_deleted {
                select count(*) from cr_items where item_id=:item_id
            }] 0
        } -teardown_code {
            if {$item_id ne "" && [db_string cleanup_exists {
                select count(*) from cr_items where item_id=:item_id
            }]} { content::item::delete -item_id $item_id }
            foreach privilege {read create write delete} {
                permission::revoke -object_id $package_id -party_id $user_id -privilege $privilege
            }
            acs::test::user::delete -user_id $user_id
        }
    }
