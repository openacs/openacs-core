
<property name="context">{/doc/acs-core-docs/ {ACS Core Documentation}} {Debugging and Automated Testing}</property>
<property name="doc(title)">Debugging and Automated Testing</property>
<master>
<style>
div.sect2 > div.itemizedlist > ul.itemizedlist > li.listitem {margin-top: 16px;}
div.sect3 > div.itemizedlist > ul.itemizedlist > li.listitem {margin-top: 6px;}
</style>              
<include src="/packages/acs-core-docs/lib/navheader"
			leftLink="tutorial-pages" leftLabel="Prev"
			title="
ChapterÂ 9.Â Development Tutorial"
			rightLink="tutorial-advanced" rightLabel="Next">
		    <div class="sect1">
<div class="titlepage"><div><div><h2 class="title" style="clear: both">
<a name="tutorial-debug"></a>Debugging and Automated Testing</h2></div></div></div><div class="authorblurb">
<p>Original tutorial by Joel Aufrecht; updated for the Content
Repository Tcl API.</p>
OpenACS docs are written by the named authors, and may be edited by
OpenACS documentation staff.</div><div class="sect2">
<div class="titlepage"><div><div><h3 class="title">
<a name="id1374"></a>Inspect the data and server
log</h3></div></div></div><p>Connect to the actual OpenACS PostgreSQL database using
<span class="command"><strong>psql</strong></span>. A note&#39;s
item ID stays the same when edited, while each edit creates another
row in <code class="literal">cr_revisions</code>. The live revision
determines the title shown in the list.</p><pre class="programlisting">
select ci.item_id, ci.live_revision, r.revision_id, r.title,
       o.package_id, o.creation_user
  from cr_items ci
  join acs_objects o on o.object_id = ci.item_id
  join cr_revisions r on r.item_id = ci.item_id
 where ci.content_type = 'mfp_note'
 order by ci.item_id, r.revision_id;
</pre><p>Watch the NaviServer error log at the location configured for
your installation. In a Compose deployment, inspect the OpenACS
service logs and its mounted log directory. An error in a
data-model script should be investigated before proceeding.</p>
</div><div class="sect2">
<div class="titlepage"><div><div><h3 class="title">
<a name="id1375"></a>Test manually</h3></div></div></div><p>Use an ordinary user as well as an administrator. This example
shares notes according to application permissions; it does not make
notes private to their creator.</p><div class="orderedlist"><ol class="orderedlist" type="1">
<li class="listitem"><p>Create two notes with the same display title. Both should
appear, with distinct item IDs.</p></li><li class="listitem"><p>Edit a note. Verify the new live title and the retained previous
revision.</p></li><li class="listitem"><p>Visit the delete confirmation page, then cancel. The note should
remain. Submit the confirmation form and verify that the item and
its revisions disappear.</p></li><li class="listitem"><p>Mount a second instance and check that neither its list nor its
edit/delete pages expose another instance&#39;s notes.</p></li><li class="listitem"><p>Test a read-only user, a logged-out user, and an editor whose
mutation permission is revoked after loading a form. Each
submission must enforce the current privileges.</p></li>
</ol></div>
</div><div class="sect2">
<div class="titlepage"><div><div><h3 class="title">
<a name="id1376"></a>Run automated tests</h3></div></div></div><p>Save the following as <code class="filename">myfirstpackage/tcl/test/myfirstpackage-procs.tcl</code>
(the quick-start copy commands already put it there). Load the
tests through the Automated Testing package and select <code class="literal">myfirstpackage</code>.</p><pre class="programlisting">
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
            set form [acs::test::get_form [dict get $d body] {//form[\@id='note']}]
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
            set form [acs::test::get_form [dict get $d body] {//form[\@id='note']}]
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
            set form [acs::test::get_form [dict get $d body] {//form[\@id='delete_note']}]
            set d [acs::test::form_reply -last_request $d -form $form -url $delete_uri]
            aa_equals "Deletion redirects" [dict get $d status] 302
            aa_equals "Note deleted" [db_string item_deleted {
                select count(*) from cr_items where item_id=:item_id
            }] 0
        } -teardown_code {
            if {$item_id ne "" &amp;&amp; [db_string cleanup_exists {
                select count(*) from cr_items where item_id=:item_id
            }]} { content::item::delete -item_id $item_id }
            foreach privilege {read create write delete} {
                permission::revoke -object_id $package_id -party_id $user_id -privilege $privilege
            }
            acs::test::user::delete -user_id $user_id
        }
    }
</pre><p>The API cases use rollback blocks so their temporary notes do
not remain. The web case uses the core <code class="literal">acs::test::http</code> and form helpers to preserve
session cookies, form signatures, and CSRF fields. It requires a
mounted application instance, selects one explicitly when several
exist, and grants a temporary ordinary user the intended
privileges.</p><p>HTTP requests use separate database connections. Do not wrap the
web test in a rollback transaction: uncommitted fixture changes
would not be visible to those requests. Its teardown explicitly
removes remaining test content, permissions, and the temporary
user.</p>
</div>
</div>
<include src="/packages/acs-core-docs/lib/navfooter"
			leftLink="tutorial-pages" leftLabel="Prev" leftTitle="Creating Web Pages"
			rightLink="tutorial-advanced" rightLabel="Next" rightTitle="
ChapterÂ 10.Â Advanced Topics"
			homeLink="index" homeLabel="Home" 
			upLink="tutorial" upLabel="Up"> 
		    <a name="comments"></a>
