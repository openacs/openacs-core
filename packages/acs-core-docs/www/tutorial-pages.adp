
<property name="context">{/doc/acs-core-docs/ {ACS Core Documentation}} {Creating Web Pages}</property>
<property name="doc(title)">Creating Web Pages</property>
<master>
<style>
div.sect2 > div.itemizedlist > ul.itemizedlist > li.listitem {margin-top: 16px;}
div.sect3 > div.itemizedlist > ul.itemizedlist > li.listitem {margin-top: 6px;}
</style>              
<include src="/packages/acs-core-docs/lib/navheader"
			leftLink="tutorial-database" leftLabel="Prev"
			title="
ChapterÂ 9.Â Development Tutorial"
			rightLink="tutorial-debug" rightLabel="Next">
		    <div class="sect1">
<div class="titlepage"><div><div><h2 class="title" style="clear: both">
<a name="tutorial-pages"></a>Creating Web Pages</h2></div></div></div><div class="authorblurb">
<p>Original tutorial by Joel Aufrecht; updated for the Content
Repository Tcl API.</p>
OpenACS docs are written by the named authors, and may be edited by
OpenACS documentation staff.</div><div class="sect2">
<div class="titlepage"><div><div><h3 class="title">
<a name="id1369"></a>Add an application API</h3></div></div></div><p>The Content Repository provides Tcl APIs for items and
revisions. We wrap them in a small application API in <code class="filename">myfirstpackage/tcl/note-procs.tcl</code>. The wrappers
keep type and application-instance checks in one place. Page
controllers perform authorization before calling the mutation
procedures.</p><pre class="programlisting">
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
</pre><p>The internal item name is a UUID, so two notes may have the same
display title. Creation makes exactly one live revision. Editing
adds a revision and marks it live without deleting earlier
revisions. The package ID and permission context associate the item
with its mounted application, and the CR API records the
authenticated creator.</p>
</div><div class="sect2">
<div class="titlepage"><div><div><h3 class="title">
<a name="id1370"></a>Build the index and reusable
list</h3></div></div></div><p>A Tcl controller prepares variables and checks permissions; an
ADP template renders the page. Put public controllers and templates
under <code class="filename">myfirstpackage/www</code>. Reusable
includes belong under <code class="filename">myfirstpackage/lib</code>. Database-specific queries,
when needed, go in <code class="filename">-postgresql.xql</code> or
<code class="filename">-oracle.xql</code> files.</p><p>Save these as <code class="filename">www/index.tcl</code> and
<code class="filename">www/index.adp</code>:</p><pre class="programlisting">
ad_page_contract {
    This is the main page for the package.  It displays all of the Notes and provides links to edit them and to create new Notes.

    \@author Your Name (you\@example.com)
    \@cvs-id $&zwnj;Id: index.tcl,v 1.5 2018/05/09 15:33:28 hectorr Exp $
}

set page_title [ad_conn instance_name]
set context [list]
# Local variables:
#    mode: tcl
#    tcl-indent-level: 4
#    indent-tabs-mode: nil
# End:
</pre><pre class="programlisting">
&lt;master&gt;
  &lt;property name="doc(title)"&gt;\@page_title;literal\@&lt;/property&gt;
  &lt;property name="context"&gt;\@context;literal\@&lt;/property&gt;
