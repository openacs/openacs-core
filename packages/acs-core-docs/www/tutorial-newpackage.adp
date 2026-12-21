
<property name="context">{Creating an Application Package}</property>
<property name="doc(title)">Creating an Application Package</property>
<master>
<style>
div.sect2 > div.itemizedlist > ul.itemizedlist > li.listitem {margin-top: 16px;}
div.sect3 > div.itemizedlist > ul.itemizedlist > li.listitem {margin-top: 6px;}
</style>              
<include src="/packages/acs-core-docs/lib/navheader"
			leftLink="tutorial" leftLabel="Prev"
			title="Chapter 9. Development
Tutorial"
			rightLink="tutorial-database" rightLabel="Next">
		    <div class="sect1">
<div class="titlepage"><div><div><h2 class="title" style="clear: both">
<a name="tutorial-newpackage"></a>Creating an Application Package</h2></div></div></div><div class="authorblurb">
<p>Original tutorial by Joel Aufrecht; updated for the Content
Repository Tcl API.</p>
OpenACS docs are written by the named authors, and may be edited by
OpenACS documentation staff.</div><div class="sect2">
<div class="titlepage"><div><div><h3 class="title">
<a name="tutorial-picture"></a>Overview</h3></div></div></div><p>We will build a package named <code class="literal">myfirstpackage</code> for creating, listing, editing, and
deleting notes. Each edit creates a new revision in the OpenACS
Content Repository. A package contains its data model, Tcl API,
page controllers, and templates. Multiple instances share its code
and database type, while each note belongs to one instance.</p><p>You need a working OpenACS installation with PostgreSQL and the
Content Repository installed, a site-wide administrator account,
and write access to the installation&#39;s package directory. The
examples use the current Content Repository Tcl API and were tested
with OpenACS 6 development packages and PostgreSQL 18.7.</p><p>We use a shared-notes policy: users with read permission on a
note can list it; users with create permission on the application
can add notes; write and delete permissions control editing and
deletion. Notes inherit permissions from their application
instance. This is not a private-per-user notes application.</p>
</div><div class="sect2">
<div class="titlepage"><div><div><h3 class="title">
<a name="id8405"></a>Find your installation
directory</h3></div></div></div><p>In the shell that can access your OpenACS files, set
<code class="envar">OPENACS_ROOT</code> to the actual server root.
For example:</p><pre class="screen">
export OPENACS_ROOT=/var/www/openacs
</pre><p>This is an example path, not a required installation location.
In a Docker deployment, the server root is inside the OpenACS
container or its mounted source directory; the database may be in a
separate container. Use the paths and database connection settings
of your Compose configuration.</p>
</div><div class="sect2">
<div class="titlepage"><div><div><h3 class="title">
<a name="id8411"></a>Use APM to create the
package</h3></div></div></div><div class="orderedlist"><ol class="orderedlist" type="1">
<li class="listitem"><p>Log in as a site-wide administrator and visit <code class="literal">/acs-admin/apm/</code>. Select <code class="literal">Create a New Package</code>.</p></li><li class="listitem"><p>Set Package Key to <code class="literal">myfirstpackage</code>,
Package Name and Package Plural to <code class="literal">My First
Package</code>, Package Type to <code class="literal">Application</code>, Initial Version to <code class="literal">0.1d</code>, and Summary to <code class="literal">A
revisioned notes application.</code>. Leave Singleton unchecked so
that you can test two instances.</p></li><li class="listitem"><p>Leave the remaining fields at their defaults. In particular,
keep <code class="literal">Maturity</code> at <code class="literal">0</code> and leave <code class="literal">License</code>,
<code class="literal">License URL</code>, <code class="literal">Package instance name</code>, and <code class="literal">Install additional packages</code> empty.</p></li><li class="listitem"><p>Keep <code class="literal">Write a package specification file
for this package</code> checked and select <code class="literal">Create Package</code>.</p></li>
</ol></div><p>Declare the package&#39;s dependency on the Content
Repository:</p><div class="orderedlist"><ol class="orderedlist" type="1">
<li class="listitem"><p>On the package&#39;s APM page, open <code class="literal">Dependencies and Provides</code>.</p></li><li class="listitem"><p>Under <code class="literal">Services Required</code>, select
<code class="literal">Add a service required by this
package</code>.</p></li><li class="listitem"><p>In the service list, select <code class="literal">acs-content-repository</code> with the version installed
on your site, for example <code class="literal">acs-content-repository, version 5.10.1</code>. The
version shown on your site may differ.</p></li><li class="listitem"><p>Click <code class="literal">Add Dependency</code>. Check that
the Content Repository now appears under <code class="literal">Services Required</code>.</p></li><li class="listitem"><p>Return to your package&#39;s APM page using the package name in
the breadcrumb navigation. Under <code class="literal">XML .info
package specification file</code>, select the link to <code class="literal">Write an XML package specification</code> to <code class="filename">packages/myfirstpackage/myfirstpackage.info</code>.</p></li>
</ol></div><p>This records a dependency on the already installed Content
Repository; it does not install another copy. Writing the updated
<code class="filename">myfirstpackage.info</code> ensures APM
checks for this dependency when installing your completed package
elsewhere.</p><p>APM registers the package and creates <code class="filename">packages/myfirstpackage/myfirstpackage.info</code> and
its initial directories. It does not execute data-model files that
you add afterward. We will run the new creation script explicitly
in the next section.</p>
</div><div class="sect2">
<div class="titlepage"><div><div><h3 class="title">
<a name="id8463"></a>Copy the example files</h3></div></div></div><p>The complete examples are included in <code class="filename">packages/acs-core-docs/www/files/tutorial</code>. Copy
them into the package:</p><pre class="screen">
cd "$OPENACS_ROOT/packages"
mkdir -p myfirstpackage/lib myfirstpackage/tcl/test
cp acs-core-docs/www/files/tutorial/index.* myfirstpackage/www/
cp acs-core-docs/www/files/tutorial/note-edit.* myfirstpackage/www/
cp acs-core-docs/www/files/tutorial/note-delete.* myfirstpackage/www/
cp acs-core-docs/www/files/tutorial/note-list.* myfirstpackage/lib/
cp acs-core-docs/www/files/tutorial/note-procs.tcl myfirstpackage/tcl/
cp acs-core-docs/www/files/tutorial/myfirstpackage-procs.tcl myfirstpackage/tcl/test/
cp acs-core-docs/www/files/tutorial/myfirstpackage-*.sql myfirstpackage/sql/postgresql/
</pre><p>Make sure the server&#39;s operating-system account can read
these files. Follow the next section to install the database
objects, then restart OpenACS to load the new Tcl library. On
subsequent edits, use APM&#39;s reload facilities or restart the
development server.</p>
</div><div class="sect2">
<div class="titlepage"><div><div><h3 class="title">
<a name="id8469"></a>Mount an application
instance</h3></div></div></div><p>After installing the data model and loading the Tcl library,
visit <code class="literal">/admin/applications/</code> and add
<code class="literal">My First Package</code>. Set its application
name to <code class="literal">My Notes</code> and URL folder to
<code class="literal">myfirstpackage</code>. The application is
then available at <code class="literal">/myfirstpackage/</code>.</p><p>Use the application&#39;s permissions page to grant the intended
users read, create, write, and delete privileges. Do not rely only
on testing as a site-wide administrator, who has broader access.
You can mount a second instance under a different URL to check that
its notes remain separate.</p>
</div><div class="sect2">
<div class="titlepage"><div><div><h3 class="title">
<a name="id8478"></a>Install the completed
package on another development site</h3></div></div></div><p>After copying the completed package directory, including its
updated <code class="filename">myfirstpackage.info</code>, to
another site&#39;s <code class="filename">packages</code>
directory, use APM&#39;s <code class="literal">Install or Upgrade
packages</code> link. Choose installation from the local
filesystem, select <code class="literal">My First Package</code>,
and keep its PostgreSQL creation script selected. APM checks the
declared Content Repository dependency, runs the script, and can
mount an instance. Restart OpenACS afterward to load the
library.</p><p>This is a fresh installation, not an upgrade script for an
existing copy of the old tutorial. Test uninstall/reinstall only on
a disposable site: uninstalling this package deletes its notes and
revisions.</p>
</div>
</div>
<include src="/packages/acs-core-docs/lib/navfooter"
			leftLink="tutorial" leftLabel="Prev" leftTitle="Chapter 9. Development
Tutorial"
			rightLink="tutorial-database" rightLabel="Next" rightTitle="Setting Up Database Objects"
			homeLink="index" homeLabel="Home" 
			upLink="tutorial" upLabel="Up"> 
		    <a name="comments"></a>
