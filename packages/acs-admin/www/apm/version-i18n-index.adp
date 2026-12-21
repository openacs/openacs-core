<master>
  <property name="doc(title)">@page_title;literal@</property>
  <property name="context">@context;literal@</property>

<h3>Import/Export Messages</h3>

<if @exportable_p;literal@ true>
  <p>
    <strong>&raquo;</strong> <a href="@export_url@"><strong>Export</strong>
        messages from the database to catalog files</a>
  </p>
</if>
<else>
  <p role="note">#acs-lang.Catalog_export_not_supported#</p>
</else>

<p>
  <strong>&raquo;</strong> <a
      href="@import_url@"><strong>Import</strong>
      messages from catalog files to the database</a>
</p>


<h3>Localize Package</h3>

<p>
  <strong>&raquo;</strong> <a href="@localize_url@">Localize messages in this package</a>
</p>

<h3>Internationalize Package</h3>

<p>
  <strong>&raquo;</strong>
    <a href="version-i18n?version_id=@version_id@"><strong>Convert</strong> ADP, 
     Tcl, and SQL files to using the message catalog</a>.
</p>

<if @num_cat_files@ gt 0>
  <h3>Convert Message Catalog to New Format</h3>
  
  <div>
    <strong>&raquo;</strong>
      <include src="/packages/acs-admin/lib/post-action" url="version-i18n-import?version_id=@version_id;literal@&format=tcl" label="Import old Tcl-based catalog files (.cat files) into the database" label_parts="{strong Import} {text { old Tcl-based catalog files (.cat files) into the database}}">. This will allow you to export them back out in the
      new format. (NB! Overwrites texts in the database)
  </div>
</if>