&lt;include src="/packages/myfirstpackage/lib/note-list"&gt;
</pre><p>Save these as <code class="filename">lib/note-list.tcl</code>
and <code class="filename">lib/note-list.adp</code>:</p><pre class="programlisting">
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
                &lt;img src="/resources/acs-subsite/Edit16.gif" width="16" height="16" border="0"&gt;
            }
            sub_class narrow
        }
        title {
            label "Title"
        }
        delete {
            link_url_col delete_url 
            display_template {&lt;adp:icon name="trash"&gt;}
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
</pre><pre class="programlisting">
&lt;listtemplate name="notes"&gt;&lt;/listtemplate&gt;
</pre><p>The query lists only notes from the current instance on which
the current user has read permission. Add, edit, and delete links
reflect the user&#39;s privileges; the target pages check
permissions again. Hiding a link is not an authorization check.</p>
</div><div class="sect2">
<div class="titlepage"><div><div><h3 class="title">
<a name="id1371"></a>Add and edit notes</h3></div></div></div><p>Save these as <code class="filename">www/note-edit.tcl</code>
and <code class="filename">www/note-edit.adp</code>. The optional
<code class="literal">item_id</code> selects an existing note.
Otherwise the form creates a new note.</p><pre class="programlisting">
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
</pre><pre class="programlisting">
&lt;master&gt;
  &lt;property name="doc(title)"&gt;\@page_title;literal\@&lt;/property&gt;
  &lt;property name="context"&gt;\@context;literal\@&lt;/property&gt;
  &lt;property name="focus"&gt;note.title&lt;/property&gt;
  
&lt;formtemplate id="note"&gt;&lt;/formtemplate&gt;
</pre><p>Require login on every request. Check permissions when
displaying the form and again in the submission blocks. The form
enables CSRF protection. The CR API allocates the real content item
ID; the form&#39;s generated key is not used as that ID.</p>
</div><div class="sect2">
<div class="titlepage"><div><div><h3 class="title">
<a name="id1372"></a>Confirm deletion</h3></div></div></div><p>Save these as <code class="filename">www/note-delete.tcl</code>
and <code class="filename">www/note-delete.adp</code>:</p><pre class="programlisting">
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
</pre><pre class="programlisting">
&lt;master&gt;
  &lt;property name="doc(title)"&gt;\@page_title;literal\@&lt;/property&gt;
  &lt;property name="context"&gt;\@context;literal\@&lt;/property&gt;
&lt;p&gt;Delete the note &ldquo;\@title\@&rdquo; and all its revisions?&lt;/p&gt;
&lt;formtemplate id="delete_note"&gt;&lt;/formtemplate&gt;
&lt;p&gt;&lt;a href="."&gt;Cancel&lt;/a&gt;&lt;/p&gt;
</pre><p>Following the delete link displays a confirmation form. Only its
validated POST submission deletes the note and its revisions. The
controller checks application membership and delete permission
before displaying the form and before deletion.</p>
</div><div class="sect2">
<div class="titlepage"><div><div><h3 class="title">
<a name="id1373"></a>Test as an ordinary
user</h3></div></div></div><div class="orderedlist"><ol class="orderedlist" type="1">
<li class="listitem"><p>Grant a test user the intended application privileges. Log in as
that user, create two notes with the same title, and confirm both
appear.</p></li><li class="listitem"><p>Edit a note and verify the new title. Inspect <code class="literal">cr_revisions</code> to see that the earlier revision
remains.</p></li><li class="listitem"><p>Visit the delete confirmation page and cancel; the note must
remain. Confirm deletion and verify that it disappears.</p></li><li class="listitem"><p>Mount a second instance. Notes from the first instance must not
appear there, and using their IDs in its edit or delete URLs must
fail.</p></li><li class="listitem"><p>Test a user without write/delete privileges and a logged-out
user. Check that submissions cannot bypass the permission
checks.</p></li>
</ol></div><p>The following testing chapter uses the same API. Its example
tests should run against this revised package, including the
confirmation-based deletion flow.</p>
</div>
</div>
<include src="/packages/acs-core-docs/lib/navfooter"
			leftLink="tutorial-database" leftLabel="Prev" leftTitle="Setting Up Database Objects"
			rightLink="tutorial-debug" rightLabel="Next" rightTitle="Debugging and Automated Testing"
			homeLink="index" homeLabel="Home" 
			upLink="tutorial" upLabel="Up"> 
		    <a name="comments"></a>
