
<property name="context">{/doc/acs-core-docs/ {ACS Core Documentation}} {Setting Up Database Objects}</property>
<property name="doc(title)">Setting Up Database Objects</property>
<master>
<style>
div.sect2 > div.itemizedlist > ul.itemizedlist > li.listitem {margin-top: 16px;}
div.sect3 > div.itemizedlist > ul.itemizedlist > li.listitem {margin-top: 6px;}
</style>              
<include src="/packages/acs-core-docs/lib/navheader"
			leftLink="tutorial-newpackage" leftLabel="Prev"
			title="
ChapterÂ 9.Â Development Tutorial"
			rightLink="tutorial-pages" rightLabel="Next">
		    <div class="sect1">
<div class="titlepage"><div><div><h2 class="title" style="clear: both">
<a name="tutorial-database"></a>Setting Up Database Objects</h2></div></div></div><div class="authorblurb">
<p>Original tutorial by Joel Aufrecht; updated for the Content
Repository Tcl API.</p>
OpenACS docs are written by the named authors, and may be edited by
OpenACS documentation staff.</div><div class="sect2">
<div class="titlepage"><div><div><h3 class="title">
<a name="id1366"></a>Items, revisions, and
content types</h3></div></div></div><p>A Content Repository item identifies a note throughout its
lifetime. Each edit adds a revision, and the item&#39;s live
revision determines what the application displays. Both
<code class="literal">content_item</code> and <code class="literal">content_revision</code> are subtypes of <code class="literal">acs_object</code>; a revision belongs to an item, rather
than inheriting from its type.</p><p>Our <code class="literal">mfp_note</code> type extends
<code class="literal">content_revision</code>. The Content
Repository creates its table and supporting views. The application
uses <code class="literal">content::item::new</code> and
<code class="literal">content::revision::new</code> to create
objects, allocate IDs, and record metadata.</p>
</div><div class="sect2">
<div class="titlepage"><div><div><h3 class="title">
<a name="id1367"></a>Create the data model</h3></div></div></div><p>Save the following as <code class="filename">packages/myfirstpackage/sql/postgresql/myfirstpackage-create.sql</code>,
or use the file copied in the previous section.</p><pre class="programlisting">
-- creation script
--
-- \@author joel\@aufrecht.org
-- \@cvs-id &amp;Id:$
--

select content_type__create_type(
    'mfp_note',                    -- content_type
    'content_revision',            -- supertype
    'MFP Note',                    -- pretty_name,
    'MFP Notes',                   -- pretty_plural
    'mfp_notes',                   -- table_name
    'note_id',                     -- id_column
    null                           -- name_method
);

-- Allow notes in the shared CR root folder. Items have unique internal
-- names and use their application package as their permission context.
select content_folder__register_content_type(-100,'mfp_note','t');
</pre><p>Registering <code class="literal">mfp_note</code> in folder
<code class="literal">-100</code> allows this content type in the
shared CR root folder. Every note has a unique internal name; its
package ID identifies its application instance, and its permission
context is that instance. A larger application can instead manage a
dedicated folder for each instance.</p><p>Because APM registered the empty package before this file
existed, run it once against the correct OpenACS database. For
example, from a shell with access to PostgreSQL:</p><pre class="screen">
psql -X --set=ON_ERROR_STOP=1 --dbname=<span class="replaceable"><span class="replaceable">your_database</span></span>   --file="$OPENACS_ROOT/packages/myfirstpackage/sql/postgresql/myfirstpackage-create.sql"
</pre><p>Add your normal PostgreSQL connection options as needed. If
PostgreSQL runs in another container, copy the SQL file into that
container and invoke <span class="command"><strong>psql</strong></span> there, using its database
user and database name. A filesystem path inside the OpenACS
container is not automatically visible inside the PostgreSQL
container.</p><p>Restart OpenACS after installing the data model and copying the
Tcl library. Later, when another administrator installs the
completed package through APM, APM runs its creation script as part
of package installation. Do not execute it again over an existing
type.</p>
</div><div class="sect2">
<div class="titlepage"><div><div><h3 class="title">
<a name="id1368"></a>Provide an uninstall
script</h3></div></div></div><p>Save the following as <code class="filename">packages/myfirstpackage/sql/postgresql/myfirstpackage-drop.sql</code>:</p><pre class="programlisting">
-- drop script
--
-- \@author joel\@aufrecht.org
-- \@cvs-id &amp;Id:$
--
select content_folder__unregister_content_type(-100,'mfp_note','t');

select content_type__drop_type(
           'mfp_note',
           't',
           't',
           't' -- drop all objects of this type during package uninstall
    );
</pre><p>The fourth argument to <code class="literal">content_type__drop_type</code> requests deletion of
objects of this type. This script removes all notes and revisions
belonging to the package across all its instances. It is for
uninstalling the entire package, not deleting or unmounting one
application instance.</p><p>Test destructive uninstall operations only in a disposable
development installation. Stop and investigate errors rather than
ignoring them. To test removing one instance, first delete its
notes through the application or its API; a production package
should implement instance-specific cleanup callbacks.</p>
</div>
</div>
<include src="/packages/acs-core-docs/lib/navfooter"
			leftLink="tutorial-newpackage" leftLabel="Prev" leftTitle="Creating an Application Package"
			rightLink="tutorial-pages" rightLabel="Next" rightTitle="Creating Web Pages"
			homeLink="index" homeLabel="Home" 
			upLink="tutorial" upLabel="Up"> 
		    <a name="comments"></a>
